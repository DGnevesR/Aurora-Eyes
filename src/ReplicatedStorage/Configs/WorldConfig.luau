--!strict
-- WorldConfig — o mapa de Eldmar (seção 3): as 11 regiões (posição, relevo, luz, conteúdo),
-- estradas, ciclo dia/noite e Lua de Sangue. O gerador (ServerScriptService/WorldGen) lê daqui
-- para montar o Terrain no place; o AmbienceController (cliente) lê a luz de cada região.
--
-- Coordenadas em studs no plano XZ. Norte = -Z. O mar fica fora das regiões (nível SeaLevel).

local WorldConfig = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

export type Light = {
	Ambient: Color3,
	OutdoorAmbient: Color3,
	AtmoColor: Color3,
	AtmoDecay: Color3,
	Density: number,
	Haze: number,
	Glare: number,
	Tint: Color3,
	Saturation: number,
	Contrast: number,
}

export type Terrain = {
	Base: number, -- altura média do chão (studs acima do mar)
	Amp: number, -- variação do relevo
	Freq: number, -- escala do ruído (menor = morros mais largos)
	Surface: Enum.Material,
	Sub: Enum.Material,
	Feature: string?, -- "Mountains" | "Volcano" | "Coast" | "Cliffs" | "Dunes" | "Chasms" | "Lake" | "Plateau"
	SeaDir: Vector2?, -- Coast/Cliffs: para que lado fica o mar
}

export type POI = { Name: string, Offset: Vector2, Landmark: string? }

export type Region = {
	Id: string,
	Name: string,
	Order: number, -- ordem de progressão
	Center: Vector2,
	Radius: number,
	Element: string?, -- elemento do Santuário e dos cristais da região
	Terrain: Terrain,
	Light: Light,
	Dungeon: string?, -- ChestId (RuneConfig.Chests)
	Library: string?, -- LibraryId (RuneConfig.Libraries)
	POIs: { POI },
	Locked: boolean?, -- Cidadela: barreira até o Ato 5
}

local M = Enum.Material

-- Luz base (dia neutro); cada região sobrescreve só o que muda
local function light(over: { [string]: any }): Light
	local base: { [string]: any } = {
		Ambient = rgb(70, 70, 80),
		OutdoorAmbient = rgb(120, 120, 130),
		AtmoColor = rgb(199, 199, 199),
		AtmoDecay = rgb(106, 112, 125),
		Density = 0.3,
		Haze = 1,
		Glare = 0,
		Tint = rgb(255, 255, 255),
		Saturation = 0,
		Contrast = 0.05,
	}
	for k, v in over do
		base[k] = v
	end
	return base :: any
end

