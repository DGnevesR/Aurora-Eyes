--!strict
-- IslandCollision — colisão exata da Ilha Celeste. As malhas importadas do Blender viram só visual
-- (a colisão automática do Roblox em malhas grandes "tampa" vales e deixa buracos: o jogador flutuava
-- ou caía para baixo do mapa). No lugar delas:
--   • chão: Terrain logo abaixo da malha do terreno, montado da grade de alturas (IslandHeights);
--   • objetos: uma forma invisível por peça — tronco, pedra, parede, telhado, pilar (IslandColliders).
-- Os dois arquivos são gerados por blender/export_collision.py. Rodar na barra de comandos do Studio
-- e salvar o place:
--   print(require(game.ServerScriptService.WorldGen.IslandCollision).build())
-- build() refaz tudo: limpa o Terrain, recoloca a água dos rios (IslandLook.water), o chão e os objetos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)

local IslandCollision = {}

local ISLAND = WorldConfig.Island
local CFG = ISLAND.Collision
local FOLDER = "Colisao"

-- letra do IslandHeights.Mats → material do Terrain + nome em WorldConfig.Island.Materials (cor)
local TERRAIN_MATS: { [string]: { Enum.Material | string } } = {
	g = { Enum.Material.Grass, "Grama" },
	l = { Enum.Material.LeafyGrass, "GramaClara" },
	d = { Enum.Material.Mud, "GramaSeca" },
	r = { Enum.Material.Rock, "Rocha" },
	b = { Enum.Material.Basalt, "RochaEscura" },
	c = { Enum.Material.Slate, "Penhasco" },
	t = { Enum.Material.Ground, "Terra" },
	s = { Enum.Material.Sand, "Areia" },
	p = { Enum.Material.Cobblestone, "Pedra" },
	o = { Enum.Material.Pavement, "PedraVelha" },
}

local KINDS: { [string]: { name: string, material: Enum.Material } } = {
	t = { name = "Tronco", material = Enum.Material.Wood },
	r = { name = "Pedra", material = Enum.Material.Rock },
	s = { name = "Estrutura", material = Enum.Material.Concrete },
}

local function startsWithAny(name: string, prefixes: { string }): boolean
	for _, prefix in prefixes do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function islandModel(): Instance?
	return workspace:FindFirstChild(ISLAND.ModelName)
end

---------------------------------------------------------------------------
-- Grade de alturas
---------------------------------------------------------------------------
type Grid = { x0: number, y0: number, cell: number, nx: number, ny: number, h: { { number? } }, mats: { string } }

local function loadGrid(): Grid
	local data = require(script.Parent.IslandHeights) :: any
	local h = {}
	for j, row in data.Rows do
		local line = {}
		local i = 0
		for v in string.gmatch(row .. ",", "([^,]*),") do
			i += 1
			line[i] = if v == "" then nil else tonumber(v) :: number / 20
		end
		h[j] = line
	end
	return { x0 = data.X0, y0 = data.Y0, cell = data.Cell, nx = data.NX, ny = data.NY, h = h, mats = data.Mats }
end

