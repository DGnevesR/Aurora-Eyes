--!strict
-- Generate — monta workspace.Map a partir do WorldConfig. Roda UMA vez no Studio (modo Edit,
-- pelo Studio MCP), em etapas, e depois o place é salvo:
--   Generate.terrain(first, last)  → blocos do Terrain (TerrainGen)
--   Generate.content()             → regiões: altares, santuários, POIs, masmorras, bibliotecas,
--                                    coleta, marcadores EnemySpawn/BloodRuneSpot, nascimento, treino
-- Nada aqui exige serviços: objetos de jogo viram marcadores (Structures.spot → WorldService).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local IslandCollision = require(script.Parent.IslandCollision)
local Landmarks = require(script.Parent.Landmarks)
local Structures = require(script.Parent.Structures)
local TerrainGen = require(script.Parent.TerrainGen)

local Generate = {}

local spot = Structures.spot
local RACK = { "", "EspadaCurta", "Espadao", "Machado", "Adagas", "Arco", "Cajado", "Grimorio", "KatanaDoOcaso", "AgulhaNoturna", "LuaDeFiligrana", "ChamaAlva", "EspinhaAbissal", "LotusCarmim" }

function Generate.terrain(first: number, last: number): number
	return TerrainGen.generate(first, last)
end

local ISLAND = WorldConfig.Island

local function islandModel(): Instance?
	return workspace:FindFirstChild(ISLAND.ModelName)
end

local function startsWithAny(name: string, prefixes: { string }): boolean
	for _, prefix in prefixes do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- Primeira superfície vista de cima em x,z (ilha do Blender ou Terrain). Ignora árvores e pedras
-- da ilha (sem colisão), mas NÃO ignora a água — quem chama decide.
local function castDown(x: number, z: number): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local list: { Instance } = { workspace.Terrain }
	local island = islandModel()
	if island then
		table.insert(list, island)
	end
	params.FilterDescendantsInstances = list
	params.IgnoreWater = true
	params.RespectCanCollide = false
	local origin = Vector3.new(x, ISLAND.RayTop, z)
	local dir = Vector3.new(0, -ISLAND.RayDepth, 0)
	local hit = workspace:Raycast(origin, dir, params)
	-- pula árvores/pedras/raízes/vegetação (e o que não colide), mas para na água
	local function skip(part: Instance): boolean
		if not part:IsA("BasePart") or startsWithAny(part.Name, ISLAND.WaterPrefixes) then
			return false
		end
		return not part.CanCollide
			or part.Name == "Tronco"
			or part.Name == "Pedra" -- formas de colisão de árvores e pedras (IslandCollision)
			or startsWithAny(part.Name, ISLAND.GroundIgnorePrefixes)
			or part:FindFirstAncestor("Ilha_Vegetacao") ~= nil
	end
	while hit and skip(hit.Instance) do
		local remaining = hit.Position.Y - (ISLAND.RayTop - ISLAND.RayDepth)
		if remaining <= 0 then
			return nil
		end
		hit = workspace:Raycast(hit.Position - Vector3.new(0, 0.05, 0), Vector3.new(0, -remaining, 0), params)
	end
	return hit
end

-- Altura do chão em x,z (fora da ilha: TerrainGen, como antes)
local function groundAt(x: number, z: number): (number, Enum.Material?)
	local hit = castDown(x, z)
	if hit then
		return hit.Position.Y, hit.Material
	end
	return TerrainGen.column(x, z).h, nil
end

-- Água (Terrain ou rio da ilha) ou vazio (fora da ilha)
local function waterAt(x: number, z: number): boolean
	local hit = castDown(x, z)
	if not hit then
		return islandModel() ~= nil
	end
	return hit.Material == Enum.Material.Water or startsWithAny(hit.Instance.Name, ISLAND.WaterPrefixes)
end

-- CFrame no chão em (x, z), olhando para `look` (no plano)
local function ground(x: number, z: number, look: Vector2?): CFrame
	local y = groundAt(x, z)
	local pos = Vector3.new(x, y, z)
	if look and (look - Vector2.new(x, z)).Magnitude > 0.1 then
		return CFrame.lookAt(pos, Vector3.new(look.X, y, look.Y))
	end
	return CFrame.new(pos)
end

