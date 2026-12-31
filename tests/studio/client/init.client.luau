--!strict
-- O robô: joga pelo mesmo caminho de uma pessoa (ProximityPrompt e os mesmos RemoteEvents)
-- e escreve na Saída "ROBO ok" ou "ROBO FALHOU" para cada passo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monsters = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monsters"))
local Rules = require(ReplicatedStorage.Shared.Rules)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local robot = ReplicatedStorage:WaitForChild("Robo") :: RemoteFunction
local tap = remotes:WaitForChild("Tap") :: RemoteEvent
local action = remotes:WaitForChild("Action") :: RemoteEvent
local panels: any = (require :: any)(player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Panels"))

local pose: any = (require :: any)(player.PlayerScripts.Client:WaitForChild("Pose"))

-- Distância máxima entre o meio da mão e o alvo. Medido: 0,43 com a pose boa e 0,75 com a corda solta no ar.
local HAND_REACH = 0.55

local state: any = nil
local notices: { [string]: number } = {}
local hits: { [string]: number } = {}
local failures = 0;
(remotes:WaitForChild("Hit") :: RemoteEvent).OnClientEvent:Connect(function(kind)
	hits[kind] = (hits[kind] or 0) + 1
end);
(remotes:WaitForChild("State") :: RemoteEvent).OnClientEvent:Connect(function(new)
	state = new
end);
(remotes:WaitForChild("Notice") :: RemoteEvent).OnClientEvent:Connect(function(key)
	notices[key] = (notices[key] or 0) + 1
end)

local function check(name: string, ok: any, detail: any?)
	if ok then
		print(`ROBO ok: {name}`)
	else
		failures += 1
		warn(`ROBO FALHOU: {name} ({detail})`)
	end
end

local function waitFor(seconds: number, condition: () -> any): boolean
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		if condition() then
			return true
		end
		task.wait(0.05)
	end
	return false
end

-- Altura do chão embaixo de um ponto.
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
local function floorAt(point: Vector3): number
	local floor = workspace:Raycast(point + Vector3.yAxis * 12, -Vector3.yAxis * 20, terrainOnly)
	return if floor then floor.Position.Y else -math.huge
end

-- Toca cada som do jogo e confere se o arquivo da Roblox carregou.
local function checkSounds()
	local ui: any = (require :: any)(player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Ui"))
	for _, name in { "click", "tap", "coin", "win", "lose", "warn", "strike", "giant" } do
		ui.sound(name)
		local sound = game:GetService("SoundService"):WaitForChild(name) :: Sound
		local loaded = waitFor(8, function()
			return sound.IsLoaded and sound.TimeLength > 0
		end)
		check(`som {name} carregou`, loaded, sound.SoundId)
		print(`ROBO nota: {name} = {sound.SoundId}, {string.format("%.2f", sound.TimeLength)} s`)
	end
end

local function ropePart(index: number): Instance
	return workspace:WaitForChild("Mapa"):WaitForChild("Cordas"):WaitForChild(`Corda{index}`)
end

local function press(index: number)
	local prompt = ropePart(index):WaitForChild("Pegar") :: ProximityPrompt
	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
end

local function grab(index: number): boolean
	robot:InvokeServer("rope", index)
	task.wait(0.6)
	press(index)
	return waitFor(3, function()
		return player:GetAttribute("Corda") == index
	end)
end

local function tapUntilDone(): boolean
	-- Como uma pessoa atenta: para quando o monstro se debate e volta quando ele cansa
	return waitFor(30, function()
		local index = player:GetAttribute("Corda")
		if index == nil then
			return true
		end
		if ropePart(index):GetAttribute("Fase") ~= "fight" then
			tap:FireServer()
			task.wait(0.08)
		end
		return false
	end)
end

-- A maior distância entre uma mão e o ponto da corda que ela segura; nil no boneco, que não tem mãos.
local function handGap(character: Model): number?
	local worst: number? = nil
	for _, control in character:GetDescendants() do
		if control:IsA("IKControl") and control.EndEffector and control.Target then
			local hand = (control.EndEffector :: any).Position
			local gap = (hand - (control.Target :: Attachment).WorldPosition).Magnitude
			worst = math.max(worst or 0, gap)
		end
	end
	return worst
end

-- Quantas peças da pose sobraram no personagem.
local function poseLeft(character: Model): number
	local left = 0
	for _, item in character:GetDescendants() do
		if item:IsA("IKControl") or item.Name == "MaoNaCorda" or item.Name == "CordaNaMao" then
			left += 1
		end
	end
	return left
end

local function countShown(): number
	local folder = workspace:FindFirstChild("Monstros")
	return if folder then #folder:GetChildren() else 0
end

-- Mostra cada janela por um tempo, para as capturas de tela.
local function showPanels(seconds: number)
	for _, name in { "today", "strength", "pen", "album", "shop" } do
		print(`ROBO janela: {name}`)
		panels.open(name)
		task.wait(seconds)
	end
	panels.close()
end

-- Mira a câmera num ponto por um tempo, para as capturas de tela.
local function photo(name: string, from: Vector3, at: Vector3, seconds: number)
	print(`ROBO foto: {name}`)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(from, at)
	task.wait(seconds)
	camera.CameraType = Enum.CameraType.Custom
end

local function catchOne(rope: number, label: string): boolean
	for attempt = 1, 4 do
		if not grab(rope) then
			check(`{label}: pegou a corda`, false, `tentativa {attempt}`)
			return false
		end
		local before = notices["notice.caught"] or 0
		tapUntilDone()
		task.wait(0.5)
		if (notices["notice.caught"] or 0) > before then
			return true
		end
		task.wait(1.6)
	end
	return false
end

local function solo()
	-- Pedidos inválidos: nada pode mudar nem quebrar
	action:FireServer("sell", "colosso")
	action:FireServer("sell", 0 / 0)
	action:FireServer("sell", { id = "sapo" })
	action:FireServer({}, nil)
	action:FireServer("strength")
	tap:FireServer("lixo", 1e300)
	task.wait(0.6)
	check("pedidos inválidos não dão nada", state.coins == 0 and state.strength == 1 and #state.monsters == 0, state.coins)

	checkSounds()

	-- Longe da corda
	robot:InvokeServer("goto", Vector3.new(0, 4, 60))
	task.wait(0.5)
	press(1)
	task.wait(0.6)
	check("de longe não pega a corda", player:GetAttribute("Corda") == nil)

	-- Puxar como iniciante
	check("pegou a corda", grab(1))
	local root = (player.Character :: Model).PrimaryPart :: BasePart
	check("ficou parado", root.Anchored)
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	local sunk = floorAt(root.Position) - (root.Position.Y - root.Size.Y / 2 - legs)
	check("pés no chão ao puxar", math.abs(sunk) < 0.3, sunk)
	print(`ROBO nota: avatar {humanoid.RigType.Name}, pernas {string.format("%.2f", legs)}, enterrado {string.format("%.2f", sunk)}`)
	check("vulto apareceu", workspace:FindFirstChild("Vulto") ~= nil)
	check("vulto não revela o nome", workspace:FindFirstChild("Vulto") ~= nil and Monsters.ById[(workspace:FindFirstChild("Vulto") :: Instance).Name] == nil)
	check("pose: entrou ao pegar a corda", waitFor(1, function()
		return pose.active(player)
	end))
	if humanoid.RigType == Enum.HumanoidRigType.R15 then
		task.wait(0.4) -- tempo de os braços chegarem
		local gap = handGap(player.Character :: Model)
		check("pose: mãos na corda", gap ~= nil and gap < HAND_REACH, gap)
		print(`ROBO nota: mãos a {if gap then string.format("%.2f", gap) else "?"} da corda`)
	else
		print("ROBO nota: boneco sem mãos, a distância até a corda não foi conferida")
	end
	print("ROBO foto: puxando")
	for _ = 1, 3 do
		tap:FireServer()
		task.wait(0.1)
	end
	check("dica some ao puxar", (player :: any).PlayerGui.Jogo.Dica.Text == "")
	task.wait(4)
	check("ainda segura a corda", player:GetAttribute("Corda") == 1)
	action:FireServer("release")
	check("soltou a corda", waitFor(2, function()
		return player:GetAttribute("Corda") == nil and not root.Anchored
	end))
	check("pose: some ao soltar", waitFor(1, function()
		return not pose.active(player) and poseLeft(player.Character :: Model) == 0
	end), poseLeft(player.Character :: Model))
	task.wait(0.5)
	local lower = (player.Character :: Model):FindFirstChild("LowerTorso") :: BasePart?
	if lower then
		check("pose: corpo volta a ficar reto", lower.CFrame.UpVector.Y > 0.95, lower.CFrame.UpVector.Y)
	end
	check("soltar não paga", state.coins == 0, state.coins)
	task.wait(1.6)

	check("iniciante pegou um monstro", catchOne(1, "iniciante"))
	check("monstro foi para a lista", #state.monsters >= 1, #state.monsters)
	check("monstro aparece no cercado", countShown() == #state.monsters, countShown())
	check("entrou no álbum", next(state.album) ~= nil)
	check("ganhou moedas", state.coins > 0, state.coins)
	local earlier = state.coins
	task.wait(2.5)
	check("cercado rende moedas", state.coins > earlier, state.coins - earlier)

	-- Vender
	-- Mascote
	local id = state.monsters[1]
	action:FireServer("pet", "colosso")
	action:FireServer("pet", id)
	check("mascote escolhido", waitFor(2, function()
		return state.pet == id
	end), state.pet)
	check("mascote aparece", waitFor(2, function()
		local folder = workspace:FindFirstChild("Mascotes")
		return folder and #folder:GetChildren() == 1
	end))
	task.wait(1)
	local pet = (workspace:FindFirstChild("Mascotes") :: Instance):GetChildren()[1] :: Model
	local distance = ((pet:GetPivot().Position - (player.Character :: Model):GetPivot().Position) * Vector3.new(1, 0, 1)).Magnitude
	check("mascote está perto do dono", distance < 8, distance)
	local feet = pet:GetPivot().Position
	local below = floorAt(feet) - feet.Y
	check("mascote não afunda no chão", below > -math.huge and below < 0.1, below)

	-- Presente do dia, só uma vez
	local gifts = state.coins
	action:FireServer("gift")
	check("presente chegou", waitFor(2, function()
		return state.streak == 1 and state.coins >= gifts + 80
	end), state.coins - gifts)
	action:FireServer("gift")
	task.wait(0.5)
	check("presente não repete", notices["notice.gift"] == 1, notices["notice.gift"])

	local count, coins = #state.monsters, state.coins
	action:FireServer("sell", id)
	check("vendeu", waitFor(2, function()
		return #state.monsters == count - 1
	end))
	task.wait(0.4)
	check("venda pagou", state.coins >= coins + Rules.sellPrice(Monsters.ById[id]), state.coins - coins)
	check("mascote vendido deixa de seguir", state.pet == "" or table.find(state.monsters, state.pet) ~= nil, state.pet)
	check("saiu do cercado", countShown() == #state.monsters, countShown())

	-- Força e vagas
	robot:InvokeServer("coins", 200000)
	task.wait(0.5)
	local price = Rules.strengthCost(state.strength) :: number
	coins = state.coins
	action:FireServer("strength")
	check("comprou força", waitFor(2, function()
		return state.strength == 2
	end))
	check("força cobrou o preço", math.abs(coins - price - state.coins) < 20, coins - state.coins)
	-- Quem criou os passes já é dono deles no Roblox: as 6 vagas podem vir desde o começo
	local capacity = Rules.capacity(0, false)
	local penSlots = if player:GetAttribute("PasseCercado") then 6 else 0
	check("vagas do começo", state.capacity == capacity + penSlots, state.capacity)
	action:FireServer("slot")
	check("comprou vaga", waitFor(2, function()
		return state.capacity == capacity + 1 + penSlots
	end))
	for _ = 1, 16 do
		action:FireServer("strength")
		task.wait(0.2)
	end
	check("subiu de nível várias vezes", state.strength >= 15, state.strength)

	-- Loja no modo de teste
	action:FireServer("test", "DoubleStrengthPass")
	action:FireServer("test", "BigPenPass")
	action:FireServer("test", "ServerBoostProduct")
	action:FireServer("test", "Colosso")
	check("passe de força", waitFor(2, function()
		return player:GetAttribute("PasseForca") == true
	end))
	check("passe de cercado deu 6 vagas", waitFor(2, function()
		return state.capacity == capacity + 1 + 6
	end), state.capacity)
	check("bônus do servidor", waitFor(2, function()
		return (workspace:GetAttribute("BoostAte") :: number) > workspace:GetServerTimeNow() + 290
	end))

	for round = 1, 3 do
		task.wait(1.6)
		-- Nem o mais forte pula a luta: antes dela, a puxada para perto do topo
		local rope = ropePart(round + 1)
		local fought, top = false, 0
		local climbing = rope:GetAttributeChangedSignal("Progresso"):Connect(function()
			if not fought then
				top = math.max(top, tonumber(rope:GetAttribute("Progresso")) or 0)
			end
		end)
		local fighting = rope:GetAttributeChangedSignal("Fase"):Connect(function()
			fought = fought or rope:GetAttribute("Fase") == "strike"
		end)
		check(`pegou mais um ({round})`, catchOne(round + 1, "forte"))
		climbing:Disconnect()
		fighting:Disconnect()
		check(`ele se debateu antes de sair ({round})`, fought and top <= 0.76, top)
		print(`ROBO nota: nível {state.strength}, {rope:GetAttribute("Peso")} kg, subiu até {top} antes da luta`)
	end
	-- Golpe certo de propósito: espera ele cansar sem puxar antes (forte demais, sobe antes da luta)
	task.wait(1.6)
	if grab(6) then
		waitFor(8, function()
			return ropePart(6):GetAttribute("Fase") == "strike"
		end)
		tap:FireServer()
		check("acertou golpes", waitFor(2, function()
			return hits.perfect ~= nil
		end), hits.perfect)
		action:FireServer("release")
		waitFor(2, function()
			return player:GetAttribute("Corda") == nil
		end)
	end
	-- Puxar enquanto ele se debate tem de escorregar
	task.wait(1.6)
	if grab(5) then
		waitFor(6, function()
			return ropePart(5):GetAttribute("Fase") == "fight"
		end)
		waitFor(1.5, function()
			tap:FireServer()
			task.wait(0.1)
			return hits.slip ~= nil
		end)
		check("escorregou ao puxar na hora errada", hits.slip ~= nil)
		action:FireServer("release")
		waitFor(2, function()
			return player:GetAttribute("Corda") == nil
		end)
	end

	-- Fusão: a ajuda de teste dá três sapos
	robot:InvokeServer("monsters", "sapo")
	task.wait(0.5)
	action:FireServer("fuse", "sapo")
	check("fundiu em dourado", waitFor(2, function()
		return table.find(state.monsters, "sapo+") ~= nil
	end), table.concat(state.monsters, ","))
	check("dourado no álbum", state.album["sapo+"] == true)
	action:FireServer("pet", "sapo+")
	waitFor(2, function()
		return state.pet == "sapo+"
	end)
	local walker = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	check("mascote dá velocidade", walker.WalkSpeed > 18.5, walker.WalkSpeed)
	showPanels(5)

	local monster = (workspace:FindFirstChild("Monstros") :: Instance):GetChildren()[1] :: Model
	local center = monster:GetPivot().Position
	photo("cercado", center * 0.6 + Vector3.yAxis * 16, center, 6)

	-- Colosso
	robot:InvokeServer("rage")
	task.wait(1.6)
	check("fúria cheia", workspace:GetAttribute("Furia") == 60, workspace:GetAttribute("Furia"))
	check("pegou a corda do Colosso", grab(1))
	check("o peso é o do Colosso", ropePart(1):GetAttribute("Peso") == 4000, ropePart(1):GetAttribute("Peso"))
	action:FireServer("release")
	check("Colosso saiu", waitFor(3, function()
		return workspace:FindFirstChild("Colosso") ~= nil
	end))
	check("fúria zerou", workspace:GetAttribute("Furia") == 0)
	local model = workspace:FindFirstChild("Colosso") :: Model
	-- Parado, ele tem de pegar; o jogador volta ao início sem perder nada
	local owned = #state.monsters
	check("Colosso pegou quem ficou parado", waitFor(20, function()
		return notices["notice.giantCaughtYou"] ~= nil
	end))
	task.wait(0.5)
	local character = player.Character :: Model
	check("voltou ao início", (character:GetPivot().Position - Vector3.new(0, 4, 44)).Magnitude < 14, character:GetPivot().Position)
	check("não perdeu monstros", #state.monsters == owned)
	check("Colosso foi embora", waitFor(10, function()
		return model.Parent == nil
	end))

	-- Segunda vez: fugindo, tem de sobreviver e ganhar o prêmio
	robot:InvokeServer("rage")
	task.wait(1.6)
	grab(1)
	action:FireServer("release")
	waitFor(3, function()
		return workspace:FindFirstChild("Colosso") ~= nil
	end)
	local angle = 0
	robot:InvokeServer("goto", Vector3.new(0, 6, 52))
	photo("colosso", Vector3.new(14, 14, 58), Vector3.new(0, 10, 0), 2.5)
	coins = state.coins
	local survived = false
	for _ = 1, 500 do
		if notices["notice.giantSurvived"] then
			survived = true
			break
		end
		coins = state.coins -- o último valor antes do prêmio
		-- Quando ele chega perto, corre para o lado oposto (acima do chão, para não nascer enterrado)
		local giant = workspace:FindFirstChild("Colosso")
		local position = giant and giant:GetAttribute("Alvo") or Vector3.zero
		local here = (player.Character :: Model):GetPivot().Position
		if ((here - position) * Vector3.new(1, 0, 1)).Magnitude < 30 then
			angle = math.atan2(-position.X, -position.Z)
			robot:InvokeServer("goto", Vector3.new(math.sin(angle) * 55, 6, math.cos(angle) * 55))
		end
		task.wait(0.1)
	end
	local fled = (player.Character :: Model):GetPivot().Position
	check("sobreviveu ao Colosso", survived, `pego {notices["notice.giantCaughtYou"]}x, em {fled}`)
	task.wait(0.5)
	-- Mais do que o cercado rende nesse meio segundo: só passa se o prêmio entrou
	check("prêmio de quem escapou", survived and state.coins - coins >= 100 + state.income * 3, state.coins - coins)

	-- Cair no buraco
	robot:InvokeServer("goto", Vector3.new(0, 2, 0))
	check("quem cai volta ao início", waitFor(8, function()
		local pivot = (player.Character :: Model):GetPivot().Position
		return pivot.Y > -5 and math.abs(pivot.Z - 44) < 12
	end))
end

-- Dois jogadores: o papel 1 pega a corda, o papel 2 ajuda.
local function duo(role: number)
	if role == 1 then
		check("dupla: dono pegou a corda", grab(2))
		check("dupla: ajudante entrou", waitFor(12, function()
			return ropePart(2):GetAttribute("Time") == 2
		end))
		-- Só recebe quem deu ao menos um puxão: o ajudante puxa primeiro
		check("dupla: puxão do ajudante conta", waitFor(8, function()
			return (ropePart(2):GetAttribute("Progresso") or 0) > 0
		end))
		tapUntilDone()
		task.wait(1)
		check("dupla: dono ficou com o monstro", #state.monsters == 1, #state.monsters)
	else
		waitFor(20, function()
			return (ropePart(2):GetAttribute("Dono") or 0) ~= 0
		end)
		check("dupla: ajudante pegou a corda", grab(2))
		tapUntilDone()
		task.wait(1)
		check("dupla: ajudante recebeu", notices["notice.helped"] == 1 or notices["notice.escaped"] == 1)
		check("dupla: ajudante não ficou com o monstro", #state.monsters == 0, #state.monsters)
	end
	local signs = 0
	for _, pen in (workspace :: any).Mapa.Cercados:GetChildren() do
		if pen.Placa:GetAttribute("Dono") ~= "" then
			signs += 1
		end
	end
	check("dupla: dois cercados com dono", signs == 2, signs)
end

check("recebeu o progresso", waitFor(30, function()
	return state ~= nil
end))
check("personagem nasceu", waitFor(20, function()
	return player.Character and player.Character.PrimaryPart
end))
task.wait(4)
local ok, message = pcall(function()
	if player.UserId < 0 then -- "Servidor e clientes": espera a outra janela abrir
		check("dupla: chegou a segunda pessoa", waitFor(180, function()
			return #Players:GetPlayers() > 1
		end))
		task.wait(5)
		duo(player:GetAttribute("Papel") :: number)
	else
		solo()
	end
end)
check("robô terminou sem erro", ok, message)
print(`ROBO FIM: {failures} falhas`)
