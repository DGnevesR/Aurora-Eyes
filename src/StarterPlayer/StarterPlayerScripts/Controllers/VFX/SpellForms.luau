--!strict
-- SpellForms — efeitos das formas novas de magia (Fase 3 da jogabilidade), feitos no Olhos de Aurora:
--   chargeAura  → anéis de runas girando em volta do corpo enquanto segura a tecla (carga)
--   ThunderCrown → raios explodem em volta do corpo (Form "Self")
--   ArcBeam      → feixe grosso da mão até o fim (Form "Beam")
--   FlameDash    → rastro de fogo da investida (Form "Dash") + dashMove (move o próprio corpo)
--   SpearRain    → lanças de luz caem do céu na área
-- Usa os utilitários do Kit (peças neon, partículas, impacto, tremor). Só visual, no cliente.

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local SpellVFX = require(script.Parent.SpellVFX) :: any -- garante que todas as partes do Kit carregaram
local K = require(script.Parent.Kit) :: any

local SignatureFx = require(script.Parent.SignatureFx) :: any
local MeshLibrary = K.MeshLibrary

local SpellForms = {}

local fxPart, tween, burst, light, sparks = K.fxPart, K.tween, K.burst, K.light, K.sparks
local groundBelow, impact, sfx = K.groundBelow, K.impact, K.sfx

local WHITE = Color3.new(1, 1, 1)

