--!strict
-- TerrainGen — gera o Terrain do continente a partir do WorldConfig (roda UMA vez no Studio, em
-- modo Edit, pelo WorldGen/Generate; o resultado fica salvo no place — não roda no jogo).
--
-- Cada coluna (x, z) mistura a altura das regiões próximas (peso pela distância normalizada),
-- aplica o traço da região (montanhas, vulcão, costa, falésias, dunas, fendas, lago, platô),
-- desce para o mar fora das regiões e pinta estradas, praias e fundos. Escrita com WriteVoxels
-- em blocos de 32×32 colunas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)

local TerrainGen = {}

local T = WorldConfig.Terrain
local VOX = T.Voxel
local CHUNK = 32
local M = Enum.Material
local SEED = T.Seed

type Column = { h: number, water: number?, surface: Enum.Material, sub: Enum.Material }

local function noise(x: number, z: number): number
	return math.noise(x, z, SEED + 0.5)
end

local function fbm(x: number, z: number, freq: number): number
	local sum, amp, f = 0, 1, freq
	for o = 1, 3 do
		sum += noise(x * f + o * 17.3, z * f - o * 9.1) * amp
		amp *= 0.5
		f *= 2
	end
	return sum / 1.75
end

local function smoothstep(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Estradas: segmentos entre centros
local roads: { { Vector2 } } = {}
for _, pair in WorldConfig.Roads do
	local a, b = WorldConfig.region(pair[1]), WorldConfig.region(pair[2])
	if a and b then
		table.insert(roads, { a.Center, b.Center })
	end
end

local function roadDistance(p: Vector2): number
	local best = math.huge
	for _, seg in roads do
		local a, b = seg[1], seg[2]
		local ab = b - a
		local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
		-- curva suave para a estrada não ser uma régua
		local wobble = math.noise(t * 6, #roads, SEED) * 18
		local point = a + ab * t + Vector2.new(-ab.Y, ab.X).Unit * wobble
		best = math.min(best, (p - point).Magnitude)
	end
	return best
end

-- Cratera do vulcão: o POI "Crater" da região
local function craterOf(region: WorldConfig.Region): Vector2
	for _, poi in region.POIs do
		if poi.Landmark == "Crater" then
			return region.Center + poi.Offset
		end
	end
	return region.Center
end

-- Altura de UMA região no ponto, e marcas especiais ("lake", "chasm", "lava", "beach")
local function regionHeight(r: WorldConfig.Region, x: number, z: number, n: number): (number, string?)
	local t = r.Terrain
	local h = t.Base + fbm(x, z, t.Freq) * t.Amp
	local feature = t.Feature
	local rel = (Vector2.new(x, z) - r.Center) / r.Radius
	if feature == "Mountains" then
		local ridge = 1 - math.abs(noise(x * t.Freq * 0.6 + 50, z * t.Freq * 0.6 - 20))
		local falloff = 1 - smoothstep(0.45, 1.05, n)
		return 12 + falloff * (t.Base + ridge * ridge * t.Amp * 2) + fbm(x, z, t.Freq * 2) * 6, nil
	elseif feature == "Volcano" then
		local c = craterOf(r)
		local d = (Vector2.new(x, z) - c).Magnitude
		if d < 120 then
			local cone = 80 * (1 - d / 120) ^ 1.3
			if d < 22 then
				cone -= 22 * (1 - d / 22)
				return h + cone, "lava"
			end
			return h + cone, nil
		end
		return h, nil
	elseif feature == "Coast" and t.SeaDir then
		local s = rel:Dot(t.SeaDir.Unit)
		if s > 0.3 then
			h = lerp(h, -12, smoothstep(0.3, 0.75, s))
			return h, if h < 4 then "beach" else nil
		end
		return h, nil
	elseif feature == "Cliffs" and t.SeaDir then
		local s = rel:Dot(t.SeaDir.Unit)
		if s > 0.5 then
			return lerp(h, -20, smoothstep(0.5, 0.58, s)), nil
		end
		return h, nil
	elseif feature == "Dunes" then
		local wave = math.abs(math.sin((x * 0.7 + z * 0.3) * 0.022 + noise(x / 220, z / 220) * 3))
		return t.Base + wave * t.Amp + fbm(x, z, t.Freq * 3) * 3, nil
	elseif feature == "Chasms" then
		local crack = math.abs(noise(x / 75 + 3.3, z / 75 - 5.1))
		if crack < 0.045 and n < 0.85 then
			return -50, "chasm"
		end
		return h, nil
	elseif feature == "Lake" then
		if n < 0.55 then
			return h - 28 * (1 - (n / 0.55) ^ 2), "lake"
		end
		return h, nil
	elseif feature == "Plateau" then
		return lerp(h, 14, smoothstep(0.9, 1.15, n)), nil
	end
	return h, nil
end

-- Coluna final: altura, água por cima (se houver) e materiais
function TerrainGen.column(x: number, z: number): Column
	local p = Vector2.new(x, z)
	local sumW, sumH = 0, 0
	local best: WorldConfig.Region? = nil
	local bestScore = math.huge
	local bestFlag: string? = nil
	local minN = math.huge
	for _, r in WorldConfig.Regions do
		local n = (p - r.Center).Magnitude / r.Radius
		minN = math.min(minN, n)
		if n < 2.2 then
			local h, flag = regionHeight(r, x, z, n)
			local w = 1 / (n ^ 4 + 0.002)
			sumW += w
			sumH += h * w
			local score = n + noise(x / 40, z / 40) * 0.08 -- fronteira irregular entre materiais
			if score < bestScore then
				best, bestScore, bestFlag = r, score, flag
			end
		end
	end
	local h = if sumW > 0 then sumH / sumW else T.SeaFloor
	h = lerp(h, T.SeaFloor, smoothstep(T.CoastStart, T.CoastEnd, minN))

	local region = best or WorldConfig.Regions[1]
	local surface, sub = region.Terrain.Surface, region.Terrain.Sub
	local water: number? = nil

	-- estradas: aterro sobre mar, lago e fendas (o caminho entre regiões nunca se perde)
	local rd = roadDistance(p)
	if rd < WorldConfig.RoadWidth then
		local k = 1 - smoothstep(WorldConfig.RoadWidth * 0.5, WorldConfig.RoadWidth, rd)
		local floor = if bestFlag == "lake" then region.Terrain.Base - 1 else T.SeaLevel + 3
		if h < floor then
			h = lerp(h, floor, k)
		end
		if bestFlag == "chasm" or bestFlag == "lava" then
			h = lerp(h, region.Terrain.Base, k)
			if k > 0.5 then
				bestFlag = nil
			end
		end
	end

	if bestFlag == "lake" and h < region.Terrain.Base - 2 then
		water = region.Terrain.Base - 2
		surface = M.Mud
	elseif bestFlag == "chasm" then
		surface, sub = M.Slate, M.Basalt
	elseif bestFlag == "lava" then
		surface = M.CrackedLava
	elseif h < T.SeaLevel then
		water = T.SeaLevel
		surface = if h > -6 then M.Sand else M.Mud
	elseif h < T.SeaLevel + 3 or bestFlag == "beach" then
		surface = M.Sand
	end

	if region.Terrain.Feature == "Mountains" and not water then
		surface = if h > 70 then M.Snow elseif h > 34 then M.Rock else M.Ground
	elseif region.Id == "PlaniciesDeCinza" and surface == M.Basalt and noise(x / 30, z / 30) > 0.2 then
		surface = M.Ground
	end

	if not water and bestFlag ~= "chasm" and h > T.SeaLevel + 1 and rd < WorldConfig.RoadWidth / 2 then
		surface = if region.Id == "CidadelaDeVesper" or region.Id == "PortoLanterna" then M.Cobblestone else M.Ground
	end
	return { h = h, water = water, surface = surface, sub = sub }
end

-- Lista de blocos (x0, z0) que cobrem a área do mapa
function TerrainGen.chunks(): { Vector2 }
	local list = {}
	local stride = CHUNK * VOX
	local b = T.Bounds
	local z = b.MinZ
	while z < b.MaxZ do
		local x = b.MinX
		while x < b.MaxX do
			table.insert(list, Vector2.new(x, z))
			x += stride
		end
		z += stride
	end
	return list
end

local function writeChunk(x0: number, z0: number)
	local cols: { { Column } } = {}
	local top = T.SeaLevel
	for ix = 1, CHUNK do
		local row = {}
		for iz = 1, CHUNK do
			local c = TerrainGen.column(x0 + (ix - 0.5) * VOX, z0 + (iz - 0.5) * VOX)
			row[iz] = c
			top = math.max(top, c.h, c.water or -math.huge)
		end
		cols[ix] = row
	end
	local yMin = T.Bedrock
	local ny = math.ceil((top + VOX - yMin) / VOX)
	local mats, occ = {}, {}
	for ix = 1, CHUNK do
		local mx, ox = {}, {}
		for iy = 1, ny do
			mx[iy], ox[iy] = {}, {}
		end
		for iz = 1, CHUNK do
			local c = cols[ix][iz]
			for iy = 1, ny do
				local yb = yMin + (iy - 1) * VOX
				local solid = math.clamp((c.h - yb) / VOX, 0, 1)
				if solid > 0 then
					mx[iy][iz] = if c.h - yb <= VOX * 2 then c.surface elseif yb < -20 then M.Rock else c.sub
					ox[iy][iz] = solid
				elseif c.water and yb < c.water then
					mx[iy][iz] = M.Water
					ox[iy][iz] = 1
				else
					mx[iy][iz] = M.Air
					ox[iy][iz] = 0
				end
			end
		end
		mats[ix], occ[ix] = mx, ox
	end
	local region = Region3.new(Vector3.new(x0, yMin, z0), Vector3.new(x0 + CHUNK * VOX, yMin + ny * VOX, z0 + CHUNK * VOX))
	workspace.Terrain:WriteVoxels(region, VOX, mats, occ)
end

-- Gera os blocos first..last (para dividir o trabalho em várias chamadas)
function TerrainGen.generate(first: number, last: number): number
	local list = TerrainGen.chunks()
	last = math.min(last, #list)
	for i = first, last do
		writeChunk(list[i].X, list[i].Y)
		if i % 3 == 0 then
			task.wait()
		end
	end
	return #list
end

return TerrainGen
