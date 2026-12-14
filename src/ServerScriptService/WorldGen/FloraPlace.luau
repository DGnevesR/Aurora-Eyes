--!strict
-- FloraPlace — árvores, arbustos, gramas e pedras da Ilha Celeste (blender/flora2.py, rocks2.py →
-- assets/flora/Arvores2.fbx e Pedras2.fbx → Import 3D). Em vez de uma malha única gigante (Ilha_Vegetacao),
-- cada planta/pedra é um modelo colocado nos pontos de FloraPoints.luau (gerado por
-- blender/export_flora_points.py com as mesmas regras de região/rio/estrada, sem a vila nova).
-- Rodar no Studio (modo edição) e salvar o place:
--   print(require(game.ServerScriptService.WorldGen.FloraPlace).all())
-- Passos soltos: prepare() (modelos prontos em ServerStorage.FloraModelos), clearOldColliders(),
-- hideOldVegetation() (a malha antiga vai para ServerStorage, nada é apagado), build().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local FloraPoints = require(script.Parent.FloraPoints) :: { Trees: { string }, Rocks: { string }, Plants: { string } }
local IslandColliders = require(script.Parent.IslandColliders) :: { string }

local CFG = WorldConfig.Flora
local FloraPlace = {}

local TEMPLATES = "FloraModelos"

-- peça "<Modelo>__<Material>[_n]" → nome do modelo
local function kindOf(name: string): string?
	return string.match(name, "^(%w+)__")
end

local function isBark(name: string): boolean
	return string.find(name, "__Casca", 1, true) ~= nil
end

local function isLeaf(name: string): boolean
	return string.find(name, "__Folhas", 1, true) ~= nil
end

-- tira o que o importador deixa: cor cinza, colisão; folhas viram cartões com transparência
local function styleParts(model: Model, collide: boolean)
	for _, p in model:GetDescendants() do
		if not p:IsA("MeshPart") then
			continue
		end
		p.Anchored = true
		p.Color = Color3.new(1, 1, 1)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = true
		if isLeaf(p.Name) then
			p.DoubleSided = true
			if not p:FindFirstChildOfClass("SurfaceAppearance") and p.TextureID ~= "" then
				local sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = p.TextureID
				sa.AlphaMode = Enum.AlphaMode.Transparency
				sa.Parent = p
				p.TextureID = ""
			end
		elseif collide then
			p.CanCollide = true
			p.CanQuery = true
			p.CollisionFidelity = if CFG.PreciseRocks[kindOf(p.Name) or ""] then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Hull
		end
	end
end

-- Modelos prontos: um Model por planta/pedra, pivô no chão sob o tronco, já na escala certa.
function FloraPlace.prepare(): string
	local old = ServerStorage:FindFirstChild(TEMPLATES)
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = TEMPLATES
	local report = {}
	local sources = {
		{ source = "Arvores2", group = "Arvores", size = CFG.TreeMaxSide, byHeight = false, rocks = false },
		{ source = "Pedras2", group = "Pedras", size = CFG.RockHeight, byHeight = true, rocks = true },
	}
	for _, def in sources do
		local src = ServerStorage:FindFirstChild(def.source) or workspace:FindFirstChild(def.source)
		if not src then
			table.insert(report, `{def.source}: não encontrado (Import 3D de assets/flora/{def.source}.fbx)`)
			continue
		end
		local ext = (src :: Model):GetExtentsSize()
		local factor = if def.byHeight then def.size / ext.Y else def.size / math.max(ext.X, ext.Y, ext.Z)
		local kinds: { [string]: { MeshPart } } = {}
		for _, p in src:GetChildren() do
			local k = kindOf(p.Name)
			if k and p:IsA("MeshPart") then
				kinds[k] = kinds[k] or {}
				table.insert(kinds[k], p)
			end
		end
		local folder = Instance.new("Folder")
		folder.Name = def.group
		for kind, parts in kinds do
			local m = Instance.new("Model")
			m.Name = kind
			local anchorSet = Instance.new("Model")
			for _, p in parts do
				p:Clone().Parent = m
				if def.rocks or isBark(p.Name) then
					p:Clone().Parent = anchorSet
				end
			end
			if #anchorSet:GetChildren() == 0 then
				for _, p in parts do
					p:Clone().Parent = anchorSet
				end
			end
			local cf, size = anchorSet:GetBoundingBox()
			m.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
			anchorSet:Destroy()
			m:ScaleTo(factor)
			styleParts(m, def.rocks)
			m.Parent = folder
		end
		folder.Parent = root
		table.insert(report, `{def.source}: {#folder:GetChildren()} modelos, escala ×{string.format("%.4f", factor)}`)
	end
	root.Parent = ServerStorage
	return table.concat(report, " | ")
end

local function parse(row: string): (string, number, number, number, number, number)
	local f = string.split(row, ",")
	return f[1], tonumber(f[2]) :: number, tonumber(f[3]) :: number, tonumber(f[4]) :: number, tonumber(f[5]) :: number, tonumber(f[6]) :: number
end

