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

--- Consolo quando o monstro escapa: cresce com o quanto ele chegou a subir (0 a 1).
--- Sem isso, um iniciante ganharia uma fortuna só por segurar a corda do Colosso.
function Rules.escapeReward(monster: Monsters.Monster, progress: number): number
	local share = Config.EscapeShare * math.clamp(progress, 0, 1)
	return math.max(1, math.floor(Rules.catchReward(monster) * share))
end

--- Prêmio de quem escapou do Colosso.
function Rules.survivorReward(income: number): number
	return math.floor(Config.GiantSurvivorBase + income * Config.GiantSurvivorSeconds)
end

--- Renda por segundo de uma lista de monstros.
function Rules.income(ids: { string }): number
	local total = 0
	for _, id in ids do
		local monster = Monsters.ById[id]
		if monster then
			total += monster.income
		end
	end
	return total
end

--- Põe um monstro na lista. Sem vaga, tira o de menor renda (pode ser o novo) e devolve o id dele.
function Rules.addToPen(ids: { string }, id: string, capacity: number): string?
	table.insert(ids, id)
	if #ids <= capacity then
		return nil
	end
	local worst = #ids
	for index, other in ids do
		if Monsters.ById[other].income < Monsters.ById[ids[worst]].income then
			worst = index
		end
	end
	return table.remove(ids, worst)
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
