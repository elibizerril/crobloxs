--!strict
-- Aparência de cada monstro, em peças simples. Frente = -Z, chão = y 0, medidas em studs.
-- Cada peça: { forma, cor, tamanho, posição, rotação em graus?, material? }
-- Formas: "b" bloco, "e" elipse, "c" cilindro deitado no eixo X, "w" cunha.

export type Piece = { shape: string, color: Color3, size: Vector3, at: Vector3, turn: Vector3?, material: Enum.Material? }

local v = Vector3.new
local function rgb(hex: string): Color3
	return Color3.fromHex(hex)
end

local WHITE, BLACK, NEON = rgb("ffffff"), rgb("15131c"), Enum.Material.Neon

local function p(shape: string, color: Color3, size: Vector3, at: Vector3, turn: Vector3?, material: Enum.Material?): Piece
	return { shape = shape, color = color, size = size, at = at, turn = turn, material = material }
end

-- Dois olhos espelhados, com pupila. `look` desloca a pupila para dar expressão.
local function eyes(list: { Piece }, x: number, y: number, z: number, size: number, white: Color3?, pupil: Color3?, look: number?)
	for _, side in { -1, 1 } do
		table.insert(list, p("e", white or WHITE, v(size, size, size * 0.7), v(x * side, y, z)))
		table.insert(
			list,
			p("e", pupil or BLACK, v(size * 0.5, size * 0.55, size * 0.4), v(x * side, y + (look or 0), z - size * 0.26))
		)
	end
end

-- A mesma peça dos dois lados.
local function pair(list: { Piece }, shape: string, color: Color3, size: Vector3, at: Vector3, turn: Vector3?, material: Enum.Material?)
	local t = turn or Vector3.zero
	table.insert(list, p(shape, color, size, at, t, material))
	table.insert(list, p(shape, color, size, v(-at.X, at.Y, at.Z), v(t.X, -t.Y, -t.Z), material))
end

local Looks: { [string]: { Piece } } = {}

do -- Sapo de Meia
	local green, belly = rgb("58c94a"), rgb("d9f5a5")
	local m = {
		p("e", green, v(4, 2.8, 3.6), v(0, 1.9, 0)),
		p("e", belly, v(3, 2, 1.6), v(0, 1.5, -1.2)),
		p("e", rgb("2c7d2a"), v(2.4, 0.25, 0.5), v(0, 2, -1.75)),
	}
	pair(m, "e", green, v(1.4, 1.4, 1.4), v(1, 3.3, -0.7))
	eyes(m, 1, 3.45, -1.15, 0.95)
	pair(m, "e", green, v(1.5, 1.5, 2.2), v(1.9, 1, 0.5))
	pair(m, "b", rgb("ff5d73"), v(1, 1.1, 1.4), v(1.9, 0.55, -0.7))
	pair(m, "b", WHITE, v(1.06, 0.3, 1.46), v(1.9, 0.8, -0.7))
	Looks.sapo = m
end

do -- Slime Gripado
	local blue = rgb("5ad1f2")
	local m = {
		p("e", blue, v(4.2, 3.4, 4), v(0, 1.6, 0)),
		p("e", rgb("35aede"), v(5, 0.8, 4.8), v(0, 0.35, 0)),
		p("e", rgb("ff6b6b"), v(0.9, 0.8, 0.8), v(0, 1.9, -2)),
		p("e", rgb("a8f06a"), v(0.35, 1.1, 0.35), v(0.25, 1.3, -2.05)),
		p("e", rgb("1e6d92"), v(1, 0.3, 0.3), v(-0.2, 1.05, -1.92)),
		p("c", rgb("ffd84d"), v(3.7, 0.5, 0.5), v(0, 3.05, 0)),
	}
	eyes(m, 0.85, 2.45, -1.55, 0.9, WHITE, BLACK, -0.12)
	pair(m, "e", rgb("e8413c"), v(0.7, 1.1, 1.1), v(1.95, 2.8, 0))
	Looks.slime = m
end

