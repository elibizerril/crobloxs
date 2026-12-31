--!strict
-- As janelas do menu: hoje, força, cercado, álbum e loja. Uma aberta por vez.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Today = require(ReplicatedStorage.Shared.Today)
local Ui = require(script.Parent.Ui)

local ROW_HEIGHT = 62
local HEADER_HEIGHT = 48

local player = Players.LocalPlayer
local actionRemote: RemoteEvent

local Panels = {}

local card: Frame
local title: TextLabel
local body: ScrollingFrame
local state: any = nil
local opened: string? = nil
local shownKey = "" -- o que está desenhado; evita refazer a janela a cada moeda

type ShopItem = { key: string, isPass: boolean, icon: string, name: string, info: string, infoArg: any, owned: string? }
local SHOP: { ShopItem } = {
	{ key = "DoubleStrengthPass", isPass = true, icon = "💪", name = "shop.strength", info = "shop.strengthInfo", infoArg = nil, owned = "PasseForca" },
	{ key = "BigPenPass", isPass = true, icon = "🏡", name = "shop.pen", info = "shop.penInfo", infoArg = Config.PassSlots, owned = "PasseCercado" },
	{ key = "ServerBoostProduct", isPass = false, icon = "⚡", name = "shop.boost", info = "shop.boostInfo", infoArg = nil, owned = nil },
}
local prices: { [string]: string } = {}

--- Avisa quando a loja falha. O script principal liga isto ao Hud.
Panels.onError = function(_key: string) end

local function boosted(): boolean
	return (tonumber(workspace:GetAttribute("BoostAte")) or 0) > workspace:GetServerTimeNow()
end

local FUSE_COLOR = Color3.fromRGB(214, 150, 20)

local function powerText(monster: Monsters.Monster): string
	return Ui.text(`power.{monster.power}`, math.round(Rules.petPower(monster) * 100))
end

local function row(order: number, height: number): Frame
	return Ui.new("Frame", {
		Size = UDim2.new(1, -10, 0, height),
		BackgroundColor3 = Ui.Colors.CardLight,
		LayoutOrder = order,
		Parent = body,
	}, { Ui.corner(12) })
end

local function info(order: number, text: string, height: number?): TextLabel
	return Ui.label({
		Size = UDim2.new(1, -10, 0, height or 28),
		Text = text,
		TextColor3 = Ui.Colors.Soft,
		LayoutOrder = order,
		Parent = body,
	}, 17)
end

-- Linha com texto à esquerda e botão de preço em moedas à direita.
local function buyRow(order: number, heading: string, detail: string, price: number?, action: string)
	local line = row(order, ROW_HEIGHT)
	Ui.label({
		Position = UDim2.fromOffset(12, 7),
		Size = UDim2.new(0.62, -12, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = heading,
		Parent = line,
	}, 21)
	Ui.label({
		Position = UDim2.fromOffset(12, 34),
		Size = UDim2.new(0.62, -12, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.Colors.Soft,
		Text = detail,
		Parent = line,
	}, 16)
	local canBuy = price ~= nil and state.coins >= price
	Ui.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0.36, 0, 0, 46),
		Text = if price then `💰 {Rules.format(price)}` else Ui.text("ui.max"),
		Parent = line,
	}, if canBuy then Ui.Colors.Green else Ui.Colors.Gray, 20, function()
		if price then
			actionRemote:FireServer(action)
		end
	end)
end

local function drawStrength()
	local hasPass = player:GetAttribute("PasseForca") == true
	local level = state.strength
	local price = Rules.strengthCost(level)
	local now = Rules.strength(level, hasPass, boosted())
	info(1, Ui.text("ui.strengthNow", Rules.format(now)), 34)
	buyRow(
		2,
		Ui.text("ui.level", level),
		if price then Ui.text("ui.strengthNext", Rules.format(Rules.strength(level + 1, hasPass, boosted()))) else Ui.text("ui.max"),
		price,
		"strength"
	)
end

