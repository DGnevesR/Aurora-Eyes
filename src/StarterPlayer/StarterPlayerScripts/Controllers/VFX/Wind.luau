-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Wind": Wave e tornado
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Judgement) -- garante a ordem de carga
local RunService, Debris, MeshLibrary, TEX_SPARKLE, TEX_SMOKE, VT = K.RunService, K.Debris, K.MeshLibrary, K.TEX_SPARKLE, K.TEX_SMOKE, K.VT
local fxPart, mfx, mgrow, attachMesh, groundBelow, light = K.fxPart, K.mfx, K.mgrow, K.attachMesh, K.groundBelow, K.light
local impact, travel, elementTexture, SP, WHITE, emitter = K.impact, K.travel, K.elementTexture, K.SP, K.WHITE, K.emitter

-- Rajada de vento (03/12): não é mais uma "parede". Um redemoinho de ARCOS DE VENTO (malha WindArc do
-- Blender) gira em volta do eixo do disparo como um saca-rolhas, com riscos de vento (textura do Blender)
-- e poeira saindo para trás; no alvo, os arcos se abrem em roda.
local function wave(from: Vector3, to: Vector3, spell)
	local startG = groundBelow(from)
	local endG = groundBelow(to)
	local a = startG + Vector3.new(0, 2.5, 0)
	local b = endG + Vector3.new(0, 2.5, 0)
	if (b - a).Magnitude < 0.5 then
		b = a + Vector3.new(0, 0, -1)
	end
	local R = spell.Radius
	local hub = fxPart({ Size = Vector3.new(R * 1.1, R * 0.7, 3), Transparency = 1, CFrame = CFrame.lookAt(a, b) })
	emitter(hub, {
		Texture = SP.Wind,
		Color = ColorSequence.new(WHITE, spell.Color),
		LightEmission = 0.6,
		Brightness = 2,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = NumberSequence.new(R * 0.45, R * 0.8),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(12, 26),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(20, 20),
		Rate = 70,
	})
	emitter(hub, {
		Texture = TEX_SMOKE,
		Color = ColorSequence.new(spell.Color:Lerp(Color3.fromRGB(200, 190, 170), 0.5)),
		LightEmission = 0.1,
		Size = NumberSequence.new(1.5, 4),
		Transparency = NumberSequence.new(0.6, 1),
		Lifetime = NumberRange.new(0.4, 0.6),
		Speed = NumberRange.new(4, 9),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(35, 35),
		RotSpeed = NumberRange.new(-120, 120),
		Rate = 25,
	})
	light(hub, spell.Color, 14, 2, 5)
	-- arcos girando em saca-rolhas atrás da frente da rajada
	for i = 1, 4 do
		local r = R * (0.62 - i * 0.07)
		local arc = mfx("WindArc", hub.CFrame, Vector3.new(r, 1, r), if i % 2 == 0 then WHITE else spell.Color, { Transparency = 0.1 + i * 0.12 })
		if arc then
			attachMesh(hub, arc, function(t)
				return CFrame.new(0, 0, (i - 1) * 2.2) * CFrame.Angles(0, 0, t * 14 + i * 1.6) * CFrame.Angles(math.rad(90), 0, 0)
			end)
		end
	end
	travel(hub, a, b, spell.Speed or 80, function()
		hub:Destroy()
		impact(endG + Vector3.new(0, 1, 0), R, spell.Color, elementTexture(spell), 1.5, spell.Element)
		-- os arcos se abrem em roda no chão
		for k = 1, 5 do
			local cf = CFrame.new(endG + Vector3.new(0, 0.8 + k * 0.5, 0)) * CFrame.Angles(0, k * 1.25, 0)
			local arc = mfx("WindArc", cf, Vector3.new(R * 0.3, 1, R * 0.3), if k % 2 == 0 then WHITE else spell.Color, { Transparency = 0.1 })
			if arc then
				mgrow(arc, 0.45, cf * CFrame.Angles(0, 2.2, 0), Vector3.new(R * 1.25, 1, R * 1.25), { Transparency = 1 }, Enum.EasingStyle.Quad)
				Debris:AddItem(arc, 0.5)
			end
		end
	end, true)
end