-- Altura do topo (bilinear na célula) e letra do material em Roblox (x, z); nil fora da ilha
local function surfaceAt(g: Grid, x: number, z: number): (number?, string?)
	local fi = (x - g.x0) / g.cell
	local fj = (-z - g.y0) / g.cell
	local i, j = math.floor(fi), math.floor(fj)
	if i < 0 or j < 0 or i >= g.nx - 1 or j >= g.ny - 1 then
		return nil, nil
	end
	local r0, r1 = g.h[j + 1], g.h[j + 2]
	local a, b, c, d = r0[i + 1], r0[i + 2], r1[i + 1], r1[i + 2]
	if not (a and b and c and d) then
		return nil, nil
	end
	local u, v = fi - i, fj - j
	local hgt = (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v
	return hgt, string.sub(g.mats[j + 1], i + 1, i + 1)
end

-- Altura do chão da ilha (malha visual) em (x, z) pela grade, sem raio. Útil para scripts do Studio.
local grid: Grid? = nil
function IslandCollision.heightAt(x: number, z: number): number?
	grid = grid or loadGrid()
	local h = surfaceAt(grid :: Grid, x, z)
	return h
end

---------------------------------------------------------------------------
-- Chão: Terrain logo abaixo da malha
---------------------------------------------------------------------------
function IslandCollision.ground(): string
	local terrain = workspace.Terrain
	local g = loadGrid()
	local RES = 4
	local CHUNK = 32 -- colunas por lado em cada leitura/escrita
	local minX = math.floor(g.x0 / RES) * RES
	local maxX = math.ceil((g.x0 + (g.nx - 1) * g.cell) / RES) * RES
	local minZ = math.floor(-(g.y0 + (g.ny - 1) * g.cell) / RES) * RES
	local maxZ = math.ceil(-g.y0 / RES) * RES
	local columns, voxels = 0, 0
	for cx = minX, maxX - 1, CHUNK * RES do
		for cz = minZ, maxZ - 1, CHUNK * RES do
			-- altura de cada coluna do pedaço
			local surf: { { number? } } = {}
			local mats: { { Enum.Material? } } = {}
			local lo, hi = math.huge, -math.huge
			for ix = 1, CHUNK do
				surf[ix] = {}
				mats[ix] = {}
				for iz = 1, CHUNK do
					local x = cx + (ix - 0.5) * RES
					local z = cz + (iz - 0.5) * RES
					local h, code = surfaceAt(g, x, z)
					if h then
						local s = h - CFG.SinkBelowMesh - CFG.VoxelBias
						surf[ix][iz] = s
						mats[ix][iz] = (TERRAIN_MATS[code or "g"] or TERRAIN_MATS.g)[1] :: Enum.Material
						lo = math.min(lo, s - CFG.GroundThickness)
						hi = math.max(hi, s)
						columns += 1
					end
				end
			end
			if lo > hi then
				continue
			end
			local y0 = math.floor(lo / RES) * RES
			local y1 = math.ceil(hi / RES) * RES + RES
			local region = Region3.new(Vector3.new(cx, y0, cz), Vector3.new(cx + CHUNK * RES, y1, cz + CHUNK * RES)):ExpandToGrid(RES)
			local m, o = terrain:ReadVoxels(region, RES)
			local size = m.Size
			for ix = 1, size.X do
				for iz = 1, size.Z do
					local s = surf[ix] and surf[ix][iz]
					if not s then
						continue
					end
					local mat = mats[ix][iz] :: Enum.Material
					local bottom = s - CFG.GroundThickness
					for iy = 1, size.Y do
						local yb = region.CFrame.Position.Y - region.Size.Y / 2 + (iy - 1) * RES
						if yb + RES <= bottom or yb >= s then
							continue
						end
						local occ = math.clamp((s - yb) / RES, 0, 1)
						if m[ix][iy][iz] == Enum.Material.Water and occ < 0.5 then
							continue -- leito do rio: a água fica
						end
						m[ix][iy][iz] = mat
						o[ix][iy][iz] = math.max(occ, 0.01)
						voxels += 1
					end
				end
			end
			terrain:WriteVoxels(region, RES, m, o)
		end
		task.wait()
	end
	-- cor do Terrain igual à da malha (onde o Terrain aparecer, parece o mesmo chão)
	for _, pair in TERRAIN_MATS do
		local look = ISLAND.Materials[pair[2] :: string]
		if look then
			terrain:SetMaterialColor(pair[1] :: Enum.Material, look.Color)
		end
	end
	terrain.Decoration = false -- capim do Terrain atravessaria a malha
	return `chão: {columns} colunas, {voxels} voxels`
end

---------------------------------------------------------------------------
-- Objetos: uma forma invisível por peça
---------------------------------------------------------------------------
function IslandCollision.props(): string
	local island = islandModel()
	if not island then
		return "objetos: falta workspace." .. ISLAND.ModelName
	end
	local old = island:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local rows = require(script.Parent.IslandColliders) :: { string }
	local count = { B = 0, W = 0, C = 0 }
	for _, row in rows do
		local f = string.split(row, ",")
		local shape = f[1]
		local n = table.create(12, 0)
		for k = 1, 12 do
			n[k] = tonumber(f[k + 1]) :: number
		end
		local kind = KINDS[f[14] or "s"] or KINDS.s
		local p: BasePart
		if shape == "W" then
			p = Instance.new("WedgePart")
		else
			local part = Instance.new("Part")
			if shape == "C" then
				part.Shape = Enum.PartType.Cylinder
			end
			p = part
		end
		p.Name = kind.name
		p.Size = Vector3.new(math.max(n[10], 0.2), math.max(n[11], 0.2), math.max(n[12], 0.2))
		p.CFrame = CFrame.fromMatrix(Vector3.new(n[1], n[2], n[3]), Vector3.new(n[4], n[5], n[6]), Vector3.new(n[7], n[8], n[9]))
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Material = kind.material
		p.Parent = folder
		count[shape] = (count[shape] or 0) + 1
	end
	folder.Parent = island
	return `objetos: {count.B} caixas, {count.W} cunhas, {count.C} cilindros`
end

---------------------------------------------------------------------------
-- Malhas: só visual
---------------------------------------------------------------------------
-- Uma peça da ilha vira só visual. A água (Rio_/Cachoeira) continua "consultável" por raio (o
-- gerador usa para não pôr nada no rio); o resto some dos raios (eles acham o Terrain e as formas).
function IslandCollision.visual(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = startsWithAny(part.Name, ISLAND.WaterPrefixes)
	if part:IsA("MeshPart") then
		pcall(function()
			(part :: MeshPart).CollisionFidelity = Enum.CollisionFidelity.Box -- mais leve (não colide mesmo)
		end)
	end
end

function IslandCollision.meshes(): string
	local island = islandModel()
	if not island then
		return "malhas: falta workspace." .. ISLAND.ModelName
	end
	local folder = island:FindFirstChild(FOLDER)
	local n = 0
	for _, part in island:GetDescendants() do
		if part:IsA("BasePart") and not (folder and part:IsDescendantOf(folder)) then
			IslandCollision.visual(part)
			n += 1
		end
	end
	return `malhas: {n} só visuais`
end

-- Desce para o chão novo o que o gerador pôs no mapa (workspace.Map) com a colisão antiga e ficou
-- flutuando: baús, flores, placas, entradas, marcadores. Quem está em cima de construção (telhado,
-- torre) fica onde está. Retorna quantos desceram.
function IslandCollision.snapMap(): string
	local map = workspace:FindFirstChild("Map")
	local island = islandModel()
	if not map then
		return "mapa: sem workspace.Map"
	end
	local include: { Instance } = { workspace.Terrain }
	local folder = island and island:FindFirstChild(FOLDER)
	if folder then
		for _, p in folder:GetChildren() do
			if p.Name == "Estrutura" then
				table.insert(include, p)
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include
	params.IgnoreWater = true
	local g = loadGrid()
	local moved, total = 0, 0
	for _, region in map:GetChildren() do
		for _, o in region:GetDescendants() do
			if not ((o:IsA("Model") or o:IsA("BasePart")) and o.Parent and o.Parent:IsA("Folder")) then
				continue
			end
			total += 1
			local cf, size
			if o:IsA("Model") then
				cf, size = o:GetBoundingBox()
			else
				cf, size = (o :: BasePart).CFrame, (o :: BasePart).Size
			end
			local bottom = cf.Position.Y - size.Y / 2
			-- só quem está mesmo acima do chão da malha (raio que nasce dentro do Terrain erraria)
			local meshY = surfaceAt(g, cf.X, cf.Z)
			if not meshY or bottom - meshY <= CFG.SnapGap then
				continue
			end
			local hit = workspace:Raycast(Vector3.new(cf.X, bottom + 1, cf.Z), Vector3.new(0, -600, 0), params)
			if not hit then
				continue
			end
			local floor = hit.Position.Y + (if hit.Instance == workspace.Terrain then CFG.SinkBelowMesh else 0)
			local gap = bottom - floor
			if gap > CFG.SnapGap then
				local delta = Vector3.new(0, -gap, 0)
				if o:IsA("Model") then
					o:PivotTo(o:GetPivot() + delta)
				else
					(o :: BasePart).CFrame += delta
				end
				moved += 1
			end
		end
	end
	return `mapa: {moved} de {total} objetos desceram para o chão`
end

-- Tudo, na ordem certa. Rodar no Studio (modo edição) e salvar o place.
function IslandCollision.build(): string
	local IslandLook = require(script.Parent.IslandLook) :: any
	local report = {
		IslandLook.water(), -- limpa o Terrain e põe a água dos rios
		IslandCollision.ground(),
		IslandCollision.props(),
		IslandCollision.meshes(),
		IslandCollision.snapMap(),
	}
	return table.concat(report, " | ")
end

return IslandCollision