-- Um tipo de monstro do cercado: vender, levar como mascote, fundir.
local function penRow(order: number, monster: Monsters.Monster, count: number)
	local line = row(order, 104)
	Ui.monster(monster.id, false, { Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(56, 56), Parent = line })
	Ui.label({
		Position = UDim2.fromOffset(62, 6),
		Size = UDim2.new(1, -72, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if monster.gold then Ui.Colors.Yellow else Monsters.RarityColors[monster.rarity],
		Text = Ui.text(`name.{monster.id}`) .. (if count > 1 then ` x{count}` else ""),
		Parent = line,
	}, 19)
	Ui.label({
		Position = UDim2.fromOffset(62, 32),
		Size = UDim2.new(1, -72, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.Colors.Soft,
		Text = `{Ui.text("ui.income", Rules.format(monster.income * count))}  🐾 {powerText(monster)}`,
		Parent = line,
	}, 15)
	local function button(slot: number, text: string, color: Color3, action: string?)
		Ui.button({
			Position = UDim2.new((slot - 1) / 3, 6, 0, 58),
			Size = UDim2.new(1 / 3, -12, 0, 42),
			Text = text,
			Parent = line,
		}, color, 16, function()
			if action then
				actionRemote:FireServer(action, monster.id)
			end
		end)
	end
	local isPet = state.pet == monster.id
	button(1, Ui.text(if isPet then "ui.petOn" else "ui.setPet"), if isPet then Ui.Colors.Gray else Ui.Colors.Blue, "pet")
	button(3, Ui.text("ui.sell", `💰{Rules.format(Rules.sellPrice(monster))}`), Ui.Colors.Red, "sell")
	if not monster.gold then
		local ready = count >= Config.FuseCount
		local text = Ui.text("ui.fuse") .. (if ready then "" else ` ({count}/{Config.FuseCount})`)
		button(2, text, if ready then FUSE_COLOR else Ui.Colors.Gray, if ready then "fuse" else nil)
	end
end

local function drawPen()
	buyRow(
		1,
		Ui.text("ui.buySlot"),
		Ui.text("ui.slots", #state.monsters, state.capacity),
		Rules.slotCost(state.extraSlots),
		"slot"
	)
	local counts: { [string]: number } = {}
	for _, id in state.monsters do
		counts[id] = (counts[id] or 0) + 1
	end
	if #state.monsters == 0 then
		info(2, Ui.text("ui.emptyPen"), 40)
	end
	for order, base in Monsters.List do
		for _, id in { `{base.id}+`, base.id } do
			local count = counts[id]
			if count then
				-- Do mais valioso para o menos; o dourado logo antes do comum
				penRow(1000 - order * 2 - (if id == base.id then 0 else 1), Monsters.ById[id], count)
			end
		end
	end
end

local function drawAlbum()
	info(0, Ui.text("ui.albumBonus", math.round(Rules.albumBonus(state.album) * 100)), 24).TextColor3 = Ui.Colors.Yellow
	info(1, Ui.text("ui.albumInfo", Config.PullsToAngerHole), 38)
	local grid = Ui.new("Frame", {
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = body,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = UDim2.new(0.25, -6, 0, 138),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for order, monster in Monsters.List do
		local found = state.album[monster.id] == true
		local color = Monsters.RarityColors[monster.rarity]
		local cell = Ui.new("Frame", { BackgroundColor3 = Ui.Colors.CardLight, LayoutOrder = order, Parent = grid }, {
			Ui.corner(12),
			Ui.stroke(color, 2),
		})
		Ui.monster(monster.id, not found, { Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 0, 66), Parent = cell })
		Ui.label({
			Position = UDim2.fromOffset(3, 68),
			Size = UDim2.new(1, -6, 0, 20),
			Text = if found then Ui.text(`name.{monster.id}`) else Ui.text("ui.unknown"),
			Parent = cell,
		}, 15)
		Ui.label({
			Position = UDim2.fromOffset(3, 87),
			Size = UDim2.new(1, -6, 0, 15),
			TextColor3 = color,
			Text = Ui.text(`rarity.{monster.rarity}`),
			Parent = cell,
		}, 13)
		Ui.label({
			Position = UDim2.fromOffset(3, 102),
			Size = UDim2.new(1, -6, 0, 15),
			TextColor3 = Ui.Colors.Soft,
			Text = Ui.text("ui.chance", monster.chance),
			Parent = cell,
		}, 13)
		local golden = state.album[`{monster.id}+`] == true
		Ui.label({
			Position = UDim2.fromOffset(3, 118),
			Size = UDim2.new(1, -6, 0, 15),
			TextColor3 = if golden then Ui.Colors.Yellow else Ui.Colors.Soft,
			Text = Ui.text(if golden then "ui.goldenFound" else "ui.goldenMissing"),
			Parent = cell,
		}, 13)
	end
end

local function buy(item: ShopItem)
	local id = (Config.Products :: any)[item.key]
	if id == 0 then
		if RunService:IsStudio() then
			actionRemote:FireServer("test", item.key)
		end
		return
	end
	local ok = pcall(function()
		if item.isPass then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			MarketplaceService:PromptProductPurchase(player, id)
		end
	end)
	if not ok then
		Panels.onError("notice.shopError")
	end
end

local function drawShop()
	for order, item in SHOP do
		local line = row(order, 72)
		Ui.label({ Position = UDim2.fromOffset(6, 12), Size = UDim2.fromOffset(48, 48), Text = item.icon, Parent = line }, 40)
		Ui.label({
			Position = UDim2.fromOffset(60, 7),
			Size = UDim2.new(0.7, -66, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = Ui.text(item.name),
			Parent = line,
		}, 20)
		Ui.label({
			Position = UDim2.fromOffset(60, 32),
			Size = UDim2.new(0.7, -66, 0, 34),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.Colors.Soft,
			Text = Ui.text(item.info, item.infoArg),
			Parent = line,
		}, 15)

		local id = (Config.Products :: any)[item.key]
		local owned = item.owned ~= nil and player:GetAttribute(item.owned) == true
		local text, color = prices[item.key] or "... Robux", Ui.Colors.Green
		if owned then
			text, color = Ui.text("shop.owned"), Ui.Colors.Gray
		elseif id == 0 and RunService:IsStudio() then
			text, color = Ui.text("shop.test"), Ui.Colors.Blue
		elseif id == 0 then
			text, color = Ui.text("shop.soon"), Ui.Colors.Gray
		end
		Ui.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.new(0.28, 0, 0, 48),
			Text = text,
			Parent = line,
		}, color, 18, function()
			if not owned then
				buy(item)
			end
		end)
	end
	info(10, Ui.text("shop.fair"))
end

local function giftStep(): number?
	return Today.giftStep(state.streak, state.giftDay, Today.day(workspace:GetServerTimeNow()))
end

local function drawToday()
	local step = giftStep()
	local shown = step or state.streak % Config.GiftDays + 1 -- já pegou: mostra o de amanhã
	local coins, golden = Today.gift(shown, state.income)
	local line = row(1, ROW_HEIGHT)
	Ui.label({ Position = UDim2.fromOffset(6, 7), Size = UDim2.fromOffset(48, 48), Text = "🎁", Parent = line }, 38)
	Ui.label({
		Position = UDim2.fromOffset(60, 7),
		Size = UDim2.new(0.66, -66, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Ui.text("ui.gift", shown),
		Parent = line,
	}, 20)
	Ui.label({
		Position = UDim2.fromOffset(60, 34),
		Size = UDim2.new(0.66, -66, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if golden then Ui.Colors.Yellow else Ui.Colors.Soft,
		Text = Ui.text(if golden then "ui.giftGolden" else "ui.giftInfo", Rules.format(coins)),
		Parent = line,
	}, 15)
	Ui.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0.32, 0, 0, 46),
		Text = Ui.text(if step then "ui.giftClaim" else "ui.giftTomorrow"),
		Parent = line,
	}, if step then Ui.Colors.Green else Ui.Colors.Gray, 18, function()
		if step then
			actionRemote:FireServer("gift")
		end
	end)

	info(2, Ui.text("ui.missions"), 28).TextColor3 = Ui.Colors.Text
	for order, mission in Today.missions(state.missionDay) do
		local done = state.missions[mission.kind] or 0
		local complete = done >= mission.goal
		local missionLine = row(2 + order, 46)
		local track = Ui.new("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.3, 0, 0, 24),
			BackgroundColor3 = Ui.Colors.Dark,
			ClipsDescendants = true,
			Parent = missionLine,
		}, { Ui.corner(12) })
		Ui.new("Frame", {
			Size = UDim2.fromScale(math.clamp(done / mission.goal, 0, 1), 1),
			BackgroundColor3 = Ui.Colors.Green,
			Parent = track,
		}, { Ui.corner(12) })
		Ui.label({
			Position = UDim2.fromScale(0.05, 0.12),
			Size = UDim2.fromScale(0.9, 0.76),
			Text = if complete then Ui.text("ui.done") else `{done}/{mission.goal}`,
			Parent = track,
		}, 15)
		Ui.label({
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(0.7, -30, 1, -16),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = Ui.text(`mission.{mission.kind}`, mission.goal),
			Parent = missionLine,
		}, 18)
	end
	info(10, Ui.text("ui.missionBonus"), 28)
end

local DRAW: { [string]: () -> () } = { today = drawToday, strength = drawStrength, pen = drawPen, album = drawAlbum, shop = drawShop }

-- Resumo do que a janela mostra. Só redesenha quando isto muda.
local function contentKey(name: string): string
	local passes = `{player:GetAttribute("PasseForca")}|{player:GetAttribute("PasseCercado")}|{boosted()}`
	if name == "strength" then
		local price = Rules.strengthCost(state.strength)
		return `{state.strength}|{price ~= nil and state.coins >= price}|{passes}`
	elseif name == "today" then
		local parts = { `{giftStep()}|{state.streak}|{state.missionDay}|{Rules.format(state.income)}` }
		for _, mission in Today.missions(state.missionDay) do
			table.insert(parts, tostring(state.missions[mission.kind] or 0))
		end
		return table.concat(parts, "|")
	elseif name == "pen" then
		local price = Rules.slotCost(state.extraSlots)
		return `{table.concat(state.monsters, ",")}|{state.capacity}|{state.pet}|{price ~= nil and state.coins >= price}`
	elseif name == "album" then
		local count = 0
		for _ in state.album do
			count += 1
		end
		return tostring(count)
	end
	return `{passes}|{prices.DoubleStrengthPass}|{prices.BigPenPass}|{prices.ServerBoostProduct}`
end

local function draw()
	if not opened or not state then
		return
	end
	local key = `{opened}:{contentKey(opened)}`
	if key == shownKey then
		return
	end
	shownKey = key
	local scroll = body.CanvasPosition
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	DRAW[opened]()
	body.CanvasPosition = scroll
end

function Panels.close()
	opened = nil
	shownKey = ""
	card.Visible = false
end

--- Abre a janela; pedir a que já está aberta fecha.
function Panels.open(name: string)
	if opened == name then
		Panels.close()
		return
	end
	opened = name
	shownKey = ""
	title.Text = Ui.text(`ui.{name}`)
	body.CanvasPosition = Vector2.zero
	card.Visible = true
	Ui.pop(card, 0.92)
	draw()
end

function Panels.update(newState: any)
	state = newState
	draw()
end

--- Redesenha se algo fora do progresso mudou (passes, bônus, preços).
function Panels.refresh()
	draw()
end

-- Preço de verdade, perguntado ao Roblox: ele muda por país.
local function loadPrices()
	for _, item in SHOP do
		local id = (Config.Products :: any)[item.key]
		if id ~= 0 then
			local ok, product = pcall(function()
				return MarketplaceService:GetProductInfoAsync(
					id,
					if item.isPass then Enum.InfoType.GamePass else Enum.InfoType.Product
				)
			end)
			if ok and product.PriceInRobux then
				prices[item.key] = `{product.PriceInRobux} Robux`
				Panels.refresh()
			end
		end
	end
end

function Panels.build(gui: ScreenGui, remotes: Instance)
	actionRemote = remotes:WaitForChild("Action") :: RemoteEvent
	card = Ui.new("Frame", {
		Name = "Janela",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.62, 0, 1, -16),
		BackgroundColor3 = Ui.Colors.Card,
		Active = true,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, {
		Ui.corner(18),
		Ui.stroke(Ui.Colors.Yellow, 3),
		Ui.new("UISizeConstraint", { MaxSize = Vector2.new(560, 430) }),
	})
	title = Ui.label({ Position = UDim2.fromOffset(60, 8), Size = UDim2.new(1, -120, 0, 34), Parent = card }, 28)
	Ui.button({
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(44, 44),
		Text = "X",
		Parent = card,
	}, Ui.Colors.Red, 24, Panels.close)
	body = Ui.new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, HEADER_HEIGHT + 4),
		Size = UDim2.new(1, -18, 1, -HEADER_HEIGHT - 14),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = card,
	}, {
		Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Ui.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 4) }),
	})
	for _, attribute in { "PasseForca", "PasseCercado" } do
		player:GetAttributeChangedSignal(attribute):Connect(Panels.refresh)
	end
	task.spawn(loadPrices)
end

return Panels
