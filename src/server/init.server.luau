--!strict
-- Liga tudo: monta o mapa, cuida de quem entra e sai, e atende os pedidos dos clientes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Texts = require(ReplicatedStorage.Shared.Texts)
local Data = require(script.Data)
local Giant = require(script.Giant)
local Map = require(script.Map)
local Net = require(script.Net)
local Pens = require(script.Pens)
local Ropes = require(script.Ropes)
local Shop = require(script.Shop)

local STATE_INTERVAL = 0.2
local OFFLINE_MINIMUM = 60 -- saiu e voltou logo: não paga nem avisa
local FALL_HEIGHT = -10

Map.build()
Giant.onCatch = Ropes.leave
Data.start()
Shop.start()
Ropes.start()

local function addScoreboard(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "💰"
	coins.Parent = stats
	stats.Parent = player
end

local function sendState(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local coins = math.floor(profile.coins)
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("💰")
	if value and value:IsA("IntValue") then
		value.Value = coins
	end
	Net.State:FireClient(player, {
		coins = coins,
		strength = profile.strength,
		extraSlots = profile.extraSlots,
		capacity = Pens.capacity(player),
		monsters = profile.monsters,
		album = profile.album,
		income = Data.income(player),
	})
end

local function payOffline(player: Player)
	local profile = Data.get(player)
	if not profile or profile.lastSeen == 0 then
		return
	end
	local away = os.time() - profile.lastSeen
	local coins = Rules.offlineCoins(Data.income(player), away)
	if away >= OFFLINE_MINIMUM and coins > 0 then
		Data.addCoins(player, coins)
		Net.notice(player, "notice.offline", Rules.format(coins))
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			Ropes.leave(player)
		end)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		Ropes.leave(player)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end

	if not Data.load(player) then
		if player.Parent == Players then
			player:Kick(Texts.get(player.LocaleId, "kick.load"))
		end
		return
	end
	addScoreboard(player)
	Pens.assign(player)
	Pens.refresh(player)
	payOffline(player)
	Data.touch(player)
	if not Data.isPersistent(player) then
		Net.notice(player, "notice.noSave")
	end
	Shop.loadPasses(player)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	Ropes.leave(player)
	Pens.free(player)
	Data.release(player)
end)

-- Pedidos dos clientes. Cada função confere o que recebeu.
local ACTIONS: { [string]: (Player, unknown) -> () } = {
	ready = function(player)
		Data.touch(player)
	end,
	release = function(player)
		Ropes.leave(player)
	end,
	strength = function(player)
		Shop.buyStrength(player)
	end,
	slot = function(player)
		Shop.buySlot(player)
	end,
	sell = function(player, id)
		local monster = type(id) == "string" and Monsters.ById[id]
		if monster and Pens.remove(player, monster.id) then
			local price = Rules.sellPrice(monster)
			Data.addCoins(player, price)
			Net.notice(player, "notice.sold", `name.{monster.id}`, Rules.format(price))
		end
	end,
	test = function(player, product)
		Shop.test(player, product)
	end,
}
local allowAction = Net.limiter(8, 6)
Net.Action.OnServerEvent:Connect(function(player, name: unknown, argument: unknown)
	local action = type(name) == "string" and ACTIONS[name]
	if action and allowAction(player) then
		action(player, argument)
	end
end)

-- Renda dos cercados, uma vez por segundo.
task.spawn(function()
	while true do
		local dt = task.wait(1)
		for _, player in Players:GetPlayers() do
			local income = Data.income(player)
			if income > 0 then
				Data.addCoins(player, income * dt)
			end
		end
	end
end)

-- Manda o progresso só a quem mudou, e tira do buraco quem caiu.
task.spawn(function()
	while true do
		task.wait(STATE_INTERVAL)
		for player in Data.takeDirty() do
			if player.Parent == Players then
				sendState(player)
			end
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character.PrimaryPart
			if root and root.Position.Y < FALL_HEIGHT then
				Giant.sendToStart(player)
			end
		end
	end
end)

if RunService:IsStudio() then
	-- Ajudas de teste: só existem no Studio. Uso em docs/COMO-TESTAR.md.
	workspace:GetAttributeChangedSignal("TesteColosso"):Connect(function()
		if workspace:GetAttribute("TesteColosso") then
			Ropes.fillRage()
		end
	end)
	workspace:GetAttributeChangedSignal("TesteMoedas"):Connect(function()
		local amount = workspace:GetAttribute("TesteMoedas")
		if type(amount) == "number" then
			for _, player in Players:GetPlayers() do
				Data.addCoins(player, amount)
			end
		end
	end)

	local tests = ServerStorage:FindFirstChild("Tests")
	local spec = tests and tests:FindFirstChild("RulesSpec")
	if spec and spec:IsA("ModuleScript") then
		local run = (require :: any)(spec)
		local passed, failures = run({
			Config = require(ReplicatedStorage.Shared.Config),
			Monsters = Monsters,
			Rules = Rules,
			Texts = Texts,
			Looks = require(ReplicatedStorage.Shared.MonsterLooks),
			Profile = require(script.Profile),
		})
		for _, failure in failures do
			warn(`TESTE FALHOU: {failure}`)
		end
		print(`Testes das regras: {passed} passaram, {#failures} falharam`)
	end
end
