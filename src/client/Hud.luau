--!strict
-- O que fica sempre na tela: moedas, menu, avisos, dica e o bônus do servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Today = require(ReplicatedStorage.Shared.Today)
local Ui = require(script.Parent.Ui)

local MAX_TOASTS = 3
local TOAST_SECONDS = 4
local SMALL_HEIGHT = 500 -- celular: a tela útil tem menos que isto de altura

local Hud = {}

local coinsLabel: TextLabel
local incomeLabel: TextLabel
local hintLabel: TextLabel
local boostLabel: TextLabel
local toastList: Frame
local menuButtons: { [string]: TextButton } = {}
local lastCoins = -1

local GOLD = Color3.fromRGB(214, 150, 20)
local TOAST_COLORS: { [string]: Color3 } = {
	["notice.caught"] = Ui.Colors.Green,
	["notice.helped"] = Ui.Colors.Green,
	["notice.giantSurvived"] = Ui.Colors.Green,
	["notice.thanks"] = Ui.Colors.Green,
	["notice.offline"] = Ui.Colors.Green,
	["notice.mission"] = Ui.Colors.Green,
	["notice.gift"] = Ui.Colors.Green,
	["notice.newType"] = Ui.Colors.Blue,
	["notice.pet"] = Ui.Colors.Blue,
	["notice.fused"] = GOLD,
	["notice.missionAll"] = GOLD,
	["notice.escaped"] = Ui.Colors.Gray,
	["notice.poor"] = Ui.Colors.Red,
	["notice.giant"] = Ui.Colors.Red,
	["notice.giantCaughtYou"] = Ui.Colors.Red,
	["notice.shopError"] = Ui.Colors.Red,
	["notice.rare"] = Ui.Colors.Purple,
	["notice.boost"] = Ui.Colors.Purple,
}
local TOAST_SOUNDS: { [string]: string } = {
	["notice.caught"] = "win",
	["notice.helped"] = "win",
	["notice.escaped"] = "lose",
	["notice.sold"] = "coin",
	["notice.offline"] = "coin",
	["notice.mission"] = "win",
	["notice.missionAll"] = "win",
	["notice.gift"] = "coin",
	["notice.fused"] = "win",
	["notice.poor"] = "lose",
	["notice.giant"] = "giant",
	["notice.giantCaughtYou"] = "lose",
	["notice.giantSurvived"] = "win",
}

local MENU = {
	{ name = "today", icon = "🎁", text = "ui.today", color = Color3.fromRGB(236, 150, 40) },
	{ name = "strength", icon = "💪", text = "ui.strength", color = Ui.Colors.Red },
	{ name = "pen", icon = "🐾", text = "ui.pen", color = Ui.Colors.Green },
	{ name = "album", icon = "📖", text = "ui.album", color = Ui.Colors.Blue },
	{ name = "shop", icon = "🛒", text = "ui.shop", color = Ui.Colors.Purple },
}

