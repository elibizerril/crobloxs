--!strict
-- Os 15 monstros. `chance` é a porcentagem real do sorteio e aparece no álbum do jogo.
-- A soma das chances tem de dar 100 (os testes conferem).

local Config = require(script.Parent.Config)

export type Rarity = "comum" | "incomum" | "raro" | "epico" | "colosso"
-- forca: puxões mais fortes. moedas: prêmio de captura maior. pressa: anda mais rápido.
-- calma: o monstro se debate por menos tempo. mira: o golpe certo vale mais.
export type Power = "forca" | "moedas" | "pressa" | "calma" | "mira"
export type Monster = {
	id: string,
	rarity: Rarity,
	chance: number,
	weight: number,
	income: number,
	tier: number, -- 1 (comum) a 5 (colosso)
	power: Power, -- o que faz como mascote
	base: string, -- o id sem o "+" de dourado
	gold: boolean,
}

local BASE: { any } = {
	{ id = "sapo", rarity = "comum", chance = 16, weight = 14, income = 1, power = "pressa" },
	{ id = "slime", rarity = "comum", chance = 15, weight = 17, income = 1.5, power = "calma" },
	{ id = "minhoca", rarity = "comum", chance = 13, weight = 20, income = 2, power = "moedas" },
	{ id = "galinha", rarity = "comum", chance = 11, weight = 24, income = 2.5, power = "forca" },
	{ id = "batata", rarity = "comum", chance = 9, weight = 28, income = 3, power = "mira" },
	{ id = "cacto", rarity = "incomum", chance = 8, weight = 45, income = 6, power = "forca" },
	{ id = "cogumelo", rarity = "incomum", chance = 7, weight = 55, income = 8, power = "mira" },
	{ id = "polvo", rarity = "incomum", chance = 6, weight = 68, income = 10, power = "calma" },
	{ id = "caranguejo", rarity = "incomum", chance = 5, weight = 80, income = 13, power = "pressa" },
	{ id = "abacaxi", rarity = "raro", chance = 3.5, weight = 160, income = 30, power = "moedas" },
	{ id = "yeti", rarity = "raro", chance = 3, weight = 220, income = 42, power = "calma" },
	{ id = "dragao", rarity = "raro", chance = 2, weight = 300, income = 60, power = "forca" },
	{ id = "olhao", rarity = "epico", chance = 0.9, weight = 700, income = 180, power = "mira" },
	{ id = "golem", rarity = "epico", chance = 0.4, weight = 1100, income = 320, power = "moedas" },
	{ id = "colosso", rarity = "colosso", chance = 0.2, weight = 4000, income = 1500, power = "forca" },
}

local TIERS: { [string]: number } = { comum = 1, incomum = 2, raro = 3, epico = 4, colosso = 5 }

-- LIST tem os 15 do sorteio. BY_ID tem também os dourados ("sapo+"), que só saem de fusão ou prêmio.
local LIST: { Monster } = {}
local BY_ID: { [string]: Monster } = {}
for _, entry in BASE do
	local monster: Monster = {
		id = entry.id,
		rarity = entry.rarity,
		chance = entry.chance,
		weight = entry.weight,
		income = entry.income,
		tier = TIERS[entry.rarity],
		power = entry.power,
		base = entry.id,
		gold = false,
	}
	table.insert(LIST, monster)
	BY_ID[monster.id] = monster

	local golden = table.clone(monster)
	golden.id = `{entry.id}+`
	golden.chance = 0
	golden.income = entry.income * Config.GoldIncome
	golden.gold = true
	BY_ID[golden.id] = golden
end

local RARITY_COLORS: { [string]: Color3 } = {
	comum = Color3.fromRGB(205, 214, 224),
	incomum = Color3.fromRGB(104, 219, 112),
	raro = Color3.fromRGB(77, 171, 255),
	epico = Color3.fromRGB(199, 112, 255),
	colosso = Color3.fromRGB(255, 176, 32),
}

return table.freeze({ List = LIST, ById = BY_ID, RarityColors = RARITY_COLORS })
