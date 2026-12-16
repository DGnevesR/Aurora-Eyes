--!strict
-- IslandLook — visual da Ilha Celeste, rodado pela barra de comandos do Studio (e salvo no place):
--   IslandLook.materials()  cor/material PBR de cada peça (WorldConfig.Island.Materials)
--   IslandLook.water()      rios de Terrain Water (dá para nadar) + névoa das cachoeiras
--   IslandLook.lighting()   iluminação base (Future, bloom, raios de sol, profundidade)
-- Exemplo: local L=require(game.ServerScriptService.WorldGen.IslandLook) print(L.materials(), L.water(), L.lighting())

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)

local IslandLook = {}

local ISLAND = WorldConfig.Island

local function islandModel(): Instance?
	return workspace:FindFirstChild(ISLAND.ModelName)
end

-- Reaplica só cor/material/transparência (WorldConfig.Island.Materials) em todas as peças da ilha,
-- sem mexer em escala nem posição. Retorna quantas peças mudaram.
function IslandLook.materials(): number
	local island = islandModel()
	if not island then
		return 0
	end
	local MaterialService = game:GetService("MaterialService")
	pcall(function()
		(MaterialService :: any).Use2022Materials = true
	end)
	IslandLook.variants()
	local n = 0
	for _, part in island:GetDescendants() do
		if part:IsA("BasePart") then
			local look = ISLAND.Materials[string.match(part.Name, "__(%w+)$") or ""]
			if look then
				part.Color = look.Color
				part.Material = look.Material
				part.MaterialVariant = look.Variant or ""
				part.Transparency = look.Transparency or 0
				n += 1
			end
		end
	end
	return n
end

-- Cria/atualiza os MaterialVariant do chão (grama e terra próprias do jogo) em MaterialService.
function IslandLook.variants(): number
	local MaterialService = game:GetService("MaterialService")
	local n = 0
	for name, v in ISLAND.Variants do
		local mv = MaterialService:FindFirstChild(name)
		if not mv then
			mv = Instance.new("MaterialVariant")
			mv.Name = name
			mv.Parent = MaterialService
		end
		local variant = mv :: MaterialVariant
		variant.BaseMaterial = v.Base
		variant.ColorMap = v.Color
		variant.StudsPerTile = v.Tile
		n += 1
	end
	return n
end

-- Rios de água de verdade: enche o Terrain com Water nas faixas de WorldGen/RiverWater (geradas no
-- Blender a partir das malhas Rio_*__Agua). Dá para nadar, tem ondas e reflexo. Apaga o Terrain
-- antes (a ilha é toda de malhas; o Terrain só guarda a água). Rodar no Studio e salvar o place.
function IslandLook.water(): string
	local cfg = ISLAND.Water
	local runs = require(script.Parent.RiverWater) :: { { number } }
	local terrain = workspace.Terrain
	terrain:Clear()
	for _, r in runs do
		local x, z, len, h = r[1], r[2], r[3], r[4]
		terrain:FillBlock(CFrame.new(x, h - cfg.Depth / 2, z), Vector3.new(len, cfg.Depth, 4), Enum.Material.Water)
	end
	terrain.WaterColor = cfg.Color
	terrain.WaterTransparency = cfg.Transparency
	terrain.WaterReflectance = cfg.Reflectance
	terrain.WaterWaveSize = cfg.WaveSize
	terrain.WaterWaveSpeed = cfg.WaveSpeed

	-- névoa das cachoeiras: emissor de fumaça branca em cada peça de espuma
	local mist = 0
	local island = islandModel()
	if island then
		for _, part in island:GetDescendants() do
			if part:IsA("BasePart") and string.match(part.Name, "__Espuma$") then
				local old = part:FindFirstChild("Nevoa")
				if old then
					old:Destroy()
				end
				if cfg.Mist then
					local e = Instance.new("ParticleEmitter")
					e.Name = "Nevoa"
					e.Texture = "rbxasset://textures/particles/smoke_main.dds"
					e.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
					e.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.2, 0.6),
						NumberSequenceKeypoint.new(1, 1),
					})
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 18) })
					e.Lifetime = NumberRange.new(2, 3.5)
					e.Rate = 6
					e.Speed = NumberRange.new(4, 9)
					e.SpreadAngle = Vector2.new(40, 40)
					e.Rotation = NumberRange.new(0, 360)
					e.RotSpeed = NumberRange.new(-20, 20)
					e.EmissionDirection = Enum.NormalId.Top
					e.LightInfluence = 0.6
					e.Parent = part
					mist += 1
				end
			end
		end
	end
	return `água: {#runs} faixas; névoa em {mist} espumas`
end

-- Colisão: agora é WorldGen/IslandCollision (Terrain no chão + uma forma por peça). Atalho:
function IslandLook.collision(): string
	return (require(script.Parent.IslandCollision) :: any).build()
end

-- Iluminação base (WorldConfig.Island.Lighting). Rodar na barra de comandos e salvar o place.
function IslandLook.lighting(): string
	local Lighting = game:GetService("Lighting")
	local cfg = ISLAND.Lighting
	pcall(function()
		(Lighting :: any).Technology = cfg.Technology
	end)
	Lighting.Brightness = cfg.Brightness
	Lighting.ShadowSoftness = cfg.ShadowSoftness
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = cfg.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = cfg.EnvironmentSpecularScale
	Lighting.ExposureCompensation = cfg.ExposureCompensation
	local function ensure(className: string, name: string): any
		local inst = Lighting:FindFirstChildWhichIsA(className)
		if not inst then
			inst = Instance.new(className)
			inst.Name = name
			inst.Parent = Lighting
		end
		return inst
	end
	local bloom = ensure("BloomEffect", "Bloom")
	bloom.Intensity, bloom.Size, bloom.Threshold = cfg.Bloom.Intensity, cfg.Bloom.Size, cfg.Bloom.Threshold
	local rays = ensure("SunRaysEffect", "SunRays")
	rays.Intensity, rays.Spread = cfg.SunRays.Intensity, cfg.SunRays.Spread
	local dof = ensure("DepthOfFieldEffect", "Profundidade")
	dof.FarIntensity, dof.FocusDistance = cfg.DepthOfField.FarIntensity, cfg.DepthOfField.FocusDistance
	dof.InFocusRadius, dof.NearIntensity = cfg.DepthOfField.InFocusRadius, cfg.DepthOfField.NearIntensity
	-- (a Technology não pode ser lida nem escrita por script: se não mudou, troque em Lighting > Propriedades)
	return "luz: ok"
end

return IslandLook