do -- Minhoca de Gravata
	local pink = rgb("ff9ec4")
	local dark = rgb("f27aa9")
	local m = {
		p("e", dark, v(2.2, 1.8, 2.4), v(0, 0.9, 2.4)),
		p("e", pink, v(2.3, 2, 2.3), v(0, 1.1, 1.1)),
		p("e", dark, v(2.3, 2.2, 2.2), v(0, 1.9, 0.1)),
		p("e", pink, v(2.4, 2.4, 2.3), v(0, 3, -0.4)),
		p("e", dark, v(2.7, 2.7, 2.6), v(0, 4.3, -0.6)),
		p("b", WHITE, v(1.4, 0.35, 0.4), v(0, 3.15, -1.5)),
		p("b", rgb("d92b3a"), v(0.5, 0.45, 0.4), v(0, 2.95, -1.65)),
		p("b", rgb("d92b3a"), v(0.75, 1.4, 0.25), v(0, 2.05, -1.55), v(-10, 0, 0)),
		p("e", rgb("8c2b52"), v(1, 0.4, 0.4), v(0, 3.7, -1.8)),
	}
	eyes(m, 0.65, 4.7, -1.55, 0.95)
	Looks.minhoca = m
end

do -- Galinha Zumbi
	local body = rgb("a9c99a")
	local m = {
		p("e", body, v(3, 2.8, 3.6), v(0, 2.3, 0.2)),
		p("e", body, v(1.9, 2.2, 1.9), v(0, 4, -1)),
		p("w", rgb("f2a93b"), v(0.7, 0.6, 1), v(0, 3.85, -2.3), v(0, 180, 180)),
		p("e", rgb("c22f3d"), v(0.4, 1, 1.4), v(0, 5.2, -0.9)),
		p("e", rgb("c22f3d"), v(0.5, 0.8, 0.4), v(0, 3.2, -1.8)),
		p("b", rgb("6e8f66"), v(1.1, 1.6, 0.5), v(0, 3.2, 2), v(35, 0, 0)),
		p("b", rgb("5c3a55"), v(0.9, 0.14, 0.14), v(0.5, 4.55, -1.82), v(0, 0, 25)),
	}
	eyes(m, 0.55, 4.25, -1.7, 0.75, rgb("fff27a"), rgb("c22f3d"))
	pair(m, "e", rgb("8bab7f"), v(0.6, 1.7, 2.3), v(1.6, 2.4, 0.4), v(0, 0, 15))
	pair(m, "b", rgb("f2a93b"), v(0.3, 1.2, 0.3), v(0.7, 0.6, 0.2))
	pair(m, "b", rgb("f2a93b"), v(0.9, 0.2, 1.2), v(0.7, 0.1, -0.1))
	Looks.galinha = m
end

do -- Batatossauro
	local potato, spot = rgb("d8a45c"), rgb("a87436")
	local m = {
		p("e", potato, v(3.8, 4.4, 3.8), v(0, 3, 0)),
		p("e", potato, v(1.4, 1.2, 3.6), v(0, 1.6, 2.4), v(-15, 0, 0)),
		p("b", rgb("5a2f1a"), v(2, 0.6, 0.3), v(0, 2.5, -1.78)),
		p("b", WHITE, v(0.35, 0.35, 0.35), v(-0.6, 2.65, -1.9)),
		p("b", WHITE, v(0.35, 0.35, 0.35), v(0.1, 2.65, -1.9)),
		p("b", WHITE, v(0.35, 0.35, 0.35), v(0.65, 2.65, -1.9)),
		p("e", spot, v(0.8, 0.6, 0.4), v(1.3, 1.8, -1.2)),
		p("e", spot, v(0.6, 0.8, 0.4), v(-1.45, 3.4, -1)),
	}
	eyes(m, 0.75, 3.85, -1.5, 0.95)
	for i = 0, 3 do
		table.insert(m, p("w", rgb("5fbf4b"), v(0.5, 1.1, 1.1), v(0, 5.1 - i * 1.05, 0.5 + i * 0.72), v(-25 - i * 12, 0, 0)))
	end
	pair(m, "e", spot, v(1.4, 1.4, 1.8), v(1, 0.7, 0))
	pair(m, "e", potato, v(0.6, 1.2, 0.6), v(1.75, 2.5, -1.2), v(50, 0, 25))
	Looks.batata = m
end

