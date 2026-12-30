--!strict
-- Regras do jogo em funções puras: sem serviços do Roblox, sem espera, sem estado.

local Config = require(script.Parent.Config)
local Monsters = require(script.Parent.Monsters)

local Rules = {}

--- Sorteia um monstro. `roll` vai de 0 a 1 (sem incluir 1).
--- Força, passes e compras não entram aqui: ninguém compra chance.
function Rules.pick(roll: number, excludeGiant: boolean): Monsters.Monster
	local total = 0
	for _, monster in Monsters.List do
		if not (excludeGiant and monster.id == Config.GiantId) then
			total += monster.chance
		end
	end
	local target = roll * total
	local last = Monsters.List[1]
	for _, monster in Monsters.List do
		if not (excludeGiant and monster.id == Config.GiantId) then
			last = monster
			target -= monster.chance
			if target < 0 then
				return monster
			end
		end
	end
	return last
end

--- Força de um toque.
function Rules.strength(level: number, hasPass: boolean, boosted: boolean): number
	local value = Config.StrengthGrowth ^ (level - 1)
	if hasPass then
		value *= Config.PassStrengthMultiplier
	end
	if boosted then
		value *= Config.BoostStrengthMultiplier
	end
	return value
end

--- Preço para sair do nível atual para o próximo; nil no nível máximo.
function Rules.strengthCost(level: number): number?
	if level >= Config.MaxStrengthLevel then
		return nil
	end
	return math.floor(Config.StrengthCostBase * Config.StrengthCostGrowth ^ (level - 1))
end

--- Preço da próxima vaga extra; nil quando não há mais.
function Rules.slotCost(extraSlots: number): number?
	if extraSlots >= Config.MaxExtraSlots then
		return nil
	end
	return math.floor(Config.SlotCostBase * Config.SlotCostGrowth ^ extraSlots)
end

function Rules.capacity(extraSlots: number, hasPass: boolean): number
	return Config.BaseSlots + extraSlots + (if hasPass then Config.PassSlots else 0)
end

function Rules.sellPrice(monster: Monsters.Monster): number
	return math.floor(monster.income * Config.SellSeconds)
end

function Rules.catchReward(monster: Monsters.Monster): number
	return math.floor(monster.income * Config.CatchRewardSeconds)
end

--- Avança a puxada. `work` é o quanto já subiu (0 até o peso do monstro).
function Rules.advancePull(work: number, weight: number, force: number, dt: number): number
	return math.clamp(work + force - weight * Config.DrainPerWeight * dt, 0, weight)
end

function Rules.offlineCoins(income: number, seconds: number): number
	local counted = math.clamp(seconds, 0, Config.OfflineMaxSeconds)
	return math.floor(income * counted * Config.OfflineShare)
end

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

--- 1234 vira "1.23K".
function Rules.format(value: number): string
	local index = 1
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return if value % 1 == 0 then tostring(math.floor(value)) else string.format("%.1f", value)
	end
	local digits = if value >= 100 then 0 elseif value >= 10 then 1 else 2
	-- Trunca em vez de arredondar, para nunca mostrar mais do que o jogador tem.
	local scale = 10 ^ digits
	return string.format(`%.{digits}f`, math.floor(value * scale) / scale) .. SUFFIXES[index]
end

return Rules
