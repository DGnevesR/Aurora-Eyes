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
local Landmarks = require(script.Parent.Landmarks)
local Structures = require(script.Parent.Structures)
local TerrainGen = require(script.Parent.TerrainGen)

local Generate = {}

local spot = Structures.spot
local RACK = { "", "EspadaCurta", "Espadao", "Machado", "Adagas", "Arco", "Cajado", "Grimorio" }

function Generate.terrain(first: number, last: number): number
	return TerrainGen.generate(first, last)
end

-- Altura do chão (Terrain) em x,z
local function groundAt(x: number, z: number): (number, Enum.Material?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), params)
	if hit then
		return hit.Position.Y, hit.Material
	end
	return TerrainGen.column(x, z).h, nil
end

local function waterAt(x: number, z: number): boolean
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0))
	return hit ~= nil and hit.Material == Enum.Material.Water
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

	-- Altar de Meditação perto do centro, de frente para o centro
	local altarP = center + Vector2.new(24, 30)
	spot(folder, "Altar", ground(altarP.X, altarP.Y, center), { AltarName = "Altar de " .. r.Name })

	-- Santuário Elemental do elemento da região
	if r.Element then
		local sp = center + Vector2.new(-34, 26)
		spot(folder, "Shrine", ground(sp.X, sp.Y, center), { ShrineName = "Santuário de " .. ElementConfig.Elements[r.Element].DisplayName, Element = r.Element })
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

-- Vale de Lúmen: nascimento + área de treino (boneco, suportes, Mesa, santuário de teste)
local function buildStart(map: Instance)
	local vale = WorldConfig.region("ValeDeLumen") :: WorldConfig.Region
	local c = vale.Center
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

function Generate.content(): Instance
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	for _, r in WorldConfig.Regions do
		buildRegion(map, r)
		task.wait()
	end
	buildStart(map)
	return map
end

return Generate
