--!strict
-- Só existe na versão do robô (test.project.json): atende os pedidos do robô que joga no cliente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local roles = 0
local function onPlayer(player: Player)
	roles += 1
	player:SetAttribute("Papel", roles)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

-- Pedidos do robô: ir a um lugar, ganhar moedas, chamar o Colosso.
local remote = Instance.new("RemoteFunction")
remote.Name = "Robo"
remote.OnServerInvoke = function(player: Player, name: any, value: any): any
	if name == "rope" then
		local angle = (value - 1) * 2 * math.pi / Config.RopeCount
		local character = player.Character
		if character then
			character:PivotTo(CFrame.lookAt(Vector3.new(math.sin(angle), 0, math.cos(angle)) * 25 + Vector3.yAxis * 4, Vector3.yAxis * 4))
		end
	elseif name == "goto" then
		local character = player.Character
		if character then
			character:PivotTo(CFrame.new(value))
		end
	elseif name == "coins" then
		workspace:SetAttribute("TesteMoedas", nil)
		task.wait()
		workspace:SetAttribute("TesteMoedas", value)
	elseif name == "monsters" then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		local pens = (require :: any)(server:WaitForChild("Pens"))
		for _ = 1, 3 do
			pens.add(player, value)
		end
	elseif name == "rage" then
		workspace:SetAttribute("TesteColosso", nil)
		task.wait()
		workspace:SetAttribute("TesteColosso", true)
	end
	return true
end
remote.Parent = ReplicatedStorage
