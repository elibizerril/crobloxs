--!strict
-- A tela da puxada: botão grande, barra de progresso, peso, equipe e tempo.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

type Look = { text: string, color: Color3 }
local LOOKS: { [string]: Look } = {
	calm = { text = "ui.pull", color = Ui.Colors.Red },
	warn = { text = "ui.warn", color = Color3.fromRGB(236, 150, 40) },
	fight = { text = "ui.fight", color = Ui.Colors.Gray },
	strike = { text = "ui.strike", color = Ui.Colors.Green },
}
local MESSAGE_SECONDS = 1.1

local ACTION = "PuxarCorda"
local HEAVY_AFTER = 6 -- segundos sem avançar até avisar que é pesado demais

local player = Players.LocalPlayer
local tapRemote: RemoteEvent
local actionRemote: RemoteEvent

local PullScreen = {}

local frame: Frame
local bar: Frame
local pullButton: TextButton
local pullText: TextLabel
local weightLabel: TextLabel
local teamLabel: TextLabel
local timeLabel: TextLabel
local heavyLabel: TextLabel

local rope: Instance? = nil
local holding = false
local startedAt = 0
local phase = ""
local messageUntil = 0

--- Chamado a cada puxão, para os efeitos.
PullScreen.onTap = function() end
--- Chamado quando o servidor confirma um golpe certo ou um escorregão.
PullScreen.onHit = function(_kind: string) end

function PullScreen.isActive(): boolean
	return rope ~= nil
end

local function tap()
	if not rope then
		return
	end
	tapRemote:FireServer()
	Ui.pop(pullButton, 0.9)
	Ui.sound("tap", 1 + 0.5 * (tonumber(rope:GetAttribute("Progresso")) or 0))
	PullScreen.onTap()
end

-- Segurar o botão puxa sozinho, em ritmo menor que tocar. Para quem não consegue tocar rápido, ele
-- também para quando o monstro se debate; em troca, não acerta o golpe.
local function setHolding(value: boolean)
	if holding == value then
		return
	end
	holding = value
	if not value then
		return
	end
	tap()
	task.spawn(function()
		while true do
			task.wait(1 / Config.HoldTapsPerSecond)
			if not holding or not rope then
				return
			end
			if phase == "calm" or phase == "warn" then
				tap()
			end
		end
	end)
end

local function start(index: number)
	rope = workspace:WaitForChild("Mapa"):WaitForChild("Cordas"):WaitForChild(`Corda{index}`)
	startedAt = os.clock()
	holding = false
	phase = ""
	messageUntil = 0
	frame.Visible = true
	heavyLabel.Text = ""
	GuiService.TouchControlsEnabled = false -- o personagem está parado; a tela fica para o botão
	ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
		setHolding(inputState == Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space, Enum.KeyCode.E, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonX)
end

local function stop()
	rope = nil
	holding = false
	frame.Visible = false
	GuiService.TouchControlsEnabled = true
	ContextActionService:UnbindAction(ACTION)
end

local function render()
	local current = rope
	if not current then
		return
	end
	local progress = tonumber(current:GetAttribute("Progresso")) or 0
	local left = math.max(0, (tonumber(current:GetAttribute("Fim")) or 0) - workspace:GetServerTimeNow())
	bar.Size = bar.Size:Lerp(UDim2.fromScale(math.clamp(progress, 0.02, 1), 1), 0.3)
	weightLabel.Text = Ui.text("ui.weight", current:GetAttribute("Peso") or 0)
	teamLabel.Text = Ui.text("ui.team", current:GetAttribute("Time") or 1)
	timeLabel.Text = `⏱ {math.ceil(left)}`
	timeLabel.TextColor3 = if left < 6 then Ui.Colors.Red else Ui.Colors.Text

	local newPhase = current:GetAttribute("Fase")
	if newPhase ~= phase and type(newPhase) == "string" and LOOKS[newPhase] then
		phase = newPhase
		pullText.Text = Ui.text(LOOKS[phase].text)
		pullButton.BackgroundColor3 = LOOKS[phase].color
		if phase == "warn" then
			Ui.sound("warn")
		elseif phase == "strike" then
			Ui.sound("strike")
			Ui.pop(pullButton, 1.12)
		end
	end
	if os.clock() > messageUntil then
		heavyLabel.TextColor3 = Ui.Colors.Yellow
		heavyLabel.Text = if os.clock() - startedAt > HEAVY_AFTER and progress < 0.15 then Ui.text("ui.heavy") else ""
	end
