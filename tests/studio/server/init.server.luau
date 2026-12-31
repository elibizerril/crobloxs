--!strict
-- Só existe na versão de teste (test.project.json). Dá um boneco simples a cada jogador,
-- feito sem nenhum arquivo da Roblox, e atende os pedidos do robô que joga no cliente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage.Shared.Config)

local function part(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Size = size
	new.Position = position
	new.Color = color
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Parent = parent
	return new
end

local function joint(name: string, a: BasePart, b: BasePart, offset: CFrame)
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = a
	motor.Part1 = b
	motor.C0 = offset
	motor.Parent = a
end

local function buildCharacter(): Model
	local model = Instance.new("Model")
	model.Name = "StarterCharacter"
	local root = part(model, "HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.new(1, 1, 1))
	root.Transparency = 1
	local torso = part(model, "Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.fromRGB(60, 120, 230))
	local head = part(model, "Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), Color3.fromRGB(255, 210, 160))
	joint("RootJoint", root, torso, CFrame.identity)
	joint("Neck", torso, head, CFrame.new(0, 1.6, 0))
	for _, side in { -1, 1 } do
		local leg = part(model, if side < 0 then "Left Leg" else "Right Leg", Vector3.new(1, 2, 1), Vector3.new(side / 2, 1, 0), Color3.fromRGB(50, 60, 90))
		local arm = part(model, if side < 0 then "Left Arm" else "Right Arm", Vector3.new(1, 2, 1), Vector3.new(side * 1.5, 3, 0), Color3.fromRGB(255, 210, 160))
		joint("Perna" .. side, torso, leg, CFrame.new(side / 2, -2, 0))
		joint("Braco" .. side, torso, arm, CFrame.new(side * 1.5, 0, 0))
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.Parent = model
	model.PrimaryPart = root
	return model
end
buildCharacter().Parent = StarterPlayer

local roles = 0
local function onPlayer(player: Player)
	roles += 1
	player:SetAttribute("Papel", roles)
	player.CharacterRemoving:Connect(function()
		task.wait(1)
		if player.Parent == Players then
			player:LoadCharacter()
		end
	end)
	player:LoadCharacter()
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

-- Pedidos do robô: ir a um lugar, ganhar moedas, chamar o Colosso.
local remote = Instance.new("RemoteFunction")
remote.Name = "Robo"
remote.OnServerInvoke = function(player: Player, name: any, value: any): any
	if name == "rope" then
		local angle = (value - 1) * 2 * math.pi / Config.RopeCount
		local character = player.Character
		if character then
			character:PivotTo(CFrame.lookAt(Vector3.new(math.sin(angle), 0, math.cos(angle)) * 25 + Vector3.yAxis * 4, Vector3.yAxis * 4))
		end
	elseif name == "goto" then
		local character = player.Character
		if character then
			character:PivotTo(CFrame.new(value))
		end
	elseif name == "coins" then
		workspace:SetAttribute("TesteMoedas", nil)
		task.wait()
		workspace:SetAttribute("TesteMoedas", value)
	elseif name == "rage" then
		workspace:SetAttribute("TesteColosso", nil)
		task.wait()
		workspace:SetAttribute("TesteColosso", true)
	end
	return true
end
remote.Parent = ReplicatedStorage