-- Furacão Esmeralda (03/12, v2): funil GRANDE feito de partículas (sem fitas). 11 anéis invisíveis
-- empilhados e girando, cada um soltando o redemoinho animado (SwirlFlip) e fumaça presos ao anel; riscos
-- de vento (Streak) saindo na tangente; folhas e pedras orbitando e subindo; na base poeira, redemoinho
-- deitado e ondas de choque 2D; nuvem escura no topo; luz sugada para dentro. O funil é só visual — o
-- dano continua no raio da magia e no mesmo instante (ImpactDelay).
local function tornadoFx(to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.3
	local life = delay + 1.4
	local R = spell.Radius
	local H = R * 3.2
	local function radiusAt(h: number): number
		return R * (0.16 + 0.95 * h ^ 1.6)
	end
	local KP = NumberSequenceKeypoint.new
	local cLight = spell.Color:Lerp(WHITE, 0.55)
	local cDark = spell.Color:Lerp(Color3.fromRGB(20, 40, 30), 0.45)
	local function flip(e: ParticleEmitter, name: string)
		if VT then
			VT.Apply(e, name)
		end
		return e
	end
	local emitters = {}
	local function em(parent: Instance, props, tex: string?)
		local e = emitter(parent, props)
		if tex then
			flip(e, tex)
		end
		table.insert(emitters, e)
		return e
	end
	local parts = {}
	local function part(props)
		local p = fxPart(props)
		table.insert(parts, p)
		return p
	end

	-- malhas do Blender (se importadas) por dentro das partículas
	local layers = {}
	for i = 1, 3 do
		local tw = mfx("Tornado", CFrame.new(ground), Vector3.new(1, 1, 1), if i == 2 then WHITE else spell.Color, { Transparency = 0.35 + i * 0.15 })
		if tw then
			table.insert(layers, tw)
		end
	end

	-- 1) corpo do funil: anéis de partículas girando
	local RINGS = 11
	local rings = {}
	for j = 1, RINGS do
		local h = (j - 1) / (RINGS - 1)
		local r = radiusAt(h)
		local p = part({ Size = Vector3.new(r * 2, H / RINGS, r * 2), Transparency = 1, Position = ground + Vector3.new(0, H * h, 0) })
		em(p, {
			Texture = TEX_SMOKE,
			Color = ColorSequence.new(if j % 2 == 0 then cLight else spell.Color, cDark),
			LightEmission = 0.25,
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			LockedToPart = true,
			EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new({ KP(0, r * 0.4 + 1.2), KP(1, r * 0.7 + 2) }),
			Transparency = NumberSequence.new({ KP(0, 1), KP(0.2, 0.05), KP(0.7, 0.3), KP(1, 1) }),
			Lifetime = NumberRange.new(0.45, 0.7),
			Speed = NumberRange.new(0.5, 2),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-300, -150),
			Rate = 34 + h * 30,
		}, if j % 2 == 0 then "SwirlFlip" else "SmokeFlip")
		-- miolo claro girando por dentro (dá volume ao funil)
		em(p, {
			Texture = TEX_SMOKE,
			Color = ColorSequence.new(cLight, spell.Color),
			LightEmission = 0.6,
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			LockedToPart = true,
			EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new(r * 0.3 + 1, r * 0.5 + 1.5),
			Transparency = NumberSequence.new({ KP(0, 1), KP(0.3, 0.3), KP(1, 1) }),
			Lifetime = NumberRange.new(0.35, 0.55),
			Speed = NumberRange.new(1, 3),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-420, -250),
			Rate = 14,
		}, "SwirlFlip")
		-- brilho fino na borda do anel
		em(p, {
			Texture = TEX_SPARKLE,
			Color = ColorSequence.new(WHITE, spell.Color),
			LightEmission = 1,
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			LockedToPart = true,
			EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new(0.5 + r * 0.04, 0),
			Lifetime = NumberRange.new(0.25, 0.4),
			Speed = NumberRange.new(1, 3),
			Rate = 14,
		})
		if j % 3 == 2 then
			-- folhas presas ao vento
			em(p, {
				Texture = VT and VT.Ids.Leaf or TEX_SPARKLE,
				Color = ColorSequence.new(spell.Color, spell.Color:Lerp(Color3.fromRGB(60, 120, 40), 0.5)),
				LightEmission = 0.2,
				Shape = Enum.ParticleEmitterShape.Cylinder,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				LockedToPart = true,
				EmissionDirection = Enum.NormalId.Top,
				Size = NumberSequence.new(0.9, 0.5),
				Lifetime = NumberRange.new(0.5, 0.8),
				Speed = NumberRange.new(2, 5),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-400, 400),
				Rate = 12,
			})
		end
		table.insert(rings, { part = p, h = h, r = r, spd = 11 - h * 4 + (j % 2) * 1.5 })
	end

	-- 2) riscos de vento: saem na tangente de pontos que giram com o funil
	local hub = part({ Size = Vector3.one * 0.2, Transparency = 1, Position = ground })
	local streakAtt = {}
	for lv = 1, 5 do
		local h = 0.1 + (lv - 1) * 0.2
		for s = 1, 4 do
			local a = Instance.new("Attachment")
			a.Parent = hub
			em(a, {
				Texture = VT and VT.Ids.Streak or TEX_SPARKLE,
				Color = ColorSequence.new(WHITE, spell.Color),
				LightEmission = 1,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				EmissionDirection = Enum.NormalId.Front,
				Size = NumberSequence.new({ KP(0, 0.6 + h * 1.2), KP(1, 0) }),
				Transparency = NumberSequence.new(0.1, 1),
				Squash = NumberSequence.new(-1.2),
				Lifetime = NumberRange.new(0.18, 0.3),
				Speed = NumberRange.new(R * 0.8, R * 1.3),
				Rate = 30,
			})
			table.insert(streakAtt, { a = a, h = h, ang = (s / 4) * math.pi * 2 + lv * 0.9 })
		end
	end

	-- 3) pedras arrancadas do chão subindo em espiral
	local rocks = {}
	for i = 1, 9 do
		local sz = 0.6 + math.random() * 1.1
		local rock = part({ Size = Vector3.new(sz, sz * 0.8, sz), Color = Color3.fromRGB(110, 100, 85), Material = Enum.Material.Slate, Position = ground })
		table.insert(rocks, { p = rock, ph = i / 9, ang = math.random() * 6.28, spin = Vector3.new(math.random() * 4, math.random() * 4, math.random() * 4) })
	end

	-- 4) base: poeira, redemoinho deitado e ondas de choque 2D
	local base = part({ Size = Vector3.new(R * 2.2, 0.5, R * 2.2), Transparency = 1, Position = ground + Vector3.new(0, 0.5, 0) })
	em(base, {
		Texture = TEX_SMOKE,
		Color = ColorSequence.new(spell.Color:Lerp(Color3.fromRGB(190, 180, 160), 0.6)),
		Size = NumberSequence.new(R * 0.25, R * 0.55),
		Transparency = NumberSequence.new({ KP(0, 1), KP(0.2, 0.4), KP(1, 1) }),
		Lifetime = NumberRange.new(0.6, 0.9),
		Speed = NumberRange.new(R * 0.5, R * 0.9),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(80, 80),
		RotSpeed = NumberRange.new(-150, 150),
		Rate = 30,
	}, "SmokeFlip")
	local floor = part({ Size = Vector3.one, Transparency = 1, Position = ground + Vector3.new(0, 0.3, 0) })
	em(floor, {
		Texture = TEX_SMOKE,
		Color = ColorSequence.new(cLight, spell.Color),
		LightEmission = 0.6,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(R * 1.6, R * 2.6),
		Transparency = NumberSequence.new({ KP(0, 1), KP(0.3, 0.35), KP(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.7),
		Speed = NumberRange.new(0.01),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-400, -250),
		Rate = 8,
	}, "SwirlFlip")
	local shock = em(floor, {
		Texture = VT and VT.Ids.ShockRing or TEX_SPARKLE,
		Color = ColorSequence.new(cLight),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(R * 0.6, R * 2.8),
		Transparency = NumberSequence.new(0.2, 1),
		Lifetime = NumberRange.new(0.45),
		Speed = NumberRange.new(0.01),
		Rate = 4,
	})

	-- 5) topo: nuvem escura girando devagar
	local capR = radiusAt(1) * 1.15
	local cap = part({ Size = Vector3.new(capR * 2, 2, capR * 2), Transparency = 1, Position = ground + Vector3.new(0, H, 0) })
	em(cap, {
		Texture = TEX_SMOKE,
		Color = ColorSequence.new(cDark, spell.Color:Lerp(Color3.new(0, 0, 0), 0.6)),
		LightEmission = 0.1,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		LockedToPart = true,
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(R * 0.5, R * 0.8),
		Transparency = NumberSequence.new({ KP(0, 1), KP(0.3, 0.3), KP(1, 1) }),
		Lifetime = NumberRange.new(0.7, 1),
		Speed = NumberRange.new(0.5, 1.5),
		RotSpeed = NumberRange.new(-60, 60),
		Rate = 20,
	}, "SmokeFlip")

	-- 6) luz e poeira sugadas para dentro do funil
	local suck = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * R * 2.6, Transparency = 1, Position = ground + Vector3.new(0, R * 0.6, 0) })
	em(suck, {
		Texture = TEX_SPARKLE,
		Color = ColorSequence.new(cLight, spell.Color),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(-1.5),
		Size = NumberSequence.new(0.7, 0.1),
		Lifetime = NumberRange.new(0.3, 0.45),
		Speed = NumberRange.new(R * 2, R * 2.8),
		Rate = 60,
	})
	light(base, spell.Color, R * 2.5, 4, life)

	local start = os.clock()
	local fadeAt = life - 0.4
	local stopped = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > life + 0.7 then
			conn:Disconnect()
			for _, l in layers do
				l:Destroy()
			end
			for _, p in parts do
				p:Destroy()
			end
			return
		end
		if t > fadeAt and not stopped then
			stopped = true
			for _, e in emitters do
				e.Enabled = false
			end
		end
		local kIn = math.clamp(t / math.max(delay, 0.25), 0.12, 1)
		kIn = 1 - (1 - kIn) ^ 2
		local kOut = math.clamp((life - t) / 0.4, 0, 1)
		local k = kIn * (0.35 + 0.65 * kOut)
		local function sway(h: number): Vector3
			return Vector3.new(math.sin(t * 2.2 + h * 2.5), 0, math.cos(t * 1.8 + h * 2.1)) * R * 0.2 * h
		end
		for _, rg in rings do
			local r = rg.r * k
			rg.part.Size = Vector3.new(r * 2, H / RINGS, r * 2)
			rg.part.CFrame = CFrame.new(ground + sway(rg.h) + Vector3.new(0, H * rg.h * kIn, 0)) * CFrame.Angles(0, -t * rg.spd, 0)
		end
		hub.CFrame = CFrame.new(ground) * CFrame.Angles(0, -t * 9, 0)
		for _, s in streakAtt do
			local r = radiusAt(s.h) * k
			-- eixo X para fora, emissão (Front = -Z) na tangente do giro
			s.a.CFrame = CFrame.Angles(0, s.ang, 0) * CFrame.new(r, H * s.h * kIn, 0)
			s.a.Position += sway(s.h)
		end
		for _, rk in rocks do
			local h = (rk.ph + t * 0.45) % 1
			local r = radiusAt(h) * 0.85 * k
			local a = rk.ang - t * (8 - h * 3)
			rk.p.CFrame = CFrame.new(ground + sway(h) + Vector3.new(math.cos(a) * r, H * h * kIn, math.sin(a) * r))
				* CFrame.Angles(rk.spin.X * t, rk.spin.Y * t, rk.spin.Z * t)
			rk.p.Transparency = if h > 0.85 then (h - 0.85) / 0.15 else 1 - kOut
		end
		cap.CFrame = CFrame.new(ground + sway(1) + Vector3.new(0, H * kIn, 0)) * CFrame.Angles(0, -t * 2, 0)
		cap.Size = Vector3.new(capR * 2 * k, 2, capR * 2 * k)
		for i, l in layers do
			local sc = Vector3.new(R * (0.9 + i * 0.12) * k, H * (1 - i * 0.07) * kIn, R * (0.9 + i * 0.12) * k)
			l.Size = MeshLibrary.VFXSize(l, sc)
			MeshLibrary.SetVFXScale(l, sc)
			l.CFrame = MeshLibrary.VFXCFrame(l, CFrame.new(ground) * CFrame.Angles(0, -t * (7 + i * 2.5), 0), sc)
			l.Transparency = 1 - (1 - (0.35 + i * 0.15)) * kOut
		end
	end)
	task.delay(delay, function()
		impact(ground + Vector3.new(0, 3, 0), R, spell.Color, elementTexture(spell), 2.5, spell.Element)
		shock:Emit(2)
	end)
end

-- Exporta para as próximas partes
K.wave = wave
K.tornadoFx = tornadoFx

return K
