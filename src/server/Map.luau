--!strict
-- Monta o mapa inteiro por código: chão, buraco, cordas, cercados e enfeites.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local GROUND_SIZE = 260
local GROUND_DEPTH = 40
local HOLE_DEPTH = 36
local WALL_DISTANCE = 118

local WOOD = Color3.fromRGB(142, 92, 54)
local DARK_WOOD = Color3.fromRGB(104, 64, 38)
local STONE = Color3.fromRGB(120, 112, 138)
local PEN_COLORS = {
	Color3.fromRGB(255, 173, 173),
	Color3.fromRGB(255, 214, 165),
	Color3.fromRGB(253, 240, 150),
	Color3.fromRGB(202, 255, 191),
	Color3.fromRGB(155, 246, 255),
	Color3.fromRGB(160, 196, 255),
	Color3.fromRGB(189, 178, 255),
	Color3.fromRGB(255, 198, 255),
}

local Map = {}

local root = Instance.new("Folder")
root.Name = "Mapa"

local ropesFolder = Instance.new("Folder")
ropesFolder.Name = "Cordas"
ropesFolder.Parent = root

local pensFolder = Instance.new("Folder")
pensFolder.Name = "Cercados"
pensFolder.Parent = root

type PartOptions = { shape: Enum.PartType?, material: Enum.Material?, transparency: number?, collide: boolean? }

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, options: PartOptions?): Part
	local o: PartOptions = options or {}
	local new = Instance.new("Part")
	new.Name = name
	new.Anchored = true
	new.Size = size
	new.CFrame = cframe
	new.Color = color
	new.Material = o.material or Enum.Material.SmoothPlastic
	new.Transparency = o.transparency or 0
	new.CanCollide = o.collide ~= false
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	if o.shape then
		new.Shape = o.shape
	end
	new.Parent = parent
	return new
end

local function ball(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3)
	local new = part(parent, name, size, CFrame.new(position), color, { collide = false })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = new
end

-- Direção no chão a partir do centro. Ângulo 0 aponta para o ponto de início (+Z).
local function direction(angle: number): Vector3
	return Vector3.new(math.sin(angle), 0, math.cos(angle))
end

local function ropeAngle(index: number): number
	return (index - 1) * 2 * math.pi / Config.RopeCount
end

-- Metade de um passo de lado, para o caminho do início ficar livre.
local function penAngle(index: number): number
	return (index - 0.5) * 2 * math.pi / Config.MaxPlayers
end

--- Centro do cercado, com a frente (-Z) virada para o buraco.
function Map.penCFrame(index: number): CFrame
	local position = direction(penAngle(index)) * Config.PenRadius
	return CFrame.lookAt(position, Vector3.zero)
end

--- Lugar em que o monstro sobe, na superfície, virado para quem puxa.
function Map.risePoint(rope: number): CFrame
	local dir = direction(ropeAngle(rope))
	return CFrame.lookAt(dir * (Config.HoleRadius - 5), dir * Config.RopeRadius)
end

-- O terreno pronto fica mais alto que o pedido em FillBlock, então a altura é medida.
local groundOnly = RaycastParams.new()
groundOnly.FilterType = Enum.RaycastFilterType.Include
groundOnly.FilterDescendantsInstances = { workspace.Terrain }
local function groundHeight(at: Vector3): number
	local result = workspace:Raycast(Vector3.new(at.X, 12, at.Z), Vector3.new(0, -14, 0), groundOnly)
	return if result then result.Position.Y else 0
end

--- Lugar de quem puxa; `slot` vai de 1 a MaxPullersPerRope e `height` conta a partir do chão.
function Map.pullerCFrame(rope: number, slot: number, height: number): CFrame
	local angle = ropeAngle(rope)
	local dir = direction(angle)
	local side = Vector3.new(dir.Z, 0, -dir.X)
	local step = math.floor(slot / 2) * 3.5 * (if slot % 2 == 0 then 1 else -1)
	local place = dir * Config.RopeRadius + side * step
	local up = Vector3.yAxis * (groundHeight(place) + height)
	return CFrame.lookAt(place + up, up)
end

