-- Testa o salvamento e a entrega das compras (Data.luau e Shop.luau) com um banco de mentira: lune run tests/save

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
	local players: any = {}
	local store = {}
	local market: any = { PromptGamePassPurchaseFinished = { Connect = function() end } }
	local attributes: { [string]: any } = {}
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
		MarketplaceService = market,
		Players = players,
		ReplicatedStorage = { Shared = folder("src/shared") },
		RunService = { IsStudio = function() return options.studio == true end },
	}
	local cache: { [string]: any } = {
		-- A loja só avisa os jogadores e soma o bônus do mascote: nada disso conta aqui
		["src/server/Net.luau"] = { notice = function() end, noticeAll = function() end },
		["src/server/Pets.luau"] = { bonus = function() return 0 end },
	}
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
					Enum = { ProductPurchaseDecision = { PurchaseGranted = "entregue", NotProcessedYet = "depois" } },
					workspace = {
						GetServerTimeNow = function() return 1000 end,
						SetAttribute = function(_, name, value) attributes[name] = value end,
					},
				},
			})()
		end
		return cache[path]
	end
	local data = load("src/server/Data.luau")
	data.start()
	local function join(userId: number): any
		local player = { UserId = userId, Parent = players, LocaleId = "pt-br", DisplayName = "Teste", kicked = false }
		function player:Kick()
			self.kicked = true
		end
		return player
	end
	local function openShop(): ((purchase: string, product: number, player: any) -> string, () -> number)
		load("src/server/Shop.luau").start()
		return function(purchase, product, player)
			function players:GetPlayerByUserId()
				return player
			end
			return market.ProcessReceipt({ PlayerId = player.UserId, ProductId = product, PurchaseId = purchase })
		end, function()
			return math.max(attributes.BoostAte - 1000, 0)
		end
	end
	return data, join, function()
		(onClose :: any)()
	end, openShop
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

do
	-- O Roblox pode mandar o mesmo recibo de novo: entrega uma vez só.
	local config = luau.load(fs.readFile("src/shared/Config.luau"), {
		environment = { Vector3 = roblox.Vector3, Color3 = roblox.Color3 } :: any,
	})()
	local boost = config.Products.ServerBoostProduct
	local records: any = {}
	local data, join, _, openShop = newServer(records, {})
	local player = join(4)
	data.load(player)
	local buy, boostLeft = openShop()
	check("compra entrega o bônus", buy("recibo1", boost, player) == "entregue" and boostLeft() == config.BoostSeconds)
	check("compra fica salva", records.User_4.data.purchases[1] == "recibo1")
	check("recibo repetido não entrega de novo", buy("recibo1", boost, player) == "entregue" and boostLeft() == config.BoostSeconds)
	check("outra compra soma mais tempo", buy("recibo2", boost, player) == "entregue" and boostLeft() == config.BoostSeconds * 2)
	check("produto desconhecido não entrega", buy("recibo3", 1, player) == "depois" and boostLeft() == config.BoostSeconds * 2)
	data.release(player)

	-- O mesmo recibo em outro servidor, depois de sair e voltar
	local other, joinOther, _, openOther = newServer(records, {})
	local back = joinOther(4)
	other.load(back)
	local buyAgain, leftAgain = openOther()
	check("recibo repetido em outro servidor não entrega", buyAgain("recibo2", boost, back) == "entregue" and leftAgain() == 0)

	-- Sem conseguir gravar, não entrega: o Roblox tenta de novo depois
	records.User_4.lock = { server = "intruso", time = os.time() }
	check("sem gravar não entrega", buyAgain("recibo4", boost, back) == "depois" and leftAgain() == 0)
end

print(if failures == 0 then "salvamento: tudo certo" else `salvamento: {failures} falharam`)
process.exit(if failures == 0 then 0 else 1)
