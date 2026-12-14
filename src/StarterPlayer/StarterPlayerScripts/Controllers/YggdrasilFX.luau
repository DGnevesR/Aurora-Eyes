--!strict
-- YggdrasilFX — a magia da Yggdrasil (WorldConfig.Yggdrasil.FX), só no cliente:
--   "__Veia" (veias do tronco/raízes e runas das pedras) e "__Orbe" (orbes da copa) = Neon pulsando;
--   "YggFX_Luz" = luz ciano grande pulsando junto; "YggFX_Orbe" / "YggFX_Runa" = luz pequena;
--   "YggFX_Vagalume" = pontinhos de luz azul subindo devagar (no pé e embaixo da copa).
-- Pega também a árvore se ela chegar depois (streaming).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)

local YggdrasilFX = {}

local FX = WorldConfig.Yggdrasil.FX

local veins: { BasePart } = {}
local orbs: { BasePart } = {}
local lights: { PointLight } = {}

local function light(part: BasePart, cfg: { Color: Color3, Range: number, Brightness: number }): PointLight
	local l = Instance.new("PointLight")
	l.Color = cfg.Color
	l.Range = cfg.Range
	l.Brightness = cfg.Brightness
	l.Shadows = false
	l.Parent = part
	return l
end

local function motes(part: BasePart)
	local cfg = FX.Vagalume
	part.Size = cfg.Area
	local e = Instance.new("ParticleEmitter")
	e.Name = "Vagalumes"
	e.Texture = cfg.Texture
	e.Color = ColorSequence.new(cfg.Color)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = cfg.Rate
	e.Lifetime = cfg.Lifetime
	e.Speed = cfg.Speed
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, cfg.Rise, 0)
	e.Drag = 0.6
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, cfg.Size),
		NumberSequenceKeypoint.new(0.8, cfg.Size * 0.8),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.1),
		NumberSequenceKeypoint.new(0.8, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Parent = part
end

local function apply(inst: Instance)
	if not inst:IsA("BasePart") or inst:GetAttribute("YggFX") then
		return
	end
	local name = inst.Name
	if string.match(name, "^YggFX_Vagalume") then
		motes(inst)
	elseif string.match(name, "^YggFX_Luz") then
		table.insert(lights, light(inst, FX.Luz))
	elseif string.match(name, "^YggFX_Orbe") then
		light(inst, FX.LuzOrbe)
	elseif string.match(name, "^YggFX_Runa") then
		light(inst, FX.LuzRuna)
	elseif string.match(name, "^Ygg_.*__Veia") then
		inst.Material = Enum.Material.Neon
		table.insert(veins, inst)
	elseif string.match(name, "^Ygg_.*__Orbe") then
		inst.Material = Enum.Material.Neon
		table.insert(orbs, inst)
	else
		return
	end
	inst:SetAttribute("YggFX", true)
end

local function prune<T>(list: { T }, alive: (T) -> boolean)
	for i = #list, 1, -1 do
		if not alive(list[i]) then
			table.remove(list, i)
		end
	end
end

local function hasParent(x: Instance): boolean
	return x.Parent ~= nil
end

function YggdrasilFX.Start()
	for _, inst in workspace:GetDescendants() do
		apply(inst)
	end
	workspace.DescendantAdded:Connect(apply)
	local vcfg, ocfg, lcfg = FX.Veia, FX.Orbe, FX.Luz
	local nextPrune = 0
	RunService.Heartbeat:Connect(function()
		if #veins == 0 and #orbs == 0 and #lights == 0 then
			return
		end
		local t = os.clock()
		if t > nextPrune then
			nextPrune = t + 2
			prune(veins, hasParent)
			prune(orbs, hasParent)
			prune(lights, hasParent)
		end
		local kv = 0.5 + 0.5 * math.sin(t * vcfg.PulseHz * 2 * math.pi)
		local color = vcfg.ColorDim:Lerp(vcfg.Color, kv)
		for _, p in veins do
			p.Color = color
		end
		local ko = 0.5 + 0.5 * math.sin(t * ocfg.PulseHz * 2 * math.pi + 1.3)
		local ocolor = ocfg.ColorDim:Lerp(ocfg.Color, ko)
		for _, p in orbs do
			p.Color = ocolor
		end
		local b = lcfg.Brightness * (lcfg.Min + (1 - lcfg.Min) * kv)
		for _, l in lights do
			l.Brightness = b
		end
	end)
end

return YggdrasilFX