WorldConfig.Regions = {
	{
		Id = "ValeDeLumen",
		Name = "Vale de Lúmen",
		Order = 1,
		Center = Vector2.new(0, 620),
		Radius = 270,
		Element = "Natureza",
		Terrain = { Base = 12, Amp = 7, Freq = 1 / 140, Surface = M.Grass, Sub = M.Ground },
		Light = light({ AtmoColor = rgb(200, 205, 225), Density = 0.32, Haze = 1.6, Tint = rgb(235, 238, 255), Saturation = -0.15 }),
		Dungeon = "CriptaLumiar",
		POIs = {
			{ Name = "Vila Lumiar em Ruínas", Offset = Vector2.new(-60, 40), Landmark = "Ruins" },
			{ Name = "Torre do Vigia", Offset = Vector2.new(150, -90), Landmark = "Tower" },
			{ Name = "Campos de Flores Prateadas", Offset = Vector2.new(-120, -110), Landmark = "Flowers" },
		},
	},
	{
		Id = "BosqueDosSussurros",
		Name = "Bosque dos Sussurros",
		Order = 2,
		Center = Vector2.new(-540, 430),
		Radius = 270,
		Element = "Vento",
		Terrain = { Base = 18, Amp = 12, Freq = 1 / 110, Surface = M.LeafyGrass, Sub = M.Ground },
		Light = light({ Ambient = rgb(50, 70, 55), OutdoorAmbient = rgb(90, 120, 95), AtmoColor = rgb(170, 200, 170), Density = 0.42, Haze = 2.2, Tint = rgb(225, 245, 225) }),
		Library = "Sussurros",
		POIs = {
			{ Name = "Clareira do Eco", Offset = Vector2.new(80, 90), Landmark = "Stones" },
			{ Name = "Árvore Anciã", Offset = Vector2.new(-90, -60), Landmark = "BigTree" },
		},
	},
	{
		Id = "PortoLanterna",
		Name = "Porto Lanterna",
		Order = 3,
		Center = Vector2.new(-960, 20),
		Radius = 250,
		Element = "Gelo",
		Terrain = { Base = 6, Amp = 2, Freq = 1 / 160, Surface = M.Grass, Sub = M.Ground, Feature = "Coast", SeaDir = Vector2.new(-1, 0.2) },
		Light = light({ AtmoColor = rgb(215, 205, 180), AtmoDecay = rgb(140, 120, 95), Density = 0.28, Haze = 1.2, Tint = rgb(255, 245, 230), Saturation = 0.05 }),
		Dungeon = "EsgotosDoPorto",
		POIs = {
			{ Name = "Guilda dos Errantes", Offset = Vector2.new(30, -20), Landmark = "Town" },
			{ Name = "Cais das Lanternas", Offset = Vector2.new(-150, 40), Landmark = "Docks" },
		},
	},
	{
		Id = "PlaniciesDeCinza",
		Name = "Planícies de Cinza",
		Order = 4,
		Center = Vector2.new(480, 380),
		Radius = 290,
		Element = "Fogo",
		Terrain = { Base = 14, Amp = 8, Freq = 1 / 120, Surface = M.Basalt, Sub = M.Rock, Feature = "Volcano" },
		Light = light({ Ambient = rgb(90, 60, 50), OutdoorAmbient = rgb(150, 110, 90), AtmoColor = rgb(170, 130, 110), AtmoDecay = rgb(120, 60, 40), Density = 0.45, Haze = 2.5, Tint = rgb(255, 225, 205), Saturation = -0.1 }),
		Dungeon = "CoracaoDoVulcao",
		POIs = {
			{ Name = "Cratera Adormecida", Offset = Vector2.new(90, -80), Landmark = "Crater" },
			{ Name = "Vila Queimada", Offset = Vector2.new(-110, 90), Landmark = "Ruins" },
		},
	},
	{
		Id = "PicosDeGeada",
		Name = "Picos de Geada",
		Order = 5,
		Center = Vector2.new(860, -140),
		Radius = 310,
		Element = "Gelo",
		Terrain = { Base = 40, Amp = 70, Freq = 1 / 90, Surface = M.Snow, Sub = M.Rock, Feature = "Mountains" },
		Light = light({ Ambient = rgb(80, 90, 110), OutdoorAmbient = rgb(150, 165, 190), AtmoColor = rgb(225, 235, 255), AtmoDecay = rgb(150, 170, 200), Density = 0.4, Haze = 1.8, Glare = 0.3, Tint = rgb(235, 245, 255) }),
		Library = "Mosteiro",
		POIs = {
			{ Name = "Mosteiro de Gelo", Offset = Vector2.new(0, 0), Landmark = "Monastery" },
			{ Name = "Passo do Lobo Branco", Offset = Vector2.new(-160, 120), Landmark = "Stones" },
		},
	},
	{
		Id = "CostaDasTempestades",
		Name = "Costa das Tempestades",
		Order = 6,
		Center = Vector2.new(-980, -560),
		Radius = 260,
		Element = "Raio",
		Terrain = { Base = 28, Amp = 10, Freq = 1 / 100, Surface = M.Grass, Sub = M.Rock, Feature = "Cliffs", SeaDir = Vector2.new(-0.8, -0.6) },
		Light = light({ Ambient = rgb(55, 60, 75), OutdoorAmbient = rgb(90, 95, 115), AtmoColor = rgb(120, 130, 150), AtmoDecay = rgb(70, 75, 95), Density = 0.5, Haze = 2.8, Tint = rgb(210, 220, 240), Saturation = -0.3, Contrast = 0.12 }),
		Dungeon = "GrutaDoTrovao",
		POIs = {
			{ Name = "Farol Partido", Offset = Vector2.new(-120, -90), Landmark = "Tower" },
			{ Name = "Penhasco dos Raios", Offset = Vector2.new(90, 60), Landmark = "Stones" },
		},
	},
	{
		Id = "VelMorra",
		Name = "Vel'Morra",
		Order = 7,
		Center = Vector2.new(-420, -330),
		Radius = 230,
		Element = "Arcano",
		Terrain = { Base = 10, Amp = 4, Freq = 1 / 130, Surface = M.Slate, Sub = M.Mud },
		Light = light({ Ambient = rgb(70, 50, 80), OutdoorAmbient = rgb(110, 90, 120), AtmoColor = rgb(170, 140, 180), AtmoDecay = rgb(110, 70, 120), Density = 0.42, Haze = 2, Tint = rgb(245, 225, 255), Saturation = 0.1 }),
		Dungeon = "CatacumbasDeVelMorra",
		POIs = {
			{ Name = "Mercado das Lanternas", Offset = Vector2.new(0, 0), Landmark = "Town" },
			{ Name = "Casa de Leilões", Offset = Vector2.new(70, -70), Landmark = "Hall" },
		},
	},
	{
		Id = "DesertoEstelar",
		Name = "Deserto Estelar",
		Order = 8,
		Center = Vector2.new(260, -380),
		Radius = 330,
		Element = "Estelar",
		Terrain = { Base = 10, Amp = 14, Freq = 1 / 150, Surface = M.Sand, Sub = M.Sandstone, Feature = "Dunes" },
		Light = light({ Ambient = rgb(100, 85, 70), OutdoorAmbient = rgb(170, 150, 120), AtmoColor = rgb(240, 215, 180), AtmoDecay = rgb(180, 130, 90), Density = 0.3, Haze = 1.5, Glare = 0.6, Tint = rgb(255, 240, 220), Saturation = 0.05 }),
		Library = "Observatorio",
		POIs = {
			{ Name = "Observatório Antigo", Offset = Vector2.new(0, 0), Landmark = "Observatory" },
			{ Name = "Cemitério de Estrelas", Offset = Vector2.new(-150, 110), Landmark = "Stones" },
		},
	},
	{
		Id = "FendaDoVazio",
		Name = "Fenda do Vazio",
		Order = 9,
		Center = Vector2.new(560, -820),
		Radius = 270,
		Element = "Vazio",
		Terrain = { Base = 18, Amp = 6, Freq = 1 / 100, Surface = M.Basalt, Sub = M.Slate, Feature = "Chasms" },
		Light = light({ Ambient = rgb(50, 30, 70), OutdoorAmbient = rgb(80, 60, 110), AtmoColor = rgb(110, 80, 150), AtmoDecay = rgb(60, 20, 100), Density = 0.5, Haze = 2.6, Tint = rgb(225, 205, 255), Saturation = -0.2, Contrast = 0.15 }),
		Dungeon = "FendaProfunda",
		POIs = {
			{ Name = "Borda do Véu", Offset = Vector2.new(-80, 60), Landmark = "Crystals" },
			{ Name = "Ponte Quebrada", Offset = Vector2.new(110, -40), Landmark = "Ruins" },
		},
	},
	{
		Id = "CatedralAfundada",
		Name = "Catedral Afundada",
		Order = 10,
		Center = Vector2.new(-300, -880),
		Radius = 250,
		Element = "Sagrado",
		Terrain = { Base = 10, Amp = 5, Freq = 1 / 120, Surface = M.Grass, Sub = M.Mud, Feature = "Lake" },
		Light = light({ Ambient = rgb(80, 85, 95), OutdoorAmbient = rgb(140, 150, 165), AtmoColor = rgb(200, 215, 225), AtmoDecay = rgb(120, 150, 170), Density = 0.38, Haze = 2, Glare = 0.2, Tint = rgb(240, 250, 255) }),
		Library = "Catedral",
		POIs = {
			{ Name = "Nave Submersa", Offset = Vector2.new(0, 0), Landmark = "Cathedral" },
			{ Name = "Margem dos Peregrinos", Offset = Vector2.new(140, 110), Landmark = "Stones" },
		},
	},
	{
		Id = "CidadelaDeVesper",
		Name = "Cidadela de Vesper",
		Order = 11,
		Center = Vector2.new(120, -1280),
		Radius = 270,
		Element = nil,
		Terrain = { Base = 34, Amp = 3, Freq = 1 / 160, Surface = M.Pavement, Sub = M.Rock, Feature = "Plateau" },
		Light = light({ Ambient = rgb(70, 60, 60), OutdoorAmbient = rgb(120, 105, 105), AtmoColor = rgb(160, 140, 140), AtmoDecay = rgb(90, 50, 60), Density = 0.45, Haze = 2.2, Tint = rgb(255, 230, 230), Saturation = -0.25, Contrast = 0.15 }),
		Dungeon = "CofreDoRei",
		Locked = true,
		POIs = {
			{ Name = "Portões de Vesper", Offset = Vector2.new(0, 200), Landmark = "Gate" },
			{ Name = "Torre do Colecionador", Offset = Vector2.new(0, -40), Landmark = "Tower" },
		},
	},
} :: { Region }

