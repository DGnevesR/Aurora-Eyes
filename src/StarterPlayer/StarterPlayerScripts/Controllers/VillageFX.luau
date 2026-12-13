--!strict
-- VillageFX — dá vida às construções da vila (Configs/VillageConfig): as peças marcadoras
-- "*__FX_Fumaca" viram fumaça saindo da chaminé, "*__FX_Luz" viram a luz quente do lampião, e o
-- vidro "*__Luz" acende (Neon). "*__FX_Fogo" vira o fogo da forja (chamas + luz piscando) e "*__Brasa"
-- acende em laranja. "*__Runa" (runas da torre do mago) vira Neon azul pulsando e "*__FX_Runa" uma luz
-- azul que pulsa junto. Só visual, local; pega também construções que chegarem depois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local VillageConfig = require(ReplicatedStorage.Configs.VillageConfig)

local VillageFX = {}

local FX = VillageConfig.FX

local function hide(part: BasePart)
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

local function smoke(part: BasePart)
	local cfg = FX.Fumaca
	hide(part)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Fumaca"
	e.Texture = cfg.Texture
	e.Color = ColorSequence.new(cfg.Color)
	e.Rate = cfg.Rate
	e.Lifetime = cfg.Lifetime
	e.Speed = cfg.Speed
	e.SpreadAngle = Vector2.new(cfg.Spread, cfg.Spread)
	e.Acceleration = cfg.Wind
	e.EmissionDirection = Enum.NormalId.Top
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, cfg.SizeStart),
		NumberSequenceKeypoint.new(1, cfg.SizeEnd),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, cfg.TransparencyStart),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.LightInfluence = 1
	e.Parent = part
end

local function lamp(part: BasePart)
	local cfg = FX.Luz
	hide(part)
	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = cfg.Range
	light.Brightness = cfg.Brightness
	light.Shadows = true
	light.Parent = part
end

local flickers: { PointLight } = {}
local runes: { BasePart } = {}
local runeLights: { PointLight } = {}

local function fire(part: BasePart)
	local cfg = FX.Fogo
	hide(part)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Fogo"
	e.Texture = cfg.Texture
	e.Color = ColorSequence.new(cfg.ColorStart, cfg.ColorEnd)
	e.Rate = cfg.Rate
	e.Lifetime = cfg.Lifetime
	e.Speed = cfg.Speed
	e.SpreadAngle = Vector2.new(cfg.Spread, cfg.Spread)
	e.EmissionDirection = Enum.NormalId.Top
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, cfg.SizeStart),
		NumberSequenceKeypoint.new(1, cfg.SizeEnd),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.LightEmission = cfg.Brilho
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = part
	local light = Instance.new("PointLight")
	light.Color = cfg.LightColor
	light.Range = cfg.LightRange
	light.Brightness = cfg.LightBrightness
	light.Shadows = true
	light.Parent = part
	table.insert(flickers, light)
end

local function apply(inst: Instance)
	if not inst:IsA("BasePart") or inst:GetAttribute("VilaFX") then
		return
	end
	local name = inst.Name
	if string.match(name, "__FX_Fumaca%d*$") then
		smoke(inst)
	elseif string.match(name, "__FX_Luz%d*$") then
		lamp(inst)
	elseif string.match(name, "__FX_Fogo%d*$") then
		fire(inst)
	elseif string.match(name, "__FX_Runa%d*$") then
		hide(inst)
		local cfg = FX.Runa
		local light = Instance.new("PointLight")
		light.Color = cfg.LightColor
		light.Range = cfg.LightRange
		light.Brightness = cfg.LightBrightness
		light.Parent = inst
		table.insert(runeLights, light)
	elseif string.match(name, "__Runa$") then
		inst.Material = Enum.Material.Neon
		inst.Color = FX.Runa.Color
		table.insert(runes, inst)
	elseif string.match(name, "__Brasa$") then
		inst.Material = Enum.Material.Neon
		inst.Color = FX.Brasa.Color
	elseif string.match(name, "__Luz$") then
		inst.Material = Enum.Material.Neon
		inst.Color = FX.Luz.GlassColor
	else
		return
	end
	inst:SetAttribute("VilaFX", true)
end

function VillageFX.Start()
	for _, inst in workspace:GetDescendants() do
		apply(inst)
	end
	workspace.DescendantAdded:Connect(apply)
	local cfg = FX.Fogo
	local rcfg = FX.Runa
	RunService.Heartbeat:Connect(function()
		if #runes > 0 or #runeLights > 0 then
			local k = 0.5 + 0.5 * math.sin(os.clock() * rcfg.PulseHz * 2 * math.pi)
			local color = rcfg.ColorDim:Lerp(rcfg.Color, k)
			for i = #runes, 1, -1 do
				local part = runes[i]
				if not part.Parent then
					table.remove(runes, i)
				else
					part.Color = color
				end
			end
			for i = #runeLights, 1, -1 do
				local light = runeLights[i]
				if not light.Parent then
					table.remove(runeLights, i)
				else
					light.Brightness = rcfg.LightBrightness * (rcfg.LightMin + (1 - rcfg.LightMin) * k)
				end
			end
		end
		if #flickers == 0 then
			return
		end
		local t = os.clock() * cfg.FlickerHz
		for i = #flickers, 1, -1 do
			local light = flickers[i]
			if not light.Parent then
				table.remove(flickers, i)
			else
				local n = math.noise(t, i * 3.1)
				light.Brightness = cfg.LightBrightness * (1 + cfg.Flicker * n)
			end
		end
	end)
end

return VillageFX