local function buildGround()
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(104, 196, 84))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(196, 148, 98))
	terrain:FillBlock(
		CFrame.new(0, -GROUND_DEPTH / 2, 0),
		Vector3.new(GROUND_SIZE, GROUND_DEPTH, GROUND_SIZE),
		Enum.Material.Grass
	)
	-- Caminhos do buraco até cada cercado e até o início.
	local function path(angle: number, from: number, to: number)
		local dir = direction(angle)
		terrain:FillBlock(
			CFrame.lookAt(dir * (from + to) / 2 - Vector3.yAxis * 2, dir * 500 - Vector3.yAxis * 2),
			Vector3.new(9, 4, to - from),
			Enum.Material.Ground
		)
	end
	for index = 1, Config.MaxPlayers do
		path(penAngle(index), Config.HoleRadius, Config.PenRadius - Config.PenSize / 2)
	end
	path(0, Config.HoleRadius, Config.SpawnPosition.Z)
	terrain:FillCylinder(CFrame.new(0, -2, 0), 4, Config.RopeRadius + 6, Enum.Material.Ground)
	terrain:FillCylinder(CFrame.new(0, -HOLE_DEPTH / 2 + 4, 0), HOLE_DEPTH + 8, Config.HoleRadius, Enum.Material.Air)

	-- Morros em volta, atrás das paredes invisíveis.
	local random = Random.new(7)
	for index = 1, 26 do
		local radius = random:NextNumber(16, 30)
		terrain:FillBall(
			direction(index * 2 * math.pi / 26) * (WALL_DISTANCE + 26) - Vector3.yAxis * radius * 0.35,
			radius,
			Enum.Material.Grass
		)
	end
end

