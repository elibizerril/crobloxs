--!strict
-- O Colosso: sai do buraco, persegue quem estiver mais perto e volta.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MonsterBuilder = require(ReplicatedStorage.Shared.MonsterBuilder)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Data = require(script.Parent.Data)
local Net = require(script.Parent.Net)

local STEP = 0.1
local WARNING_SECONDS = 2.5 -- tempo para correr antes de ele andar

local Giant = {}

--- Chamado quando o Colosso pega alguém, antes de levar ao início (a corda precisa soltar).
Giant.onCatch = function(_player: Player) end

local active = false

function Giant.isActive(): boolean
	return active
end

--- Leva o jogador ao ponto de início.
function Giant.sendToStart(player: Player)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(Config.SpawnPosition + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))))
	end
end

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid.RootPart
	end
	return nil
end

local function chase()
	local model = MonsterBuilder.build(Config.GiantId, Config.GiantScale)
	model.Name = "Colosso"
	local position = Vector3.zero
	model:SetAttribute("Alvo", position) -- o cliente move o modelo com suavidade até aqui
	model:PivotTo(CFrame.new(0, -45, 0) * CFrame.Angles(0, math.pi, 0)) -- sai de frente para o ponto de início
	model.Parent = workspace

	-- Só concorre ao prêmio quem estava aqui no começo e não caiu.
	local runners: { [Player]: boolean } = {}
	for _, player in Players:GetPlayers() do
		if aliveRoot(player) and Data.get(player) then
			runners[player] = true
		end
	end
	Net.noticeAll("notice.giant")
	task.wait(WARNING_SECONDS)

	local ends = os.clock() + Config.GiantChaseSeconds
	while os.clock() < ends do
		local nearest: BasePart? = nil
		local nearestPlayer: Player? = nil
		local best = math.huge
		for player in runners do
			local root = aliveRoot(player)
			if not root or player.Parent ~= Players then
				runners[player] = nil
				continue
			end
			local distance = ((root.Position - position) * Vector3.new(1, 0, 1)).Magnitude
			if distance < best then
				nearest, nearestPlayer, best = root, player, distance
			end
		end
		if not nearest or not nearestPlayer then
			break -- não sobrou ninguém
		end
		if best <= Config.GiantCatchDistance then
			runners[nearestPlayer] = nil
			Giant.onCatch(nearestPlayer)
			Giant.sendToStart(nearestPlayer)
			Net.notice(nearestPlayer, "notice.giantCaughtYou")
		else
			local flat = (nearest.Position - position) * Vector3.new(1, 0, 1)
			position += flat.Unit * math.min(Config.GiantSpeed * STEP, flat.Magnitude)
			model:SetAttribute("Alvo", position)
		end
		task.wait(STEP)
	end

	for player in runners do
		if player.Parent == Players and aliveRoot(player) then
			local reward = Rules.survivorReward(Data.income(player))
			Data.addCoins(player, reward)
			Net.notice(player, "notice.giantSurvived", Rules.format(reward))
		end
	end
	Net.noticeAll("notice.giantGone")
	model:SetAttribute("Indo", true)
	task.wait(1.5)
	model:Destroy()
end

--- Solta o Colosso. Não faz nada se já houver um.
function Giant.start()
	if active then
		return
	end
	active = true
	task.spawn(function()
		local ok, message = pcall(chase)
		if not ok then
			warn(`Colosso parou: {message}`)
			local model = workspace:FindFirstChild("Colosso")
			if model then
				model:Destroy()
			end
		end
		active = false
	end)
end

return Giant