local function rootOf(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function anchorAt(pos: Vector3, life: number): BasePart
	local a = fxPart({ Size = Vector3.one, Transparency = 1, Position = pos })
	Debris:AddItem(a, life)
	return a
end

-- Raio quebrado (segmentos neon) de a até b; some em `life` segundos
local function bolt(a: Vector3, b: Vector3, color: Color3, width: number, life: number)
	local steps = math.max(3, math.floor((b - a).Magnitude / 3))
	local prev = a
	for i = 1, steps do
		local t = i / steps
		local p = a:Lerp(b, t)
		if i < steps then
			p += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.2
		end
		local len = (p - prev).Magnitude
		local seg = fxPart({ Size = Vector3.new(width, width, len), CFrame = CFrame.lookAt((prev + p) / 2, p), Color = if i % 2 == 0 then WHITE else color })
		tween(seg, life, { Size = Vector3.new(0, 0, len), Transparency = 1 })
		Debris:AddItem(seg, life + 0.05)
		prev = p
	end
end

-- Anel no chão que se abre até `radius`
local function groundRing(pos: Vector3, radius: number, color: Color3, time: number)
	local g = groundBelow(pos)
	local ring = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), CFrame = CFrame.new(g + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.15 })
	tween(ring, time, { Size = Vector3.new(0.3, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(ring, time + 0.05)
end

---------------------------------------------------------------------------
-- Carga: duas órbitas de runas + disco no chão; crescem com o tempo
---------------------------------------------------------------------------

function SpellForms.chargeAura(character: Model, color: Color3, maxTime: number): () -> ()
	local root = rootOf(character)
	if not root then
		return function() end
	end
	local orbs: { BasePart } = {}
	for i = 1, 14 do
		table.insert(orbs, fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.45, Color = if i % 3 == 0 then WHITE else color }))
	end
	local disc = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 3, 3), Color = color, Transparency = 0.55 })
	local glow = anchorAt(root.Position, 60)
	local pl = Instance.new("PointLight")
	pl.Color = color
	pl.Range = 8
	pl.Brightness = 1
	pl.Parent = glow
	local start = os.clock()
	local conn
	local function stop()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		for _, o in orbs do
			tween(o, 0.15, { Transparency = 1, Size = Vector3.one * 0.1 })
			Debris:AddItem(o, 0.2)
		end
		tween(disc, 0.15, { Transparency = 1 })
		Debris:AddItem(disc, 0.2)
		glow:Destroy()
	end
	conn = RunService.RenderStepped:Connect(function()
		if not root.Parent then
			stop()
			return
		end
		local t = os.clock() - start
		local f = math.clamp(t / math.max(maxTime, 0.1), 0, 1)
		local r = 2.6 + f * 1.6
		local center = root.Position
		for i, o in orbs do
			local ring = if i <= 7 then 0 else 1
			local a = t * (3 + f * 5) * (if ring == 0 then 1 else -1) + (i % 7) / 7 * math.pi * 2
			local tilt = if ring == 0 then CFrame.Angles(math.rad(20), 0, 0) else CFrame.Angles(math.rad(-25), 0, math.rad(15))
			o.Position = center + (tilt * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
			o.Size = Vector3.one * (0.35 + f * 0.35)
		end
		local g = groundBelow(center)
		disc.CFrame = CFrame.new(g + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, t * 2, math.rad(90))
		disc.Size = Vector3.new(0.15, 3 + f * 6, 3 + f * 6)
		disc.Transparency = 0.6 - f * 0.3
		glow.Position = center
		pl.Brightness = 1 + f * 3
		if f >= 1 and math.random() < 0.15 then
			bolt(center + Vector3.new(0, 1, 0), center + Vector3.new(math.random(-4, 4), math.random(-1, 3), math.random(-4, 4)), color, 0.15, 0.1)
		end
	end)
	return stop
end

---------------------------------------------------------------------------
-- Coroa de Trovões: raios em volta do corpo, esfera que se expande, anel no chão
---------------------------------------------------------------------------

local function thunderCrown(character: Model, spell: any, mult: number)
	local root = rootOf(character)
	if not root then
		return
	end
	local radius = spell.Radius * math.sqrt(mult)
	local hits = spell.Hits or 1
	sfx("Cast", spell, root.Position)
	for h = 1, hits do
		if h > 1 then
			task.wait(spell.HitInterval or 0.25)
		end
		if not root.Parent then
			return
		end
		local c = root.Position
		for i = 1, 10 do
			local a = (i / 10) * math.pi * 2 + math.random() * 0.4
			local far = c + Vector3.new(math.cos(a) * radius, math.random(-2, 4), math.sin(a) * radius)
			bolt(c + Vector3.new(0, 1, 0), far, spell.Color, 0.35, 0.22)
		end
		for _ = 1, 4 do
			local p = c + Vector3.new(math.random(-1, 1) * radius * 0.6, 0, math.random(-1, 1) * radius * 0.6)
			bolt(p + Vector3.new(0, 26, 0), groundBelow(p), spell.Color2, 0.5, 0.25) -- raios caindo do céu
		end
		-- esfera pequena no corpo (grande demais engolia a câmera) + onda achatada no chão
		local shell = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = spell.Color2, Transparency = 0.2, Position = c })
		tween(shell, 0.22, { Size = Vector3.one * 9, Transparency = 1 })
		Debris:AddItem(shell, 0.25)
		local wave = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 4, 4), CFrame = CFrame.new(c) * CFrame.Angles(0, 0, math.rad(90)), Color = spell.Color, Transparency = 0.3 })
		tween(wave, 0.3, { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 1 })
		Debris:AddItem(wave, 0.35)
		groundRing(c, radius, spell.Color, 0.35)
		-- 13/12: crescentes girando em volta do corpo + clarão (vídeos 1 e 3)
		for i = 0, 2 do
			local ccf = CFrame.new(c + Vector3.new(0, 0.5 + i * 0.7, 0)) * CFrame.Angles(math.rad(-12 + i * 12), i * 2.1 + h, 0)
			SignatureFx.Crescent(ccf, 3.2 + i * 1.1, spell.Color, i == 1) -- tamanho do corpo (grande cobria a câmera)
		end
		SignatureFx.Flare(c + Vector3.new(0, 1.5, 0), spell.Color, 3)
		impact(c, radius * 0.4, spell.Color, K.TEX_SPARKLE, 0.8 + (h - 1) * 0.2, spell.Element, true, true)
	end
end

---------------------------------------------------------------------------
-- Feixe Arcano: cilindro grosso + núcleo branco, anéis ao longo, impacto no fim
---------------------------------------------------------------------------

