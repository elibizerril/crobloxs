--!strict
-- O que se mexe no mapa: placas traduzidas, monstros subindo, cercados balançando e o Colosso.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local MonsterBuilder = require(ReplicatedStorage.Shared.MonsterBuilder)
local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Ui = require(script.Parent.Ui)

local BOB_DISTANCE = 70 -- mais longe que isto, o monstro fica parado e não gasta o celular
local REVEAL_SECONDS = 2.2
local PET_SIDE, PET_BEHIND = 3.5, 3.5
local groundOnly = RaycastParams.new()
groundOnly.FilterType = Enum.RaycastFilterType.Include
groundOnly.FilterDescendantsInstances = { workspace.Terrain }
local PET_SNAP = 45 -- longe demais (voltou ao início): aparece ao lado em vez de atravessar o mapa

local player = Players.LocalPlayer

local World = {}

local map: Instance
local bases: { [Model]: CFrame } = {}
local pets: { [Model]: Vector3 } = {}
local rising: { [Model]: number } = {}
local shake = 0

local function billboard(part: BasePart, size: UDim2, distance: number): BillboardGui
	return Ui.new("BillboardGui", {
		Adornee = part,
		Size = size,
		MaxDistance = distance,
		LightInfluence = 0,
		Parent = part,
	})
end

local function buildSigns()
	local score = map:WaitForChild("Buraco"):WaitForChild("Placar") :: BasePart
	local board = billboard(score, UDim2.fromScale(34, 9), 260)
	Ui.label({
		Size = UDim2.fromScale(1, 0.55),
		Text = Ui.text("sign.title"),
		TextColor3 = Ui.Colors.Yellow,
		Parent = board,
	}, 100)
	local track = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromScale(0.72, 0.3),
		BackgroundColor3 = Ui.Colors.Dark,
		Parent = board,
	}, { Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local fill = Ui.new("Frame", { BackgroundColor3 = Ui.Colors.Red, Size = UDim2.fromScale(0, 1), Parent = track }, {
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
	})
	local label = Ui.label({
		Position = UDim2.fromScale(0.05, 0.12),
		Size = UDim2.fromScale(0.9, 0.76),
		Parent = track,
	}, 60)
	local function refreshRage()
		local rage = tonumber(workspace:GetAttribute("Furia")) or 0
		label.Text = Ui.text("sign.rage", rage, Config.PullsToAngerHole)
		fill.Size = UDim2.fromScale(math.clamp(rage / Config.PullsToAngerHole, 0, 1), 1)
	end
	workspace:GetAttributeChangedSignal("Furia"):Connect(refreshRage)
	refreshRage()

	for index = 1, Config.MaxPlayers do
		local sign = map:WaitForChild("Cercados"):WaitForChild(`Cercado{index}`):WaitForChild("Placa") :: BasePart
		local text = Ui.label({ Size = UDim2.fromScale(1, 1), Parent = billboard(sign, UDim2.fromScale(16, 3), 130) }, 60)
		local function refresh()
			local owner = sign:GetAttribute("Dono")
			local free = owner == nil or owner == ""
			text.Text = if free then Ui.text("sign.free") else Ui.text("sign.pen", owner)
			text.TextColor3 = if free
				then Ui.Colors.Soft
				elseif player:GetAttribute("Cercado") == index then Ui.Colors.Yellow
				else Ui.Colors.Text
		end
		sign:GetAttributeChangedSignal("Dono"):Connect(refresh)
		player:GetAttributeChangedSignal("Cercado"):Connect(refresh)
		refresh()
	end
end

local function buildPrompts()
	for index = 1, Config.RopeCount do
		local rope = map:WaitForChild("Cordas"):WaitForChild(`Corda{index}`)
		local prompt = rope:WaitForChild("Pegar") :: ProximityPrompt
		local function refresh()
			local owner = rope:GetAttribute("Dono") or 0
			prompt.ObjectText = Ui.text("prompt.object")
			prompt.ActionText = Ui.text(if owner == 0 then "prompt.pull" else "prompt.help")
			-- Só esconde a dica na tela; quem confere de verdade é o servidor.
			prompt.Enabled = player:GetAttribute("Corda") == nil
				and (rope:GetAttribute("Time") or 0) < Config.MaxPullersPerRope
		end
		rope:GetAttributeChangedSignal("Dono"):Connect(refresh)
		rope:GetAttributeChangedSignal("Time"):Connect(refresh)
		player:GetAttributeChangedSignal("Corda"):Connect(refresh)
		refresh()
	end
end

local function burst(position: Vector3, color: Color3, amount: number)
	local holder = Ui.new("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one,
		Position = position,
		Parent = workspace,
	})
	local particles = Ui.new("ParticleEmitter", {
		Enabled = false,
		Color = ColorSequence.new(color, Color3.new(1, 1, 1)),
		LightEmission = 0.6,
		Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(12, 26),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -30, 0),
		Size = NumberSequence.new(1.4, 0),
		Parent = holder,
	})
	particles:Emit(amount)
	task.delay(1.6, function()
		holder:Destroy()
	end)