do -- Cacto Abraçador
	local green, dark = rgb("3fae5a"), rgb("2b8445")
	local m = {
		p("c", rgb("c8663c"), v(1.4, 3.2, 3.2), v(0, 0.7, 0), v(0, 0, 90)),
		p("c", rgb("e07d4d"), v(0.5, 3.6, 3.6), v(0, 1.4, 0), v(0, 0, 90)),
		p("e", green, v(2.7, 5.4, 2.7), v(0, 4, 0)),
		p("e", rgb("ff6fae"), v(1.5, 0.8, 1.5), v(0, 6.7, 0)),
		p("e", rgb("ffd84d"), v(0.6, 0.6, 0.6), v(0, 7.05, 0)),
		p("e", rgb("7a2140"), v(1.1, 0.7, 0.4), v(0, 3.9, -1.25)),
		p("b", dark, v(0.2, 4, 0.2), v(1.2, 3.8, 0.55)),
		p("b", dark, v(0.2, 4, 0.2), v(-1.2, 3.8, 0.55)),
	}
	eyes(m, 0.6, 5, -1.1, 0.85)
	pair(m, "e", green, v(2.2, 1.1, 1.1), v(1.9, 3.9, -0.4), v(0, 25, 0))
	pair(m, "e", green, v(1.1, 1.1, 2.6), v(2.7, 4.2, -1.5), v(20, 0, 0))
	pair(m, "e", rgb("ffb3cf"), v(0.6, 0.35, 0.3), v(1, 4.3, -1.05))
	Looks.cacto = m
end

do -- Cogumelo Bravo
	local cap, stem = rgb("e23d3d"), rgb("fbe9d0")
	local m = {
		p("e", stem, v(2.8, 3.6, 2.6), v(0, 1.9, 0)),
		p("e", cap, v(5.6, 2.9, 5.6), v(0, 4, 0)),
		p("e", WHITE, v(1.2, 0.5, 1.2), v(0, 5.35, 0)),
		p("e", WHITE, v(1, 1, 0.6), v(-1.4, 4.5, -2.05), v(35, 0, 0)),
		p("e", WHITE, v(0.8, 0.8, 0.5), v(1.6, 4.35, -2), v(30, 0, 0)),
		p("e", WHITE, v(0.6, 1, 1), v(2.5, 4.4, 0.6)),
		p("e", WHITE, v(0.6, 0.9, 0.9), v(-2.5, 4.4, 0.4)),
		p("b", rgb("6b3b2a"), v(1.1, 0.25, 0.3), v(0, 1.35, -1.25)),
	}
	eyes(m, 0.6, 2.2, -1.1, 0.8)
	pair(m, "b", rgb("6b3b2a"), v(0.95, 0.25, 0.35), v(0.6, 2.68, -1.4), v(0, 0, 22))
	pair(m, "e", rgb("e9cfa8"), v(1.2, 0.7, 1.6), v(0.8, 0.35, -0.3))
	Looks.cogumelo = m
end

do -- Polvo Barbeiro
	local purple, dark = rgb("9b6bf2"), rgb("7a4ad1")
	local m = {
		p("e", purple, v(3.8, 4.2, 3.6), v(0, 4, 0)),
		p("e", rgb("4a2a1c"), v(1.6, 0.45, 0.5), v(-0.7, 3, -1.75), v(0, 0, -14)),
		p("e", rgb("4a2a1c"), v(1.6, 0.45, 0.5), v(0.7, 3, -1.75), v(0, 0, 14)),
		p("c", WHITE, v(2.6, 0.8, 0.8), v(3, 4.3, -0.8), v(0, 0, 90)),
		p("c", rgb("e0393e"), v(0.5, 0.84, 0.84), v(3, 3.7, -0.8), v(0, 0, 90)),
		p("c", rgb("2f63d9"), v(0.5, 0.84, 0.84), v(3, 4.7, -0.8), v(0, 0, 90)),
		p("e", rgb("ffd84d"), v(0.9, 0.9, 0.9), v(3, 5.8, -0.8)),
		p("b", rgb("c9d2dc"), v(0.2, 1.8, 0.35), v(-2.8, 4.1, -1.2), v(0, 0, 18)),
		p("b", rgb("c9d2dc"), v(0.2, 1.8, 0.35), v(-2.8, 4.1, -1.2), v(0, 0, -18)),
	}
	eyes(m, 0.8, 4.3, -1.45, 1)
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		local color = if i % 2 == 0 then purple else dark
		table.insert(m, p("e", color, v(1.1, 1.1, 2.8), v(math.sin(a) * 1.5, 1.1, math.cos(a) * 1.5), v(35, i * 60 + 30, 0)))
	end
	pair(m, "e", dark, v(2, 0.9, 0.9), v(2.2, 3, -0.5), v(0, 10, 20))
	Looks.polvo = m
