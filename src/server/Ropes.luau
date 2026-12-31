--!strict
-- As cordas: quem está puxando, o que vem subindo e o resultado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fight = require(ReplicatedStorage.Shared.Fight)
local MonsterBuilder = require(ReplicatedStorage.Shared.MonsterBuilder)
local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Daily = require(script.Parent.Daily)
local Data = require(script.Parent.Data)
local Giant = require(script.Parent.Giant)
local Map = require(script.Parent.Map)
local Net = require(script.Parent.Net)
local Pens = require(script.Parent.Pens)
local Pets = require(script.Parent.Pets)
local Shop = require(script.Parent.Shop)

local TICK = 0.1
local GRAB_DISTANCE = 18 -- folga sobre os 12 do ProximityPrompt, por causa do atraso da rede

type Pull = {
	owner: Player,
	team: { [number]: Player }, -- lugar na corda -> jogador
	helped: { [Player]: boolean }, -- quem deu ao menos um puxão
	monster: Monsters.Monster,
	work: number,
	best: number, -- o mais alto que chegou, de 0 a 1
	force: number, -- força acumulada desde o último passo
	deadline: number,
	fight: Fight.Fight,
	model: Model,
}

local Ropes = {}

local random = Random.new()
local pulls: { [number]: Pull } = {}
local readyAt: { [number]: number } = {}
local ropeOf: { [Player]: number } = {}
local rage = 0

local function setRage(value: number)
	rage = value
	workspace:SetAttribute("Furia", math.min(value, Config.PullsToAngerHole))
end

local function teamSize(pull: Pull): number
	local count = 0
	for _ in pull.team do
		count += 1
	end
	return count
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid.RootPart, humanoid
	end
	return nil, nil
end

local function unseat(player: Player)
	ropeOf[player] = nil
	player:SetAttribute("Corda", nil)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = false
	end
end

-- Põe o jogador no primeiro lugar livre da corda, parado e virado para o buraco.
local function seat(player: Player, index: number, pull: Pull)
	local root, humanoid = rootOf(player)
	if not root or not humanoid then
		return
	end
	for slot = 1, Config.MaxPullersPerRope do
		if not pull.team[slot] then
			pull.team[slot] = player
			ropeOf[player] = index
			local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
			root.CFrame = Map.pullerCFrame(index, slot, legs + root.Size.Y / 2)
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = true
			player:SetAttribute("Corda", index)
			break
		end
	end
	Map.rope(index):SetAttribute("Time", teamSize(pull))
end

local function giantTaken(): boolean
	if Giant.isActive() then
		return true
	end
	for _, pull in pulls do
		if pull.monster.id == Config.GiantId then
			return true
		end
	end
	return false
end

local function drawMonster(): Monsters.Monster
	local taken = giantTaken()
	local monster = if not taken and rage >= Config.PullsToAngerHole
		then Monsters.ById[Config.GiantId]
		else Rules.pick(random:NextNumber(), taken)
	if monster.id == Config.GiantId then
		setRage(0)
	end
	return monster
end

local function begin(player: Player, index: number)
	local monster = drawMonster()
	local _, height = MonsterBuilder.measure(monster.id)
	local model = MonsterBuilder.build(monster.id, 1, true)
	model.Name = "Vulto"
	model:SetAttribute("Corda", index)
	model:SetAttribute("Altura", height)
	model:PivotTo(Map.risePoint(index) - Vector3.yAxis * (height + 6))
	model.Parent = workspace

	local pull: Pull = {
		owner = player,
		team = {},
		helped = {},
		monster = monster,
		work = 0,
		best = 0,
		force = 0,
		deadline = workspace:GetServerTimeNow() + Config.PullTimeLimit,
		fight = Fight.new(os.clock(), monster.tier, Pets.bonus(player, "calma"), function()
			return random:NextNumber()
		end),
		model = model,
	}
	pulls[index] = pull
	local rope = Map.rope(index)
	rope:SetAttribute("Progresso", 0)
	rope:SetAttribute("Fase", "calm")
	rope:SetAttribute("Peso", monster.weight)
	rope:SetAttribute("Fim", pull.deadline)
	rope:SetAttribute("Dono", player.UserId)
	seat(player, index, pull)
end

local function rewardCatch(pull: Pull, index: number)
	local monster = pull.monster
	local profile = Data.get(pull.owner)
	if profile and profile.goldenPulls > 0 and monster.id ~= Config.GiantId then
		profile.goldenPulls -= 1
		monster = Monsters.ById[`{monster.id}+`]
	end
	local name = `name.{monster.id}`
	local reward = Rules.catchReward(monster)
	local bonus = Pets.bonus(pull.owner, "moedas")

	Data.addCoins(pull.owner, math.floor(reward * (1 + bonus)))
	local sold = Pens.add(pull.owner, monster.id)
	Net.notice(pull.owner, "notice.caught", name, Rules.format(math.floor(reward * (1 + bonus))))
	if sold then
		local price = Rules.sellPrice(Monsters.ById[sold])
		Data.addCoins(pull.owner, price)
		Net.notice(pull.owner, "notice.autoSold", `name.{sold}`, Rules.format(price))
	end

	local share = math.max(1, math.floor(reward * Config.HelperShare))
	for _, player in pull.team do
		if player ~= pull.owner and pull.helped[player] then
			Data.addCoins(player, share)
			Net.notice(player, "notice.helped", name, Rules.format(share))
			Daily.count(player, "catch")
		end
	end
	if profile and profile.pet ~= "" then
		Daily.count(pull.owner, "pet")
	end
	if monster.tier >= 2 then
		Daily.count(pull.owner, "uncommon")
	end
	Daily.count(pull.owner, "catch")

	Net.Reveal:FireAllClients(monster.id, index)
	if monster.rarity == "epico" or monster.rarity == "colosso" then
		for _, player in Players:GetPlayers() do
			if player ~= pull.owner then
				Net.notice(player, "notice.rare", pull.owner.DisplayName, name)
			end
		end
	end
	if monster.id ~= Config.GiantId then
		setRage(rage + 1)
	end
