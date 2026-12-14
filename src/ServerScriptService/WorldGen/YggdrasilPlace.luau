--!strict
-- YggdrasilPlace — troca a Yggdrasil antiga pela nova (blender/yggdrasil2.py → assets/flora/Yggdrasil.fbx →
-- Import 3D, que deixa o Model "Yggdrasil" no workspace). Rodar no Studio (modo edição) e salvar o place:
--   print(require(game.ServerScriptService.WorldGen.YggdrasilPlace).all())
-- Passos: prepare() acerta escala/posição pela caixa de WorldConfig.Yggdrasil e o visual das peças;
-- hideOld() leva a árvore antiga (Yggdrasil_Tronco/Copa de IlhaCeleste.Ilha_Yggdrasil) e a colisão dela
-- para o ServerStorage (nada é apagado); colliders() cria a colisão nova (YggdrasilColliders.luau).
-- Os efeitos (veias pulsando, luzes, vaga-lumes) são do cliente: Controllers/YggdrasilFX.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local YggdrasilColliders = require(script.Parent.YggdrasilColliders) :: { string }
local IslandColliders = require(script.Parent.IslandColliders) :: { string }

local CFG = WorldConfig.Yggdrasil
local ISLAND = WorldConfig.Island
local YggdrasilPlace = {}

local function model(): Model?
	local m = workspace:FindFirstChild(CFG.ModelName)
	return if m and m:IsA("Model") then m else nil
end

local function has(name: string, tag: string): boolean
	return string.find(name, tag, 1, true) ~= nil
end

local function style(m: Model)
	for _, p in m:GetDescendants() do
		if not p:IsA("BasePart") or p.Parent and p.Parent.Name == "Colisao" then
			continue
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = true
		p.Color = Color3.new(1, 1, 1)
		local name = p.Name
		if p:IsA("MeshPart") and (has(name, "__Folhas") or has(name, "__FolhasB")) then
			p.DoubleSided = true
			if not p:FindFirstChildOfClass("SurfaceAppearance") and p.TextureID ~= "" then
				local sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = p.TextureID
				sa.AlphaMode = Enum.AlphaMode.Transparency
				sa.Parent = p
				p.TextureID = ""
			end
		elseif has(name, "__Veia") then
			p.Material = Enum.Material.Neon
			p.Color = CFG.FX.Veia.Color
			p.CastShadow = false
		elseif has(name, "__Orbe") then
			p.Material = Enum.Material.Neon
			p.Color = CFG.FX.Orbe.Color
			p.CastShadow = false
		elseif has(name, "__PedraRuna") then
			p.Material = Enum.Material.Slate
			p.Color = CFG.StoneColor
		elseif has(name, "__FX") then
			p.Transparency = 1
			p.CastShadow = false
		end
	end
end

-- O importador aumenta e às vezes gira o FBX: escala pela largura e escolhe o giro (0/180°) que põe o
-- tronco em cima de CFG.Trunk.
function YggdrasilPlace.prepare(): string
	local m = model()
	if not m then
		return "falta workspace." .. CFG.ModelName .. " (importe assets/flora/Yggdrasil.fbx)"
	end
	local _, size = m:GetBoundingBox()
	local k = CFG.Size.Y / math.max(size.Y, 0.001) -- a altura não muda com o giro
	m:ScaleTo(m:GetScale() * k)
	local trunk: BasePart? = nil
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and string.match(p.Name, "^Ygg_Tronco") then
			trunk = p
		end
	end
	local best, bestYaw = math.huge, 0
	for _, yaw in { 0, 180, 90, -90 } do
		local cf0 = m:GetBoundingBox()
		local c = cf0.Position
		local test = CFrame.new(c) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(-c) * m:GetPivot()
		local saved = m:GetPivot()
		m:PivotTo(test)
		local cf = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + (CFG.Center - cf.Position))
		local d = if trunk then (Vector3.new(trunk.Position.X, 0, trunk.Position.Z) - Vector3.new(CFG.Trunk.X, 0, CFG.Trunk.Z)).Magnitude else 0
		if d < best then
			best, bestYaw = d, yaw
		end
		m:PivotTo(saved)
	end
	local c = m:GetBoundingBox().Position
	m:PivotTo(CFrame.new(c) * CFrame.Angles(0, math.rad(bestYaw), 0) * CFrame.new(-c) * m:GetPivot())
	local cf = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + (CFG.Center - cf.Position))
	style(m)
	local _, s2 = m:GetBoundingBox()
	return string.format("modelo: escala ×%.4f, giro %d°, tronco a %.1f studs do lugar, caixa %.0f×%.0f×%.0f", k, bestYaw, best, s2.X, s2.Y, s2.Z)