-- Estradas (pares de Ids)
WorldConfig.Roads = {
	{ "ValeDeLumen", "BosqueDosSussurros" },
	{ "ValeDeLumen", "PlaniciesDeCinza" },
	{ "BosqueDosSussurros", "PortoLanterna" },
	{ "BosqueDosSussurros", "VelMorra" },
	{ "PortoLanterna", "CostaDasTempestades" },
	{ "VelMorra", "CostaDasTempestades" },
	{ "VelMorra", "DesertoEstelar" },
	{ "VelMorra", "CatedralAfundada" },
	{ "PlaniciesDeCinza", "PicosDeGeada" },
	{ "PlaniciesDeCinza", "DesertoEstelar" },
	{ "DesertoEstelar", "FendaDoVazio" },
	{ "PicosDeGeada", "FendaDoVazio" },
	{ "CatedralAfundada", "CidadelaDeVesper" },
	{ "FendaDoVazio", "CidadelaDeVesper" },
}
WorldConfig.RoadWidth = 9

function WorldConfig.region(id: string): Region?
	for _, r in WorldConfig.Regions do
		if r.Id == id then
			return r
		end
	end
	return nil
end

-- Região dominante num ponto (pela distância normalizada ao centro) e sua "força" 0..1
function WorldConfig.regionAt(x: number, z: number): (Region, number)
	local best, bestN = WorldConfig.Regions[1], math.huge
	for _, r in WorldConfig.Regions do
		local n = (Vector2.new(x, z) - r.Center).Magnitude / r.Radius
		if n < bestN then
			best, bestN = r, n
		end
	end
	return best, bestN
