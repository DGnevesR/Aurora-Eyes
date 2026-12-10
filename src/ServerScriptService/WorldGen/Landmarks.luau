--!strict
-- Landmarks — marcos greybox dos pontos de interesse (WorldConfig.Regions[].POIs[].Landmark).
-- Cada função recebe a pasta, o CFrame no chão (olhando para o centro da região) e a região.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Structures = require(script.Parent.Structures)

local block = Structures.block
local Landmarks = {}

type Builder = (parent: Instance, cf: CFrame, region: WorldConfig.Region) -> ()

local function rng(seed: number): Random
	return Random.new(seed)
end

local function cylinder(parent: Instance, name: string, radius: number, height: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = block(parent, name, Vector3.new(height, radius * 2, radius * 2), cf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function house(parent: Instance, cf: CFrame, w: number, d: number, h: number, wall: Color3, roof: Color3, label: string?)
	block(parent, "Casa", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), wall, Enum.Material.WoodPlanks)
	local r1 = block(parent, "Telhado", Vector3.new(w + 1, h * 0.5, d / 2 + 0.5), cf * CFrame.new(0, h + h * 0.25, -d / 4), roof, Enum.Material.Slate)
	r1.Shape = Enum.PartType.Wedge
	r1.CFrame = cf * CFrame.new(0, h + h * 0.25, -d / 4 - 0.25) * CFrame.Angles(0, math.pi, 0)
	local r2 = block(parent, "Telhado", Vector3.new(w + 1, h * 0.5, d / 2 + 0.5), cf * CFrame.new(0, h + h * 0.25, d / 4 + 0.25), roof, Enum.Material.Slate)
	r2.Shape = Enum.PartType.Wedge
	if label then
		Structures.sign(parent, label, cf * CFrame.new(0, h - 1.5, -d / 2 - 0.3), math.min(w - 1, 12))
	end
end

local function lantern(parent: Instance, cf: CFrame, color: Color3)
	block(parent, "Poste", Vector3.new(0.4, 7, 0.4), cf * CFrame.new(0, 3.5, 0), Color3.fromRGB(50, 45, 40), Enum.Material.Metal)
	local bulb = block(parent, "Lanterna", Vector3.new(1, 1.2, 1), cf * CFrame.new(0, 7.4, 0), color, Enum.Material.Neon)
	Structures.light(bulb, 16, color)
end

Landmarks.Ruins = function(parent, cf, region)
	local r = rng(#region.Id * 31)
	for i = 1, 9 do
		local angle = (i / 9) * math.pi * 2
		local h = r:NextNumber(3, 12)
		local w = r:NextNumber(6, 14)
		block(parent, "Ruina", Vector3.new(w, h, 1.6), cf * CFrame.new(math.cos(angle) * 22, h / 2, math.sin(angle) * 22) * CFrame.Angles(0, -angle + math.pi / 2, math.rad(r:NextNumber(-6, 6))), Color3.fromRGB(110, 105, 100), Enum.Material.Cobblestone)
	end
	for _ = 1, 12 do
		local s = r:NextNumber(1, 3)
		block(parent, "Entulho", Vector3.new(s, s * 0.7, s), cf * CFrame.new(r:NextNumber(-20, 20), s * 0.3, r:NextNumber(-20, 20)) * CFrame.Angles(r:NextNumber(0, 1), r:NextNumber(0, 3), 0), Color3.fromRGB(100, 96, 92), Enum.Material.Cobblestone)
	end
end

Landmarks.Tower = function(parent, cf, region)
	local stone = if region.Id == "CidadelaDeVesper" then Color3.fromRGB(60, 45, 55) else Color3.fromRGB(120, 115, 110)
	local h = if region.Id == "CidadelaDeVesper" then 90 else 44
	cylinder(parent, "Torre", 7, h, cf, stone, Enum.Material.Cobblestone)
	block(parent, "Topo", Vector3.new(18, 2, 18), cf * CFrame.new(0, h + 1, 0), stone, Enum.Material.Cobblestone)
	local beacon = block(parent, "Farol", Vector3.new(3, 3, 3), cf * CFrame.new(0, h + 3.5, 0), Color3.fromRGB(255, 220, 140), Enum.Material.Neon)
	Structures.light(beacon, 40, Color3.fromRGB(255, 210, 140))
	block(parent, "Porta", Vector3.new(4, 7, 0.5), cf * CFrame.new(0, 3.5, -7), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
end

Landmarks.Flowers = function(parent, cf, region)
	local r = rng(#region.Id * 17)
	local folder = Instance.new("Folder")
	folder.Name = "FloresPrateadas"
	folder.Parent = parent
	for _ = 1, 70 do
		local x, z = r:NextNumber(-38, 38), r:NextNumber(-38, 38)
		local top = workspace:Raycast((cf * CFrame.new(x, 40, z)).Position, Vector3.new(0, -90, 0))
		if top and top.Material ~= Enum.Material.Water then
			Structures.flower(folder, CFrame.new(top.Position), Color3.fromRGB(220, 230, 255))
		end
	end
end

Landmarks.Stones = function(parent, cf, region)
	local r = rng(#region.Id * 7)
	for i = 1, 7 do
		local angle = (i / 7) * math.pi * 2
		local h = r:NextNumber(7, 12)
		block(parent, "Menir", Vector3.new(2.5, h, 2), cf * CFrame.new(math.cos(angle) * 12, h / 2 - 0.5, math.sin(angle) * 12) * CFrame.Angles(0, -angle, math.rad(r:NextNumber(-5, 5))), Color3.fromRGB(95, 92, 100), Enum.Material.Slate)
	end
end

Landmarks.BigTree = function(parent, cf, _region)
	cylinder(parent, "TroncoAncestral", 5, 46, cf, Color3.fromRGB(80, 58, 40), Enum.Material.Wood)
	for i = 1, 4 do
		local angle = i * math.pi / 2
		local p = block(parent, "Copa", Vector3.new(30, 18, 30), cf * CFrame.new(math.cos(angle) * 10, 46 + (i % 2) * 5, math.sin(angle) * 10), Color3.fromRGB(55, 100, 60), Enum.Material.LeafyGrass)
		p.Shape = Enum.PartType.Ball
		p.CanCollide = false
	end
end

Landmarks.Town = function(parent, cf, region)
	local labels = if region.Id == "PortoLanterna"
		then { "Guilda dos Errantes", "Ferreiro", "Mercado", "Quadro de Tarefas", "Taverna" }
		else { "Mercado Negro", "Lanternas", "Alfaiate" }
	local r = rng(#region.Id * 13)
	local wall = if region.Id == "VelMorra" then Color3.fromRGB(70, 55, 75) else Color3.fromRGB(150, 120, 90)
	local roof = if region.Id == "VelMorra" then Color3.fromRGB(45, 35, 55) else Color3.fromRGB(120, 60, 45)
	block(parent, "Praca", Vector3.new(40, 0.6, 40), cf * CFrame.new(0, 0.3, 0), Color3.fromRGB(120, 115, 110), Enum.Material.Cobblestone)
	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		local dist = 34 + r:NextNumber(0, 12)
		local hpos = (cf * CFrame.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)).Position
		local hcf = CFrame.lookAt(hpos, Vector3.new(cf.Position.X, hpos.Y, cf.Position.Z))
		local big = i == 1
		house(parent, hcf, if big then 18 else r:NextNumber(10, 14), if big then 14 else r:NextNumber(8, 11), if big then 12 else r:NextNumber(7, 9), wall, roof, labels[i])
	end
	local lanternColor = if region.Id == "VelMorra" then Color3.fromRGB(200, 120, 255) else Color3.fromRGB(255, 200, 120)
	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2 + 0.3
		lantern(parent, cf * CFrame.new(math.cos(angle) * 22, 0, math.sin(angle) * 22), lanternColor)
	end
end

Landmarks.Hall = function(parent, cf, _region)
	house(parent, cf, 26, 20, 16, Color3.fromRGB(60, 45, 65), Color3.fromRGB(35, 25, 40), "Casa de Leilões")
	lantern(parent, cf * CFrame.new(-8, 0, -13), Color3.fromRGB(200, 120, 255))
	lantern(parent, cf * CFrame.new(8, 0, -13), Color3.fromRGB(200, 120, 255))
end

Landmarks.Docks = function(parent, cf, region)
	local sea = region.Terrain.SeaDir or Vector2.new(-1, 0)
	local dir = Vector3.new(sea.X, 0, sea.Y).Unit
	local start = cf.Position
	local pier = CFrame.lookAt(start, start + dir)
	block(parent, "Pier", Vector3.new(8, 1, 70), pier * CFrame.new(0, 2, -35), Color3.fromRGB(110, 80, 55), Enum.Material.WoodPlanks)
	for i = 0, 6 do
		for _, x in { -3.5, 3.5 } do
			block(parent, "Estaca", Vector3.new(1, 16, 1), pier * CFrame.new(x, -6, -i * 11), Color3.fromRGB(80, 60, 40), Enum.Material.Wood)
		end
		lantern(parent, pier * CFrame.new(4.5, 2.5, -i * 11), Color3.fromRGB(255, 200, 120))
	end
end

Landmarks.Crater = function(parent, cf, _region)
	local lava = block(parent, "Lava", Vector3.new(1, 30, 30), cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 90, 20), Enum.Material.Neon)
	lava.Shape = Enum.PartType.Cylinder
	lava.CanCollide = false
	Structures.light(lava, 50, Color3.fromRGB(255, 110, 40))
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(90, 80, 80)
	smoke.Size = 20
	smoke.RiseVelocity = 12
	smoke.Opacity = 0.15
	smoke.Parent = lava
end

Landmarks.Monastery = function(parent, cf, _region)
	local ice = Color3.fromRGB(190, 215, 235)
	block(parent, "Salao", Vector3.new(30, 16, 22), cf * CFrame.new(0, 8, 0), ice, Enum.Material.Marble)
	block(parent, "Telhado", Vector3.new(32, 2, 24), cf * CFrame.new(0, 17, 0), Color3.fromRGB(90, 110, 140), Enum.Material.Slate)
	for _, x in { -18, 18 } do
		cylinder(parent, "Torreao", 4, 30, cf * CFrame.new(x, 0, 0), ice, Enum.Material.Marble)
	end
end

Landmarks.Observatory = function(parent, cf, _region)
	local sand = Color3.fromRGB(200, 175, 140)
	cylinder(parent, "Base", 14, 14, cf, sand, Enum.Material.Sandstone)
	local dome = block(parent, "Cupula", Vector3.new(26, 26, 26), cf * CFrame.new(0, 14, 0), Color3.fromRGB(120, 130, 170), Enum.Material.Metal)
	dome.Shape = Enum.PartType.Ball
	local scope = block(parent, "Telescopio", Vector3.new(3, 3, 22), cf * CFrame.new(0, 24, -8) * CFrame.Angles(math.rad(35), 0, 0), Color3.fromRGB(160, 140, 90), Enum.Material.Metal)
	scope.Shape = Enum.PartType.Cylinder
end

Landmarks.Crystals = function(parent, cf, region)
	local r = rng(#region.Id * 23)
	for _ = 1, 14 do
		local h = r:NextNumber(4, 14)
		local p = block(parent, "CristalDoVeu", Vector3.new(2, h, 2), cf * CFrame.new(r:NextNumber(-16, 16), h / 2 - 1, r:NextNumber(-16, 16)) * CFrame.Angles(r:NextNumber(-0.4, 0.4), r:NextNumber(0, 3), r:NextNumber(-0.4, 0.4)), Color3.fromRGB(130, 50, 230), Enum.Material.Neon)
		p.CastShadow = false
	end
end

Landmarks.Cathedral = function(parent, cf, _region)
	local stone = Color3.fromRGB(200, 195, 180)
	-- a base fica abaixo da água do lago: só o alto da nave e a torre aparecem
	block(parent, "Nave", Vector3.new(24, 30, 60), cf * CFrame.new(0, 3, 0), stone, Enum.Material.Limestone)
	block(parent, "Telhado", Vector3.new(26, 2, 62), cf * CFrame.new(0, 19, 0), Color3.fromRGB(80, 90, 110), Enum.Material.Slate)
	cylinder(parent, "Torre", 6, 50, cf * CFrame.new(0, -10, -34), stone, Enum.Material.Limestone)
	local glow = block(parent, "Vitral", Vector3.new(10, 10, 0.5), cf * CFrame.new(0, 12, -30.3), Color3.fromRGB(255, 220, 120), Enum.Material.Neon)
	Structures.light(glow, 30, Color3.fromRGB(255, 220, 140))
end

Landmarks.Gate = function(parent, cf, _region)
	local stone = Color3.fromRGB(60, 45, 55)
	for _, x in { -16, 16 } do
		cylinder(parent, "TorreDoPortao", 6, 34, cf * CFrame.new(x, 0, 0), stone, Enum.Material.Cobblestone)
	end
	block(parent, "Portao", Vector3.new(22, 22, 2), cf * CFrame.new(0, 11, 0), Color3.fromRGB(50, 35, 30), Enum.Material.Metal)
	block(parent, "Arco", Vector3.new(40, 6, 6), cf * CFrame.new(0, 27, 0), stone, Enum.Material.Cobblestone)
end

function Landmarks.build(kind: string, parent: Instance, cf: CFrame, region: WorldConfig.Region)
	local builder = (Landmarks :: any)[kind] :: Builder?
	if builder then
		local model = Instance.new("Model")
		model.Name = "Marco_" .. kind
		model.Parent = parent
		builder(model, cf, region)
	end
end

return Landmarks