end

do -- Caranguejo DJ
	local red, dark = rgb("ff6a3d"), rgb("d94a22")
	local m = {
		p("e", red, v(5, 2.6, 3.4), v(0, 2.2, 0)),
		p("b", BLACK, v(1.8, 0.35, 0.3), v(0, 2, -1.68)),
		p("b", BLACK, v(2.7, 0.75, 0.3), v(0, 3.15, -1.45)),
		p("b", rgb("3df5e6"), v(1, 0.3, 0.1), v(-0.7, 3.2, -1.64), nil, NEON),
		p("b", rgb("ff4dd8"), v(1, 0.3, 0.1), v(0.7, 3.2, -1.64), nil, NEON),
		p("b", rgb("2a2735"), v(3.6, 0.4, 0.5), v(0, 4.1, 0.1)),
	}
	pair(m, "c", rgb("3df5e6"), v(0.6, 1.4, 1.4), v(2, 3.4, 0.1), nil, NEON)
	pair(m, "e", dark, v(1.6, 0.7, 0.8), v(2.8, 2.6, -1), v(0, 30, 25))
	pair(m, "e", red, v(1.8, 1.4, 2), v(3.6, 3.6, -1.7), v(20, 0, 0))
	pair(m, "w", dark, v(0.6, 0.8, 1.2), v(3.2, 3.9, -2.9))
	for i = 0, 2 do
		pair(m, "b", dark, v(0.35, 1.8, 0.35), v(2.3, 0.85, -0.7 + i * 0.9), v(0, 0, 28))
	end
	Looks.caranguejo = m
end

do -- Abacaxi Vampiro
	local yellow, leaf, cape = rgb("ffc53d"), rgb("3da34d"), rgb("4a1230")
	local m = {
		p("e", yellow, v(3.6, 4.8, 3.6), v(0, 3, 0)),
		p("b", cape, v(4.6, 4.4, 0.4), v(0, 2.7, 1.8), v(8, 0, 0)),
		p("b", rgb("c81d3a"), v(4.2, 4.1, 0.2), v(0, 2.7, 1.55), v(8, 0, 0)),
		p("b", rgb("5a1a10"), v(1.7, 0.45, 0.3), v(0, 2.45, -1.72)),
	}
	eyes(m, 0.7, 3.5, -1.5, 0.95, WHITE, rgb("c81d3a"))
	pair(m, "b", BLACK, v(1.1, 0.25, 0.3), v(0.7, 4.05, -1.65), v(0, 0, 20))
	pair(m, "e", WHITE, v(0.32, 0.85, 0.3), v(0.5, 2.15, -1.85))
	pair(m, "w", cape, v(0.4, 2, 1.6), v(1.7, 4.7, 1.2), v(0, -20, -20))
	for i = 0, 4 do
		local a = math.rad(i * 72)
		table.insert(m, p("e", leaf, v(0.7, 2.4, 0.4), v(math.sin(a) * 0.65, 6, math.cos(a) * 0.65), v(22, i * 72, 0)))
	end
	table.insert(m, p("e", rgb("55c266"), v(0.6, 2.8, 0.6), v(0, 6.4, 0)))
	pair(m, "e", rgb("d99a1f"), v(1.1, 0.8, 1.5), v(0.9, 0.4, -0.3))
	Looks.abacaxi = m
end

