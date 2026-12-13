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
	Locked: boolean?, -- barreira até um ato da história
	ExtraElements: { string }?, -- santuários de outros elementos nesta região
	Reserved: boolean?, -- área reservada: o gerador não coloca nada
	Hub: Vector2?, -- deslocamento (a partir do Center) onde ficam Altar e Santuários; padrão = Center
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

-- Ilha Celeste: 7 regiões, seguindo a imagem de referência. A geometria (terreno, rios, pontes,
-- construções, Yggdrasil) vem do Blender (pasta blender/ → assets/IlhaCeleste/*.fbx) e fica em
-- workspace.IlhaCeleste; aqui só os dados de jogo de cada região.
-- Coordenada = ((px - 480) * 4, (py - 390) * 4), com px/py na imagem de referência.
WorldConfig.Regions = {
	{
		Id = "TorreBiblioteca",
		Name = "Torre do Saber",
		Order = 1,
		Center = Vector2.new(-1220, -20),
		Radius = 420,
		Element = "Arcano",
		Terrain = { Base = 6, Amp = 8, Freq = 1 / 200, Surface = M.Grass, Sub = M.Ground },
		Light = light({ AtmoColor = rgb(200, 205, 225), Density = 0.3, Haze = 1.4, Tint = rgb(240, 240, 255), Saturation = -0.05 }),
		Library = "Sussurros",
		Dungeon = "EsgotosDoPorto",
		Hub = Vector2.new(200, -160), -- praça de nascimento
		POIs = {
			{ Name = "Torre do Arquimago", Offset = Vector2.new(-140, -340) },
			{ Name = "Biblioteca Antiga", Offset = Vector2.new(-100, -132) },
			{ Name = "Vila da Torre", Offset = Vector2.new(108, 60) },
		},
	},
	{
		Id = "RuinasAncestrais",
		Name = "Ruínas Ancestrais",
		Order = 2,
		Center = Vector2.new(-380, 440),
		Radius = 400,
		Element = "Sagrado",
		ExtraElements = { "Vazio" },
		Terrain = { Base = 6, Amp = 14, Freq = 1 / 150, Surface = M.Grass, Sub = M.Ground },
		Light = light({ Ambient = rgb(80, 80, 95), OutdoorAmbient = rgb(140, 145, 160), AtmoColor = rgb(200, 210, 225), Density = 0.36, Haze = 1.9, Tint = rgb(240, 245, 255) }),
		Library = "Catedral",
		Dungeon = "CriptaLumiar",
		POIs = {
			{ Name = "Ruínas Ancestrais", Offset = Vector2.new(0, 0) },
			{ Name = "Arco Ancestral", Offset = Vector2.new(-10, 70) },
		},
	},
	{
		Id = "VilasRuina",
		Name = "Vilas do Rio",
		Order = 3,
		Center = Vector2.new(660, 120),
		Radius = 440,
		Element = "Fogo",
		Terrain = { Base = 6, Amp = 11, Freq = 1 / 170, Surface = M.Grass, Sub = M.Ground },
		Light = light({ AtmoColor = rgb(215, 205, 180), AtmoDecay = rgb(140, 120, 95), Density = 0.28, Haze = 1.2, Tint = rgb(255, 245, 230), Saturation = 0.05 }),
		Dungeon = "CatacumbasDeVelMorra",
		POIs = {
			{ Name = "Vila do Rio", Offset = Vector2.new(-188, -88) },
			{ Name = "Vila das Pedras", Offset = Vector2.new(112, 152) },
			{ Name = "Construção em Ruínas", Offset = Vector2.new(372, 80) },
		},
	},
	{
		Id = "PostoGuilda",
		Name = "Montes da Guilda",
		Order = 4,
		Center = Vector2.new(-720, -700),
		Radius = 440,
		Element = "Gelo",
		ExtraElements = { "Vento" },
		Terrain = { Base = 80, Amp = 380, Freq = 1 / 210, Surface = M.Rock, Sub = M.Rock, Feature = "Mountains" },
		Light = light({ Ambient = rgb(80, 90, 110), OutdoorAmbient = rgb(150, 165, 190), AtmoColor = rgb(225, 235, 255), AtmoDecay = rgb(150, 170, 200), Density = 0.36, Haze = 1.6, Glare = 0.3, Tint = rgb(235, 245, 255) }),
		Library = "Mosteiro",
		Dungeon = "CoracaoDoVulcao",
		Hub = Vector2.new(38, 292), -- ao sul do posto da guilda (o centro é o pico)
		POIs = {
			{ Name = "Posto Avançado da Guilda", Offset = Vector2.new(48, 172) },
			{ Name = "Pico da Guilda", Offset = Vector2.new(0, 0) },
		},
	},
	{
		Id = "MontanhaCachoeira",
		Name = "Monte da Cachoeira",
		Order = 5,
		Center = Vector2.new(1340, -240),
		Radius = 290,
		Element = "Raio",
		Terrain = { Base = 140, Amp = 430, Freq = 1 / 200, Surface = M.Rock, Sub = M.Rock, Feature = "Mountains" },
		Light = light({ Ambient = rgb(55, 60, 75), OutdoorAmbient = rgb(90, 95, 115), AtmoColor = rgb(150, 160, 180), AtmoDecay = rgb(70, 75, 95), Density = 0.45, Haze = 2.4, Tint = rgb(215, 225, 240), Saturation = -0.2, Contrast = 0.1 }),
		Dungeon = "GrutaDoTrovao",
		Hub = Vector2.new(-100, 160), -- pé da montanha, perto da ponte
		POIs = {
			{ Name = "Cachoeira da Montanha", Offset = Vector2.new(-12, -120) },
		},
	},
	{
		Id = "Yggdrasil",
		Name = "Yggdrasil",
		Order = 6,
		Center = Vector2.new(660, -620),
		Radius = 340,
		Element = "Natureza",
		ExtraElements = { "Estelar" },
		Terrain = { Base = 34, Amp = 6, Freq = 1 / 120, Surface = M.LeafyGrass, Sub = M.Ground },
		Light = light({ Ambient = rgb(55, 75, 55), OutdoorAmbient = rgb(100, 130, 100), AtmoColor = rgb(180, 215, 175), Density = 0.4, Haze = 2, Tint = rgb(230, 250, 225), Saturation = 0.08 }),
		Library = "Observatorio",
		Dungeon = "FendaProfunda",
		Hub = Vector2.new(60, 230), -- ao sul do tronco
		POIs = {
			{ Name = "Yggdrasil", Offset = Vector2.new(0, -12) },
			{ Name = "Pedras Rúnicas", Offset = Vector2.new(300, 0) },
		},
	},
	{
		Id = "Centro",
		Name = "Planície Central",
		Order = 7,
		Center = Vector2.new(20, -240),
		Radius = 340,
		Element = nil,
		Terrain = { Base = 0, Amp = 0, Freq = 1 / 200, Surface = M.Grass, Sub = M.Ground },
		Light = light({ AtmoColor = rgb(210, 210, 225), Density = 0.28, Haze = 1.2, Tint = rgb(250, 248, 255) }),
		Reserved = true, -- terreno plano reservado: nada é gerado aqui por enquanto
		POIs = {},
	},
} :: { Region }

-- Região onde o jogador nasce e o ponto da praça de nascimento (com o pátio de treino ao norte)
WorldConfig.StartRegion = "TorreBiblioteca"
WorldConfig.StartPoint = Vector2.new(-1020, -180)

-- Estradas (pares de Ids) — no mapa novo elas já vêm desenhadas no terreno do Blender
WorldConfig.Roads = {
	{ "TorreBiblioteca", "PostoGuilda" },
	{ "TorreBiblioteca", "RuinasAncestrais" },
	{ "PostoGuilda", "Centro" },
	{ "Centro", "Yggdrasil" },
	{ "Centro", "VilasRuina" },
	{ "Centro", "RuinasAncestrais" },
	{ "RuinasAncestrais", "VilasRuina" },
	{ "Yggdrasil", "VilasRuina" },
	{ "VilasRuina", "MontanhaCachoeira" },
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

-- Ilha Celeste (malhas importadas do Blender)
WorldConfig.Island = {
	ModelName = "IlhaCeleste", -- workspace.IlhaCeleste: onde ficam as peças importadas
	RayTop = 1200, -- altura de onde o gerador lança o raio para achar o chão
	RayDepth = 2400,
	WaterPrefixes = { "Rio_", "Cachoeira" }, -- peças de água (sem colisão; o gerador não põe nada nelas)
	-- Colisão (WorldGen/IslandCollision.build(), no Studio, depois salvar): as malhas são só visuais.
	-- O chão é Terrain logo abaixo da malha; cada tronco/pedra/parede/ponte ganha uma forma invisível.
	Collision = {
		SinkBelowMesh = 0.35, -- studs: o Terrain fica este tanto abaixo da malha (escondido por ela)
		GroundThickness = 12, -- studs: espessura do chão de Terrain
		-- O Roblox desenha a superfície do Terrain ~meio voxel acima da ocupação escrita (medido no
		-- Studio: +2 studs em média, igual em qualquer altura). Compensado ao escrever.
		VoxelBias = 2,
		SnapGap = 1, -- studs: objeto do mapa mais alto que isso acima do chão desce (IslandCollision.snapMap)
	},
	-- Rede de segurança: quem cair abaixo disto volta ao último chão firme (sem morrer)
	FallRescue = {
		BelowY = -120, -- o topo mais baixo da ilha é ~-16 (leito de rio)
		SafeSampleSeconds = 0.5, -- de quanto em quanto tempo guarda a posição no chão
		Penalty = 0, -- dano ao ser resgatado (0 = nenhum)
	},
	-- O gerador procura o chão "atravessando" estas peças (árvores, pedras, copa) e o modelo de vegetação
	GroundIgnorePrefixes = { "Arvores", "Pedras", "Juncos", "RaizesPenduradas", "Yggdrasil_Copa" },
	FallenPartsDestroyHeight = -600, -- quem cai da ilha some aqui e renasce
	-- O Import 3D gira o FBX 180° no eixo Y; o gerador desfaz isso.
	ImportYaw = 180,
	-- Cada MeshPart se chama "<objeto>__<Material do Blender>": cor, material e transparência.
	-- Materiais PBR do Roblox (2022): têm textura, relevo e brilho próprios; a cor tinge a textura.
	Materials = {
		Grama = { Color = Color3.fromRGB(86, 128, 56), Material = Enum.Material.Grass },
		GramaClara = { Color = Color3.fromRGB(116, 152, 70), Material = Enum.Material.LeafyGrass },
		GramaSeca = { Color = Color3.fromRGB(150, 140, 84), Material = Enum.Material.Grass },
		Rocha = { Color = Color3.fromRGB(128, 122, 114), Material = Enum.Material.Rock },
		RochaEscura = { Color = Color3.fromRGB(82, 78, 76), Material = Enum.Material.Basalt },
		Penhasco = { Color = Color3.fromRGB(104, 92, 80), Material = Enum.Material.Rock },
		Terra = { Color = Color3.fromRGB(140, 110, 78), Material = Enum.Material.Ground },
		Areia = { Color = Color3.fromRGB(196, 178, 132), Material = Enum.Material.Sand },
		-- a água dos rios é Terrain (dá para nadar); a malha fica invisível (só marca onde o rio passa)
		Agua = { Color = Color3.fromRGB(60, 130, 150), Material = Enum.Material.Glass, Transparency = 1 },
		Cachoeira = { Color = Color3.fromRGB(210, 236, 248), Material = Enum.Material.Glass, Transparency = 0.15 },
		Espuma = { Color = Color3.fromRGB(236, 246, 250), Material = Enum.Material.Snow, Transparency = 0.1 },
		Pedra = { Color = Color3.fromRGB(150, 146, 138), Material = Enum.Material.Cobblestone },
		PedraVelha = { Color = Color3.fromRGB(112, 122, 104), Material = Enum.Material.Cobblestone },
		Madeira = { Color = Color3.fromRGB(118, 82, 52), Material = Enum.Material.WoodPlanks },
		Telhado = { Color = Color3.fromRGB(156, 70, 50), Material = Enum.Material.ClayRoofTiles },
		TelhadoAzul = { Color = Color3.fromRGB(66, 88, 124), Material = Enum.Material.RoofShingles },
		Parede = { Color = Color3.fromRGB(220, 204, 174), Material = Enum.Material.Plaster },
		Folha = { Color = Color3.fromRGB(66, 118, 50), Material = Enum.Material.LeafyGrass },
		FolhaDourada = { Color = Color3.fromRGB(200, 166, 72), Material = Enum.Material.LeafyGrass },
		Folhagem = { Color = Color3.fromRGB(88, 146, 64), Material = Enum.Material.LeafyGrass },
		Junco = { Color = Color3.fromRGB(112, 140, 62), Material = Enum.Material.Grass },
		Casca = { Color = Color3.fromRGB(92, 66, 44), Material = Enum.Material.Wood },
		Luz = { Color = Color3.fromRGB(255, 214, 120), Material = Enum.Material.Neon },
		-- flora (blender/flora.py)
		Musgo = { Color = Color3.fromRGB(100, 134, 50), Material = Enum.Material.Grass },
		FolhaEscura = { Color = Color3.fromRGB(40, 88, 58), Material = Enum.Material.LeafyGrass },
		FlorRosa = { Color = Color3.fromRGB(236, 152, 188), Material = Enum.Material.LeafyGrass },
		FolhaSalgueiro = { Color = Color3.fromRGB(146, 174, 78), Material = Enum.Material.LeafyGrass },
		CascaClara = { Color = Color3.fromRGB(226, 222, 210), Material = Enum.Material.Wood },
		FolhaOuro = { Color = Color3.fromRGB(232, 182, 58), Material = Enum.Material.LeafyGrass },
		Cristal = { Color = Color3.fromRGB(110, 196, 255), Material = Enum.Material.Neon, Transparency = 0.1 },
		CristalAmbar = { Color = Color3.fromRGB(255, 170, 56), Material = Enum.Material.Neon, Transparency = 0.1 },
		Galho = { Color = Color3.fromRGB(92, 66, 44), Material = Enum.Material.Wood },
	},
	-- Água dos rios em Terrain (Generate.water(); faixas em WorldGen/RiverWater, gerado no Blender)
	Water = {
		Depth = 14, -- studs de água abaixo da superfície (o leito do rio fica a ~10)
		Color = Color3.fromRGB(38, 104, 118),
		Transparency = 0.45,
		Reflectance = 0.55,
		WaveSize = 0.12,
		WaveSpeed = 10,
		Mist = true, -- névoa branca subindo da espuma das cachoeiras
	},
	-- Iluminação base (Generate.lighting(); o AmbienceController ainda troca cor/névoa por região)
	Lighting = {
		Technology = Enum.Technology.Future,
		Brightness = 2.6,
		ShadowSoftness = 0.25,
		EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 1,
		ExposureCompensation = 0.1,
		Bloom = { Intensity = 0.5, Size = 28, Threshold = 1.5 },
		SunRays = { Intensity = 0.07, Spread = 0.75 },
		DepthOfField = { FarIntensity = 0.12, FocusDistance = 220, InFocusRadius = 180, NearIntensity = 0 },
	},
	-- Mar de nuvens bem abaixo da ilha (visual)
	CloudSea = {
		Count = 70,
		Puffs = 5, -- bolas por nuvem
		Spread = 4200, -- studs para cada lado do centro
		Height = -1500,
		Flatten = 0.32, -- altura / largura de cada bola
		HeightJitter = 90,
		MinSize = 600,
		MaxSize = 1300,
		Color = Color3.fromRGB(245, 246, 252),
		Transparency = 0.25,
	},
	-- Caixa (centro e tamanho, em studs) de cada FBX como saiu do Blender. Generate.island() usa isto
	-- para corrigir a escala e a posição que o importador do Studio der a cada modelo.
	Pieces = {
		Ilha_Agua = { Center = Vector3.new(250.2, -180.1, 75.6), Size = Vector3.new(2852.4, 770.3, 1593.8) },
		Ilha_Caminhos = { Center = Vector3.new(96.0, 193.3, -74.9), Size = Vector3.new(2368.1, 391.4, 1056.9) },
		Ilha_Construcoes = { Center = Vector3.new(-259.9, 236.7, -97.5), Size = Vector3.new(2324.8, 480.2, 996.0) },
		Ilha_Pontes = { Center = Vector3.new(149.6, 60.8, -60.9), Size = Vector3.new(2174.5, 141.7, 901.2) },
		Ilha_Ruinas = { Center = Vector3.new(304.5, 43.9, 351.9), Size = Vector3.new(1626.5, 100.8, 416.1) },
		Ilha_Subsolo = { Center = Vector3.new(12.0, -530.4, 84.0), Size = Vector3.new(3264.0, 1695.9, 2328.0) },
		Ilha_Terreno = { Center = Vector3.new(12.0, 231.2, 84.0), Size = Vector3.new(3264.0, 493.6, 2328.0) },
		Ilha_Vegetacao = { Center = Vector3.new(28.7, 229.8, -52.3), Size = Vector3.new(3125.4, 480.5, 1931.7) },
		Ilha_Yggdrasil = { Center = Vector3.new(34.4, 188.4, 76.0), Size = Vector3.new(3275.8, 1340.1, 2414.1) },
	} :: { [string]: { Center: Vector3, Size: Vector3 } },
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
	-- Fase 6 da jogabilidade: clima mais marcado por região. Afasta tint/saturação/névoa do neutro
	-- por este fator (1 = como está em Regions[].Light).
	Strength = 1.7,
	MaxDensity = 0.5, -- teto da névoa depois do reforço (acima disso some o horizonte)
}
WorldConfig.EnemySpawnsPerRegion = 6
WorldConfig.BloodRuneSpotsPerRegion = 2
WorldConfig.GatherNodesPerRegion = { Crystals = 4, Veins = 3, Flowers = 3 }

return WorldConfig
