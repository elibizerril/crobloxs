--!strict
-- O progresso de um jogador: formato e limpeza. Funções puras, sem serviços do Roblox.

export type Profile = {
	version: number,
	coins: number,
	strength: number, -- nível de força, a partir de 1
	extraSlots: number, -- vagas compradas com moedas
	monsters: { string }, -- ids na ordem em que entraram no cercado
	album: { [string]: boolean }, -- monstros já pegos
	purchases: { string }, -- PurchaseIds já entregues
	pet: string, -- id do mascote; "" = nenhum
	goldenPulls: number, -- próximas capturas que saem douradas
	streak: number, -- último dia da sequência de presentes que foi pego
	giftDay: number, -- dia (UTC) do último presente
	missionDay: number, -- dia (UTC) das missões abaixo
	missions: { [string]: number }, -- quanto fez de cada missão
	missionBonus: boolean, -- já ganhou o prêmio das três
	lastSeen: number, -- os.time() da última gravação; 0 = nunca
}

local MAX_PURCHASES = 100

local Profile = { Version = 1 }

local function number(value: any, min: number, max: number, default: number): number
	if type(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(value, min, max)
end

--- Transforma o que veio do banco (ou nil) em um perfil completo e válido.
function Profile.clean(raw: any, knownMonsters: { [string]: any }, maxStrength: number, maxSlots: number): Profile
	local source: any = if type(raw) == "table" then raw else {}
	local profile: Profile = {
		version = Profile.Version,
		coins = math.floor(number(source.coins, 0, 1e15, 0)),
		strength = math.floor(number(source.strength, 1, maxStrength, 1)),
		extraSlots = math.floor(number(source.extraSlots, 0, maxSlots, 0)),
		monsters = {},
		album = {},
		purchases = {},
		pet = "",
		goldenPulls = math.floor(number(source.goldenPulls, 0, 100, 0)),
		streak = math.floor(number(source.streak, 0, 7, 0)),
		giftDay = math.floor(number(source.giftDay, 0, 1e9, 0)),
		missionDay = math.floor(number(source.missionDay, 0, 1e9, 0)),
		missions = {},
		missionBonus = source.missionBonus == true,
		lastSeen = number(source.lastSeen, 0, 1e12, 0),
	}
	if type(source.monsters) == "table" then
		for _, id in source.monsters do
			if knownMonsters[id] then
				table.insert(profile.monsters, id)
			end
		end
	end
	if type(source.pet) == "string" and table.find(profile.monsters, source.pet) then
		profile.pet = source.pet
	end
	if type(source.missions) == "table" then
		for kind, count in source.missions do
			if type(kind) == "string" then
				profile.missions[kind] = math.floor(number(count, 0, 1e6, 0))
			end
		end
	end
	if type(source.album) == "table" then
		for id in source.album do
			if knownMonsters[id] then
				profile.album[id] = true
			end
		end
	end
	if type(source.purchases) == "table" then
		for _, id in source.purchases do
			if type(id) == "string" then
				table.insert(profile.purchases, id)
			end
		end
	end
	return profile
end

function Profile.rememberPurchase(profile: Profile, purchaseId: string)
	table.insert(profile.purchases, purchaseId)
	while #profile.purchases > MAX_PURCHASES do
		table.remove(profile.purchases, 1)
	end
end

function Profile.forgetPurchase(profile: Profile, purchaseId: string)
	local index = table.find(profile.purchases, purchaseId)
	if index then
		table.remove(profile.purchases, index)
	end
end

return Profile
