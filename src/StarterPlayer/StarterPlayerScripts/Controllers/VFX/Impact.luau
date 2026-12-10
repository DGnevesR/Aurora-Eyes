-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Impact": decalque no chão, anel de raios, explosão (impact), carga na mão (Charge), viagem e rastro
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Kit) -- garante a ordem de carga
local RunService, Debris, MeshLibrary, SoundFX, sfx, ImpactDebris = K.RunService, K.Debris, K.MeshLibrary, K.SoundFX, K.sfx, K.ImpactDebris
local VFXKit, AnimeVFX, SpellVFX, TEX_SPARKLE, TEX_SMOKE, VT = K.VFXKit, K.AnimeVFX, K.SpellVFX, K.TEX_SPARKLE, K.TEX_SMOKE, K.VT
local fxPart, tween, burst, mfx, mgrow, sparks = K.fxPart, K.tween, K.burst, K.mfx, K.mgrow, K.sparks
local groundBelow, light, elementBurst = K.groundBelow, K.light, K.elementBurst

-- Partícula "deitada" no chão (anel de choque, círculo de runas): uma única, que cresce/gira
local function groundDecal(pos: Vector3, tex: string, color: Color3, size0: number, size1: number, life: number, spin: number?, fadeIn: boolean?)
	if not VT then
		return
	end
	local holder = fxPart({ Size = Vector3.one, Transparency = 1, Position = pos + Vector3.new(0, 0.25, 0) })
	local e = Instance.new("ParticleEmitter")
	VT.Apply(e, tex)
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(0.01)
	e.SpreadAngle = Vector2.new(0, 0)
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new(size0, size1)
	e.Transparency = if fadeIn
		then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.05), NumberSequenceKeypoint.new(0.75, 0.2), NumberSequenceKeypoint.new(1, 1) })
		else NumberSequence.new(0, 1)
	e.Lifetime = NumberRange.new(life)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(spin or 0)
	e.Rate = 0
	e.Parent = holder
	e:Emit(1)
	Debris:AddItem(holder, life + 0.2)
end

------------------------------------------------------------------------
-- Explosão / área de impacto (o anel mostra o raio real de dano)
------------------------------------------------------------------------
-- Anel de raios elétricos em volta do impacto — SÓ nas magias de RAIO (03/12; antes ficava no Buraco
-- Negro). Flipbook 4x4 em cinza-claro tingido com a cor da magia; troca de quadro e de giro a cada 0,05 s.
local LIGHTNING_RING_TEX = "rbxassetid://79405787509590" -- trocar pelo rbxassetid depois do envio
local function lightningRing(pos: Vector3, radius: number, color: Color3)
	local size = math.clamp(radius, 4, 40) * 1.7
	local holder = fxPart({ Size = Vector3.one, Transparency = 1, Position = pos + Vector3.new(0, size * 0.22, 0) })
	local bb = Instance.new("BillboardGui")
	bb.Adornee = holder
	bb.LightInfluence = 0
	bb.Brightness = 3
	bb.Size = UDim2.fromScale(size, size)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = LIGHTNING_RING_TEX
	img.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2)
	img.ImageRectSize = Vector2.new(256, 256)
	img.Parent = bb
	bb.Parent = holder
	local start = os.clock()
	local nextFrame = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > 0.5 or not holder.Parent then
			conn:Disconnect()
			holder:Destroy()
			return
		end
		if t >= nextFrame then
			nextFrame = t + 0.05
			local f = math.random(0, 15)
			img.ImageRectOffset = Vector2.new((f % 4) * 256, math.floor(f / 4) * 256)
			img.Rotation = math.random(0, 359)
			img.ImageTransparency = if math.random() < 0.2 then 1 else t / 0.5 * 0.6
		end
		local s = size * (1 + t * 0.5)
		bb.Size = UDim2.fromScale(s, s)
	end)
end

