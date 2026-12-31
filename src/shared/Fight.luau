--!strict
-- A luta da puxada: calmo, aviso, se debate, cansa. Só regras: quem chama passa a hora e o acaso.

local Config = require(script.Parent.Config)

export type Phase = "calm" | "warn" | "fight" | "strike"
export type Hit = "pull" | "perfect" | "slip" | "none"
export type Fight = {
	phase: Phase,
	started: number,
	ends: number,
	fightSeconds: number,
	fought: boolean, -- já se debateu ao menos uma vez
	random: () -> number,
	slipped: { [any]: number }, -- quem escorregou nesta rodada, e quando
	struck: { [any]: boolean },
	combo: { [any]: number },
}

local Fight = {}

local NEXT: { [Phase]: Phase } = { calm = "warn", warn = "fight", fight = "strike", strike = "calm" }

local function lengthOf(fight: Fight, phase: Phase): number
	if phase == "calm" then
		return Config.CalmMin + fight.random() * (Config.CalmMax - Config.CalmMin)
	elseif phase == "warn" then
		return Config.WarnSeconds
	elseif phase == "fight" then
		return fight.fightSeconds
	end
	return Config.StrikeSeconds
end

--- Começa uma luta. `tier` é a raridade (1 a 5); `calm`, o bônus do mascote (0 a 1).
function Fight.new(now: number, tier: number, calm: number, random: () -> number): Fight
	local fight: Fight = {
		phase = "calm",
		started = now,
		ends = now,
		fightSeconds = (Config.FightSeconds + Config.FightSecondsPerTier * tier) * (1 - calm),
		fought = false,
		random = random,
		slipped = {},
		struck = {},
		combo = {},
	}
	fight.ends = now + lengthOf(fight, "calm")
	return fight
end

--- Avança o relógio. Devolve true quando a fase muda.
function Fight.step(fight: Fight, now: number): boolean
	if now < fight.ends then
		return false
	end
	fight.phase = NEXT[fight.phase]
	fight.started = now
	fight.ends = now + lengthOf(fight, fight.phase)
	if fight.phase == "fight" then
		fight.slipped = {}
		fight.struck = {}
	elseif fight.phase == "strike" then
		fight.fought = true
	end
	return true
end

--- Até onde a puxada pode subir agora, de 0 a 1. Ninguém sai do buraco sem se debater uma vez.
function Fight.ceiling(fight: Fight): number
	return if fight.fought then 1 else Config.FirstFightShare
end

--- O monstro chegou ao teto antes de lutar: para de descansar e já avisa que vai se debater.
function Fight.provoke(fight: Fight, now: number)
	if fight.phase == "calm" and not fight.fought then
		fight.ends = now
	end
end

--- Um toque de `who`. Devolve o que aconteceu e por quantos toques vale.
--- `aim` é o bônus do mascote no golpe certo.
function Fight.tap(fight: Fight, who: any, now: number, aim: number): (Hit, number)
	local combo = fight.combo[who] or 0
	if fight.phase == "fight" then
		if now - fight.started < Config.FightGrace then
			return "none", 0
		end
		local last = fight.slipped[who]
		if last and now - last < Config.SlipCooldown then
			return "none", 0
		end
		fight.slipped[who] = now
		fight.combo[who] = 0
		return "slip", 0
	end
	if fight.phase == "strike" and not fight.struck[who] and not fight.slipped[who] then
		fight.struck[who] = true
		combo = math.min(combo + 1, Config.MaxCombo)
		fight.combo[who] = combo
		return "perfect", Config.StrikePower * (1 + aim) * (1 + combo * Config.ComboBonus)
	end
	return "pull", 1 + combo * Config.ComboBonus
end

return Fight
