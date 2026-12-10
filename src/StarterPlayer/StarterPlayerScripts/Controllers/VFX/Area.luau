-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Area": Vortex, Rain, Nova, Pillar
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Spikes) -- garante a ordem de carga
local RunService, Debris, MeshLibrary, TEX_SPARKLE, TEX_FIRE, fxPart = K.RunService, K.Debris, K.MeshLibrary, K.TEX_SPARKLE, K.TEX_FIRE, K.fxPart
local tween, burst, mfx, mgrow, attachMesh, sparks = K.tween, K.burst, K.mfx, K.mgrow, K.attachMesh, K.sparks
local groundBelow, light, impact, travel, addTrail, lightning = K.groundBelow, K.light, K.impact, K.travel, K.addTrail, K.lightning
local elementTexture, SP, WHITE, sprite, emitter, tornadoFx = K.elementTexture, K.SP, K.WHITE, K.sprite, K.emitter, K.tornadoFx

-- Vórtice que gira e suga partículas (furacão, buraco negro)
local function vortex(_from: Vector3, to: Vector3, spell)
	-- 03/12: o Furacão (Vento) virou um funil de verdade (tornadoFx); o vórtice abaixo segue para o Vazio
	if spell.Element ~= "Void" then
		tornadoFx(to, spell)
		return
	end
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.3
	local life = delay + 1.2
	local isVoid = spell.Element == "Void"
	local rings = {}
	for i = 1, 6 do
		local ring = fxPart({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, spell.Radius * (0.4 + i * 0.22), spell.Radius * (0.4 + i * 0.22)),
			CFrame = CFrame.new(ground + Vector3.new(0, i * 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = if i % 2 == 0 then spell.Color else spell.Color2,
			Transparency = 0.55,
			Material = if isVoid then Enum.Material.ForceField else Enum.Material.Neon,
		})
		table.insert(rings, ring)
	end
	local twisters = {}
	for i = 1, 2 do
		local tw = mfx("Twister", CFrame.new(ground), Vector3.new(spell.Radius * 0.2, spell.Radius * 0.3, spell.Radius * 0.2),
			if i == 1 then spell.Color else spell.Color2, { Transparency = 0.15 + i * 0.15, Material = if isVoid then Enum.Material.ForceField else Enum.Material.Neon })
		if tw then
			table.insert(twisters, tw)
			table.insert(rings, tw)
		end
	end
	if #twisters > 0 then
		for i = 1, #rings - #twisters do
			rings[i].Transparency = 0.85
		end
	end
	local core = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = if isVoid then Color3.new(0, 0, 0) else spell.Color2, Position = ground + Vector3.new(0, 6, 0), Material = if isVoid then Enum.Material.SmoothPlastic else Enum.Material.Neon })
	tween(core, delay, { Size = Vector3.one * spell.Radius * (if isVoid then 0.5 else 0.25) })
	local suck = Instance.new("ParticleEmitter")
	suck.Texture = elementTexture(spell)
	suck.Color = ColorSequence.new(spell.Color2, spell.Color)
	suck.LightEmission = if isVoid then 0.5 else 1
	suck.Size = NumberSequence.new(1.5, 0)
	suck.Lifetime = NumberRange.new(0.5, 0.8)
	suck.Speed = NumberRange.new(-spell.Radius * 1.5, -spell.Radius)
	suck.SpreadAngle = Vector2.new(180, 180)
	suck.Rate = 120
	suck.Parent = core
	light(core, spell.Color, spell.Radius * 2, 4, life)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > life then
			conn:Disconnect()
			for _, r in rings do
				r:Destroy()
			end
			core:Destroy()
			return
		end
		for i, r in rings do
			if table.find(twisters, r) then
				local k = math.clamp(t / delay, 0.25, 1) * math.clamp((life - t) / 0.3, 0, 1)
				local sc = Vector3.new(spell.Radius * 1.05 * k, spell.Radius * 1.6 * k, spell.Radius * 1.05 * k)
				r.Size = MeshLibrary.VFXSize(r, sc)
				MeshLibrary.SetVFXScale(r, sc)
				r.CFrame = MeshLibrary.VFXCFrame(r, CFrame.new(ground) * CFrame.Angles(0, -t * (9 + i * 3), 0))
			else
				r.CFrame = CFrame.new(ground + Vector3.new(0, i * 2.2, 0)) * CFrame.Angles(0, t * (6 + i), 0) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end)
	task.delay(delay, function()
		impact(ground + Vector3.new(0, 3, 0), spell.Radius, spell.Color, elementTexture(spell), 2.5, spell.Element)
	end)
