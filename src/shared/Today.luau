--!strict
-- Missões do dia e presente diário. Só regras: quem chama passa o número do dia.
-- Nada aqui é sorteado: no mesmo dia, todos têm as mesmas missões.

local Config = require(script.Parent.Config)

export type Mission = { kind: string, goal: number }

local Today = {}

local POOL: { Mission } = {
	{ kind = "catch", goal = 10 },
	{ kind = "strike", goal = 15 },
	{ kind = "uncommon", goal = 4 },
	{ kind = "sell", goal = 5 },
	{ kind = "pet", goal = 6 },
	{ kind = "fuse", goal = 1 },
}

-- Todos os trios possíveis, para as missões demorarem a se repetir.
local TRIOS: { { number } } = {}
for a = 1, #POOL - 2 do
	for b = a + 1, #POOL - 1 do
		for c = b + 1, #POOL do
			table.insert(TRIOS, { a, b, c })
		end
	end
end
local STRIDE = 7 -- não divide 20: passa por todos os trios antes de repetir

--- Número do dia (UTC).
function Today.day(time: number): number
	return math.floor(time / 86400)
end

--- As três missões do dia.
function Today.missions(day: number): { Mission }
	local list = {}
	for _, index in TRIOS[(day * STRIDE) % #TRIOS + 1] do
		table.insert(list, POOL[index])
	end
	return list
end

function Today.missionReward(income: number): number
	return math.floor(Config.MissionBase + income * Config.MissionIncomeSeconds)
end

--- Dia da sequência que o jogador pega hoje; nil se já pegou. Faltar um dia volta ao 1.
function Today.giftStep(streak: number, lastDay: number, day: number): number?
	if lastDay >= day then
		return nil
	end
	if lastDay == day - 1 then
		return streak % Config.GiftDays + 1
	end
	return 1
end

--- Moedas do presente e se ele vem com um puxão dourado.
function Today.gift(step: number, income: number): (number, boolean)
	return math.floor(step * (Config.GiftBase + income * Config.GiftIncomeSeconds)), Config.GiftGoldenDays[step] == true
end

return Today
