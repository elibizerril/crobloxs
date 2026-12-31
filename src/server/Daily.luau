--!strict
-- Hoje: conta as missões do dia, paga e entrega o presente diário.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Rules)
local Today = require(ReplicatedStorage.Shared.Today)
local Data = require(script.Parent.Data)
local Net = require(script.Parent.Net)

local Daily = {}

--- Vira o dia do jogador, se for o caso.
function Daily.refresh(player: Player)
	local profile = Data.get(player)
	local day = Today.day(os.time())
	if profile and profile.missionDay < day then
		profile.missionDay = day
		profile.missions = {}
		profile.missionBonus = false
		Data.touch(player)
	end
end

--- Soma `amount` na missão `kind`, se ela é de hoje. Paga na hora em que completa.
function Daily.count(player: Player, kind: string, amount: number?)
	local profile = Data.get(player)
	if not profile then
		return
	end
	Daily.refresh(player)
	local missions = Today.missions(profile.missionDay)
	local allDone = true
	for _, mission in missions do
		local before = profile.missions[mission.kind] or 0
		if mission.kind == kind and before < mission.goal then
			local after = math.min(mission.goal, before + (amount or 1))
			profile.missions[kind] = after
			Data.touch(player)
			if after >= mission.goal then
				local reward = Today.missionReward(Data.income(player))
				Data.addCoins(player, reward)
				Net.notice(player, "notice.mission", Rules.format(reward))
			end
		end
		if (profile.missions[mission.kind] or 0) < mission.goal then
			allDone = false
		end
	end
	if allDone and not profile.missionBonus then
		profile.missionBonus = true
		profile.goldenPulls += 1
		Net.notice(player, "notice.missionAll")
	end
end

--- Entrega o presente de hoje, uma vez por dia.
function Daily.claimGift(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local day = Today.day(os.time())
	local step = Today.giftStep(profile.streak, profile.giftDay, day)
	if not step then
		return
	end
	local coins, golden = Today.gift(step, Data.income(player))
	profile.giftDay = day
	profile.streak = step
	if golden then
		profile.goldenPulls += 1
	end
	Data.addCoins(player, coins)
	Net.notice(player, "notice.gift", step, Rules.format(coins))
end

return Daily
