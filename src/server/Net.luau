--!strict
-- Conversa com os clientes. O cliente só manda toques e pedidos; quem decide é o servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

Net.Tap = event("Tap") -- cliente: um puxão
Net.Action = event("Action") -- cliente: (nome, argumento)
Net.State = event("State") -- servidor: o progresso do próprio jogador
Net.Notice = event("Notice") -- servidor: (chave do texto, valores)
Net.Hit = event("Hit") -- servidor: ("perfect" | "slip", golpes certos seguidos)
Net.Reveal = event("Reveal") -- servidor: (id do monstro, número da corda)
folder.Parent = ReplicatedStorage

--- Manda um aviso. Um valor "name.sapo" é traduzido no cliente.
function Net.notice(player: Player, key: string, ...: any)
	Net.Notice:FireClient(player, key, { ... })
end

function Net.noticeAll(key: string, ...: any)
	Net.Notice:FireAllClients(key, { ... })
end

--- Limite de pedidos por jogador: `burst` de uma vez, `perSecond` em média.
function Net.limiter(burst: number, perSecond: number): (Player) -> boolean
	local buckets: { [Player]: { tokens: number, last: number } } = {}
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
	return function(player: Player): boolean
		local now = os.clock()
		local bucket = buckets[player]
		if not bucket then
			bucket = { tokens = burst, last = now }
			buckets[player] = bucket
		end
		bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * perSecond)
		bucket.last = now
		if bucket.tokens < 1 then
			return false
		end
		bucket.tokens -= 1
		return true
	end
end

return Net
