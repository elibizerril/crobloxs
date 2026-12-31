--!strict
-- Peças de interface usadas por todas as telas, e o idioma do jogador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local MonsterBuilder = require(ReplicatedStorage.Shared.MonsterBuilder)
local Texts = require(ReplicatedStorage.Shared.Texts)

local player = Players.LocalPlayer

local Ui = {}

Ui.Colors = table.freeze({
	Card = Color3.fromRGB(44, 34, 72),
	CardLight = Color3.fromRGB(66, 52, 104),
	Text = Color3.fromRGB(255, 255, 255),
	Soft = Color3.fromRGB(202, 192, 232),
	Yellow = Color3.fromRGB(255, 205, 64),
	Green = Color3.fromRGB(76, 201, 96),
	Red = Color3.fromRGB(240, 86, 92),
	Blue = Color3.fromRGB(70, 150, 255),
	Purple = Color3.fromRGB(160, 98, 255),
	Gray = Color3.fromRGB(112, 104, 134),
	Dark = Color3.fromRGB(26, 20, 44),
})

local FONT = Enum.Font.FredokaOne

--- Texto no idioma do jogador. Um valor "name.sapo" também é traduzido.
function Ui.text(key: string, ...: any): string
	local args = { ... }
	for index, value in args do
		if type(value) == "string" and string.sub(value, 1, 5) == "name." then
			args[index] = Texts.get(player.LocaleId, value)
		end
	end
	return Texts.get(player.LocaleId, key, table.unpack(args))
end

--- Cria um objeto de interface com as propriedades dadas.
function Ui.new(class: string, props: { [string]: any }, children: { Instance }?): any
	local object: any = Instance.new(class :: any)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	local parent = nil
	for name, value in props do
		if name == "Parent" then
			parent = value
		else
			object[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = object
	end
	object.Parent = parent
	return object
end

function Ui.corner(radius: number): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Ui.stroke(color: Color3, thickness: number): UIStroke
	return Ui.new("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

--- Rótulo com contorno, que encolhe para caber.
function Ui.label(props: { [string]: any }, maxSize: number): TextLabel
	local label = Ui.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = Ui.Colors.Text,
		TextScaled = true,
		TextWrapped = true,
	}, {
		Ui.new("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 9 }),
		Ui.new("UIStroke", { Color = Ui.Colors.Dark, Thickness = 1.5 }),
	})
	for name, value in props do
		label[name] = value
	end
	return label
end

--- Botão arredondado. `onPress` vale para toque, mouse e controle.
function Ui.button(props: { [string]: any }, color: Color3, maxSize: number, onPress: () -> ()): TextButton
	local button = Ui.new("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = color,
		Font = FONT,
		TextColor3 = Ui.Colors.Text,
		TextScaled = true,
		TextWrapped = true,
	}, {
		Ui.corner(12),
		Ui.stroke(Ui.Colors.Dark, 2),
		Ui.new("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 9 }),
		Ui.new("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
			PaddingTop = UDim.new(0, 3),
			PaddingBottom = UDim.new(0, 3),
		}),
	})
	for name, value in props do
		button[name] = value
	end
	button.Activated:Connect(function()
		Ui.sound("click")
		onPress()
	end)
	return button
end

--- Pequeno salto de tamanho, para dar resposta ao toque.
function Ui.pop(object: GuiObject, amount: number)
	local scale = object:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Parent = object })
	scale.Scale = amount
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

--- Janelinha 3D com um monstro. `silhouette` mostra só o vulto.
function Ui.monster(id: string, silhouette: boolean, props: { [string]: any }): ViewportFrame
	local width, height = MonsterBuilder.measure(id)
	local size = math.max(width, height)
	local camera = Ui.new("Camera", { FieldOfView = 30 })
	camera.CFrame = CFrame.lookAt(Vector3.new(size * 0.7, height * 0.75, -size * 2.1), Vector3.new(0, height * 0.48, 0))
	local viewport = Ui.new("ViewportFrame", {
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 165, 190),
		LightColor = Color3.fromRGB(255, 250, 235),
		LightDirection = Vector3.new(-0.6, -1, 0.8),
		CurrentCamera = camera,
	}, { camera, MonsterBuilder.build(id, 1, silhouette) })
	for name, value in props do
		viewport[name] = value
	end
	return viewport
end

-- Sons que já vêm com o Roblox: nada de arquivo de terceiros.
local SOUNDS: { [string]: { id: string, speed: number, volume: number } } = {
	click = { id = "rbxasset://sounds/clickfast.wav", speed = 1, volume = 0.4 },
	tap = { id = "rbxasset://sounds/snap.mp3", speed = 1.3, volume = 0.25 },
	coin = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 1.5, volume = 0.35 },
	win = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 1, volume = 0.6 },
	lose = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 0.55, volume = 0.4 },
	warn = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 0.8, volume = 0.45 },
	strike = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 2, volume = 0.6 },
	giant = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 0.25, volume = 1 },
}
local soundObjects: { [string]: Sound } = {}

function Ui.sound(name: string, pitch: number?)
	local info = SOUNDS[name]
	local sound = soundObjects[name]
	if not sound then
		sound = Ui.new("Sound", { Name = name, SoundId = info.id, Volume = info.volume, Parent = SoundService })
		soundObjects[name] = sound
	end
	sound.PlaybackSpeed = info.speed * (pitch or 1)
	SoundService:PlayLocalSound(sound)
end

return Ui
