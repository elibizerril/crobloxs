--!strict
-- Os 15 monstros. `chance` é a porcentagem real do sorteio e aparece no álbum do jogo.
-- A soma das chances tem de dar 100 (os testes conferem).

export type Rarity = "comum" | "incomum" | "raro" | "epico" | "colosso"
export type Monster = {
	id: string,
	rarity: Rarity,
	chance: number,
	weight: number,
	income: number,
}

local LIST: { Monster } = {
	{ id = "sapo", rarity = "comum", chance = 16, weight = 14, income = 1 },
	{ id = "slime", rarity = "comum", chance = 15, weight = 17, income = 1.5 },
	{ id = "minhoca", rarity = "comum", chance = 13, weight = 20, income = 2 },
	{ id = "galinha", rarity = "comum", chance = 11, weight = 24, income = 2.5 },
	{ id = "batata", rarity = "comum", chance = 9, weight = 28, income = 3 },
	{ id = "cacto", rarity = "incomum", chance = 8, weight = 45, income = 6 },
	{ id = "cogumelo", rarity = "incomum", chance = 7, weight = 55, income = 8 },
	{ id = "polvo", rarity = "incomum", chance = 6, weight = 68, income = 10 },
	{ id = "caranguejo", rarity = "incomum", chance = 5, weight = 80, income = 13 },
	{ id = "abacaxi", rarity = "raro", chance = 3.5, weight = 160, income = 30 },
	{ id = "yeti", rarity = "raro", chance = 3, weight = 220, income = 42 },
	{ id = "dragao", rarity = "raro", chance = 2, weight = 300, income = 60 },
	{ id = "olhao", rarity = "epico", chance = 0.9, weight = 700, income = 180 },
	{ id = "golem", rarity = "epico", chance = 0.4, weight = 1100, income = 320 },
	{ id = "colosso", rarity = "colosso", chance = 0.2, weight = 4000, income = 1500 },
}

local BY_ID: { [string]: Monster } = {}
for _, monster in LIST do
	BY_ID[monster.id] = monster
end

local RARITY_COLORS: { [string]: Color3 } = {
	comum = Color3.fromRGB(205, 214, 224),
	incomum = Color3.fromRGB(104, 219, 112),
	raro = Color3.fromRGB(77, 171, 255),
	epico = Color3.fromRGB(199, 112, 255),
	colosso = Color3.fromRGB(255, 176, 32),
}

return table.freeze({ List = LIST, ById = BY_ID, RarityColors = RARITY_COLORS })
