--!strict
-- Compras com Robux e com moedas, e a força de cada jogador.
-- Nada aqui mexe no sorteio: o jogo não vende sorte nem moedas.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Data = require(script.Parent.Data)
local Net = require(script.Parent.Net)
local Pets = require(script.Parent.Pets)
local Profile = require(script.Parent.Profile)

local RECEIPT_WAIT = 20 -- segundos esperando os dados de quem acabou de entrar

local PASSES = {
	{ id = Config.Products.DoubleStrengthPass, attribute = "PasseForca" },
	{ id = Config.Products.BigPenPass, attribute = "PasseCercado" },
}

local Shop = {}

local boostUntil = 0

local function boosted(): boolean
	return workspace:GetServerTimeNow() < boostUntil
end

--- Força de um puxão deste jogador agora.
function Shop.strength(player: Player): number
	local profile = Data.get(player)
	local base = Rules.strength(if profile then profile.strength else 1, player:GetAttribute("PasseForca") == true, boosted())
	return base * (1 + Pets.bonus(player, "forca"))
end

local function giveBoost(player: Player)
	boostUntil = math.max(boostUntil, workspace:GetServerTimeNow()) + Config.BoostSeconds
	workspace:SetAttribute("BoostAte", boostUntil)
	Net.noticeAll("notice.boost", player.DisplayName)
end

local function checkPass(player: Player, pass: { id: number, attribute: string })
	if pass.id == 0 then
		return
	end
	local ok, active = pcall(function()
		return (MarketplaceService :: any):GetPassOwnershipAsync(player, pass.id).Active
	end)
	if not ok then
		ok, active = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
		end)
	end
	if ok then
		player:SetAttribute(pass.attribute, active == true)
		Data.touch(player)
	else
		warn(`Não consegui conferir o passe {pass.id}: {active}`)
	end
end

--- Confere os passes de quem entrou.
function Shop.loadPasses(player: Player)
	for _, pass in PASSES do
		checkPass(player, pass)
	end
end

--- Compra o próximo nível de força com moedas.
function Shop.buyStrength(player: Player)
	local profile = Data.get(player)
	local price = profile and Rules.strengthCost(profile.strength)
	if not profile or not price then
		return
	end
	if Data.spend(player, price) then
		profile.strength += 1
	else
		Net.notice(player, "notice.poor")
	end
end

--- Compra mais uma vaga com moedas.
function Shop.buySlot(player: Player)
	local profile = Data.get(player)
	local price = profile and Rules.slotCost(profile.extraSlots)
	if not profile or not price then
		return
	end
	if Data.spend(player, price) then
		profile.extraSlots += 1
	else
		Net.notice(player, "notice.poor")
	end
end

--- Dá o item de graça, só no Studio: é o que o robô de teste usa. No jogo publicado não faz nada.
function Shop.test(player: Player, product: unknown)
	if not RunService:IsStudio() or type(product) ~= "string" or (Config.Products :: any)[product] == nil then
		return
	end
	if product == "DoubleStrengthPass" then
		player:SetAttribute("PasseForca", true)
	elseif product == "BigPenPass" then
		player:SetAttribute("PasseCercado", true)
	elseif product == "ServerBoostProduct" then
		giveBoost(player)
	end
	Data.touch(player)
	Net.notice(player, "notice.thanks")
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or receipt.ProductId ~= Config.Products.ServerBoostProduct then
		return notYet
	end
	local deadline = os.clock() + RECEIPT_WAIT
	while not Data.get(player) and player.Parent == Players and os.clock() < deadline do
		task.wait(0.5)
	end
	local profile = Data.get(player)
	if not profile then
		return notYet
	end

	-- Já entregue antes: só confirma quando a gravação estiver garantida.
	if table.find(profile.purchases, receipt.PurchaseId) then
		return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else notYet
	end
	Profile.rememberPurchase(profile, receipt.PurchaseId)
	if not Data.save(player) then
		Profile.forgetPurchase(profile, receipt.PurchaseId)
		return notYet
	end
	giveBoost(player)
	Net.notice(player, "notice.thanks")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Shop.start()
	workspace:SetAttribute("BoostAte", 0)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for _, pass in PASSES do
			if pass.id == passId then
				checkPass(player, pass) -- pergunta de novo ao Roblox em vez de confiar no aviso
				Net.notice(player, "notice.thanks")
			end
		end
	end)
end

return Shop