local function arcBeam(from: Vector3, to: Vector3, spell: any, mult: number)
	local width = (0.8 + spell.Radius * 0.3) * math.sqrt(mult) -- visual mais fino que a área de acerto
	local len = math.max((to - from).Magnitude, 1)
	local cf = CFrame.lookAt(from, to)
	local function along(w: number, color: Color3, transparency: number)
		local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, w, w), CFrame = cf * CFrame.new(0, 0, -0.25) * CFrame.Angles(0, math.rad(90), 0), Color = color, Transparency = transparency })
		-- cresce da mão até o fim em 0.08 s
		tween(p, 0.08, { Size = Vector3.new(len, w, w), CFrame = cf * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.rad(90), 0) })
		task.delay(0.08 + 0.25 * mult, function()
			tween(p, 0.25, { Size = Vector3.new(len, 0, 0), Transparency = 1 })
			Debris:AddItem(p, 0.3)
		end)
	end
	sfx("Cast", spell, from)
	along(width, spell.Color, 0.35)
	along(width * 0.45, WHITE, 0)
	for i = 1, math.floor(len / 9) do
		local ring = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, width * 1.6, width * 1.6), CFrame = cf * CFrame.new(0, 0, -i * 9) * CFrame.Angles(0, math.rad(90), 0), Color = spell.Color2, Transparency = 0.3 })
		tween(ring, 0.35, { Size = Vector3.new(0.2, width * 2.6, width * 2.6), Transparency = 1 })
		Debris:AddItem(ring, 0.4)
	end
	local a = anchorAt(from, 1)
	light(a, spell.Color, 14, 4, 0.5)
	sparks(a, spell.Color, 16, 22, 0.4)
	SignatureFx.Flare(from, spell.Color, width * 2.2)
	task.delay(0.08, function()
		SignatureFx.Flare(to, spell.Color2 or spell.Color, width * 3)
		impact(to, width * 1.5, spell.Color, K.TEX_SPARKLE, mult, spell.Element, false, false)
	end)
end

---------------------------------------------------------------------------
-- Investida Flamejante: rastro de fogo preso ao corpo + explosão no fim
---------------------------------------------------------------------------

local function flameDash(character: Model, from: Vector3, to: Vector3, spell: any)
	local root = rootOf(character)
	if not root then
		return
	end
	local duration = (to - from).Magnitude / (spell.Speed or 120)
	sfx("Cast", spell, from)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.6, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(spell.Color2, spell.Color)
	trail.LightEmission = 1
	trail.LightInfluence = 0 -- sem isso a luz da cena deixa o rastro escuro
	trail.Brightness = 2
	trail.Lifetime = 0.35
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = root
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = K.TEX_FIRE
	fire.Color = ColorSequence.new(spell.Color2, spell.Color)
	fire.LightEmission = 1
	fire.Size = NumberSequence.new(2.2, 0)
	fire.Lifetime = NumberRange.new(0.3, 0.5)
	fire.Speed = NumberRange.new(1, 3)
	fire.Rate = 90
	fire.Parent = root
	groundRing(from, 5, spell.Color, 0.25)
	-- 13/12: cone de riscos de velocidade atrás do corpo (vídeo 5)
	if MeshLibrary then
		local cone = MeshLibrary.VFX("SpeedCone", root.CFrame, Vector3.new(3, 3, 9), spell.Color2 or WHITE, Enum.Material.Neon)
		if cone then
			cone.Transparency = 0.2
			cone.Parent = K.folder
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not cone.Parent or not root.Parent then
					conn:Disconnect()
					return
				end
				cone.CFrame = MeshLibrary.VFXCFrame(cone, root.CFrame * CFrame.new(0, 0, 1))
			end)
			task.delay(duration, function()
				tween(cone, 0.2, { Transparency = 1 })
				Debris:AddItem(cone, 0.25)
			end)
		end
	end
	task.delay(duration + 0.05, function()
		fire.Enabled = false
		Debris:AddItem(fire, 0.6)
		Debris:AddItem(trail, 0.4)
		Debris:AddItem(a0, 0.4)
		Debris:AddItem(a1, 0.4)
		if root.Parent then
			impact(root.Position, spell.Radius, spell.Color, K.TEX_FIRE, 1, spell.Element, false, false)
			SignatureFx.Crescent(root.CFrame * CFrame.new(0, 0.5, -1), spell.Radius * 1.2, spell.Color, true)
		end
	end)
