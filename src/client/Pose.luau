--!strict
-- A pose de quem puxa: mãos na corda e corpo inclinado, que cede quando o monstro se debate.
-- É só aparência e roda em cada cliente, para todos os jogadores. Não precisa de animação enviada ao Roblox.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

-- Entre as mãos, a partir do centro do corpo. Mais longe que isto os braços não alcançam.
local HANDS = Vector3.new(0, -0.1, -1.15)
local HAND_GAP = 0.22
local HEAVE = 0.3 -- quanto as mãos vêm para trás em um puxão
-- Inclinação do corpo, em graus; positivo é para trás.
local LEAN: { [string]: number } = { calm = 12, warn = 7, fight = -15, strike = 16 }
local LEAN_HEAVE = 9

type Pose = {
	character: Model,
	rope: BasePart,
	made: { Instance },
	hands: { Attachment },
	grips: { BasePart }, -- as mãos de verdade; vazio no boneco sem mãos
	joint: any, -- Motor6D ou AnimationConstraint, conforme o avatar
	heave: number,
	lean: number,
	progress: number,
}

local Pose = {}

local poses: { [Player]: Pose } = {}

local function stop(player: Player)
	local pose = poses[player]
	if not pose then
		return
	end
	poses[player] = nil
	for _, instance in pose.made do
		instance:Destroy()
	end
	if pose.joint and pose.joint.Parent then
		pose.joint.Transform = CFrame.identity
	end
end

-- A junta que liga o corpo à raiz, nos avatares antigos e nos novos.
local function rootJoint(character: Model): any
	local torso = character:FindFirstChild("LowerTorso")
	local joint = torso and torso:FindFirstChild("Root")
	return if joint and (joint:IsA("Motor6D") or joint.ClassName == "AnimationConstraint") then joint else nil
end

local function start(player: Player, index: number, ropes: Instance)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rope = ropes:FindFirstChild(`Corda{index}`)
	if not character or not root or not humanoid or not rope or not rope:IsA("BasePart") then
		return
	end
	local made: { Instance } = {}
	local hands: { Attachment } = {}
	local grips: { BasePart } = {}

	-- 1 e 2: as mãos. 3: onde a corda chega.
	for place = 1, 3 do
		local attachment = Instance.new("Attachment")
		attachment.Name = "MaoNaCorda"
		attachment.Position = HANDS
		attachment.Parent = root
		hands[place] = attachment
		table.insert(made, attachment)
	end
	for place, side in { "Left", "Right" } do
		local arm, hand = character:FindFirstChild(`{side}UpperArm`), character:FindFirstChild(`{side}Hand`)
		if arm and hand then
			local control = Instance.new("IKControl")
			control.Name = `Corda{side}`
			control.Type = Enum.IKControlType.Position
			control.ChainRoot = arm
			control.EndEffector = hand
			control.Target = hands[place]
			control.SmoothTime = 0.05
			control.Parent = humanoid
			table.insert(made, control)
			table.insert(grips, hand :: any)
		end
	end

	-- A corda tem três pontos (nó, beira e fundo) e a ordem deles muda no cliente: o nó é o do centro da peça.
	local knot: Attachment? = nil
	for _, child in rope:GetChildren() do
		if child:IsA("Attachment") and (not knot or child.Position.Magnitude < knot.Position.Magnitude) then
			knot = child
		end
	end
	if knot then
		local beam = Instance.new("Beam")
		beam.Name = "CordaNaMao"
		beam.Attachment0 = knot
		beam.Attachment1 = hands[3]
		beam.Width0 = 0.4
		beam.Width1 = 0.4
		beam.FaceCamera = true
		beam.LightInfluence = 1
		beam.Color = ColorSequence.new(Color3.fromRGB(214, 170, 100))
		beam.Transparency = NumberSequence.new(0)
		beam.Parent = hands[3]
	end

	poses[player] = {
		character = character,
		rope = rope,
		made = made,
		hands = hands,
		grips = grips,
		joint = rootJoint(character),
		heave = 0,
		lean = 0,
		progress = 0,
	}
end

--- Um puxão deste jogador: dá o tranco na hora, sem esperar o servidor.
function Pose.heave(player: Player, amount: number)
	local pose = poses[player]
	if pose then
		pose.heave = math.max(pose.heave, amount)
	end
end

--- Verdadeiro enquanto o jogador está na pose. Usado pelo robô de teste.
function Pose.active(player: Player): boolean
	return poses[player] ~= nil
end

local function animate(ropes: Instance, dt: number)
	for player in poses do
		if player.Parent ~= Players then
			stop(player)
		end
	end
	for _, player in Players:GetPlayers() do
		local index = player:GetAttribute("Corda")
		local pose = poses[player]
		if pose and (index == nil or pose.character ~= player.Character or pose.rope.Name ~= `Corda{index}`) then
			stop(player)
			pose = nil
		end
		if index ~= nil and not pose then
			start(player, index, ropes)
			pose = poses[player]
		end
		if not pose then
			continue
		end

		-- A barra subiu: alguém puxou. Vale para ver os outros jogadores se mexendo.
		local progress = tonumber(pose.rope:GetAttribute("Progresso")) or 0
		if progress > pose.progress then
			pose.heave = math.max(pose.heave, 0.7)
		end
		pose.progress = progress
		pose.heave = math.max(0, pose.heave - dt * 5)

		local phase = tostring(pose.rope:GetAttribute("Fase"))
		local jerk = if phase == "fight" then math.sin(os.clock() * 22) * 0.18 else 0
		local reach = HANDS + Vector3.new(0, 0, pose.heave * HEAVE + jerk - (if phase == "fight" then 0.25 else 0))
		pose.hands[1].Position = reach - Vector3.new(HAND_GAP, 0, 0)
		pose.hands[2].Position = reach + Vector3.new(HAND_GAP, 0, 0)
		-- A corda acaba onde as mãos estão, não onde deveriam estar: assim nunca fica solta no ar.
		if #pose.grips == 2 then
			pose.hands[3].WorldPosition = (pose.grips[1].Position + pose.grips[2].Position) / 2
		else
			pose.hands[3].Position = reach
		end

		local goal = (LEAN[phase] or LEAN.calm) + pose.heave * LEAN_HEAVE
		pose.lean += (goal - pose.lean) * math.min(1, dt * 12)
		if pose.joint then
			pose.joint.Transform = CFrame.Angles(math.rad(pose.lean + jerk * 12), 0, 0)
		end
	end
end

function Pose.start()
	local ropes = workspace:WaitForChild("Mapa"):WaitForChild("Cordas")
	for index = 1, Config.RopeCount do
		ropes:WaitForChild(`Corda{index}`)
	end
	-- Depois das animações do avatar e antes da física: assim a inclinação não é apagada.
	RunService.PreSimulation:Connect(function(dt)
		animate(ropes, dt)
	end)
end

return Pose