local function impact(pos: Vector3, radius: number, color: Color3, texture: string, intensity: number, element: string?, noDebris: boolean?, noAnime: boolean?)
	sfx("Impact", pos, intensity, element)
	if AnimeVFX and not noAnime then
		pcall(AnimeVFX.Impact, pos, radius, color, element)
	end
	K.lastImpactColor = color
	if element == "Lightning" then
		lightningRing(pos, radius, color)
	end
	-- Superfície atingida (material + cor exatos): destroços e poeira herdam dela
	local surface = if ImpactDebris then ImpactDebris.Surface(pos, radius * 0.8 + 10) else nil
	local ground = if surface then surface.Position else groundBelow(pos)

	-- Esfera de energia (com as texturas novas fica só um clarão rápido; a explosão animada faz o resto)
	local sphere = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1, Color = color, Transparency = if VT then 0.55 else 0.15, Position = pos })
	tween(sphere, if VT then 0.18 else 0.35, { Size = Vector3.one * radius * (if VT then 0.9 else 1.6), Transparency = 1 })
	Debris:AddItem(sphere, 0.4)

	-- Núcleo branco (clarão)
	local core = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 0.4, Color = Color3.new(1, 1, 1), Transparency = 0, Position = pos })
	tween(core, 0.2, { Size = Vector3.one * radius * 0.8, Transparency = 1 })
	Debris:AddItem(core, 0.25)
	light(core, color, radius * 3, 8, 0.4)

	-- Anel no chão com o raio exato da área de dano (malha "Shockwave": borda fina como lâmina)
	local gcf = CFrame.new(ground + Vector3.new(0, 0.2, 0))
	local ring: BasePart? = mfx("Shockwave", gcf, Vector3.new(1, 3, 1), color, { Transparency = 0.05 })
	if ring then
		mgrow(ring, 0.3, gcf, Vector3.new(radius, 6, radius), nil, Enum.EasingStyle.Quart)
	elseif VT then
		-- sem a malha: o anel desenhado no chão (groundDecal, mais abaixo) mostra o raio
		ring = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = gcf })
	else
		ring = fxPart({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 2, 2),
			CFrame = gcf * CFrame.Angles(0, 0, math.rad(90)),
			Color = color,
			Transparency = 0.2,
		})
		tween(ring :: BasePart, 0.3, { Size = Vector3.new(0.2, radius * 2, radius * 2) }, Enum.EasingStyle.Quart)
	end
	local ringPart = ring :: BasePart
	task.delay(0.3, function()
		tween(ringPart, 0.5, { Transparency = 1 })
	end)
	Debris:AddItem(ringPart, 0.85)

	-- Segunda onda (anel fino) que passa um pouco do raio
	local thinCf = gcf + Vector3.new(0, 0.6, 0)
	local thin = mfx("Ring", thinCf, Vector3.new(1, 3, 1), Color3.new(1, 1, 1), { Transparency = 0.2 })
	if thin then
		mgrow(thin, 0.45, thinCf, Vector3.new(radius * 1.25, 3, radius * 1.25), { Transparency = 1 })
		Debris:AddItem(thin, 0.5)
	end

	-- Magias fortes: círculo de runas girando no chão
	if intensity >= 2 then
		local runeCf = gcf + Vector3.new(0, 0.05, 0)
		local runes = mfx("RuneCircle", runeCf, radius * 0.5, color, { Transparency = 0.1 })
		if runes then
			local spin = math.rad(math.random(60, 120))
			mgrow(runes, 0.25, runeCf, radius * 0.95, nil, Enum.EasingStyle.Back)
			task.delay(0.25, function()
				mgrow(runes, 0.6, runeCf * CFrame.Angles(0, spin, 0), radius, { Transparency = 1 })
			end)
			Debris:AddItem(runes, 0.9)
		end
	end

	-- Estilhaços de cristal voando para fora e caindo
	if intensity >= 1.2 then
		local n = math.clamp(math.floor(intensity * 3), 3, 10)
		for i = 1, n do
			local a = (i / n) * math.pi * 2 + math.random()
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local startCf = CFrame.new(ground + Vector3.new(0, 1, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
			local sz = math.clamp(radius * 0.12, 0.6, 2.2) * (0.7 + math.random() * 0.6)
			local shard = mfx("Gem", startCf, sz, if i % 2 == 0 then color else Color3.new(1, 1, 1))
			if shard then
				local peak = ground + dir * radius * 0.6 + Vector3.new(0, radius * 0.35 + 3, 0)
				local land = ground + dir * radius * (0.9 + math.random() * 0.3)
				mgrow(shard, 0.35, CFrame.new(peak) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), sz, nil, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				task.delay(0.35, function()
					mgrow(shard, 0.35, CFrame.new(land) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), sz * 0.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end)
				Debris:AddItem(shard, 0.75)
			end
		end
	end

	-- Onda de choque mais larga e fina (só sem as texturas novas)
	local wave = if VT then fxPart({ Size = Vector3.one * 0.2, Transparency = 1, Position = ground }) else fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, radius, radius),
		CFrame = CFrame.new(ground + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.new(1, 1, 1),
		Transparency = 0.5,
	})
	tween(wave, 0.45, { Size = Vector3.new(0.1, radius * 2.8, radius * 2.8), Transparency = 1 })
	Debris:AddItem(wave, 0.5)

	-- Partículas em "keyframes": faíscas no quadro do impacto -> bola de fogo -> fumaça.
	-- Magias fortes congelam as partículas por um instante (TimeScale) e soltam em curva:
	-- o "quadro de impacto" dos animes.
	local anchor = fxPart({ Size = Vector3.one, Transparency = 1, Position = pos })
	sparks(anchor, color, math.floor(15 + radius * 1.5), radius * 4 + 20, math.clamp(radius * 0.08, 0.3, 1.2))
	burst(anchor, texture, ColorSequence.new(Color3.new(1, 1, 1), color), math.floor(20 + radius * 2), math.clamp(radius * 0.25, 1, 5), radius * 2.5, 0.7)
	task.delay(0.07, function()
		if anchor.Parent then
			local smoke = burst(anchor, TEX_SMOKE, ColorSequence.new(color:Lerp(Color3.new(0, 0, 0), 0.5)), math.floor(8 + radius), radius * 0.4, radius * 0.8, 1.2)
			smoke.LightEmission = 0.15 -- fumaça não brilha: dá contraste ao clarão
			smoke.Drag = 2.5
		end
	end)
	-- Destroços físicos com a cor/material do chão (só quando há chão perto do impacto)
	if ImpactDebris and surface and intensity >= 0.9 and not noDebris then
		task.delay(0.02, ImpactDebris.Spawn, pos, radius, intensity, surface)
	end
	-- Brilho residual (brasa) nas magias fortes: luz quente que demora a apagar
	if VFXKit and intensity >= 2 then
		VFXKit.FlashLight(anchor, color:Lerp(Color3.fromRGB(255, 170, 90), 0.35), radius * 2, 2, 1.1, 0.15)
	end
	-- Explosão animada (flipbook): núcleo branco que vira a cor da magia e escurece
	if VT then
		local boom = Instance.new("ParticleEmitter")
		VT.Apply(boom, "ExplodeFlip")
		boom.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.3, color),
			ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.65)) })
		boom.LightEmission = 0.85
		boom.Size = NumberSequence.new(radius * 0.55, radius * 1.35)
		boom.Transparency = NumberSequence.new(0.05, 0.35)
		boom.Lifetime = NumberRange.new(0.55, 0.85)
		boom.Speed = NumberRange.new(radius * 0.2, radius * 0.7)
		boom.SpreadAngle = Vector2.new(180, 180)
		boom.Rotation = NumberRange.new(0, 360)
		boom.RotSpeed = NumberRange.new(-40, 40)
		boom.Rate = 0
		boom.Parent = anchor
		boom:Emit(math.clamp(math.floor(3 + intensity * 2), 3, 10))
		-- anel de choque desenhado no chão + círculo de runas nas magias fortes
		groundDecal(ground, "ShockRing", color, radius * 0.4, radius * 2.4, 0.5)
		if intensity >= 1.5 then
			groundDecal(ground, "Rune", color, radius * 1.7, radius * 2.05, 1.1, 90, true)
		end
		elementBurst(anchor, element, color, radius, intensity)
	end
	if VFXKit and intensity >= 2 then
		VFXKit.SlowMo(anchor, 0.12, 0.05 + math.min(intensity, 4) * 0.02, 0.3)
	end
	Debris:AddItem(anchor, 1.9)

	SpellVFX.Shake(pos, intensity, 0.35)
