-- Roda os testes das regras fora do Studio: lune run tests/run
-- Também confere se todos os arquivos do jogo compilam.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

-- Finge o `script.Parent.X` do Roblox: o "módulo" é só o caminho do arquivo.
local loaded: { [string]: any } = {}
local load

local function folder(path: string): any
	return setmetatable({}, {
		__index = function(_, name)
			return `{path}/{name}.luau`
		end,
	})
end

function load(path: string): any
	if loaded[path] == nil then
		local directory = string.match(path, "^(.*)/[^/]+$") :: string
		local chunk = luau.load(fs.readFile(path), {
			debugName = path,
			environment = {
				script = { Parent = folder(directory) },
				require = load,
				Vector3 = roblox.Vector3,
				Color3 = roblox.Color3,
				CFrame = roblox.CFrame,
				Enum = roblox.Enum,
			},
		})
		loaded[path] = chunk()
	end
	return loaded[path]
end

local failed = false

local function compileAll(path: string): number
	local count = 0
	for _, name in fs.readDir(path) do
		local child = `{path}/{name}`
		if fs.isDir(child) then
			count += compileAll(child)
		elseif string.match(name, "%.luau$") then
			count += 1
			local ok, message = pcall(luau.compile, fs.readFile(child))
			if not ok then
				failed = true
				print(`NAO COMPILA: {child}\n{message}`)
			end
		end
	end
	return count
end
print(`{compileAll("src") + compileAll("tests")} arquivos conferidos`)

local run = load("tests/spec/RulesSpec.luau")
local passed, failures = run({
	Fight = load("src/shared/Fight.luau"),
	Today = load("src/shared/Today.luau"),
	Config = load("src/shared/Config.luau"),
	Monsters = load("src/shared/Monsters.luau"),
	Rules = load("src/shared/Rules.luau"),
	Texts = load("src/shared/Texts.luau"),
	Looks = load("src/shared/MonsterLooks.luau"),
	Profile = load("src/server/Profile.luau"),
})
for _, failure in failures do
	print(`FALHOU: {failure}`)
end
print(`{passed} testes passaram, {#failures} falharam`)
process.exit(if failed or #failures > 0 then 1 else 0)