-- Move para ServerStorage os colisores (Tronco/Pedra) das árvores e pedras antigas: ficam só os que
-- ainda existem em IslandColliders.luau (sem a coleção Vegetacao: Yggdrasil, ruínas, pontes, postes...).
function FloraPlace.clearOldColliders(): string
	local island = workspace:FindFirstChild(WorldConfig.Island.ModelName)
	local folder = island and island:FindFirstChild("Colisao")
	if not folder then
		return "colisores: sem workspace.IlhaCeleste.Colisao"
	end
	local keep: { [string]: boolean } = {}
	for _, row in IslandColliders do
		local f = string.split(row, ",")
		keep[`{math.round(tonumber(f[2]) :: number)},{math.round(tonumber(f[3]) :: number)},{math.round(tonumber(f[4]) :: number)}`] = true
	end
	local bin = ServerStorage:FindFirstChild("ColisaoVegetacaoAntiga") or Instance.new("Folder")
	bin.Name = "ColisaoVegetacaoAntiga"
	bin.Parent = ServerStorage
	local moved, kept = 0, 0
	for _, p in (folder :: Instance):GetChildren() do
		if (p.Name == "Tronco" or p.Name == "Pedra") and p:IsA("BasePart") then
			local pos = p.Position
			local x, y, z = math.round(pos.X), math.round(pos.Y), math.round(pos.Z)
			local found = false
			for dx = -1, 1 do
				for dy = -1, 1 do
					for dz = -1, 1 do
						if keep[`{x + dx},{y + dy},{z + dz}`] then
							found = true
						end
					end
				end
			end
			if found then
				kept += 1
			else
				p.Parent = bin
				moved += 1
			end
		end
	end
	return `colisores antigos: {moved} para ServerStorage.ColisaoVegetacaoAntiga, {kept} mantidos`
end

-- A malha fundida das árvores/pedras antigas sai da ilha (vai para ServerStorage).
function FloraPlace.hideOldVegetation(): string
	local island = workspace:FindFirstChild(WorldConfig.Island.ModelName)
	local old = island and island:FindFirstChild("Ilha_Vegetacao")
	if not old then
		return "vegetação antiga: já fora da ilha"
	end
	local name = "Ilha_Vegetacao_antiga"
	if ServerStorage:FindFirstChild(name) then
		name ..= "_2"
	end
	old.Name = name
	old.Parent = ServerStorage
	return `vegetação antiga → ServerStorage.{name}`
end

local function newFolder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function FloraPlace.build(): string
	local templates = ServerStorage:FindFirstChild(TEMPLATES)
	if not templates then
		FloraPlace.prepare()
		templates = ServerStorage:FindFirstChild(TEMPLATES)
	end
	if not templates then
		return "flora: sem modelos (importe Arvores2.fbx e Pedras2.fbx)"
	end
	local old = workspace:FindFirstChild("Flora")
	if old then
		old:Destroy()
	end
	local root = newFolder(workspace, "Flora")
	local trees, plants, rocks, collide = newFolder(root, "Arvores"), newFolder(root, "Plantas"), newFolder(root, "Pedras"), newFolder(root, "Colisao")
	local rng = Random.new(CFG.Seed)
	local count = { tree = 0, plant = 0, rock = 0, missing = 0 }

	local function find(group: string, kind: string): Model?
		local g = (templates :: Instance):FindFirstChild(group)
		return g and g:FindFirstChild(kind) :: Model?
	end

	local function put(group: string, row: string, parent: Folder, range: { number }, sink: number): Model?
		local kind, x, y, z, _, a = parse(row)
		local t = find(group, kind)
		if not t then
			count.missing += 1
			return nil
		end
		local m = t:Clone()
		local k = range[1] + (range[2] - range[1]) * rng:NextNumber() -- (s do Blender não vale: os modelos novos têm outro tamanho)
		m:ScaleTo(t:GetScale() * k)
		m:PivotTo(CFrame.new(x, y - sink * k, z) * CFrame.Angles(0, a, 0))
		m.Parent = parent
		m:SetAttribute("Scale", k)
		return m
	end

	for i, row in FloraPoints.Trees do
		local kind, x, y, z = parse(row)
		local range = CFG.TreeScale[kind] or CFG.TreeScale.Default
		local m = put("Arvores", row, trees, range, CFG.TreeSink)
		if m then
			count.tree += 1
			local k = m:GetAttribute("Scale") :: number
			local r = (CFG.TrunkRadius[kind] or 2) * k
			local h = CFG.TrunkHeight * k
			local c = Instance.new("Part")
			c.Name = "Tronco"
			c.Shape = Enum.PartType.Cylinder
			c.Size = Vector3.new(h, r * 2, r * 2)
			c.CFrame = CFrame.new(x, y + h / 2 - 1, z) * CFrame.Angles(0, 0, math.pi / 2)
			c.Anchored = true
			c.CanCollide = true
			c.CanTouch = false
			c.CastShadow = false
			c.Transparency = 1
			c.Material = Enum.Material.Wood
			c.Parent = collide
		end
		if i % 60 == 0 then
			task.wait()
		end
	end
	for i, row in FloraPoints.Plants do
		local kind = parse(row)
		if put("Arvores", row, plants, CFG.PlantScale[kind] or CFG.PlantScale.Default, 0.3) then
			count.plant += 1
		end
		if i % 150 == 0 then
			task.wait()
		end
	end
	for i, row in FloraPoints.Rocks do
		if put("Pedras", row, rocks, CFG.RockScale, CFG.RockSink) then
			count.rock += 1
		end
		if i % 40 == 0 then
			task.wait()
		end
	end
	return `flora: {count.tree} árvores, {count.plant} plantas, {count.rock} pedras ({count.missing} sem modelo)`
end

function FloraPlace.all(): string
	local report = {
		FloraPlace.prepare(),
		FloraPlace.clearOldColliders(),
		FloraPlace.hideOldVegetation(),
		FloraPlace.build(),
	}
	return table.concat(report, " | ")
end

return FloraPlace
