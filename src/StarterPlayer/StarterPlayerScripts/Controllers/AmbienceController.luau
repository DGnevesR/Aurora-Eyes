--!strict
-- AmbienceController — luz por região (Lighting + Atmosphere + ColorCorrection) trocando suave
-- ao cruzar a fronteira, faixa com o nome da região, noite mais escura, Lua de Sangue vermelha e
-- a aurora no céu à noite (vermelha na Lua de Sangue). Só visual: tudo local.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local RegionBanner = require(script.Parent.Parent.UI.RegionBanner)

local AmbienceController = {}

local player = Players.LocalPlayer

type State = { [string]: any }

local KEYS = { "Ambient", "OutdoorAmbient", "AtmoColor", "AtmoDecay", "Density", "Haze", "Glare", "Tint", "Saturation", "Contrast" }

local function ensure<T>(className: string, name: string): T
	local inst = Lighting:FindFirstChild(name) or Lighting:FindFirstChildWhichIsA(className)
	if not inst then
		inst = Instance.new(className)
		inst.Name = name
		inst.Parent = Lighting
	end
	return inst :: any
end

local function mix(a: any, b: any, t: number): any
	if typeof(a) == "Color3" then
		return (a :: Color3):Lerp(b, t)
	end
	return a + (b - a) * t
end

-- Reforça o clima da região: afasta cor/saturação/névoa do neutro (WorldConfig.Ambience.Strength)
local NEUTRAL_DENSITY = 0.3
local function strengthen(t: State)
	local s = WorldConfig.Ambience.Strength or 1
	local tint = t.Tint :: Color3
	t.Tint = Color3.new(
		math.clamp(1 + (tint.R - 1) * s, 0, 1),
		math.clamp(1 + (tint.G - 1) * s, 0, 1),
		math.clamp(1 + (tint.B - 1) * s, 0, 1)
	)
	t.Saturation = math.clamp((t.Saturation :: number) * s, -0.6, 0.4)
	t.Contrast = math.clamp((t.Contrast :: number) * s, 0, 0.3)
	local d = NEUTRAL_DENSITY + ((t.Density :: number) - NEUTRAL_DENSITY) * s
	t.Density = math.clamp(d, 0.2, WorldConfig.Ambience.MaxDensity or 0.5)
end

local function targetFor(region: WorldConfig.Region): State
	local t: State = table.clone(region.Light :: any)
	strengthen(t)
	local night = workspace:GetAttribute("Night") == true
	if night then
		t.Ambient = (t.Ambient :: Color3):Lerp(Color3.fromRGB(40, 40, 70), 0.45)
		t.OutdoorAmbient = (t.OutdoorAmbient :: Color3):Lerp(Color3.fromRGB(70, 75, 120), 0.45)
	end
	if workspace:GetAttribute("BloodMoon") == true then
		for k, v in WorldConfig.BloodMoon.Light do
			t[k] = v
		end
		t.OutdoorAmbient = Color3.fromRGB(140, 60, 65)
	end
	return t
end

---------------------------------------------------------------------------
-- Aurora: cortinas de Neon translúcidas bem alto, seguindo a câmera
---------------------------------------------------------------------------
local auroraFolder: Folder? = nil
local curtains: { BasePart } = {}

local function buildAurora()
	local folder = Instance.new("Folder")
	folder.Name = "Aurora"
	for i = 1, 6 do
		local p = Instance.new("Part")
		p.Name = "Cortina"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Size = Vector3.new(220, 60, 1)
		p.Transparency = 1
		p.Color = WorldConfig.Aurora.Colors[(i - 1) % #WorldConfig.Aurora.Colors + 1]
		p.Parent = folder
		curtains[i] = p
	end
	folder.Parent = workspace.CurrentCamera
	auroraFolder = folder
end

local auroraAlpha = 0
local function updateAurora(dt: number, now: number)
	local camera = workspace.CurrentCamera
	if not auroraFolder or auroraFolder.Parent ~= camera then
		table.clear(curtains)
		if auroraFolder then
			auroraFolder:Destroy()
		end
		buildAurora()
	end
	local night = workspace:GetAttribute("Night") == true
	local blood = workspace:GetAttribute("BloodMoon") == true
	auroraAlpha += ((if night then 1 else 0) - auroraAlpha) * math.min(1, dt * 0.5)
	local base = camera.CFrame.Position
	for i, p in curtains do
		local angle = -0.9 + i * 0.32
		local wave = math.sin(now * 0.15 + i) * 15
		local dist = WorldConfig.Aurora.Distance
		local pos = Vector3.new(base.X + math.sin(angle) * dist + wave, base.Y + WorldConfig.Aurora.Height + i * 6, base.Z - math.cos(angle) * dist)
		p.CFrame = CFrame.lookAt(pos, Vector3.new(base.X, pos.Y, base.Z)) * CFrame.Angles(0, 0, math.sin(now * 0.1 + i * 2) * 0.15)
		local color = if blood then WorldConfig.Aurora.BloodColor else WorldConfig.Aurora.Colors[(i - 1) % #WorldConfig.Aurora.Colors + 1]
		p.Color = p.Color:Lerp(color, math.min(1, dt))
		p.Transparency = 1 - auroraAlpha * (0.18 + 0.07 * math.sin(now * 0.7 + i))
	end
end

---------------------------------------------------------------------------

function AmbienceController.Start()
	local atmosphere = ensure("Atmosphere", "Atmosfera") :: Atmosphere
	local correction = ensure("ColorCorrectionEffect", "CorRegiao") :: ColorCorrectionEffect
	local current: State = table.clone(WorldConfig.Regions[1].Light :: any)
	local currentRegion: string? = nil

	RunService.RenderStepped:Connect(function(dt)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local pos = if root then root.Position else workspace.CurrentCamera.CFrame.Position
		local region = WorldConfig.regionAt(pos.X, pos.Z)
		if region.Id ~= currentRegion then
			if currentRegion ~= nil then
				local element = (region :: any).Element
				RegionBanner.show(region.Name, if element then `Terras de {element}` else nil)
			end
			currentRegion = region.Id
			player:SetAttribute("ClientRegion", region.Id)
		end
		local target = targetFor(region)
		local t = math.min(1, dt * WorldConfig.Ambience.BlendSpeed)
		for _, k in KEYS do
			current[k] = mix(current[k], target[k], t)
		end
		Lighting.Ambient = current.Ambient
		Lighting.OutdoorAmbient = current.OutdoorAmbient
		atmosphere.Color = current.AtmoColor
		atmosphere.Decay = current.AtmoDecay
		atmosphere.Density = current.Density
		atmosphere.Haze = current.Haze
		atmosphere.Glare = current.Glare
		correction.TintColor = current.Tint
		correction.Saturation = current.Saturation
		correction.Contrast = current.Contrast
		updateAurora(dt, os.clock())
	end)
end

return AmbienceController
