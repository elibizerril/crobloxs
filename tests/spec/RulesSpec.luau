--!strict
-- Testes das regras. Rodam no Lune (tests/run.luau) e sozinhos no Studio ao dar Play.
-- Recebe os módulos prontos e devolve quantos passaram e a lista de falhas.

return function(m: any): (number, { string })
	local Config, Monsters, Rules, Texts, Looks, Profile = m.Config, m.Monsters, m.Rules, m.Texts, m.Looks, m.Profile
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

	-- Segundos para puxar um monstro com um certo ritmo de toques; nil se escapar
	local function pullTime(weight: number, strength: number, tapsPerSecond: number): number?
		local work, clock, taps = 0, 0, 0
		while clock < Config.PullTimeLimit do
			clock += 0.1
			local force = 0
			while taps < math.floor(clock * tapsPerSecond + 1e-9) do
				taps += 1
				force += strength
			end
			work = Rules.advancePull(work, weight, force, 0.1)
			if work >= weight then
				return clock
			end
		end
		return nil
	end
	for _, monster in Monsters.List do
		if monster.rarity == "comum" then
			check(`iniciante puxa {monster.id} segurando o botão`, pullTime(monster.weight, 1, Config.HoldTapsPerSecond) ~= nil)
		end
	end
	check("iniciante não puxa um raro sozinho", pullTime(Monsters.ById.abacaxi.weight, 1, Config.MaxTapsPerSecond) == nil)
	check(
		"força máxima puxa o Colosso",
		pullTime(Monsters.ById.colosso.weight, Rules.strength(Config.MaxStrengthLevel, false, false), 5) ~= nil
	)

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
	equal("esquece a compra que não salvou", table.find(kept.purchases, "compra150"), nil)

	return passed, failures
end
