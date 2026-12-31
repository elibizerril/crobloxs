--!strict
-- Cercados: quem é dono de qual, quantas vagas tem e os monstros que aparecem nele.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MonsterBuilder = require(ReplicatedStorage.Shared.MonsterBuilder)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Data = require(script.Parent.Data)
local Map = require(script.Parent.Map)
local Net = require(script.Parent.Net)
local Pets = require(script.Parent.Pets)

local COLUMNS = 6
local COLUMN_STEP = 4.7
local ROW_STEP = 8
local MONSTER_WIDTH = 4.5
local FLOOR_HEIGHT = 0.3

local Pens = {}

local folder = Instance.new("Folder")
folder.Name = "Monstros" -- o cliente balança os modelos que ficam aqui
folder.Parent = workspace

local owners: { [number]: Player } = {}
local shown: { [Player]: { Model } } = {}

local function indexOf(player: Player): number?
	for index = 1, Config.MaxPlayers do
		if owners[index] == player then
			return index
		end
	end
	return nil
end

function Pens.assign(player: Player)
	for index = 1, Config.MaxPlayers do
		if not owners[index] then
			owners[index] = player
			Map.penSign(index):SetAttribute("Dono", player.DisplayName)
			player:SetAttribute("Cercado", index)
			return
		end
	end
	-- Servidor com mais de 8 vagas: o jogador joga normalmente, só não vê o próprio cercado.
	warn(`Sem cercado para {player.Name}: ajuste o servidor para {Config.MaxPlayers} jogadores`)
end

local function clear(player: Player)
	for _, model in shown[player] or {} do
		model:Destroy()
	end
	shown[player] = nil
end

function Pens.free(player: Player)
	clear(player)
	local index = indexOf(player)
	if index then
		owners[index] = nil
		Map.penSign(index):SetAttribute("Dono", "")
	end
end

--- Refaz os modelos do cercado a partir do progresso.
function Pens.refresh(player: Player)
	Pets.refresh(player) -- o mascote pode ter acabado de sair do cercado
	local profile = Data.get(player)
	local index = indexOf(player)
	if not profile or not index then
		return
	end
	local old = shown[player] or {}
	local new: { Model } = {}
	local center = Map.penCFrame(index)
	for slot, id in profile.monsters do
		local same = old[slot]
		if same and same.Name == id then
			new[slot] = same
			continue
		end
		local width = MonsterBuilder.measure(id)
		local model = MonsterBuilder.build(id, math.min(1.1, MONSTER_WIDTH / width))
		local column = (slot - 1) % COLUMNS
		local row = math.floor((slot - 1) / COLUMNS)
		local place = CFrame.new((column - (COLUMNS - 1) / 2) * COLUMN_STEP, FLOOR_HEIGHT, (row - 1) * ROW_STEP)
		model:PivotTo(center * place)
		model.Parent = folder
		new[slot] = model
	end
	for slot, model in old do
		if new[slot] ~= model then
			model:Destroy()
		end
	end
	shown[player] = new
end

function Pens.capacity(player: Player): number
	local profile = Data.get(player)
	return Rules.capacity(if profile then profile.extraSlots else 0, player:GetAttribute("PasseCercado") == true)
end

-- Marca no álbum; tipo novo aumenta a renda para sempre.
local function discover(player: Player, profile: any, id: string)
	if not profile.album[id] then
		local before = Rules.albumBonus(profile.album)
		profile.album[id] = true
		Net.notice(player, "notice.newType", math.round((Rules.albumBonus(profile.album) - before) * 100))
	end
end

--- Guarda o monstro. Devolve o id do que foi vendido por falta de vaga, se houve.
function Pens.add(player: Player, id: string): string?
	local profile = Data.get(player)
	if not profile then
		return nil
	end
	local sold = Rules.addToPen(profile.monsters, id, Pens.capacity(player), profile.pet)
	discover(player, profile, id)
	Data.touch(player)
	Pens.refresh(player)
	return sold
end

--- Junta três iguais em um dourado. Devolve o id do dourado, ou nil se não dá.
function Pens.fuse(player: Player, id: string): string?
	local profile = Data.get(player)
	local golden = profile and Rules.fuse(profile.monsters, id)
	if not profile or not golden then
		return nil
	end
	if profile.pet == id and not table.find(profile.monsters, id) then
		profile.pet = golden -- o mascote entrou na fusão: segue como dourado
	end
	discover(player, profile, golden)
	Data.touch(player)
	Pens.refresh(player)
	return golden
end

--- Tira um monstro desse tipo. Devolve false se o jogador não tem nenhum.
function Pens.remove(player: Player, id: string): boolean
	local profile = Data.get(player)
	local slot = profile and table.find(profile.monsters, id)
	if not profile or not slot then
		return false
	end
	table.remove(profile.monsters, slot)
	Data.touch(player)
	Pens.refresh(player)
	return true
end

return Pens