end

------------------------------------------------------------------------
-- Carga na ponta da varinha durante o tempo de conjuração
------------------------------------------------------------------------
function SpellVFX.Charge(getOrigin: () -> Vector3, color: Color3, duration: number, size: number, target: Vector3?)
	if duration >= 0.2 and SoundFX then
		pcall(SoundFX.Play, "Charge", { Position = getOrigin(), Range = 90 })
	end
	local orb = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.2, Color = color, Transparency = 0.1, Position = getOrigin() })
	local runeHolder: BasePart? = nil
	local function aimDir(origin: Vector3): Vector3
		local d = if target then target - origin else workspace.CurrentCamera.CFrame.LookVector
		d = Vector3.new(d.X, d.Y * 0.35, d.Z) -- quase na horizontal: o círculo fica em pé
		return if d.Magnitude > 0.01 then d.Unit else Vector3.new(0, 0, -1)
	end
	local glow = light(orb, color, 8, 3, duration + 0.1)
	if glow then
		glow.Brightness = 3
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARKLE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.3, 0)
	e.Lifetime = NumberRange.new(0.25, 0.35)
	e.Speed = NumberRange.new(-8, -6) -- energia sendo sugada para a ponta
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 60
	e.Parent = orb
	if VT then
		local sw = Instance.new("ParticleEmitter")
		VT.Apply(sw, "SwirlFlip")
		sw.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		sw.LightEmission = 1
		sw.LockedToPart = true
		sw.Size = NumberSequence.new(size * 1.2, size * 2.4)
		sw.Transparency = NumberSequence.new(0.2, 1)
		sw.Lifetime = NumberRange.new(0.3, 0.4)
		sw.Speed = NumberRange.new(0)
		sw.Rotation = NumberRange.new(0, 360)
		sw.RotSpeed = NumberRange.new(-220, -160)
		sw.Rate = 14
		sw.Parent = orb
		-- Círculo de runas EM PÉ, flutuando na frente da ponta da varinha, virado para a mira
		if duration >= 0.2 then
			local runeSize = math.clamp(size * 1.15, 2.2, 3.2)
			runeHolder = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, Position = getOrigin() })
			local re = Instance.new("ParticleEmitter")
			VT.Apply(re, "Rune")
			re.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
			re.EmissionDirection = Enum.NormalId.Front
			re.Speed = NumberRange.new(0.01)
			re.SpreadAngle = Vector2.new(0, 0)
			re.LockedToPart = true
			re.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.25), color)
			re.LightEmission = 1
			re.LightInfluence = 0
			re.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, runeSize * 0.3), NumberSequenceKeypoint.new(0.35, runeSize),
				NumberSequenceKeypoint.new(1, runeSize * 1.1) })
			re.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.05),
				NumberSequenceKeypoint.new(0.8, 0.15), NumberSequenceKeypoint.new(1, 1) })
			re.Lifetime = NumberRange.new(duration + 0.2)
			re.Rotation = NumberRange.new(0, 360)
			re.RotSpeed = NumberRange.new(160)
			re.Rate = 0
			re.Parent = runeHolder
			re:Emit(1)
		end
	end
	tween(orb, duration, { Size = Vector3.one * size }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	-- Dois anéis (malha do Blender) girando em volta da energia que se forma
	local rings = {}
	for i = 1, 2 do
		local r = mfx("Ring", CFrame.new(getOrigin()), size * 0.4, if i == 1 then color else Color3.new(1, 1, 1), { Transparency = 0.15 })
		if r then
			table.insert(rings, r)
		end
	end
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t >= duration or not orb.Parent then
			conn:Disconnect()
			orb:Destroy()
			if runeHolder then
				Debris:AddItem(runeHolder, 0.25)
			end
			for _, r in rings do
				r:Destroy()
			end
			return
		end
		local origin = getOrigin()
		orb.Position = origin
		if runeHolder then
			local dir = aimDir(origin)
			runeHolder.CFrame = CFrame.lookAt(origin + dir * 1.4, origin + dir * 3)
		end
		local k = 0.4 + 0.6 * (t / duration)
		for i, r in rings do
			local sc = size * 0.9 * k * (if i == 1 then 1 else 0.75)
			local v = Vector3.new(sc, size * 1.5, sc)
			r.Size = MeshLibrary.VFXSize(r, v)
			MeshLibrary.SetVFXScale(r, v)
			r.CFrame = MeshLibrary.VFXCFrame(r, CFrame.new(origin) * CFrame.Angles(t * (7 + i * 3), t * (5 - i * 2), i * 1.2))
		end
	end)