local function marker(parent: Instance, name: string, cf: CFrame, tag: string, attrs: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(2, 2, 2)
	p.CFrame = cf * CFrame.new(0, 1, 0)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	for k, v in attrs do
		p:SetAttribute(k, v)
	end
	CollectionService:AddTag(p, tag)
	p.Parent = parent
	return p
end

-- Ponto em anel dentro da região, fugindo de água; ângulo determinístico
local function ringPoint(r: WorldConfig.Region, rng: Random, minF: number, maxF: number): Vector2
	for _ = 1, 12 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = r.Radius * rng:NextNumber(minF, maxF)
		local p = r.Center + Vector2.new(math.cos(a), math.sin(a)) * d
		if not waterAt(p.X, p.Y) then
			return p
		end
	end
	return r.Center
end

local function folderOf(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function buildRegion(map: Instance, r: WorldConfig.Region)
	local rng = Random.new(r.Order * 101 + WorldConfig.Terrain.Seed)
	local folder = folderOf(map, r.Id)
	folder:SetAttribute("RegionName", r.Name)
	local pois = folderOf(folder, "POIs")
	local spawns = folderOf(folder, "EnemySpawns")
	local props = folderOf(folder, "Cenario")
	local center = r.Center

	-- POIs + marcos
	for _, poi in r.POIs do
		local pos = center + poi.Offset
		local cf = ground(pos.X, pos.Y, center)
		marker(pois, poi.Name, cf, Keys.Tags.POI, { POIName = poi.Name, Region = r.Id })
		if poi.Landmark then
			Landmarks.build(poi.Landmark, props, cf, r)
		end
	end

	-- Altar de Meditação e Santuários no "hub" da região (padrão: o centro), de frente para ele
	local hub = center + (r.Hub or Vector2.zero)
	local altarP = hub + Vector2.new(24, 30)
	spot(folder, "Altar", ground(altarP.X, altarP.Y, hub), { AltarName = "Altar de " .. r.Name })

	-- Santuário Elemental do elemento da região
	if r.Element then
		local sp = hub + Vector2.new(-34, 26)
		spot(folder, "Shrine", ground(sp.X, sp.Y, hub), { ShrineName = "Santuário de " .. ElementConfig.Elements[r.Element].DisplayName, Element = r.Element })
	end
	-- Santuários extras (a ilha tem menos regiões que elementos)
	for i, element in r.ExtraElements or {} do
		local a = math.rad(200 + i * 55)
		local sp = hub + Vector2.new(math.cos(a), math.sin(a)) * 60
		if waterAt(sp.X, sp.Y) then
			sp = ringPoint(r, rng, 0.1, 0.3)
		end
		spot(folder, "Shrine", ground(sp.X, sp.Y, hub), { ShrineName = "Santuário de " .. ElementConfig.Elements[element].DisplayName, Element = element })
	end

	-- Masmorra / Biblioteca a meia distância, entrada voltada para o centro
	if r.Dungeon then
		local p = ringPoint(r, rng, 0.45, 0.6)
		local cf = ground(p.X, p.Y, center) * CFrame.Angles(0, math.pi, 0) -- entra para fora
		Structures.dungeon(folder, cf, r.Dungeon, RuneConfig.Chests[r.Dungeon].Name)
	end
	if r.Library then
		local p = ringPoint(r, rng, 0.35, 0.5)
		local cf = ground(p.X, p.Y, center) * CFrame.Angles(0, math.pi, 0)
		Structures.library(folder, cf, r.Library)
	end

	-- Coleta
	local gather = WorldConfig.GatherNodesPerRegion
	for i = 1, gather.Crystals do
		local p = ringPoint(r, rng, 0.2, 0.8)
		spot(folder, "Node", ground(p.X, p.Y), { NodeType = "CristalDeEssencia", Element = r.Element or ElementConfig.Order[(i % #ElementConfig.Order) + 1] })
	end
	for _ = 1, gather.Veins do
		local p = ringPoint(r, rng, 0.2, 0.8)
		spot(folder, "Node", ground(p.X, p.Y), { NodeType = "VeioRunico" })
	end
	for _ = 1, gather.Flowers do
		local p = ringPoint(r, rng, 0.2, 0.8)
		spot(folder, "Node", ground(p.X, p.Y), { NodeType = "FlorDeTinta" })
	end

	-- Marcadores vazios de inimigos (Fase 9) e de Runas de Sangue
	for i = 1, WorldConfig.EnemySpawnsPerRegion do
		local p = ringPoint(r, rng, 0.3, 0.9)
		marker(spawns, "EnemySpawn" .. i, ground(p.X, p.Y), Keys.Tags.EnemySpawn, { Region = r.Id })
	end
	for i = 1, WorldConfig.BloodRuneSpotsPerRegion do
		local p = ringPoint(r, rng, 0.25, 0.85)
		marker(folder, "RunaDeSangue" .. i, ground(p.X, p.Y), Keys.Tags.BloodRuneSpot, { Region = r.Id })
	end

	-- Árvores (mais no Bosque, nenhuma no deserto/fenda/cidadela)
	local trees = ({ BosqueDosSussurros = 140, ValeDeLumen = 40, PortoLanterna = 15, PicosDeGeada = 45, CatedralAfundada = 30, CostaDasTempestades = 15, VelMorra = 10 } :: { [string]: number })[r.Id] or 0
	local treeFolder = folderOf(props, "Arvores")
	for _ = 1, trees do
		local p = ringPoint(r, rng, 0.12, 0.95)
		local y, mat = groundAt(p.X, p.Y)
		if mat ~= Enum.Material.Water and mat ~= Enum.Material.Sand and mat ~= Enum.Material.Snow and y > 2 then
			Structures.tree(treeFolder, CFrame.new(p.X, y - 0.5, p.Y) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(0.8, 1.5), if r.Id == "PicosDeGeada" then "Pine" else nil)
		end
	end

	-- Cidadela trancada até o Ato 5
	if r.Locked then
		Structures.barrier(folder, Vector3.new(center.X, groundAt(center.X, center.Y) - 10, center.Y), r.Radius * 0.85, 120, 48)
	end
	return folder
end

-- Nascimento + área de treino (boneco, suportes, Mesa, santuário de teste)
local function buildStart(map: Instance)
	-- praça de nascimento (WorldConfig.StartPoint) + pátio de treino ao norte
	local c = WorldConfig.StartPoint
	local folder = folderOf(map, "Inicio")
	local spawnCf = ground(c.X, c.Y, c + Vector2.new(0, -50))
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "Nascimento"
	spawnLoc.Size = Vector3.new(10, 1, 10)
	spawnLoc.CFrame = spawnCf * CFrame.new(0, 0.5, 0)
	spawnLoc.Anchored = true
	spawnLoc.Material = Enum.Material.Slate
	spawnLoc.Color = Color3.fromRGB(70, 66, 80)
	spawnLoc.Duration = 0
	spawnLoc.Parent = folder
	-- pátio de treino ao norte do nascimento
	local yard = c + Vector2.new(0, -45)
	local yardY = groundAt(yard.X, yard.Y)
	Structures.block(folder, "PatioDeTreino", Vector3.new(60, 2, 40), CFrame.new(yard.X, yardY - 0.8, yard.Y), Color3.fromRGB(110, 100, 90), Enum.Material.Cobblestone)
	Structures.sign(folder, "Pátio de Treino", CFrame.new(yard.X, yardY + 5, yard.Y + 20.5), 12)
	for _, dx in { -10, 10 } do
		spot(folder, "Dummy", CFrame.lookAt(Vector3.new(yard.X + dx, yardY + 0.2, yard.Y - 12), Vector3.new(c.X, yardY + 0.2, c.Y)))
	end
	for i, itemId in RACK do
		local z = yard.Y + 12 - (i - 1) * 3.5
		spot(folder, "Rack", CFrame.lookAt(Vector3.new(yard.X + 26, yardY + 0.2, z), Vector3.new(yard.X, yardY + 0.2, z)), { ItemId = itemId })
	end
	spot(folder, "Table", CFrame.lookAt(Vector3.new(yard.X - 22, yardY + 0.2, yard.Y + 8), Vector3.new(yard.X, yardY + 0.2, yard.Y + 8)))
	spot(folder, "Shrine", CFrame.lookAt(Vector3.new(yard.X - 22, yardY + 0.2, yard.Y - 8), Vector3.new(yard.X, yardY + 0.2, yard.Y - 8)), { ShrineName = "Santuário de Treino" })
	-- flores prateadas em volta do nascimento
	local flowers = folderOf(folder, "Flores")
	local rng = Random.new(5)
	for _ = 1, 60 do
		local p = c + Vector2.new(rng:NextNumber(-60, 60), rng:NextNumber(5, 60))
		local y, mat = groundAt(p.X, p.Y)
		if mat ~= Enum.Material.Water then
			Structures.flower(flowers, CFrame.new(p.X, y, p.Y), Color3.fromRGB(220, 230, 255))
		end
	end
end

-- Ilha Celeste: junta os modelos importados (Import 3D → Ilha_*.fbx) em workspace.IlhaCeleste,
-- corrige escala/posição pela caixa que saiu do Blender (WorldConfig.Island.Pieces) e acerta
-- âncora, colisão e transparência. Pode rodar de novo sem problema. Retorna um resumo.
function Generate.island(): string
	local island = islandModel()
	if not island then
		local model = Instance.new("Model")
		model.Name = ISLAND.ModelName
		model.Parent = workspace
		island = model
	end
	local report = {}
	for name, piece in ISLAND.Pieces do
		if name == "Ilha_Vegetacao" and not ISLAND.UseOldVegetation then
			continue
		end
		local model = workspace:FindFirstChild(name) or (island :: Instance):FindFirstChild(name)
		if not model or not model:IsA("Model") then
			table.insert(report, `{name}: não encontrado (importe {name}.fbx)`)
			continue
		end
		model.Parent = island
		if not model:GetAttribute("YawFixed") then
			local cf0 = model:GetBoundingBox()
			local c = cf0.Position
			model:PivotTo(CFrame.new(c) * CFrame.Angles(0, math.rad(ISLAND.ImportYaw), 0) * CFrame.new(-c) * model:GetPivot())
			model:SetAttribute("YawFixed", true)
		end
		local _, size = model:GetBoundingBox()
		local scale = piece.Size.X / math.max(size.X, 0.001)
		if math.abs(scale - 1) > 0.01 then
			model:ScaleTo(model:GetScale() * scale)
		end
		local cf, _ = model:GetBoundingBox()
		model:PivotTo(model:GetPivot() + (piece.Center - cf.Position))
		local count = 0
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				count += 1
				part.Anchored = true
				IslandCollision.visual(part) -- só visual: a colisão é Terrain + formas (IslandCollision)
				part.CastShadow = not startsWithAny(model.Name, { "Ilha_Agua" })
				local look = ISLAND.Materials[string.match(part.Name, "__(%w+)$") or ""]
				if look then
					part.Color = look.Color
					part.Material = look.Material
					part.Transparency = look.Transparency or 0
				end
				if part:IsA("MeshPart") then
					part.DoubleSided = model.Name == "Ilha_Agua"
				end
			end
		end
		table.insert(report, `{name}: {count} peças, escala ×{string.format("%.3f", scale)}`)
	end
	workspace.FallenPartsDestroyHeight = ISLAND.FallenPartsDestroyHeight

	-- Mar de nuvens embaixo da ilha (só visual)
	local cfg = ISLAND.CloudSea
	local old = workspace:FindFirstChild("MarDeNuvens")
	if old then
		old:Destroy()
	end
	local clouds = Instance.new("Folder")
	clouds.Name = "MarDeNuvens"
	local rng = Random.new(42)
	-- cada nuvem é um cacho de "bolas" achatadas: uma grande no meio e menores em volta, mais altas
	for i = 1, cfg.Count do
		local s = rng:NextNumber(cfg.MinSize, cfg.MaxSize)
		local center = Vector3.new(rng:NextNumber(-cfg.Spread, cfg.Spread), cfg.Height + rng:NextNumber(-cfg.HeightJitter, cfg.HeightJitter), rng:NextNumber(-cfg.Spread, cfg.Spread))
		local yaw = rng:NextNumber(0, math.pi * 2)
		for k = 1, cfg.Puffs do
			local p = Instance.new("Part")
			p.Name = `Nuvem{i}_{k}`
			local f = if k == 1 then 1 else rng:NextNumber(0.45, 0.75)
			local w = s * f
			p.Size = Vector3.new(w, w * cfg.Flatten * (if k == 1 then 1 else 1.5), w * rng:NextNumber(0.6, 0.9))
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
			local off = if k == 1 then Vector3.zero else Vector3.new(rng:NextNumber(-0.45, 0.45) * s, w * cfg.Flatten * 0.5, rng:NextNumber(-0.3, 0.3) * s)
			p.CFrame = CFrame.new(center) * CFrame.Angles(0, yaw, 0) * CFrame.new(off)
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = cfg.Color
			p.Transparency = cfg.Transparency
			p.Parent = clouds
		end
	end
	clouds.Parent = workspace
	table.insert(report, `MarDeNuvens: {cfg.Count} nuvens`)
	return table.concat(report, "\n")
end

-- Visual da ilha (materiais, água dos rios, luz): ver WorldGen/IslandLook

-- Apaga o Terrain antigo (mapa de 11 regiões). O place antigo continua no histórico do git.
function Generate.clearOldTerrain()
	workspace.Terrain:Clear()
end

function Generate.content(): Instance
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	for _, r in WorldConfig.Regions do
		if not r.Reserved then
			buildRegion(map, r)
		end
		task.wait()
	end
	buildStart(map)
	return map
end

return Generate