local function buildHole()
	local folder = Instance.new("Folder")
	folder.Name = "Buraco"
	folder.Parent = root

	local random = Random.new(3)
	local count = 28
	for index = 1, count do
		local angle = index * 2 * math.pi / count
		local dir = direction(angle)
		part(
			folder,
			"Pedra",
			Vector3.new(3.9, random:NextNumber(1.4, 2.4), random:NextNumber(2.4, 3.4)),
			CFrame.lookAt(dir * (Config.HoleRadius + 1), Vector3.zero) * CFrame.Angles(0, random:NextNumber(-0.2, 0.2), 0),
			STONE:Lerp(Color3.fromRGB(86, 78, 110), random:NextNumber()),
			{ material = Enum.Material.Slate }
		)
	end

	local glow = part(
		folder,
		"Brilho",
		Vector3.new(1, Config.HoleRadius * 2.4, Config.HoleRadius * 2.4),
		CFrame.new(0, -HOLE_DEPTH + 1, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(150, 60, 255),
		{ material = Enum.Material.Neon, shape = Enum.PartType.Cylinder }
	)
	local light = Instance.new("PointLight")
	light.Color = glow.Color
	light.Range = 40
	light.Brightness = 3
	light.Parent = glow

	-- O cliente pendura aqui o título e a fúria do buraco.
	part(folder, "Placar", Vector3.one, CFrame.new(0, 24, 0), WOOD, { transparency = 1, collide = false })
end

local function buildRope(index: number)
	local dir = direction(ropeAngle(index))
	local facing = CFrame.lookAt(dir * 18.5, Vector3.zero)
	for _, side in { -1, 1 } do
		part(
			ropesFolder,
			"Poste",
			Vector3.new(0.7, 4, 0.7),
			facing * CFrame.new(side * 1.6, 1.9, 0),
			DARK_WOOD,
			{ material = Enum.Material.Wood }
		)
	end
	part(ropesFolder, "Trave", Vector3.new(4.4, 0.6, 0.6), facing * CFrame.new(0, 3.9, 0), WOOD, { material = Enum.Material.Wood })

	local handle = part(
		ropesFolder,
		`Corda{index}`,
		Vector3.new(1.2, 1.2, 1.2),
		facing * CFrame.new(0, 3, 0.6),
		Color3.fromRGB(235, 200, 130),
		{ material = Enum.Material.Fabric, collide = false }
	)
	handle:SetAttribute("Numero", index)
	handle:SetAttribute("Dono", 0)
	handle:SetAttribute("Time", 0)

	-- A corda em si: do nó até a beira e daí para o fundo.
	local points = {
		handle.Position,
		dir * Config.HoleRadius + Vector3.yAxis * 2.2,
		dir * (Config.HoleRadius - 5) - Vector3.yAxis * (HOLE_DEPTH - 6),
	}
	local previous: Attachment? = nil
	for _, position in points do
		local attachment = Instance.new("Attachment")
		attachment.Parent = handle
		attachment.WorldPosition = position
		if previous then
			local beam = Instance.new("Beam")
			beam.Attachment0 = previous
			beam.Attachment1 = attachment
			beam.Width0 = 0.45
			beam.Width1 = 0.45
			beam.FaceCamera = true
			beam.LightInfluence = 1
			beam.Color = ColorSequence.new(Color3.fromRGB(214, 170, 100))
			beam.Transparency = NumberSequence.new(0)
			beam.Parent = handle
		end
		previous = attachment
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Pegar"
	prompt.ActionText = "Pull"
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Parent = handle
end

local function buildPen(index: number)
	local center = Map.penCFrame(index)
	local size = Config.PenSize
	local folder = Instance.new("Folder")
	folder.Name = `Cercado{index}`
	folder.Parent = pensFolder

	part(folder, "Piso", Vector3.new(size, 1, size), center * CFrame.new(0, -0.2, 0), PEN_COLORS[(index - 1) % #PEN_COLORS + 1])

	-- Cerca: fundo e lados inteiros, frente com uma entrada de 10.
	local half = size / 2
	local sideLength = (size - 10) / 2
	local runs = {
		{ at = CFrame.new(0, 0, half), length = size },
		{ at = CFrame.new(-half, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), length = size },
		{ at = CFrame.new(half, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), length = size },
		{ at = CFrame.new(-half + sideLength / 2, 0, -half), length = sideLength },
		{ at = CFrame.new(half - sideLength / 2, 0, -half), length = sideLength },
	}
	for _, run in runs do
		for _, height in { 1.5, 2.9 } do
			part(folder, "Tabua", Vector3.new(run.length, 0.6, 0.35), center * run.at * CFrame.new(0, height, 0), WOOD, {
				material = Enum.Material.WoodPlanks,
			})
		end
		local posts = math.max(2, math.round(run.length / 6) + 1)
		for post = 0, posts - 1 do
			local x = -run.length / 2 + run.length * post / (posts - 1)
			part(folder, "Estaca", Vector3.new(0.7, 4, 0.7), center * run.at * CFrame.new(x, 1.9, 0), DARK_WOOD, {
				material = Enum.Material.Wood,
			})
		end
	end

	-- O cliente pendura aqui o nome do dono.
	local sign = part(folder, "Placa", Vector3.one, center * CFrame.new(0, 11, -half), WOOD, { transparency = 1, collide = false })
	sign:SetAttribute("Dono", "")
end

local function buildScenery()
	local folder = Instance.new("Folder")
	folder.Name = "Enfeites"
	folder.Parent = root

	local random = Random.new(11)
	local greens = { Color3.fromRGB(86, 186, 88), Color3.fromRGB(62, 160, 92), Color3.fromRGB(122, 204, 96) }
	for index = 1, Config.MaxPlayers do
		-- Uma árvore de cada lado do espaço entre dois cercados.
		local angle = penAngle(index) + math.pi / Config.MaxPlayers
		for _, distance in { 74, 104 } do
			local base = direction(angle + random:NextNumber(-0.05, 0.05)) * distance
			local height = random:NextNumber(7, 11)
			part(
				folder,
				"Tronco",
				Vector3.new(height, 1.8, 1.8),
				CFrame.new(base + Vector3.yAxis * height / 2) * CFrame.Angles(0, 0, math.pi / 2),
				DARK_WOOD,
				{ material = Enum.Material.Wood, shape = Enum.PartType.Cylinder }
			)
			local green = greens[random:NextInteger(1, #greens)]
			ball(folder, "Copa", Vector3.new(10, 8, 10), base + Vector3.yAxis * (height + 1), green)
			ball(folder, "Copa", Vector3.new(7, 6, 7), base + Vector3.new(1.5, height + 5, 1), green:Lerp(Color3.new(1, 1, 1), 0.15))
		end
	end

	for index = 0, 3 do
		local turn = CFrame.Angles(0, index * math.pi / 2, 0)
		local wall = part(
			folder,
			"Limite",
			Vector3.new(WALL_DISTANCE * 2 + 4, 120, 2),
			turn * CFrame.new(0, 40, WALL_DISTANCE),
			WOOD,
			{ transparency = 1 }
		)
		wall.CanQuery = false
	end
end

local function buildSpawn()
	local pad = Instance.new("SpawnLocation")
	pad.Name = "Inicio"
	pad.Anchored = true
	pad.Size = Vector3.new(14, 1, 14)
	pad.CFrame = CFrame.lookAt(Vector3.new(Config.SpawnPosition.X, -0.2, Config.SpawnPosition.Z), Vector3.new(0, -0.2, 0))
	pad.Color = Color3.fromRGB(255, 214, 92)
	pad.Material = Enum.Material.SmoothPlastic
	pad.TopSurface = Enum.SurfaceType.Smooth
	pad.Neutral = true
	pad.Duration = 0
	pad.Parent = root
end

--- Peça da corda, com o ProximityPrompt e os atributos que o cliente lê.
function Map.rope(index: number): BasePart
	return (ropesFolder:FindFirstChild(`Corda{index}`) :: any) :: BasePart
end

function Map.penSign(index: number): BasePart
	return ((pensFolder :: any)[`Cercado{index}`].Placa) :: BasePart
end

function Map.build()
	buildGround()
	buildHole()
	for index = 1, Config.RopeCount do
		buildRope(index)
	end
	for index = 1, Config.MaxPlayers do
		buildPen(index)
	end
	buildScenery()
	buildSpawn()
	root.Parent = workspace
end

return Map