end

-- Chuva de projéteis caindo do céu sobre a área (nevasca, estrelas, fogo celestial)
local function rain(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.6
	local drops = 18
	for i = 1, drops do
		task.delay(math.random() * delay, function()
			local a = math.random() * math.pi * 2
			local r = math.sqrt(math.random()) * spell.Radius
			local land = ground + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local sky = land + Vector3.new(10, 55, 6)
			-- Gelo cai como estilhaços de cristal; fogo como bolas em chamas
			local isIce = spell.Element == "Ice"
			local drop = if isIce
				then fxPart({ Size = Vector3.new(0.5, 0.5, 3), Color = spell.Color, Material = Enum.Material.Glass, Transparency = 0.1, CFrame = CFrame.lookAt(sky, land) })
				else fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, Color = if i % 2 == 0 then spell.Color else spell.Color2, Position = sky })
			addTrail(drop, spell.Color, 1, 0.25)
			local fallDir = (land - sky).Unit
			if isIce then
				local shard = mfx("IceSpear", drop.CFrame, Vector3.new(2.2, 2.2, 3.4), spell.Color, { Material = Enum.Material.Glass, Transparency = 0.05 })
				if shard then
					drop.Transparency = 1
					attachMesh(drop, shard, function()
						return CFrame.new(0, 0, 1.5)
					end)
				end
			elseif spell.Element == "Fire" then
				local fl = mfx("Flame", CFrame.new(sky), Vector3.new(1.6, 4.5, 1.6), spell.Color, { Transparency = 0.15 })
				if fl then
					attachMesh(drop, fl, function(t)
						return CFrame.lookAt(Vector3.zero, -fallDir) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, t * 8, 0)
					end)
				end
			end
			if spell.Element == "Fire" then
				local f = Instance.new("ParticleEmitter")
				f.Texture = TEX_FIRE
				f.Color = ColorSequence.new(spell.Color2, spell.Color)
				f.LightEmission = 1
				f.Size = NumberSequence.new(1.4, 0)
				f.Lifetime = NumberRange.new(0.2, 0.35)
				f.Rate = 50
				f.Parent = drop
			end
			travel(drop, sky, land, 140, function()
				drop:Destroy()
				local splash = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, Color = spell.Color2, Position = land, Transparency = 0.2 })
				tween(splash, 0.25, { Size = Vector3.one * 6, Transparency = 1 })
				Debris:AddItem(splash, 0.3)
			end)
		end)
	end
	task.delay(delay, function()
		impact(ground + Vector3.new(0, 1, 0), spell.Radius, spell.Color, elementTexture(spell), 2, spell.Element)
	end)
end