end

local function rewardEscape(pull: Pull)
	local reward = Rules.escapeReward(pull.monster, pull.best)
	for _, player in pull.team do
		if pull.helped[player] then
			Data.addCoins(player, reward)
			Net.notice(player, "notice.escaped", `name.{pull.monster.id}`, Rules.format(reward))
		end
	end
end

-- "caught": subiu tudo. "escaped": acabou o tempo. "dropped": o dono soltou (sem prêmio).
local function finish(index: number, result: "caught" | "escaped" | "dropped")
	local pull = pulls[index]
	if not pull then
		return
	end
	pulls[index] = nil
	readyAt[index] = os.clock() + Config.RopeCooldown
	pull.model:Destroy()

	if result == "caught" then
		rewardCatch(pull, index)
	elseif result == "escaped" then
		rewardEscape(pull)
	end
	for _, player in pull.team do
		unseat(player)
	end
	local rope = Map.rope(index)
	rope:SetAttribute("Dono", 0)
	rope:SetAttribute("Time", 0)

	if pull.monster.id == Config.GiantId then
		Giant.start()
	end
end

--- Tira o jogador da corda. Se era o dono, o monstro cai de volta.
function Ropes.leave(player: Player)
	local index = ropeOf[player]
	local pull = index and pulls[index]
	if not index or not pull then
		return
	end
	if pull.owner == player then
		finish(index, "dropped")
		return
	end
	for slot, member in pull.team do
		if member == player then
			pull.team[slot] = nil
		end
	end
	unseat(player)
	Map.rope(index):SetAttribute("Time", teamSize(pull))
end

local function grab(player: Player, index: number)
	local rope = Map.rope(index)
	local root = rootOf(player)
	if not root or ropeOf[player] or not Data.get(player) then
		return
	end
	if (root.Position - rope.Position).Magnitude > GRAB_DISTANCE then
		return -- o cliente pode forjar o pedido; a distância é conferida aqui
	end
	local pull = pulls[index]
	if pull then
		if teamSize(pull) < Config.MaxPullersPerRope then
			seat(player, index, pull)
		end
	elseif os.clock() >= (readyAt[index] or 0) then
		begin(player, index)
	end
end

function Ropes.start()
	setRage(0)
	local allowGrab = Net.limiter(4, 2)
	for index = 1, Config.RopeCount do
		local prompt = Map.rope(index):FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
		prompt.Triggered:Connect(function(player)
			if allowGrab(player) then
				grab(player, index)
			end
		end)
	end

	local allowTap = Net.limiter(3, Config.MaxTapsPerSecond)
	Net.Tap.OnServerEvent:Connect(function(player)
		local index = ropeOf[player]
		local pull = index and pulls[index]
		if pull and allowTap(player) then
			local hit, worth = Fight.tap(pull.fight, player, os.clock(), Pets.bonus(player, "mira"))
			pull.force += Rules.tapForce(pull.monster, Shop.strength(player), worth)
			if hit == "perfect" then
				Net.Hit:FireClient(player, "perfect", pull.fight.combo[player])
				Daily.count(player, "strike")
			elseif hit == "slip" then
				Net.Hit:FireClient(player, "slip", 0)
				-- Ajudante que escorrega perde só a própria sequência: ninguém estraga a puxada do outro.
				if player == pull.owner then
					pull.work = math.max(0, pull.work - pull.monster.weight * Config.SlipShare)
				end
			end
			if hit == "pull" or hit == "perfect" then
				pull.helped[player] = true
			end
		end
	end)

	task.spawn(function()
		while true do
			local dt = task.wait(TICK)
			for index, pull in table.clone(pulls) do
				if Fight.step(pull.fight, os.clock()) then
					Map.rope(index):SetAttribute("Fase", pull.fight.phase)
				end
				-- Enquanto ele se debate, quem segura firme não perde terreno.
				local drainTime = if pull.fight.phase == "fight" then 0 else dt
				local ceiling = Fight.ceiling(pull.fight)
				pull.work = Rules.advancePull(pull.work, pull.monster.weight, pull.force, drainTime, ceiling)
				if pull.work >= pull.monster.weight * ceiling then
					Fight.provoke(pull.fight, os.clock())
				end
				pull.force = 0
				local progress = pull.work / pull.monster.weight
				pull.best = math.max(pull.best, progress)
				local rounded = math.floor(progress * 200) / 200
				Map.rope(index):SetAttribute("Progresso", rounded)
				pull.model:SetAttribute("Subida", rounded)
				if pull.work >= pull.monster.weight then
					finish(index, "caught")
				elseif workspace:GetServerTimeNow() >= pull.deadline then
					finish(index, "escaped")
				end
			end
		end
	end)
end

--- Só para teste no Studio: a próxima corda traz o Colosso.
function Ropes.fillRage()
	setRage(Config.PullsToAngerHole)
end

return Ropes