do -- Yeti Friorento
	local fur, ice, scarf = rgb("eef7ff"), rgb("8fd3ff"), rgb("e8413c")
	local m = {
		p("e", fur, v(5, 5, 4), v(0, 3.4, 0.2)),
		p("e", fur, v(3.6, 3.2, 3.2), v(0, 6.2, -0.2)),
		p("e", ice, v(2.6, 2, 0.9), v(0, 6, -1.5)),
		p("c", scarf, v(0.8, 3.7, 3.4), v(0, 4.9, -0.2), v(0, 0, 90)),
		p("b", scarf, v(0.9, 2.2, 0.35), v(1, 3.8, -1.95), v(-6, 0, 8)),
		p("b", rgb("2e4a78"), v(1.2, 0.35, 0.3), v(0, 5.45, -1.95)),
		p("b", WHITE, v(0.25, 0.3, 0.32), v(-0.25, 5.47, -1.98)),
		p("b", WHITE, v(0.25, 0.3, 0.32), v(0.25, 5.47, -1.98)),
		p("e", rgb("3a6ea5"), v(3.3, 1.5, 3), v(0, 7.6, -0.1)),
		p("e", WHITE, v(1, 1, 1), v(0, 8.5, -0.1)),
	}
	eyes(m, 0.6, 6.4, -1.75, 0.75)
	pair(m, "e", fur, v(1.6, 3.8, 1.7), v(2.8, 3.6, -0.4), v(-15, 0, 12))
	pair(m, "e", ice, v(1.4, 1.2, 1.4), v(3.1, 1.9, -0.9))
	pair(m, "e", fur, v(1.9, 1.4, 2.4), v(1.2, 0.6, -0.4))
	Looks.yeti = m
end

do -- Dragão Banguela
	local teal, belly, wing = rgb("22b8a6"), rgb("ffe9a8"), rgb("ff8a4c")
	local m = {
		p("e", teal, v(4, 4.4, 4), v(0, 3, 0.4)),
		p("e", belly, v(2.8, 3.4, 1.4), v(0, 2.7, -1.3)),
		p("e", teal, v(3.2, 2.8, 3), v(0, 6, -0.6)),
		p("e", teal, v(2.4, 1.6, 2), v(0, 5.4, -2)),
		p("e", rgb("8c1f3b"), v(1.8, 0.5, 0.8), v(0, 5, -2.65)),
		p("b", WHITE, v(0.4, 0.5, 0.3), v(0.35, 5.05, -2.95)),
		p("e", teal, v(1.5, 1.4, 3.4), v(0, 1.2, 2.9), v(-12, 0, 0)),
		p("w", wing, v(0.5, 1.2, 1.2), v(0, 2.1, 4.4), v(-30, 0, 0)),
	}
	eyes(m, 0.8, 6.7, -1.6, 1)
	pair(m, "e", rgb("157a70"), v(0.35, 0.3, 0.3), v(0.45, 5.9, -2.85))
	pair(m, "e", belly, v(0.6, 1.8, 0.6), v(0.95, 7.7, 0.1), v(20, 0, -15))
	pair(m, "w", wing, v(0.35, 3.4, 3.2), v(2.9, 4.8, 1.4), v(0, 60, -20))
	pair(m, "e", teal, v(1.6, 1.4, 2.2), v(1.3, 0.6, -0.4))
	pair(m, "e", teal, v(0.8, 1.8, 0.8), v(1.9, 3.6, -1.2), v(50, 0, 20))
	Looks.dragao = m
end

do -- Olhão Espião
	local coat = rgb("8a6a48")
	local m = {
		p("e", WHITE, v(5, 5, 5), v(0, 5, 0)),
		p("e", rgb("a855f7"), v(2.8, 2.8, 1), v(0, 5, -2.15), nil, NEON),
		p("e", BLACK, v(1.4, 1.8, 0.6), v(0, 5, -2.55)),
		p("e", WHITE, v(0.5, 0.5, 0.3), v(0.45, 5.6, -2.8)),
		p("e", rgb("e7c9f7"), v(5.15, 2, 5.15), v(0, 6.6, 0.1)),
		p("c", rgb("3c3450"), v(0.35, 6.2, 6.2), v(0, 7.3, 0), v(0, 0, 90)),
		p("c", rgb("3c3450"), v(1.6, 3.8, 3.8), v(0, 8.2, 0), v(0, 0, 90)),
		p("c", rgb("a855f7"), v(0.45, 3.9, 3.9), v(0, 7.7, 0), v(0, 0, 90)),
		p("e", coat, v(3.4, 3, 2.8), v(0, 1.8, 0.3)),
	}
	pair(m, "w", rgb("a5845d"), v(0.5, 1.8, 1.4), v(1.3, 2.7, -1), v(0, 30, 0))
	pair(m, "e", coat, v(0.9, 2.2, 0.9), v(1.9, 1.9, -0.3), v(0, 0, 25))
	pair(m, "e", rgb("3c3450"), v(1.1, 0.7, 1.7), v(0.8, 0.35, -0.2))
	Looks.olhao = m
