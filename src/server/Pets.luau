--!strict
-- Mascote: um monstro do cercado que anda com o jogador e dá um poder. Ele continua rendendo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MonsterBuilder = require(ReplicatedStorage.Shared.MonsterBuilder)
local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Data = require(script.Parent.Data)

local MAX_WIDTH = 4.5 -- os grandes encolhem para não tapar a câmera

local Pets = {}

local folder = Instance.new("Folder")
folder.Name = "Mascotes" -- o cliente faz cada um seguir o dono (atributo Dono)
folder.Parent = workspace

local shown: { [Player]: Model } = {}

--- Bônus do mascote deste jogador em `power`; 0 se não tem.
function Pets.bonus(player: Player, power: Monsters.Power): number
	local profile = Data.get(player)
	return if profile then Rules.petBonus(profile.pet, power) else 0
end

--- Acerta a velocidade do personagem. Chamar quando ele nasce e quando o mascote muda.
function Pets.applySpeed(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.WalkSpeed * (1 + Pets.bonus(player, "pressa"))
	end
end

--- Deixa o modelo igual ao progresso. Mascote que saiu do cercado deixa de seguir.
function Pets.refresh(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	if profile.pet ~= "" and not table.find(profile.monsters, profile.pet) then
		profile.pet = ""
		Data.touch(player)
	end
	local current = shown[player]
	if (if current then current.Name else "") ~= profile.pet then
		if current then
			current:Destroy()
			shown[player] = nil
		end
		if profile.pet ~= "" then
			local width = MonsterBuilder.measure(profile.pet)
			local model = MonsterBuilder.build(profile.pet, math.min(Config.PetScale, MAX_WIDTH / width))
			model:SetAttribute("Dono", player.UserId)
			local character = player.Character
			if character then
				model:PivotTo(character:GetPivot())
			end
			model.Parent = folder
			shown[player] = model
		end
	end
	Pets.applySpeed(player)
end

--- Escolhe o mascote; o mesmo de novo guarda. Devolve true se passou a seguir o jogador.
function Pets.choose(player: Player, id: string): boolean
	local profile = Data.get(player)
	if not profile or not table.find(profile.monsters, id) then
		return false
	end
	profile.pet = if profile.pet == id then "" else id
	Data.touch(player)
	Pets.refresh(player)
	return profile.pet == id
end

function Pets.free(player: Player)
	local model = shown[player]
	if model then
		model:Destroy()
		shown[player] = nil
	end
end

return Pets