end

local function backup(name: string): Folder
	local f = ServerStorage:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = ServerStorage
	end
	return f :: Folder
end

local function key(x: number, y: number, z: number): string
	return string.format("%d,%d,%d", math.round(x), math.round(y), math.round(z))
end

function YggdrasilPlace.hideOld(): string
	local island = workspace:FindFirstChild(ISLAND.ModelName)
	if not island then
		return "falta workspace." .. ISLAND.ModelName
	end
	local moved = 0
	local piece = island:FindFirstChild("Ilha_Yggdrasil")
	if piece then
		local dest = backup("Yggdrasil_antiga")
		for _, p in piece:GetDescendants() do
			if p:IsA("BasePart") and (string.match(p.Name, "^Yggdrasil_Tronco") or string.match(p.Name, "^Yggdrasil_Copa")) then
				p.Parent = dest
				moved += 1
			end
		end
	end
	-- colisão antiga: formas perto do tronco que não estão mais na lista da ilha (sem a árvore antiga)
	local keep: { [string]: boolean } = {}
	for _, row in IslandColliders do
		local f = string.split(row, ",")
		keep[key(tonumber(f[2]) :: number, tonumber(f[3]) :: number, tonumber(f[4]) :: number)] = true
	end
	local cols = 0
	local folder = island:FindFirstChild("Colisao")
	if folder then
		local dest = backup("ColisaoYggdrasilAntiga")
		for _, p in folder:GetChildren() do
			if p:IsA("BasePart") then
				local d = Vector3.new(p.Position.X - CFG.Trunk.X, 0, p.Position.Z - CFG.Trunk.Z).Magnitude
				if d < CFG.OldRadius and not keep[key(p.Position.X, p.Position.Y, p.Position.Z)] then
					p.Parent = dest
					cols += 1
				end
			end
		end
	end
	return `antiga: {moved} malhas e {cols} colisores → ServerStorage`
end

function YggdrasilPlace.colliders(): string
	local m = model()
	if not m then
		return "falta workspace." .. CFG.ModelName
	end
	local old = m:FindFirstChild("Colisao")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Colisao"
	for _, row in YggdrasilColliders do
		local f = string.split(row, ",")
		local n = table.create(12, 0)
		for i = 1, 12 do
			n[i] = tonumber(f[i + 1]) :: number
		end
		local p = Instance.new("Part")
		p.Name = "Tronco"
		if f[1] == "C" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = Vector3.new(n[10], n[11], n[12])
		p.CFrame = CFrame.fromMatrix(Vector3.new(n[1], n[2], n[3]), Vector3.new(n[4], n[5], n[6]), Vector3.new(n[7], n[8], n[9]))
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Material = Enum.Material.Wood
		p.Parent = folder
	end
	folder.Parent = m
	return `colisão: {#YggdrasilColliders} cilindros`
end

function YggdrasilPlace.all(): string
	return table.concat({ YggdrasilPlace.prepare(), YggdrasilPlace.hideOld(), YggdrasilPlace.colliders() }, " | ")
end

return YggdrasilPlace
