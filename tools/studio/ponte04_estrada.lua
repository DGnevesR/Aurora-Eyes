-- ponte04_estrada.lua — liga a estrada de terra às pontas das rampas da Ponte_04 (oeste da Vila do Rio).
-- A estrada chegava ao rio ao lado da ponte (oeste) e tinha um toco solto sob a ponte (leste): repinta
-- esses trechos de grama e pinta curvas que saem de cada rampa no eixo da ponte até a estrada.
-- Roda no Studio (Edit); pode rodar de novo.
local W = workspace
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { W.Terrain }
local function chao(x, z)
	local r = W:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y or 0
end

-- troca o material da camada de cima ao longo do segmento a-b (largura w): de 'de' para 'para'
local function pinta(a, b, w, de, para)
	local RES = 4
	local lo = Vector2.new(math.min(a.X, b.X), math.min(a.Y, b.Y)) - Vector2.new(w, w)
	local hi = Vector2.new(math.max(a.X, b.X), math.max(a.Y, b.Y)) + Vector2.new(w, w)
	local ya, yb = chao(a.X, a.Y), chao(b.X, b.Y)
	local region = Region3.new(Vector3.new(lo.X, math.min(ya, yb) - 16, lo.Y), Vector3.new(hi.X, math.max(ya, yb) + 8, hi.Y)):ExpandToGrid(RES)
	local mats, occ = W.Terrain:ReadVoxels(region, RES)
	local o = region.CFrame.Position - region.Size / 2
	local ab = b - a
	for ix = 1, mats.Size.X do
		for iz = 1, mats.Size.Z do
			local p = Vector2.new(o.X + (ix - 0.5) * RES, o.Z + (iz - 0.5) * RES)
			local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			local dist = (p - (a + ab * t)).Magnitude
			if dist <= w / 2 + math.noise(p.X / 9, p.Y / 9) * 2 then
				for iy = mats.Size.Y, 1, -1 do
					if mats[ix][iy][iz] ~= Enum.Material.Air then
						for k = iy, math.max(1, iy - 2), -1 do
							if de[mats[ix][k][iz]] then mats[ix][k][iz] = para end
						end
						break
					end
				end
			end
		end
	end
	W.Terrain:WriteVoxels(region, RES, mats, occ)
end

-- curva de Bézier cúbica: sai de p0 na direção t0, chega em p1 vindo da direção t1
local function curva(p0, t0, p1, t1, w)
	local d = (p1 - p0).Magnitude * 0.45
	local c0, c1 = p0 + t0 * d, p1 - t1 * d
	local ant = p0
	for i = 1, 16 do
		local s = i / 16
		local q = p0 * (1 - s) ^ 3 + c0 * 3 * (1 - s) ^ 2 * s + c1 * 3 * (1 - s) * s ^ 2 + p1 * s ^ 3
		pinta(ant, q, w, SOLO, Enum.Material.Ground)
		ant = q
	end
end

SOLO = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Mud] = true }
local TERRA = { [Enum.Material.Ground] = true }

-- pontas das rampas (meio entre os dois pilaretes) e eixo da ponte
local cab = W.IlhaCeleste.Ilha_Pontes.Cabeceiras
local function ponta(nome)
	local s, n = Vector2.zero, 0
	for _, p in cab[nome]:GetChildren() do
		if p.Name == "Pilarete" then s += Vector2.new(p.Position.X, p.Position.Z) n += 1 end
	end
	return s / n
end
local A, B = ponta("Ponte_04_RampaA"), ponta("Ponte_04_RampaB")
local u = (B - A).Unit

-- oeste: apaga o trecho que chegava ao rio ao lado da ponte; nova curva da rampa até a estrada
pinta(Vector2.new(100, -158), Vector2.new(160, -80), 18, TERRA, Enum.Material.Grass)
curva(A, -u, Vector2.new(72, -184), Vector2.new(-0.45, -0.89), 14)
-- leste: apaga o toco solto sob a ponte; curva da rampa até a estrada
pinta(Vector2.new(258, -36), Vector2.new(300, -12), 18, TERRA, Enum.Material.Grass)
curva(B, u, Vector2.new(372, -2), Vector2.new(0.99, -0.12), 14)
print("ponte04_estrada: ok", A, B)
