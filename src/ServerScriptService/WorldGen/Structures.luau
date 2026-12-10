--!strict
-- Structures — peças greybox reutilizáveis do mundo: bloco, placa, masmorra (corredor + sala +
-- baú), biblioteca (tochas + tomo da pista + estante), árvore, campo de flores e barreira.
-- Usado pelo gerador do mapa (WorldGen/Generate) e pelo sandbox (Services/RuneSandbox).
--
-- Convenção: `cf` fica no chão, na ENTRADA; a construção avança para cf.LookVector.

-- Nada aqui exige serviços (o gerador roda em modo Edit): objetos de jogo (baú, tocha, tomo,
-- estante, altar, santuário, nós de coleta, Mesa, boneco, suporte) viram marcadores "WorldSpot"
-- que o WorldService transforma no objeto real quando o jogo começa.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)

local Structures = {}

local STONE = Color3.fromRGB(62, 60, 70)

function Structures.block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.Color = color
	p.Material = material or Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local block = Structures.block

Structures.SpotTag = "WorldSpot"

-- Marcador invisível no chão; Kind + atributos dizem ao WorldService o que montar ali
function Structures.spot(parent: Instance, kind: string, cframe: CFrame, attrs: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = "Spot_" .. kind
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = cframe
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p:SetAttribute("Kind", kind)
	for k, v in attrs or {} do
		p:SetAttribute(k, v)
	end
	CollectionService:AddTag(p, Structures.SpotTag)
	p.Parent = parent
	return p
end

-- Placa com texto; a face da frente olha para cframe.LookVector
function Structures.sign(parent: Instance, text: string, cframe: CFrame, width: number?)
	local board = block(parent, "Placa", Vector3.new(width or 10, 2, 0.4), cframe, Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Fantasy
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(230, 200, 130)
	label.Text = text
	label.Parent = gui
end

function Structures.light(parent: BasePart, range: number, color: Color3)
	local l = Instance.new("PointLight")
	l.Range = range
	l.Brightness = 1.2
	l.Color = color
	l.Parent = parent
end

-- Fundação até o chão (para nada ficar flutuando em terreno irregular)
local function foundation(parent: Instance, cf: CFrame, width: number, depth: number, color: Color3)
	block(parent, "Fundacao", Vector3.new(width, 24, depth), cf * CFrame.new(0, -12, -depth / 2), color)
end

-- Abre espaço no Terrain (o mapa é de Terrain; no sandbox não faz diferença)
local function carve(cf: CFrame, size: Vector3)
	workspace.Terrain:FillBlock(cf, size, Enum.Material.Air)
end

-- Corredor de 24 + sala 24×24 com o baú no fundo
function Structures.dungeon(parent: Instance, cf: CFrame, chestId: string, title: string): Model
	local model = Instance.new("Model")
	model.Name = "Masmorra_" .. chestId
	model.Parent = parent
	local h = 12
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, -z)
	end
	carve(at(0, h / 2 + 0.5, 24.5), Vector3.new(28, h + 1, 51))
	foundation(model, cf, 28, 50, Color3.fromRGB(45, 43, 50))
	block(model, "Piso", Vector3.new(26, 0.4, 50), at(0, 0.2, 25), Color3.fromRGB(45, 43, 50))
	local function wall(name: string, size: Vector3, x: number, z: number)
		block(model, name, size, at(x, size.Y / 2, z), STONE)
	end
	wall("CorredorEsq", Vector3.new(2, h, 24), -5, 12)
	wall("CorredorDir", Vector3.new(2, h, 24), 5, 12)
	block(model, "CorredorTeto", Vector3.new(12, 1, 24), at(0, h + 0.5, 12), STONE)
	block(model, "Arco", Vector3.new(14, 3, 2), at(0, h + 1.5, 0), Color3.fromRGB(80, 76, 88))
	Structures.sign(model, title, at(0, h + 4, -0.4) * CFrame.Angles(0, math.pi, 0))
	wall("SalaFundo", Vector3.new(26, h, 2), 0, 48)
	wall("SalaEsq", Vector3.new(2, h, 24), -12, 36)
	wall("SalaDir", Vector3.new(2, h, 24), 12, 36)
	wall("SalaFrenteEsq", Vector3.new(8, h, 2), -8, 24)
	wall("SalaFrenteDir", Vector3.new(8, h, 2), 8, 24)
	block(model, "SalaTeto", Vector3.new(26, 1, 26), at(0, h + 0.5, 36), STONE)
	local lamp = block(model, "Lampiao", Vector3.new(0.6, 0.6, 0.6), at(0, h - 1, 36), Color3.fromRGB(255, 190, 110), Enum.Material.Neon)
	Structures.light(lamp, 22, Color3.fromRGB(255, 180, 110))
	local corridorLamp = block(model, "LampiaoCorredor", Vector3.new(0.5, 0.5, 0.5), at(0, h - 1, 10), Color3.fromRGB(255, 190, 110), Enum.Material.Neon)
	Structures.light(corridorLamp, 14, Color3.fromRGB(255, 180, 110))
	-- baú no fundo, com a frente virada para a entrada
	Structures.spot(model, "Chest", at(0, 0.4, 44) * CFrame.Angles(0, math.pi, 0), { ChestId = chestId })
	return model
end

-- Salão 36×34 com 4 tochas fora de ordem, o tomo da pista na entrada e a estante selada no fundo
function Structures.library(parent: Instance, cf: CFrame, libraryId: string): Model
	local library = RuneConfig.Libraries[libraryId]
	local model = Instance.new("Model")
	model.Name = "Biblioteca_" .. libraryId
	model.Parent = parent
	local h = 14
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, -z)
	end
	carve(at(0, h / 2 + 0.5, 17), Vector3.new(40, h + 1, 36))
	foundation(model, cf, 38, 36, Color3.fromRGB(78, 70, 66))
	block(model, "Piso", Vector3.new(36, 0.4, 34), at(0, 0.2, 17), Color3.fromRGB(90, 62, 42), Enum.Material.WoodPlanks)
	local function wall(name: string, size: Vector3, x: number, z: number)
		block(model, name, size, at(x, size.Y / 2, z), Color3.fromRGB(78, 70, 66))
	end
	wall("Fundo", Vector3.new(38, h, 2), 0, 34)
	wall("Esq", Vector3.new(2, h, 34), -18, 17)
	wall("Dir", Vector3.new(2, h, 34), 18, 17)
	wall("FrenteEsq", Vector3.new(14, h, 2), -11, 0)
	wall("FrenteDir", Vector3.new(14, h, 2), 11, 0)
	block(model, "Teto", Vector3.new(38, 1, 36), at(0, h + 0.5, 17), Color3.fromRGB(60, 55, 52))
	Structures.sign(model, library.Name, at(0, h - 2, -1.2) * CFrame.Angles(0, math.pi, 0), 14)
	local lamp = block(model, "Lustre", Vector3.new(1, 0.6, 1), at(0, h - 1.5, 17), Color3.fromRGB(255, 220, 150), Enum.Material.Neon)
	Structures.light(lamp, 26, Color3.fromRGB(255, 210, 150))
	-- tochas embaralhadas em relação à ordem da pista
	local o = library.Order
	local spots = { { o[4], -13, 8 }, { o[3], -13, 24 }, { o[1], 13, 24 }, { o[2], 13, 8 } }
	for _, s in spots do
		local element, x, z = s[1] :: string, s[2] :: number, s[3] :: number
		Structures.spot(model, "Torch", at(x, 0.4, z), { LibraryId = libraryId, Element = element })
	end
	Structures.spot(model, "Tome", at(5, 0.4, 5) * CFrame.Angles(0, math.pi, 0), { TomeId = library.Hint })
	Structures.spot(model, "Shelf", at(0, 0.4, 31.5) * CFrame.Angles(0, math.pi, 0), { LibraryId = libraryId })
	return model