end

--- Mostra o monstro que saiu, por um instante, acima do buraco.
function World.reveal(id: string, ropeIndex: number)
	local rope = map.Cordas:FindFirstChild(`Corda{ropeIndex}`)
	if not rope or not rope:IsA("BasePart") then
		return
	end
	local direction = (rope.Position * Vector3.new(1, 0, 1)).Unit
	local ground = CFrame.lookAt(direction * (Config.HoleRadius - 5), direction * Config.RopeRadius)
	local monster = Monsters.ById[id]
	local color = if monster.gold then Ui.Colors.Yellow else Monsters.RarityColors[monster.rarity]
	local special = monster.gold or monster.rarity == "epico" or monster.rarity == "colosso"
	burst(ground.Position + Vector3.yAxis * 4, color, if special then 120 else 45)

	local model = MonsterBuilder.build(id, 1)
	local _, height = MonsterBuilder.measure(id)
	local sign = billboard(model.PrimaryPart :: BasePart, UDim2.fromScale(14, 3), 150)
	sign.StudsOffsetWorldSpace = Vector3.yAxis * (height + 2.5)
	Ui.label({ Size = UDim2.fromScale(1, 1), Text = Ui.text(`name.{id}`), TextColor3 = color, Parent = sign }, 60)
	model.Parent = workspace

	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - started) / REVEAL_SECONDS
		if t >= 1 then
			connection:Disconnect()
			model:Destroy()
			return
		end
		local jump = math.sin(math.min(t * 2.5, 1) * math.pi) * 6
		model:PivotTo(ground * CFrame.new(0, jump + 0.5, 0) * CFrame.Angles(0, math.min(t * 2.5, 1) * math.pi * 2, 0))
	end)
end

--- Tremidinha da câmera. Respeita quem pede menos movimento.
function World.shake(amount: number)
	if not GuiService.ReducedMotionEnabled then
		shake = math.max(shake, amount)
	end
end

-- Altura do chão neste ponto. O terreno fica um pouco acima do zero; sobre o buraco, vale a borda.
local function groundHeight(at: Vector3): number
	local result = workspace:Raycast(Vector3.new(at.X, 12, at.Z), Vector3.new(0, -14, 0), groundOnly)
	return if result then result.Position.Y else 0
end

-- Cada mascote anda atrás do dono, um pouco para o lado, pulando enquanto se move.
local function movePets(dt: number, now: number)
	local folder = workspace:FindFirstChild("Mascotes")
	if not folder then
		return
	end
	for _, child in folder:GetChildren() do
		local model = child :: Model
		local root = model.PrimaryPart
		local owner = Players:GetPlayerByUserId(tonumber(model:GetAttribute("Dono")) or 0)
		local character = owner and owner.Character
		if not root or not character then
			continue
		end
		local pivot = character:GetPivot()
		local ground = (pivot * CFrame.new(PET_SIDE, 0, PET_BEHIND)).Position * Vector3.new(1, 0, 1)
		local position = pets[model]
		if not position then
			position = ground
			model.Destroying:Once(function()
				pets[model] = nil
			end)
		end
		local gap = ground - position
		if gap.Magnitude > PET_SNAP then
			position = ground
		else
			position = position:Lerp(ground, math.min(1, dt * 6))
		end
		pets[model] = position
		local moving = math.clamp(gap.Magnitude / 2, 0, 1)
		local face = pivot.LookVector * Vector3.new(1, 0, 1)
		if face.Magnitude < 0.05 then
			continue
		end
		local hop = math.abs(math.sin(now * 9)) * moving + math.abs(math.sin(now * 2.5)) * 0.15
		root.CFrame = CFrame.lookAt(position, position + face)
			* CFrame.new(0, groundHeight(position) + hop, 0)
			* CFrame.Angles(0, 0, math.sin(now * 9) * 0.08 * moving)
	end