-- Nova Estelar (03/12): a CARGA ganhou vida — duas estrelas de brilho (textura do Blender) girando em
-- sentidos opostos e crescendo, luz sugada em espiral para o centro, pontos de luz orbitando; no
-- estouro, clarão em estrela gigante + anéis + chuva de faíscas.
local function nova(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.4
	local R = spell.Radius
	local center = ground + Vector3.new(0, 8, 0)
	-- halo rosa grande atrás + estrela colorida + miolo branco
	local h0, bb0, im0 = sprite(center, SP.Star, spell.Color, R * 0.9, 1.4)
	im0.ImageTransparency = 0.35
	local h1, bb1, im1 = sprite(center, SP.Star, spell.Color, R * 0.6, 2)
	local h2, bb2, im2 = sprite(center, SP.Star, spell.Color:Lerp(WHITE, 0.5), R * 0.3, 2.5)
	tween(bb0, delay, { Size = UDim2.fromScale(R * 1.8, R * 1.8) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(bb1, delay, { Size = UDim2.fromScale(R * 1.4, R * 1.4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(bb2, delay, { Size = UDim2.fromScale(R * 0.9, R * 0.9) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	-- luz sugada: nasce numa esfera em volta e corre para dentro
	local shell = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * R * 1.3, Transparency = 1, Position = center })
	emitter(shell, {
		Texture = TEX_SPARKLE,
		Color = ColorSequence.new(spell.Color, WHITE),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(-1.5),
		Size = NumberSequence.new(R * 0.05, R * 0.02),
		Lifetime = NumberRange.new(0.3, 0.4),
		Speed = NumberRange.new(R * 1.6, R * 2.1),
		Rate = 160,
	})
	-- pontos de luz orbitando (presos a uma peça que gira)
	local orbit = fxPart({ Size = Vector3.new(R * 1.1, 0.5, R * 1.1), Transparency = 1, Position = center })
	emitter(orbit, {
		Texture = TEX_SPARKLE,
		Color = ColorSequence.new(WHITE, spell.Color),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		LockedToPart = true,
		Size = NumberSequence.new(R * 0.06, 0),
		Lifetime = NumberRange.new(0.35, 0.5),
		Speed = NumberRange.new(0),
		Rate = 60,
	})
	light(shell, spell.Color, R * 2.5, 5, delay + 0.3)
	local cam = workspace.CurrentCamera
	local face = if cam then CFrame.lookAt(center, cam.CFrame.Position).Rotation else CFrame.identity
	for i = 1, 2 do
		local st = mfx("Star", CFrame.new(center) * face, R * (if i == 1 then 0.55 else 0.4), if i == 1 then spell.Color else WHITE, { Transparency = 0.25 })
		if st then
			mgrow(st, delay, CFrame.new(center) * face * CFrame.Angles(0, 0, math.rad(if i == 1 then 220 else -260)), 0.6, nil, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(st, delay + 0.03)
		end
	end
	local t0 = os.clock()
	local spin
	spin = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		if t > delay then
			spin:Disconnect()
			return
		end
		local k = t / delay
		im1.Rotation += dt * (90 + 400 * k)
		im2.Rotation -= dt * (120 + 500 * k)
		im0.Rotation += dt * (40 + 150 * k)
		im1.ImageColor3 = spell.Color:Lerp(WHITE, k * 0.3)
		orbit.CFrame = CFrame.new(center) * CFrame.Angles(0.4, t * 9, 0.2)
	end)
	task.delay(delay, function()
		for _, p in { h0, h1, h2, shell, orbit } do
			p:Destroy()
		end
		impact(ground + Vector3.new(0, 4, 0), R, spell.Color, TEX_SPARKLE, 3, spell.Element)
		-- clarão em estrela gigante
		local fh, fbb, fim = sprite(center, SP.Star, WHITE, R * 1.5, 3)
		tween(fbb, 0.45, { Size = UDim2.fromScale(R * 4.2, R * 4.2) }, Enum.EasingStyle.Quint)
		tween(fim, 0.45, { ImageTransparency = 1, Rotation = 35, ImageColor3 = spell.Color })
		Debris:AddItem(fh, 0.5)
		local burst = fxPart({ Size = Vector3.one, Transparency = 1, Position = center })
		emitter(burst, {
			Texture = TEX_SPARKLE,
			Color = ColorSequence.new(WHITE, spell.Color),
			LightEmission = 1,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = NumberSequence.new(-2.5),
			Size = NumberSequence.new(R * 0.08, 0),
			Lifetime = NumberRange.new(0.35, 0.6),
			Speed = NumberRange.new(R * 2.5, R * 4),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 180),
		}):Emit(70)
		sparks(burst, spell.Color, 40, R * 2, 1)
		Debris:AddItem(burst, 1)
		for i = 1, 4 do
			task.delay(i * 0.07, function()
				local ringCf = CFrame.new(center) * CFrame.Angles(math.rad(i * 45), math.rad(i * 30), 0)
				local mr = mfx("Ring", ringCf, Vector3.new(1, 6, 1), if i % 2 == 0 then spell.Color else spell.Color2, { Transparency = 0.1 })
				if mr then
					mgrow(mr, 0.5, ringCf, Vector3.new(R * 1.3, 8, R * 1.3), { Transparency = 1 })
					Debris:AddItem(mr, 0.55)
					return
				end
				local ring = fxPart({
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.4, 2, 2),
					CFrame = ringCf * CFrame.Angles(0, 0, math.rad(90)),
					Color = if i % 2 == 0 then spell.Color else spell.Color2,
					Transparency = 0.15,
				})
				tween(ring, 0.5, { Size = Vector3.new(0.4, R * 2.6, R * 2.6), Transparency = 1 })
				Debris:AddItem(ring, 0.55)
			end)
		end
	end)
end

-- Coluna de energia que desce do céu (tempestade elétrica, apocalipse)
local function pillar(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.5
	-- 03/12: nuvem de tempestade volumétrica (tufos renderizados no Blender: tools/blender_cloud_texture.py,
	-- grade 2x2) — muitos tufos sobrepostos, tingidos na cor da magia, girando devagar e piscando com os raios
	local R = spell.Radius
	local cloud = fxPart({ Size = Vector3.new(R * 2.2, 5, R * 2.2), Position = ground + Vector3.new(0, 62, 0), Transparency = 1 })
	local tint = spell.Color2:Lerp(Color3.new(0.22, 0.22, 0.28), 0.45)
	local function cloudLayer(count: number, color: Color3, size: number, z: number)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxassetid://77428026845230"
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NumberRange.new(0.01)
		e.FlipbookStartRandom = true
		e.Color = ColorSequence.new(color)
		e.LightInfluence = 0
		e.LightEmission = 0
		e.Brightness = 1.6
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.8, size * 0.2), NumberSequenceKeypoint.new(1, size * 1.1, size * 0.2) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.05), NumberSequenceKeypoint.new(0.75, 0.05), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(delay + 0.7, delay + 1)
		e.Speed = NumberRange.new(0.5, 2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rotation = NumberRange.new(-12, 12)
		e.RotSpeed = NumberRange.new(-5, 5)
		e.ZOffset = z
		e.Rate = 0
		e.Parent = cloud
		e:Emit(count)
		return e
	end
	cloudLayer(14, tint:Lerp(Color3.new(0, 0, 0), 0.35), R * 0.75, -1) -- miolo escuro (dá profundidade)
	cloudLayer(22, tint, R * 0.6, 0)
	cloudLayer(10, tint:Lerp(Color3.new(1, 1, 1), 0.35), R * 0.45, 1) -- bordas mais claras
	-- clarões dos raios dentro da nuvem
	local glow = Instance.new("PointLight")
	glow.Color = spell.Color
	glow.Range = R * 2.5
	glow.Brightness = 0
	glow.Parent = cloud
	Debris:AddItem(cloud, delay + 1.2)
	-- Faíscas caindo antes do impacto
	for i = 1, 6 do
		task.delay(delay * i / 7, function()
			local x = (math.random() - 0.5) * spell.Radius * 1.6
			local z = (math.random() - 0.5) * spell.Radius * 1.6
			lightning(ground + Vector3.new(x, 58, z), ground + Vector3.new(x * 0.3, 0, z * 0.3), { Color = spell.Color, NoImpact = true, Radius = 1 })
			glow.Brightness = 6
			tween(glow, 0.25, { Brightness = 0 })
		end)
	end
	task.delay(delay, function()
		glow.Brightness = 10
		tween(glow, 0.6, { Brightness = 0 })
		local beam = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(120, 1, 1), CFrame = CFrame.new(ground + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = spell.Color, Transparency = 0 })
		tween(beam, 0.12, { Size = Vector3.new(120, spell.Radius * 1.3, spell.Radius * 1.3) })
		task.delay(0.2, function()
			tween(beam, 0.5, { Size = Vector3.new(120, 0.5, 0.5), Transparency = 1, Color = spell.Color2 })
		end)
		Debris:AddItem(beam, 0.8)
		impact(ground + Vector3.new(0, 2, 0), spell.Radius, spell.Color, TEX_SPARKLE, 3.5, spell.Element)
		nova(ground, ground, { Color = spell.Color2, Color2 = spell.Color, Radius = spell.Radius * 0.8, ImpactDelay = 0.05 })
	end)
end

------------------------------------------------------------------------
-- Efeitos únicos (para que magias parecidas fiquem bem diferentes)
------------------------------------------------------------------------

-- Exporta para as próximas partes
K.vortex = vortex
K.rain = rain
K.nova = nova
K.pillar = pillar

return K