end

do -- Golem de Queijo
	local cheese, hole, rind = rgb("ffd23f"), rgb("e0a512"), rgb("f08a24")
	local m = {
		p("b", cheese, v(5, 4.4, 3.4), v(0, 4.4, 0)),
		p("b", cheese, v(3.2, 2.6, 2.8), v(0, 7.9, -0.2)),
		p("b", rind, v(5.1, 0.7, 3.5), v(0, 6.5, 0)),
		p("w", rind, v(2.8, 1.1, 3.2), v(0, 9.7, -0.2), v(0, 90, 0)),
		p("e", hole, v(1.5, 1.5, 0.4), v(-1.3, 5.2, -1.65)),
		p("e", hole, v(1, 1, 0.4), v(1.5, 4.2, -1.65)),
		p("e", hole, v(0.8, 0.8, 0.4), v(0, 3.3, -1.65)),
		p("e", hole, v(0.4, 1.3, 1.3), v(2.45, 5.2, 0.4)),
		p("b", rgb("7a4a08"), v(1.6, 0.35, 0.3), v(0, 7.1, -1.55)),
	}
	eyes(m, 0.75, 8.2, -1.5, 0.85, rgb("8bff6a"), rgb("1c5a10"))
	pair(m, "b", rgb("b87408"), v(1.1, 0.35, 0.4), v(0.75, 8.75, -1.65), v(0, 0, 15))
	pair(m, "b", cheese, v(1.7, 4.2, 1.9), v(3.5, 4, -0.3), v(-8, 0, 8))
	pair(m, "b", rind, v(2.1, 1.6, 2.3), v(3.9, 1.6, -0.6))
	pair(m, "b", cheese, v(1.8, 2.4, 2.2), v(1.3, 1.2, 0))
	Looks.golem = m
end

do -- Colosso do Buraco
	local rock, moss, lava = rgb("4a4060"), rgb("6b5c8a"), rgb("ff7a1a")
	local m = {
		p("e", rock, v(7, 7, 6), v(0, 5.4, 0)),
		p("e", moss, v(5.4, 4.6, 4.6), v(0, 9.6, -0.6)),
		p("e", BLACK, v(3.8, 1.8, 1.2), v(0, 8.5, -2.55)),
		p("e", lava, v(2.8, 0.7, 0.6), v(0, 8.2, -2.85), nil, NEON),
		p("b", lava, v(0.35, 3.6, 0.3), v(-1, 5.6, -2.95), v(4, 0, 24), NEON),
		p("b", lava, v(0.35, 2.4, 0.3), v(0.5, 4.9, -3), v(0, 0, -32), NEON),
		p("b", lava, v(0.35, 1.8, 0.3), v(1.7, 6.2, -2.7), v(0, -20, 30), NEON),
	}
	eyes(m, 1.15, 10.5, -2.45, 1.4, lava, rgb("fff3b0"))
	pair(m, "b", rgb("2e2740"), v(2, 0.55, 0.7), v(1.2, 11.35, -2.6), v(0, 0, 20))
	pair(m, "e", rgb("f4e3c2"), v(1.2, 4.2, 1.2), v(2.7, 12.4, -0.4), v(0, 0, -32))
	pair(m, "e", rgb("f4e3c2"), v(0.55, 1.4, 0.5), v(1.2, 9.1, -3))
	pair(m, "w", WHITE, v(0.5, 0.9, 0.5), v(0.4, 7.8, -3))
	pair(m, "e", rock, v(3, 6.6, 3), v(4.4, 5.6, -0.8), v(-20, 0, 14))
	pair(m, "e", moss, v(3.4, 2.8, 3.4), v(5, 2.4, -2))
	pair(m, "e", moss, v(3, 2.6, 3.8), v(1.9, 1.1, -0.4))
	for i = 0, 2 do
		table.insert(m, p("w", lava, v(0.8, 1.8, 1.8), v(0, 10.6 - i * 2.3, 2 + i * 0.8), v(-20 - i * 15, 0, 0), NEON))
	end
	Looks.colosso = m
end

return Looks
