--!strict
-- Só existe nas versões de teste (jogar.project.json e test.project.json).
-- Dá a cada jogador um boneco simples, feito sem nenhum arquivo da Roblox,
-- para jogar mesmo quando o avatar da conta não carrega.

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

local RESPAWN_SECONDS = 2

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

local function spawnCharacter(player: Player)
	player:LoadCharacter()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- CharacterAutoLoads está desligado nestas versões: quem cai precisa voltar por aqui
		humanoid.Died:Once(function()
			task.wait(RESPAWN_SECONDS)
			if player.Parent == Players then
				spawnCharacter(player)
			end
		end)
	end
end

Players.PlayerAdded:Connect(spawnCharacter)
for _, player in Players:GetPlayers() do
	task.spawn(spawnCharacter, player)
end