end

-- O servidor confirmou um golpe certo ou um escorregão.
local function hit(kind: string, combo: number)
	if not rope then
		return
	end
	messageUntil = os.clock() + MESSAGE_SECONDS
	if kind == "perfect" then
		heavyLabel.TextColor3 = Color3.fromRGB(150, 255, 160)
		heavyLabel.Text = Ui.text("ui.perfect", combo)
		Ui.sound("win", 1 + combo * 0.1)
	else
		heavyLabel.TextColor3 = Color3.fromRGB(255, 160, 160)
		heavyLabel.Text = Ui.text("ui.slip")
		Ui.sound("lose")
	end
	Ui.pop(heavyLabel, 1.3)
	PullScreen.onHit(kind)
end

function PullScreen.build(gui: ScreenGui, remotes: Instance)
	tapRemote = remotes:WaitForChild("Tap") :: RemoteEvent
	actionRemote = remotes:WaitForChild("Action") :: RemoteEvent

	frame = Ui.new("Frame", {
		Name = "Puxada",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(0.6, 0, 0, 152),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, { Ui.new("UISizeConstraint", { MaxSize = Vector2.new(440, 152) }) })

	heavyLabel = Ui.label({ Size = UDim2.new(1, 0, 0, 20), TextColor3 = Ui.Colors.Yellow, Text = "", Parent = frame }, 17)

	local infoTop = 20
	weightLabel = Ui.label({
		Position = UDim2.fromOffset(4, infoTop),
		Size = UDim2.new(0.34, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	}, 18)
	teamLabel = Ui.label({ Position = UDim2.new(0.33, 0, 0, infoTop), Size = UDim2.new(0.34, 0, 0, 20), Parent = frame }, 18)
	timeLabel = Ui.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, infoTop),
		Size = UDim2.new(0.33, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	}, 18)

	local track = Ui.new("Frame", {
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundColor3 = Ui.Colors.Dark,
		ClipsDescendants = true,
		Parent = frame,
	}, { Ui.corner(10), Ui.stroke(Ui.Colors.Text, 2) })
	bar = Ui.new("Frame", { Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Ui.Colors.Text, Parent = track }, {
		Ui.corner(10),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 122, 72), Color3.fromRGB(255, 222, 80)),
		}),
	})

	pullButton = Ui.new("TextButton", {
		Name = "Puxar",
		Position = UDim2.new(0.26, 0, 0, 72),
		Size = UDim2.new(0.74, 0, 0, 78),
		BackgroundColor3 = Ui.Colors.Red,
		AutoButtonColor = false,
		Text = "",
		Parent = frame,
	}, { Ui.corner(20), Ui.stroke(Ui.Colors.Text, 3) })
	pullText = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.7),
		Text = Ui.text("ui.pull"),
		Parent = pullButton,
	}, 44)
	pullButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			setHolding(false)
			setHolding(true)
		end
	end)
	pullButton.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			setHolding(false)
		end
	end)

	Ui.button({
		Name = "Soltar",
		Position = UDim2.new(0, 0, 0, 90),
		Size = UDim2.new(0.22, 0, 0, 48),
		Text = Ui.text("ui.release"),
		Parent = frame,
	}, Ui.Colors.Gray, 18, function()
		actionRemote:FireServer("release")
	end)

	local function refresh()
		local index = player:GetAttribute("Corda")
		if type(index) == "number" then
			start(index)
		elseif rope then
			stop()
		end
	end
	player:GetAttributeChangedSignal("Corda"):Connect(refresh)
	refresh()
	RunService.RenderStepped:Connect(render);
	(remotes:WaitForChild("Hit") :: RemoteEvent).OnClientEvent:Connect(hit)
end

return PullScreen