--- Monta a tela. `openPanel` recebe o nome do painel pedido.
function Hud.build(gui: ScreenGui, openPanel: (string) -> ())
	local top = Ui.new("Frame", {
		Name = "Moedas",
		Size = UDim2.fromOffset(176, 40),
		BackgroundColor3 = Ui.Colors.Card,
		Parent = gui,
	}, { Ui.corner(20), Ui.stroke(Ui.Colors.Yellow, 2) })
	coinsLabel = Ui.label({
		Position = UDim2.new(0, 12, 0, 4),
		Size = UDim2.new(0.6, -12, 1, -8),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.Colors.Yellow,
		Text = "💰 0",
		Parent = top,
	}, 24)
	incomeLabel = Ui.label({
		Position = UDim2.new(0.6, 0, 0, 9),
		Size = UDim2.new(0.4, -12, 1, -18),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.fromRGB(160, 255, 170),
		Text = "",
		Parent = top,
	}, 16)

	hintLabel = Ui.label({
		Name = "Dica",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.new(0.4, 0, 0, 26),
		TextColor3 = Ui.Colors.Yellow,
		Text = "",
		Parent = gui,
	}, 20)

	boostLabel = Ui.label({
		Name = "Bonus",
		Size = UDim2.fromOffset(176, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(226, 190, 255),
		Visible = false,
		Parent = gui,
	}, 15)

	toastList = Ui.new("Frame", {
		Name = "Avisos",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.5, 0, 0, 110),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.new("UIListLayout", {
			Padding = UDim.new(0, 4),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local menu = Ui.new("Frame", {
		Name = "Menu",
		Size = UDim2.fromOffset(122, 186),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(58, 58),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for order, item in MENU do
		local button = Ui.button({ Name = item.name, Text = "", LayoutOrder = order, Parent = menu }, item.color, 24, function()
			openPanel(item.name)
		end)
		Ui.label({ Size = UDim2.fromScale(1, 0.62), Text = item.icon, Parent = button }, 26)
		Ui.label({
			Position = UDim2.fromScale(-0.05, 0.62),
			Size = UDim2.fromScale(1.1, 0.38),
			Text = Ui.text(item.text),
			Parent = button,
		}, 13)
		menuButtons[item.name] = button
	end

	-- No celular o menu fica no alto, longe do controle de andar; no PC, no meio, longe do chat.
	-- As moedas ficam junto dele, para não tapar o título que flutua sobre o buraco, e o bônus fica
	-- com elas porque o canto direito é da lista de jogadores.
	local function place()
		if gui.AbsoluteSize.Y < SMALL_HEIGHT then
			menu.Size = UDim2.fromOffset(186, 122)
			menu.AnchorPoint = Vector2.zero
			menu.Position = UDim2.fromOffset(8, 6)
			top.Position = UDim2.fromOffset(202, 6)
			boostLabel.Position = UDim2.fromOffset(206, 50)
			-- Entre as moedas e a borda direita
			toastList.AnchorPoint = Vector2.new(1, 0)
			toastList.Position = UDim2.new(1, -8, 0, 8)
			toastList.Size = UDim2.new(1, -398, 0, 110)
		else
			menu.Size = UDim2.fromOffset(122, 186)
			menu.AnchorPoint = Vector2.new(0, 0.5)
			menu.Position = UDim2.new(0, 14, 0.5, 0)
			top.Position = UDim2.new(0, 14, 0.5, 104)
			boostLabel.Position = UDim2.new(0, 18, 0.5, 148)
			toastList.AnchorPoint = Vector2.new(0.5, 0)
			toastList.Position = UDim2.new(0.5, 0, 0, 8)
			toastList.Size = UDim2.new(0.5, 0, 0, 110)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
end

--- Mostra um aviso no alto da tela.
function Hud.toast(key: string, args: { any })
	local toasts = {}
	for _, child in toastList:GetChildren() do
		if child:IsA("Frame") then
			table.insert(toasts, child)
		end
	end
	table.sort(toasts, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #toasts >= MAX_TOASTS do
		table.remove(toasts, 1):Destroy()
	end

	local last = toasts[#toasts]
	local toast = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = TOAST_COLORS[key] or Ui.Colors.Card,
		BackgroundTransparency = 0.1,
		LayoutOrder = if last then last.LayoutOrder + 1 else 1,
		Parent = toastList,
	}, { Ui.corner(10) })
	Ui.label({
		Position = UDim2.fromOffset(8, 3),
		Size = UDim2.new(1, -16, 1, -6),
		Text = Ui.text(key, table.unpack(args)),
		Parent = toast,
	}, 18)
	Ui.pop(toast, 0.8)
	local sound = TOAST_SOUNDS[key]
	if sound then
		Ui.sound(sound)
	end
	task.delay(TOAST_SECONDS, function()
		if toast.Parent then
			local fade = TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
			fade:Play()
			fade.Completed:Wait()
			toast:Destroy()
		end
	end)
end

local function highlight(name: string, on: boolean)
	local stroke = menuButtons[name]:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color = if on then Ui.Colors.Yellow else Ui.Colors.Dark
	stroke.Thickness = if on then 4 else 2
end

--- Atualiza moedas, renda e o destaque dos botões que têm algo a fazer.
function Hud.update(state: any)
	coinsLabel.Text = `💰 {Rules.format(state.coins)}`
	incomeLabel.Text = Ui.text("ui.income", Rules.format(state.income))
	if state.coins > lastCoins + math.max(5, state.income * 3) and lastCoins >= 0 then
		Ui.pop(coinsLabel, 1.25)
	end
	lastCoins = state.coins

	local price = Rules.strengthCost(state.strength)
	highlight("strength", price ~= nil and state.coins >= price)
	highlight("today", Hud.hasGift(state))
	local counts: { [string]: number } = {}
	local canFuse = false
	for _, id in state.monsters do
		counts[id] = (counts[id] or 0) + 1
		canFuse = canFuse or (counts[id] >= Config.FuseCount and not Monsters.ById[id].gold)
	end
	highlight("pen", canFuse)
end

--- O presente de hoje ainda não foi pego.
function Hud.hasGift(state: any): boolean
	return Today.giftStep(state.streak, state.giftDay, Today.day(workspace:GetServerTimeNow())) ~= nil
end

function Hud.setHint(text: string)
	hintLabel.Text = text
end

--- Segundos que faltam do bônus do servidor; 0 esconde.
function Hud.setBoost(seconds: number)
	boostLabel.Visible = seconds > 0
	if seconds > 0 then
		boostLabel.Text = Ui.text("ui.boost", string.format("%d:%02d", seconds // 60, math.floor(seconds % 60)))
	end
end

return Hud
