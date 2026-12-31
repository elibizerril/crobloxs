--!strict
-- Carrega e salva o progresso, com trava de sessão: só um servidor por vez é dono dos dados de um jogador.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Monsters = require(ReplicatedStorage.Shared.Monsters)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Texts = require(ReplicatedStorage.Shared.Texts)
local Profile = require(script.Parent.Profile)

local AUTOSAVE_SECONDS = 90
local LOCK_EXPIRY = 300 -- trava mais velha que isto é de um servidor que caiu
local LOAD_ATTEMPTS = 8
local SAVE_ATTEMPTS = 4
local SERVER_ID = HttpService:GenerateGUID(false)

type Session = {
	profile: Profile.Profile,
	persistent: boolean, -- false só no Studio, quando não há acesso aos dados
	saving: boolean,
	closed: boolean,
	releasing: boolean, -- a última gravação já foi pedida
}

local Data = {}

local sessions: { [Player]: Session } = {}
local dirty: { [Player]: boolean } = {}

local store: DataStore? = nil
do
	-- No Studio o nome é outro, para um teste nunca mexer no progresso de verdade.
	local name = Config.DataStoreName .. (if RunService:IsStudio() then "_Studio" else "")
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	if ok then
		store = result
	else
		warn(`Sem acesso aos dados: {result}`)
	end
end

local function dataName(player: Player): string
	return `User_{player.UserId}`
end

local function clean(raw: any): Profile.Profile
	return Profile.clean(raw, Monsters.ById, Config.MaxStrengthLevel, Config.MaxExtraSlots)
end

local function newSession(profile: Profile.Profile, persistent: boolean): Session
	return { profile = profile, persistent = persistent, saving = false, closed = false, releasing = false }
end

-- "ok" e os dados; "locked" se outro servidor é o dono; "error" se o Roblox não respondeu.
local function acquire(player: Player): (string, any)
	local current = store
	if not current then
		return "error", nil
	end
	local locked, raw = false, nil
	local ok, message = pcall(function()
		current:UpdateAsync(dataName(player), function(record: any): (any, any)
			-- Esta função pode rodar mais de uma vez: ela só lê e devolve.
			locked, raw = false, nil
			local now = os.time()
			local lock = record and record.lock
			if lock and lock.server ~= SERVER_ID and now - lock.time < LOCK_EXPIRY then
				locked = true
				return nil, nil
			end
			raw = record and record.data
			return { data = raw, lock = { server = SERVER_ID, time = now } }, { player.UserId }
		end)
	end)
	if not ok then
		warn(`Falha ao carregar {player.UserId}: {message}`)
		return "error", nil
	end
	return if locked then "locked" else "ok", raw
end

--- Carrega o jogador. Devolve false se não deu (quem chama decide tirar o jogador).
function Data.load(player: Player): boolean
	for attempt = 1, LOAD_ATTEMPTS do
		local status, raw = acquire(player)
		if status == "ok" then
			sessions[player] = newSession(clean(raw), true)
			if player.Parent ~= Players then
				Data.release(player) -- saiu enquanto carregava
				return false
			end
			return true
		end
		if status == "error" and RunService:IsStudio() then
			sessions[player] = newSession(clean(nil), false)
			return true
		end
		if player.Parent ~= Players then
			return false
		end
		task.wait(math.min(1 + attempt, 6))
	end
	return false
end

function Data.get(player: Player): Profile.Profile?
	local session = sessions[player]
	return if session and not session.closed then session.profile else nil
end

function Data.isPersistent(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and session.persistent
end

--- Salva agora e devolve se foi confirmado. `release` também solta a trava.
function Data.save(player: Player, release: boolean?): boolean
	local session = sessions[player]
	if not session or session.closed then
		return false
	end
	if not session.persistent then
		return true
	end
	while session.saving do
		task.wait(0.1)
	end
	if session.closed then
		return false
	end
	session.saving = true
	if release then
		session.closed = true -- daqui em diante ninguém mais muda este perfil
	end

	local lost, saved = false, false
	for attempt = 1, SAVE_ATTEMPTS do
		local ok, message = pcall(function()
			(store :: DataStore):UpdateAsync(dataName(player), function(record: any): (any, any)
				lost = false
				local lock = record and record.lock
				if lock and lock.server ~= SERVER_ID then
					lost = true
					return nil, nil -- outro servidor assumiu: nunca gravar por cima
				end
				session.profile.lastSeen = os.time()
				local newLock = if release then nil else { server = SERVER_ID, time = os.time() }
				return { data = session.profile, lock = newLock }, { player.UserId }
			end)
		end)
		if ok then
			saved = not lost
			break
		end
		warn(`Falha ao salvar {player.UserId} (tentativa {attempt}): {message}`)
		if attempt < SAVE_ATTEMPTS then
			task.wait(2 ^ (attempt - 1))
		end
	end
	session.saving = false

	if lost and not release and player.Parent == Players then
		session.closed = true
		player:Kick(Texts.get(player.LocaleId, "kick.load"))
	end
	return saved
end

--- Salva pela última vez e solta a trava.
function Data.release(player: Player)
	local session = sessions[player]
	-- Sair do jogo e o servidor fechar pedem isto ao mesmo tempo. Só o primeiro grava, e a sessão
	-- continua na lista até terminar: é ela que segura o servidor aberto.
	if not session or session.releasing then
		return
	end
	session.releasing = true
	Data.save(player, true)
	sessions[player] = nil
	dirty[player] = nil
end

--- Marca que o cliente precisa receber o progresso de novo.
function Data.touch(player: Player)
	dirty[player] = true
end

--- Entrega a lista de quem mudou e zera.
function Data.takeDirty(): { [Player]: boolean }
	local list = dirty
	dirty = {}
	return list
end

function Data.addCoins(player: Player, amount: number)
	local profile = Data.get(player)
	if profile then
		profile.coins += amount
		Data.touch(player)
	end
end

--- Cobra o preço; devolve false se faltar dinheiro.
function Data.spend(player: Player, price: number): boolean
	local profile = Data.get(player)
	if not profile or profile.coins < price then
		return false
	end
	profile.coins -= price
	Data.touch(player)
	return true
end

function Data.income(player: Player): number
	local profile = Data.get(player)
	return if profile then Rules.income(profile.monsters) * (1 + Rules.albumBonus(profile.album)) else 0
end

function Data.start()
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player in table.clone(sessions) do
				task.spawn(Data.save, player)
				task.wait(0.2)
			end
		end
	end)

	game:BindToClose(function()
		for player in table.clone(sessions) do
			task.spawn(Data.release, player)
		end
		while next(sessions) ~= nil do
			task.wait(0.1)
		end
	end)
end

return Data
