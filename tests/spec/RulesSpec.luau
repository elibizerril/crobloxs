--!strict
-- Testes das regras. Rodam no Lune (tests/run.luau) e sozinhos no Studio ao dar Play.
-- Recebe os módulos prontos e devolve quantos passaram e a lista de falhas.

return function(m: any): (number, { string })
	local Config, Monsters, Rules, Texts, Looks, Profile = m.Config, m.Monsters, m.Rules, m.Texts, m.Looks, m.Profile
	local Fight, Today = m.Fight, m.Today
	local portuguese: { [string]: string } = Texts.Pt
	local english: { [string]: string } = Texts.En
	local passed = 0
	local failures: { string } = {}

	local function check(name: string, condition: boolean, detail: any?)
		if condition then
			passed += 1
		else
			table.insert(failures, if detail == nil then name else `{name} (veio {detail})`)
		end
	end
	local function equal(name: string, got: any, expected: any)
		check(name, got == expected, `{got}, esperado {expected}`)
	end
	local function near(name: string, got: number, expected: number)
		check(name, math.abs(got - expected) < 1e-6, `{got}, esperado {expected}`)
	end

	-- Monstros
	local total = 0
	for _, monster in Monsters.List do
		total += monster.chance
		check(`{monster.id} tem aparência`, Looks[monster.id] ~= nil and #Looks[monster.id] > 0)
		check(`{monster.id} tem cor de raridade`, Monsters.RarityColors[monster.rarity] ~= nil)
	end
	near("as chances somam 100", total, 100)
	equal("são 15 monstros", #Monsters.List, 15)

	-- Sorteio: percorrer a roleta inteira devolve cada monstro na proporção anunciada
	local STEPS = 100000
	for _, excludeGiant in { false, true } do
		local counts: { [string]: number } = {}
		for step = 0, STEPS - 1 do
			local id = Rules.pick((step + 0.5) / STEPS, excludeGiant).id
			counts[id] = (counts[id] or 0) + 1
		end
		local base = if excludeGiant then 100 - Monsters.ById[Config.GiantId].chance else 100
		for _, monster in Monsters.List do
			local expected = if excludeGiant and monster.id == Config.GiantId then 0 else monster.chance / base
			local got = (counts[monster.id] or 0) / STEPS
			check(`chance real de {monster.id} (sem Colosso: {excludeGiant})`, math.abs(got - expected) < 1e-4, got)
		end
	end

	-- Força e preços
	equal("força inicial é 1", Rules.strength(1, false, false), 1)
	equal("passe dobra", Rules.strength(1, true, false), 2)
	equal("passe e bônus multiplicam", Rules.strength(1, true, true), 4)
	equal("primeiro preço de força", Rules.strengthCost(1), Config.StrengthCostBase)
	equal("sem preço no nível máximo", Rules.strengthCost(Config.MaxStrengthLevel), nil)
	for level = 1, Config.MaxStrengthLevel - 2 do
		check(`preço sobe no nível {level}`, Rules.strengthCost(level + 1) > Rules.strengthCost(level))
	end
	equal("primeiro preço de vaga", Rules.slotCost(0), Config.SlotCostBase)
	equal("sem preço com todas as vagas", Rules.slotCost(Config.MaxExtraSlots), nil)
	equal("vagas iniciais", Rules.capacity(0, false), Config.BaseSlots)
	equal("vagas com tudo", Rules.capacity(Config.MaxExtraSlots, true), Config.BaseSlots + Config.MaxExtraSlots + Config.PassSlots)

	-- Puxada
	equal("não desce abaixo de zero", Rules.advancePull(0, 100, 0, 1), 0)
	equal("não passa do peso", Rules.advancePull(99, 100, 50, 0.1), 100)
	near("puxão menos peso", Rules.advancePull(50, 100, 10, 1), 50 + 10 - 100 * Config.DrainPerWeight)

	-- Segundos para puxar um monstro, com a luta de verdade; nil se escapar.
	-- "segura": botão apertado. "atento": toca, para e acerta o golpe. "afobado": toca sem parar.
	local function pullTime(monster: any, strength: number, style: string): (number?, boolean)
		local STEP = 0.05
		local rate = if style == "segura" then Config.HoldTapsPerSecond else 6
		local fight = Fight.new(0, monster.tier, 0, function()
			return 0.5
		end)
		local work, clock, nextTap = 0, 0, 0
		while clock < Config.PullTimeLimit do
			clock += STEP
			local changed = Fight.step(fight, clock)
			local force = 0
			local wants = style == "afobado" or fight.phase ~= "fight"
			if style == "segura" and fight.phase == "strike" then
				wants = false
			end
			if changed and fight.phase == "strike" then
				nextTap = clock + 0.25 -- reflexo
			end
			if wants and clock >= nextTap then
				nextTap = clock + 1 / rate
				local hit, worth = Fight.tap(fight, "eu", clock, 0)
				force = Rules.tapForce(monster, strength, worth)
				if hit == "slip" then
					work = math.max(0, work - monster.weight * Config.SlipShare)
				end
			end
			local ceiling = Fight.ceiling(fight)
			work = Rules.advancePull(work, monster.weight, force, if fight.phase == "fight" then 0 else STEP, ceiling)
			if work >= monster.weight * ceiling then
				Fight.provoke(fight, clock)
			end
			if work >= monster.weight then
				return clock, fight.fought
			end
		end
		return nil, fight.fought
	end
	for _, monster in Monsters.List do
		if monster.rarity == "comum" then
			check(`iniciante puxa {monster.id} segurando o botão`, pullTime(monster, 1, "segura") ~= nil)
			check(`iniciante atento puxa {monster.id}`, pullTime(monster, 1, "atento") ~= nil)
		end
	end
	local hard = Monsters.ById.batata
	local attentive, frantic = pullTime(hard, 1, "atento"), pullTime(hard, 1, "afobado")
	check("prestar atenção é mais rápido que tocar sem parar", attentive ~= nil and (frantic == nil or attentive < frantic), attentive)
	check("iniciante não puxa um raro sozinho", pullTime(Monsters.ById.abacaxi, 1, "atento") == nil)
	check(
		"força máxima puxa o Colosso",
		pullTime(Monsters.ById.colosso, Rules.strength(Config.MaxStrengthLevel, false, false), "atento") ~= nil
	)

	local strongest = Rules.strength(Config.MaxStrengthLevel, true, true)
	for _, monster in Monsters.List do
		local time, fought = pullTime(monster, strongest, "atento")
		check(`{monster.id} se debate antes de sair, até com força máxima`, fought)
		check(`{monster.id} ainda dá luta com força máxima`, time ~= nil and time > 1.4 and time < 12, time)
	end

	-- Luta
	local eager = Fight.new(0, 1, 0, function()
		return 0.5
	end)
	equal("antes da primeira luta há um teto", Fight.ceiling(eager), Config.FirstFightShare)
	Fight.provoke(eager, 0.5)
	check("chegar ao teto chama o aviso na hora", Fight.step(eager, 0.5) and eager.phase == "warn")
	local warnEnds = eager.ends
	Fight.provoke(eager, 0.6)
	equal("provocar de novo não encurta o aviso", eager.ends, warnEnds)
	Fight.step(eager, eager.ends)
	Fight.step(eager, eager.ends)
	equal("depois da luta, o caminho abre", Fight.ceiling(eager), 1)
	local fight = Fight.new(0, 1, 0, function()
		return 0
	end)
	equal("começa calmo", fight.phase, "calm")
	equal("puxão normal", Fight.tap(fight, "a", 0.1, 0), "pull")
	check("ainda não muda", not Fight.step(fight, Config.CalmMin - 0.01))
	Fight.step(fight, Config.CalmMin)
	equal("avisa antes", fight.phase, "warn")
	local start = Config.CalmMin + Config.WarnSeconds
	Fight.step(fight, start)
	equal("se debate", fight.phase, "fight")
	equal("folga do reflexo", Fight.tap(fight, "a", start + 0.1, 0), "none")
	equal("escorrega", Fight.tap(fight, "a", start + 0.5, 0), "slip")
	equal("não pune duas vezes seguidas", Fight.tap(fight, "a", start + 0.6, 0), "none")
	Fight.step(fight, fight.ends)
	equal("cansa", fight.phase, "strike")
	equal("quem escorregou não acerta o golpe", Fight.tap(fight, "a", fight.started + 0.1, 0), "pull")
	local kind, worth = Fight.tap(fight, "b", fight.started + 0.1, 0.5)
	equal("quem esperou acerta", kind, "perfect")
	near("golpe com mascote e sequência", worth, Config.StrikePower * 1.5 * (1 + Config.ComboBonus))
	equal("um golpe por rodada", Fight.tap(fight, "b", fight.started + 0.2, 0), "pull")
	local calmed = Fight.new(0, 5, Config.PetPower[5] * Config.PetGoldMultiplier, function()
		return 0
	end)
	check("mascote mais forte ainda deixa o monstro se debater", calmed.fightSeconds > Config.FightGrace)

	-- Dourados, fusão e mascote
	for _, monster in Monsters.List do
		local golden = Monsters.ById[`{monster.id}+`]
		check(`{monster.id} tem dourado fora do sorteio`, golden.gold and golden.chance == 0 and golden.base == monster.id)
		check(`{monster.id} tem poder`, portuguese[`power.{monster.power}`] ~= nil)
	end
	check("fundir rende mais que três soltos", Config.GoldIncome > Config.FuseCount)
	local trio = { "sapo", "yeti", "sapo", "sapo", "sapo" }
	equal("funde três", Rules.fuse(trio, "sapo"), "sapo+")
	equal("lista depois da fusão", table.concat(trio, ","), "sapo+,yeti,sapo")
	equal("dois não fundem", Rules.fuse({ "sapo", "sapo" }, "sapo"), nil)
	equal("dourado não funde", Rules.fuse({ "sapo+", "sapo+", "sapo+" }, "sapo+"), nil)
	equal("fundir desconhecido", Rules.fuse(trio, "xyz"), nil)
	near("poder certo", Rules.petBonus("sapo", "pressa"), Config.PetPower[1])
	near("dourado tem poder maior", Rules.petBonus("sapo+", "pressa"), Config.PetPower[1] * Config.PetGoldMultiplier)
	equal("poder de outro tipo", Rules.petBonus("sapo", "forca"), 0)
	equal("sem mascote", Rules.petBonus("", "forca"), 0)
	near("álbum aumenta a renda", Rules.albumBonus({ sapo = true, ["sapo+"] = true }), Config.AlbumBonus + Config.AlbumGoldBonus)
	local guarded = { "sapo", "yeti" }
	equal("mascote não é vendido sozinho", Rules.addToPen(guarded, "dragao", 2, "sapo"), "yeti")
	equal("nome do dourado", Texts.get("pt-br", "name.sapo+"), "Sapo de Meia Dourado")

	-- Hoje
	local kinds: { [string]: boolean } = {}
	local repeats = false
	for day = 20000, 20019 do
		local seen: { [string]: boolean } = {}
		local list = Today.missions(day)
		repeats = repeats or #list ~= 3
		for _, mission in list do
			repeats = repeats or seen[mission.kind] == true
			seen[mission.kind] = true
			kinds[mission.kind] = true
			check(`missão {mission.kind} tem texto`, portuguese[`mission.{mission.kind}`] ~= nil)
		end
	end
	check("três missões diferentes por dia", not repeats)
	check("todas as missões aparecem", kinds.catch and kinds.strike and kinds.uncommon and kinds.sell and kinds.pet and kinds.fuse)
	equal("primeiro presente", Today.giftStep(0, 0, 100), 1)
	equal("não pega duas vezes", Today.giftStep(1, 100, 100), nil)
	equal("relógio atrasado não dá outro", Today.giftStep(1, 100, 99), nil)
	equal("dia seguinte continua", Today.giftStep(1, 100, 101), 2)
	equal("faltar volta ao começo", Today.giftStep(5, 100, 102), 1)
	equal("depois do 7 vem o 1", Today.giftStep(7, 100, 101), 1)
	local coins, golden = Today.gift(7, 10)
	check("sétimo dia é dourado", golden and coins == 7 * (Config.GiftBase + 10 * Config.GiftIncomeSeconds), coins)

	-- Prêmios
	local frog = Monsters.ById.sapo
	equal("prêmio do sapo", Rules.catchReward(frog), 10)
	equal("venda do sapo", Rules.sellPrice(frog), 30)
	equal("consolo sem subir nada", Rules.escapeReward(Monsters.ById.colosso, 0), 1)
	equal("consolo subindo metade", Rules.escapeReward(Monsters.ById.golem, 0.5), 320)
	check("escapar paga menos que pegar", Rules.escapeReward(Monsters.ById.golem, 1) < Rules.catchReward(Monsters.ById.golem))
	equal("prêmio do Colosso sem renda", Rules.survivorReward(0), Config.GiantSurvivorBase)
	equal("renda soma e ignora desconhecido", Rules.income({ "sapo", "slime", "xyz" }), 2.5)

	-- Cercado
	local pen = { "sapo", "yeti" }
	equal("com vaga não vende", Rules.addToPen(pen, "slime", 3), nil)
	equal("guardou", #pen, 3)
	equal("cheio vende o de menor renda", Rules.addToPen(pen, "dragao", 3), "sapo")
	equal("continua no limite", #pen, 3)
	equal("o novo pode ser o pior", Rules.addToPen(pen, "sapo", 3), "sapo")
	check("o melhor ficou", table.find(pen, "dragao") ~= nil)

	-- Renda fora do jogo
	equal("fora por uma hora", Rules.offlineCoins(10, 3600), 9000)
	equal("fora por um dia conta só o limite", Rules.offlineCoins(10, 86400), 10 * Config.OfflineMaxSeconds * Config.OfflineShare)
	equal("relógio adiantado não tira moedas", Rules.offlineCoins(10, -50), 0)

	-- Números
	equal("formato pequeno", Rules.format(999), "999")
	equal("formato com meio", Rules.format(1.5), "1.5")
	equal("formato mil", Rules.format(1234), "1.23K")
	equal("formato não arredonda para cima", Rules.format(999999), "999K")
	equal("formato milhão", Rules.format(12345678), "12.3M")

	-- Textos: os dois idiomas têm as mesmas chaves e os mesmos valores
	for key, text in portuguese do
		local other = english[key]
		check(`{key} existe em inglês`, other ~= nil)
		if other then
			local _, a = string.gsub(text, "{%d}", "")
			local _, b = string.gsub(other, "{%d}", "")
			check(`{key} usa os mesmos valores`, a == b)
		end
	end
	for key in english do
		check(`{key} existe em português`, portuguese[key] ~= nil)
	end
	for _, monster in Monsters.List do
		check(`{monster.id} tem nome`, portuguese[`name.{monster.id}`] ~= nil)
		check(`{monster.rarity} tem nome`, portuguese[`rarity.{monster.rarity}`] ~= nil)
	end
	equal("texto em português", Texts.get("pt-br", "notice.sold", "Sapo", 30), "Você vendeu Sapo por 30")
	equal("outro idioma cai no inglês", Texts.get("fr-fr", "ui.close"), "Close")

	-- Progresso salvo
	local function clean(raw: any)
		return Profile.clean(raw, Monsters.ById, Config.MaxStrengthLevel, Config.MaxExtraSlots)
	end
	local fresh = clean(nil)
	equal("novato sem moedas", fresh.coins, 0)
	equal("novato no nível 1", fresh.strength, 1)
	equal("novato nunca visto", fresh.lastSeen, 0)
	local bad = clean({ coins = 0 / 0, strength = 999, extraSlots = -4, monsters = { "sapo", "xyz", 7 }, album = { sapo = true, xyz = true } })
	equal("NaN vira zero", bad.coins, 0)
	equal("nível limitado", bad.strength, Config.MaxStrengthLevel)
	equal("vagas limitadas", bad.extraSlots, 0)
	equal("monstro desconhecido sai", #bad.monsters, 1)
	equal("álbum desconhecido sai", bad.album.xyz, nil)
	local kept = clean({ coins = 50, strength = 3, monsters = { "sapo", "sapo" }, purchases = { "a" }, lastSeen = 9 })
	check("progresso bom é mantido", kept.coins == 50 and kept.strength == 3 and #kept.monsters == 2 and kept.lastSeen == 9)
	for index = 1, 150 do
		Profile.rememberPurchase(kept, `compra{index}`)
	end
	check("guarda as 100 compras mais novas", #kept.purchases == 100 and kept.purchases[100] == "compra150")
	Profile.forgetPurchase(kept, "compra150")
	local daily = clean({ monsters = { "sapo+" }, pet = "sapo+", streak = 99, missions = { catch = 3, [5] = 1 }, goldenPulls = 2 })
	check("mascote dourado é mantido", daily.pet == "sapo+" and daily.goldenPulls == 2)
	equal("mascote que não está no cercado sai", clean({ monsters = {}, pet = "sapo" }).pet, "")
	equal("sequência limitada", daily.streak, 7)
	check("missões limpas", daily.missions.catch == 3 and daily.missions[5] == nil)
	equal("esquece a compra que não salvou", table.find(kept.purchases, "compra150"), nil)

	return passed, failures
end