end

-- Árvore simples (tronco + copa); kind "Pine" vira pinheiro
function Structures.tree(parent: Instance, ground: CFrame, scale: number, kind: string?)
	local model = Instance.new("Model")
	model.Name = "Arvore"
	local trunkH = 10 * scale
	block(model, "Tronco", Vector3.new(1.4 * scale, trunkH, 1.4 * scale), ground * CFrame.new(0, trunkH / 2, 0), Color3.fromRGB(85, 60, 40), Enum.Material.Wood)
	if kind == "Pine" then
		for i = 0, 2 do
			local w = (7 - i * 2) * scale
			local p = block(model, "Copa", Vector3.new(w, 3.2 * scale, w), ground * CFrame.new(0, trunkH * 0.55 + i * 3 * scale, 0) * CFrame.Angles(0, math.rad(45 * i), 0), Color3.fromRGB(45, 80, 60), Enum.Material.Grass)
			p.CanCollide = false
		end
	else
		local color = Color3.fromRGB(60, 110 + math.random(-15, 15), 55)
		local a = block(model, "Copa", Vector3.new(8, 7, 8) * scale, ground * CFrame.new(0, trunkH + 1.5 * scale, 0), color, Enum.Material.LeafyGrass)
		a.Shape = Enum.PartType.Ball
		a.CanCollide = false
		local b = block(model, "Copa2", Vector3.new(6, 5, 6) * scale, ground * CFrame.new(2 * scale, trunkH - 0.5 * scale, 1.5 * scale), color, Enum.Material.LeafyGrass)
		b.Shape = Enum.PartType.Ball
		b.CanCollide = false
	end
	model.Parent = parent
end

-- Flor prateada (pequena e brilhante)
function Structures.flower(parent: Instance, ground: CFrame, color: Color3)
	local stem = block(parent, "Haste", Vector3.new(0.15, 1, 0.15), ground * CFrame.new(0, 0.5, 0), Color3.fromRGB(70, 110, 80), Enum.Material.Grass)
	stem.CanCollide = false
	local petal = block(parent, "Flor", Vector3.new(0.7, 0.25, 0.7), ground * CFrame.new(0, 1.05, 0), color, Enum.Material.Neon)
	petal.CanCollide = false
end

-- Barreira do Véu (anel de paredes translúcidas) — bloqueia a Cidadela até o Ato 5
function Structures.barrier(parent: Instance, center: Vector3, radius: number, height: number, segments: number)
	local folder = Instance.new("Folder")
	folder.Name = "BarreiraDoVeu"
	folder:SetAttribute("RequiredAct", 5)
	folder.Parent = parent
	local seg = 2 * math.pi * radius / segments
	for i = 1, segments do
		local angle = (i / segments) * math.pi * 2
		local pos = center + Vector3.new(math.cos(angle) * radius, height / 2, math.sin(angle) * radius)
		local p = block(folder, "Veu", Vector3.new(seg + 1, height, 2), CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z)), Color3.fromRGB(150, 60, 90), Enum.Material.ForceField)
		p.Transparency = 0.3
		p.CastShadow = false
	end
end

return Structures