end

---------------------------------------------------------------------------
-- Terreno
---------------------------------------------------------------------------
WorldConfig.Terrain = {
	SeaLevel = 0,
	SeaFloor = -40,
	Bedrock = -48,
	Voxel = 4,
	Bounds = { MinX = -1320, MaxX = 1260, MinZ = -1640, MaxZ = 980 }, -- área gerada
	CoastStart = 1.25, -- distância normalizada (região mais próxima) em que começa a descer para o mar
	CoastEnd = 1.75,
	Seed = 7,
}

---------------------------------------------------------------------------
-- Dia, noite e Lua de Sangue
---------------------------------------------------------------------------
WorldConfig.Day = {
	LengthMinutes = 20, -- um dia inteiro em minutos reais
	StartClock = 9, -- hora em que o servidor começa
	NightStart = 18.5,
	NightEnd = 5.5,
}
WorldConfig.BloodMoon = { -- o +15% de dano das magias fica em SpellConfig.BloodMoonMult
	EveryNights = 4, -- 1 a cada 4 noites
	AuroraChargeMult = 1.5, -- Modo Aurora carrega mais rápido (Fase 7)
	RunesPerSpot = 1,
	Light = { Tint = rgb(255, 170, 170), AtmoColor = rgb(170, 40, 50), AtmoDecay = rgb(120, 20, 30), Density = 0.42, Saturation = -0.1 },
}
WorldConfig.Aurora = { -- aurora no céu à noite (verde/azul; vermelha na Lua de Sangue)
	Height = 190, -- acima da câmera
	Distance = 330, -- perto o bastante para a névoa da Atmosphere não esconder
	Colors = { rgb(60, 230, 160), rgb(70, 150, 255), rgb(170, 90, 255) },
	BloodColor = rgb(230, 40, 60),
}

---------------------------------------------------------------------------
-- Descobertas e ambiente
---------------------------------------------------------------------------
WorldConfig.POI = {
	Radius = 40, -- chegar a esta distância do marcador descobre o lugar
	XP = 50,
	CheckInterval = 1,
}
WorldConfig.Ambience = {
	BlendSpeed = 1.2, -- quão rápido a luz troca ao cruzar a fronteira (por segundo)
	BannerSeconds = 3,
}
WorldConfig.EnemySpawnsPerRegion = 6
WorldConfig.BloodRuneSpotsPerRegion = 2
WorldConfig.GatherNodesPerRegion = { Crystals = 4, Veins = 3, Flowers = 3 }

return WorldConfig