end

local function animate(dt: number)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	movePets(dt, now)

	local pens = workspace:FindFirstChild("Monstros")
	if pens then
		for _, child in pens:GetChildren() do
			local model = child :: Model
			local root = model.PrimaryPart
			if not root then
				continue
			end
			local base = bases[model]
			if not base then
				base = root.CFrame
				bases[model] = base
				model.Destroying:Once(function()
					bases[model] = nil
				end)
			end
			if (base.Position - eye).Magnitude < BOB_DISTANCE then
				local phase = now * 3 + base.Position.X
				root.CFrame = base
					* CFrame.new(0, math.abs(math.sin(phase)) * 0.5, 0)
					* CFrame.Angles(0, math.sin(phase * 0.5) * 0.25, math.sin(phase) * 0.05)
			end
		end
	end

	for _, child in workspace:GetChildren() do
		if child.Name == "Vulto" and child:IsA("Model") and child.PrimaryPart then
			local index = tonumber(child:GetAttribute("Corda")) or 1
			local height = tonumber(child:GetAttribute("Altura")) or 5
			local goal = tonumber(child:GetAttribute("Subida")) or 0
			local current = rising[child]
			if not current then
				current = 0
				child.Destroying:Once(function()
					rising[child] = nil
				end)
			end
			current += (goal - current) * math.min(1, dt * 8)
			rising[child] = current
			local angle = (index - 1) * 2 * math.pi / Config.RopeCount
			local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
			-- Quando se debate, balança forte: dá para ver sem ler o botão
			local rope = map.Cordas:FindFirstChild(`Corda{index}`)
			local phase = rope and rope:GetAttribute("Fase")
			local wild = if phase == "fight" and not GuiService.ReducedMotionEnabled then 4 elseif phase == "warn" then 2 else 1
			local depth = -(height + 6) * (1 - current)
			child.PrimaryPart.CFrame = CFrame.lookAt(direction * (Config.HoleRadius - 5), direction * Config.RopeRadius)
				* CFrame.new(math.sin(now * 25) * 0.12 * wild, depth, 0)
				* CFrame.Angles(0, 0, math.sin(now * 9 * wild) * 0.08 * wild)
		end
	end

	local giant = workspace:FindFirstChild("Colosso")
	local giantRoot = giant and giant:IsA("Model") and giant.PrimaryPart
	if giant and giantRoot then
		local goal = giant:GetAttribute("Alvo")
		if typeof(goal) == "Vector3" then
			local position = giantRoot.Position
			local leaving = giant:GetAttribute("Indo") == true
			local step = math.abs(math.sin(now * 5)) * 1.6
			local target = Vector3.new(goal.X, if leaving then -50 else step, goal.Z)
			local next = position:Lerp(target, math.min(1, dt * (if leaving then 2 else 5)))
			local flat = (goal - position) * Vector3.new(1, 0, 1)
			local look = if flat.Magnitude > 0.3 then flat.Unit else giantRoot.CFrame.LookVector * Vector3.new(1, 0, 1)
			local rotation = giantRoot.CFrame.Rotation:Lerp(CFrame.lookAt(Vector3.zero, look), math.min(1, dt * 6))
			giantRoot.CFrame = CFrame.new(next) * rotation
			local distance = (position - eye).Magnitude
			if distance < 70 then
				World.shake((1 - distance / 70) * 0.35)
			end
		end
	end
end

function World.start()
	map = workspace:WaitForChild("Mapa")
	buildSigns()
	buildPrompts()
	RunService.RenderStepped:Connect(animate)
	RunService:BindToRenderStep("Tremor", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shake > 0.01 then
			local camera = workspace.CurrentCamera
			camera.CFrame *= CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			shake = math.max(0, shake - dt * 1.5)
		end
	end)

	-- O fundo do buraco pulsa.
	local glow = map:WaitForChild("Buraco"):WaitForChild("Brilho") :: BasePart
	TweenService:Create(
		glow,
		TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Color = Color3.fromRGB(255, 90, 200) }
	):Play()
end

return World
