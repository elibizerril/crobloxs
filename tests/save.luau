-- Testa o salvamento (src/server/Data.luau) com um banco de mentira: lune run tests/save

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local failures = 0
local function check(name: string, ok: boolean)
	print(`{if ok then "ok    " else "FALHOU"} {name}`)
	if not ok then
		failures += 1
	end
end

local function folder(path: string): any
	return setmetatable({}, {
		__index = function(_, name)
			return `{path}/{name}.luau`
		end,
	})
end

-- Um "servidor" novo, com o banco compartilhado. Devolve o módulo Data e a função que fecha o servidor.
local serial = 0
local function newServer(records: any, options: { delay: number?, studio: boolean?, broken: boolean? })
	serial += 1
	local id = `servidor{serial}`
	local onClose: (() -> ())? = nil
	local players = {}
	local store = {}
	function store:UpdateAsync(name: string, transform: (any) -> any)
		if options.broken then
			error("banco fora do ar")
		end
		task.wait(options.delay or 0)
		local value = transform(records[name])
		if value ~= nil then
			-- Copia, como o Roblox faz: o que foi salvo não muda depois.
			local copy = table.clone(value)
			copy.data = value.data and table.clone(value.data)
			records[name] = copy
			records.writes = (records.writes or 0) + 1
		end
	end
	local services: { [string]: any } = {
		DataStoreService = { GetDataStore = function() return store end },
		HttpService = { GenerateGUID = function() return id end },
		Players = players,
		ReplicatedStorage = { Shared = folder("src/shared") },
		RunService = { IsStudio = function() return options.studio == true end },
	}
	local cache: { [string]: any } = {}
	local function load(path: string): any
		if cache[path] == nil then
			local directory = string.match(path, "^(.*)/[^/]+$") :: string
			cache[path] = luau.load(fs.readFile(path), {
				debugName = path,
				environment = {
					script = { Parent = folder(directory) },
					require = load,
					task = task,
					warn = function() end,
					game = {
						GetService = function(_, name) return services[name] end,
						BindToClose = function(_, callback) onClose = callback end,
					},
					Vector3 = roblox.Vector3,
					Color3 = roblox.Color3,
				},
			})()
		end
		return cache[path]
	end
	local data = load("src/server/Data.luau")
	data.start()
	local function join(userId: number): any
		local player = { UserId = userId, Parent = players, LocaleId = "pt-br", kicked = false }
		function player:Kick()
			self.kicked = true
		end
		return player
	end
	return data, join, function()
		(onClose :: any)()
	end
end

do
	local records: any = {}
	local a, joinA = newServer(records, {})
	local player = joinA(1)
	check("novato carrega", a.load(player) and a.get(player).coins == 0)
	a.addCoins(player, 500)
	check("gastar cobra", a.spend(player, 200) and a.get(player).coins == 300)
	check("gastar sem ter não cobra", not a.spend(player, 1000) and a.get(player).coins == 300)

	-- Outro servidor não pode abrir enquanto a trava está de pé.
	local b, joinB = newServer(records, {})
	local result: boolean? = nil
	local other = joinB(1)
	local waiting = task.spawn(function()
		result = b.load(other)
	end)
	task.wait(0.3)
	check("segundo servidor espera a trava", result == nil and b.get(other) == nil)
	a.release(player)
	check("saída solta a trava", records.User_1.lock == nil and records.User_1.data.coins == 300)
	task.wait(2.5)
	check("segundo servidor recebe o progresso", result == true and b.get(other).coins == 300)
	if result == nil then
		task.cancel(waiting)
	end

	-- O primeiro servidor, atrasado, não pode gravar por cima do novo dono.
	b.addCoins(other, 1)
	check("dono novo salva", b.save(other) and records.User_1.data.coins == 301)
	records.User_1.lock = { server = "intruso", time = os.time() }
	check("sem a trava não grava", not b.save(other) and records.User_1.lock.server == "intruso")
	check("quem perdeu a trava é tirado", other.kicked)
end

do
	-- Sair e o servidor fechar ao mesmo tempo: o servidor tem de esperar a gravação terminar.
	local records: any = {}
	local data, join, close = newServer(records, { delay = 0.5 })
	local player = join(2)
	data.load(player)
	data.addCoins(player, 77)
	task.spawn(data.release, player)
	close()
	check("servidor só fecha depois de salvar", records.User_2.data ~= nil and records.User_2.data.coins == 77)
end

do
	local data, join = newServer({}, { broken = true, studio = true })
	local player = join(3)
	check("Studio sem banco joga sem salvar", data.load(player) and not data.isPersistent(player) and data.save(player))
end

print(if failures == 0 then "salvamento: tudo certo" else `salvamento: {failures} falharam`)
process.exit(if failures == 0 then 0 else 1)