end

-- Move o PRÓPRIO corpo até `to` (o servidor confere a distância no fim)
function SpellForms.dashMove(character: Model, to: Vector3, speed: number)
	local root = rootOf(character)
	if not root then
		return
	end
	local flat = Vector3.new(to.X - root.Position.X, 0, to.Z - root.Position.Z)
	if flat.Magnitude < 1 then
		return
	end
	local dir = flat.Unit
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(dir.X * speed, dir.Z * speed)
	lv.MaxForce = 1e6
	lv.Parent = root
	task.delay(flat.Magnitude / speed, function()
		lv:Destroy()
		att:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Lanças da Aurora: lanças de luz descem em ondas (Hits) sobre a área
---------------------------------------------------------------------------

local function spearRain(from: Vector3, to: Vector3, spell: any, mult: number)
	local radius = spell.Radius * math.sqrt(mult)
	local hits = spell.Hits or 1
	local perWave = math.floor(5 + 3 * mult)
	sfx("Cast", spell, from)
	-- círculo de runas no chão avisa onde vai cair
	groundRing(to, radius, spell.Color, spell.ImpactDelay or 0.5)
	local fall = 0.22
	task.wait(math.max(0, (spell.ImpactDelay or 0.5) - fall))
	for h = 1, hits do
		if h > 1 then
			task.wait(spell.HitInterval or 0.2)
		end
		for _ = 1, perWave do
			local ang = math.random() * math.pi * 2
			local r = math.sqrt(math.random()) * radius
			local ground = groundBelow(to + Vector3.new(math.cos(ang) * r, 4, math.sin(ang) * r))
			local top = ground + Vector3.new(math.random(-6, 6), 45, math.random(-6, 6))
			local color = if math.random() < 0.4 then WHITE else spell.Color
			local spear: BasePart = (MeshLibrary and MeshLibrary.VFX("LightSpear", CFrame.lookAt(top, ground), Vector3.new(4, 4, 9), color, Enum.Material.Neon))
				or fxPart({ Size = Vector3.new(0.5, 0.5, 9), CFrame = CFrame.lookAt(top, ground), Color = color })
			spear.Parent = K.folder
			K.addTrail(spear, spell.Color, 0.5, 0.15)
			local endCf = CFrame.lookAt(ground + (top - ground).Unit * 3, ground)
			if spear:IsA("MeshPart") and MeshLibrary then
				endCf = MeshLibrary.VFXCFrame(spear, endCf)
			end
			tween(spear, fall, { CFrame = endCf }, Enum.EasingStyle.Linear)
			task.delay(fall, function()
				tween(spear, 0.4, { Transparency = 1 })
				Debris:AddItem(spear, 0.45)
				local a = anchorAt(ground, 1)
				burst(a, K.TEX_SPARKLE, ColorSequence.new(WHITE, spell.Color), 8, 1, 14, 0.35)
			end)
		end
		task.delay(fall, function()
			impact(to, radius * 0.7, spell.Color, K.TEX_SPARKLE, 0.6 + h * 0.15, spell.Element, h < hits, false)
		end)
	end
end

---------------------------------------------------------------------------
-- API
---------------------------------------------------------------------------

-- true se este visual é feito aqui (e não no SpellVFX do Mage Legends)
function SpellForms.handles(visual: string?): boolean
	return visual == "ThunderCrown" or visual == "ArcBeam" or visual == "FlameDash" or visual == "SpearRain"
end

-- Toca o efeito no instante em que a magia é solta (depois do CastTime)
function SpellForms.play(character: Model, spell: any, from: Vector3, to: Vector3, mult: number)
	local v = spell.Visual
	if v == "ThunderCrown" then
		task.spawn(thunderCrown, character, spell, mult)
	elseif v == "ArcBeam" then
		task.spawn(arcBeam, from, to, spell, mult)
	elseif v == "FlameDash" then
		task.spawn(flameDash, character, from, to, spell)
	elseif v == "SpearRain" then
		task.spawn(spearRain, from, to, spell, mult)
	end
	if mult >= 1.3 then
		SpellVFX.Shake(from, 1.2, 0.3)
	end
end

return SpellForms
