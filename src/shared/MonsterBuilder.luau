--!strict
-- Monta o modelo de um monstro a partir de MonsterLooks. Serve para o servidor e para o cliente.

local Looks = require(script.Parent.MonsterLooks)

local MonsterBuilder = {}

--- Largura (o maior lado no chão) e altura do monstro na escala 1, sem contar rotações.
function MonsterBuilder.measure(id: string): (number, number)
	local width, height = 1, 1
	for _, piece in Looks[id] do
		width = math.max(width, 2 * math.abs(piece.at.X) + piece.size.X, 2 * math.abs(piece.at.Z) + piece.size.Z)
		height = math.max(height, piece.at.Y + piece.size.Y / 2)
	end
	return width, height
end

--- Cria o modelo com a base (pivô) no chão. A raiz é ancorada e as peças são soldadas nela:
--- para mover o monstro inteiro, basta mudar o CFrame da raiz.
function MonsterBuilder.build(id: string, scale: number, silhouette: boolean?): Model
	local model = Instance.new("Model")
	model.Name = id

	local root = Instance.new("Part")
	root.Name = "Raiz"
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root

	for index, piece in Looks[id] do
		local turn = piece.turn or Vector3.zero
		local offset = CFrame.new(piece.at * scale)
			* CFrame.Angles(0, math.rad(turn.Y), 0)
			* CFrame.Angles(math.rad(turn.X), 0, 0)
			* CFrame.Angles(0, 0, math.rad(turn.Z))

		local part: BasePart
		if piece.shape == "w" then
			part = Instance.new("WedgePart")
		else
			local block = Instance.new("Part")
			if piece.shape == "c" then
				block.Shape = Enum.PartType.Cylinder
			end
			part = block
		end
		part.Name = `Peca{index}`
		part.Size = piece.size * scale
		part.Color = if silhouette then Color3.fromRGB(20, 16, 30) else piece.color
		part.Material = if silhouette then Enum.Material.SmoothPlastic else piece.material or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = false
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.CFrame = offset
		if piece.shape == "e" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end

		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = part
		weld.C0 = offset
		weld.Parent = part
		part.Parent = model
	end

	return model
end

return MonsterBuilder