end

------------------------------------------------------------------------
-- Projéteis
------------------------------------------------------------------------
local function travel(part: BasePart, from: Vector3, to: Vector3, speed: number, onArrive: () -> (), orient: boolean?)
	local distance = (to - from).Magnitude
	local duration = math.max(distance / speed, 0.05)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local alpha = math.clamp((os.clock() - start) / duration, 0, 1)
		-- acelera até o alvo (mesmo tempo total: o dano do servidor continua sincronizado)
		local pos = from:Lerp(to, if VFXKit then VFXKit.TravelEase(alpha) else alpha)
		if orient and distance > 0.1 then
			part.CFrame = CFrame.lookAt(pos, to)
		else
			part.Position = pos
		end
		if alpha >= 1 then
			conn:Disconnect()
			onArrive()
		end
	end)
end

local function addTrail(part: BasePart, color: Color3, width: number, lifetime: number)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = part
	local t = Instance.new("Trail")
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45), color)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) -- afina até sumir
	t.LightEmission = 1
	t.Lifetime = lifetime
	t.FaceCamera = true
	t.Parent = part
end

-- Exporta para as próximas partes
K.groundDecal = groundDecal
K.LIGHTNING_RING_TEX = LIGHTNING_RING_TEX
K.lightningRing = lightningRing
K.impact = impact
K.travel = travel
K.addTrail = addTrail

return K
