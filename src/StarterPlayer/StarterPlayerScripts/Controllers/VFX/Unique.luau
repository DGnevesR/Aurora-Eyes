-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Unique": Poison, VoidOrb, ChainLightning, Phoenix
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Area) -- garante a ordem de carga
local RunService, Debris, MeshLibrary, TEX_SPARKLE, TEX_FIRE, TEX_SMOKE = K.RunService, K.Debris, K.MeshLibrary, K.TEX_SPARKLE, K.TEX_FIRE, K.TEX_SMOKE
local fxPart, tween, mfx, groundBelow, light, impact = K.fxPart, K.tween, K.mfx, K.groundBelow, K.light, K.impact
local travel, addTrail, lightning, SP, WHITE, sprite = K.travel, K.addTrail, K.lightning, K.SP, K.WHITE, K.sprite
local emitter, nova = K.emitter, K.nova

-- Esfera venenosa: bolha verde borbulhante que estoura e deixa uma nuvem tóxica no chão
local function poison(from: Vector3, to: Vector3, spell)
	local orb = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = spell.Color, Material = Enum.Material.Glass, Transparency = 0.25, Position = from })
	local core = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, Color = spell.Color2, Position = from })
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = TEX_SPARKLE
	bubbles.Color = ColorSequence.new(spell.Color2)
	bubbles.Size = NumberSequence.new(0.5, 0)
	bubbles.Lifetime = NumberRange.new(0.3, 0.6)
	bubbles.Rate = 40
	bubbles.Speed = NumberRange.new(1, 3)
	bubbles.SpreadAngle = Vector2.new(180, 180)
	bubbles.Parent = orb
	addTrail(orb, spell.Color, 1.2, 0.35)
	local wobble = RunService.RenderStepped:Connect(function()
		local s = 2 + math.sin(os.clock() * 25) * 0.25
		orb.Size = Vector3.new(s, 4 - s, s)
		core.Position = orb.Position
	end)
	travel(orb, from, to, spell.Speed or 85, function()
		wobble:Disconnect()
		orb:Destroy()
		core:Destroy()
		impact(to, spell.Radius, spell.Color, TEX_SMOKE, 1, spell.Element)
		-- Nuvem tóxica que fica alguns segundos
		local ground = groundBelow(to)
		local cloud = fxPart({ Size = Vector3.one, Transparency = 1, Position = ground + Vector3.new(0, 1, 0) })
		local fog = Instance.new("ParticleEmitter")
		fog.Texture = TEX_SMOKE
		fog.Color = ColorSequence.new(spell.Color, spell.Color:Lerp(Color3.new(0, 0, 0), 0.5))
		fog.Size = NumberSequence.new(spell.Radius * 0.4, spell.Radius * 0.8)
		fog.Transparency = NumberSequence.new(0.5, 1)
		fog.Lifetime = NumberRange.new(1.5, 2.2)
		fog.Rate = 25
		fog.Speed = NumberRange.new(1, 3)
		fog.SpreadAngle = Vector2.new(180, 20)
		fog.Shape = Enum.ParticleEmitterShape.Disc
		fog.Parent = cloud
		task.delay(2, function()
			fog.Enabled = false
		end)
		Debris:AddItem(cloud, 4.5)
	end)
end

-- Esfera do Vazio (03/12): núcleo negro com DOIS REDEMOINHOS roxos (textura do Blender) girando em
-- sentidos opostos, poeira escura sendo sugada em volta, rastro de fumaça negra e disco de acreção.
-- No alvo: o redemoinho se abre até o raio, suga tudo, colapsa num ponto e estoura.
local function voidOrb(from: Vector3, to: Vector3, spell)
	local R = spell.Radius
	local orb = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic, Position = from })
	local s1, bb1, im1 = sprite(from, SP.Void, WHITE, 9, 1.6)
	local s2, bb2, im2 = sprite(from, SP.Void, spell.Color:Lerp(WHITE, 0.35), 6, 2)
	addTrail(orb, spell.Color, 1.6, 0.4)
	light(orb, spell.Color, 16, 3, 5)
	emitter(orb, {
		Texture = TEX_SMOKE,
		Color = ColorSequence.new(spell.Color:Lerp(Color3.new(0, 0, 0), 0.5), Color3.new(0, 0, 0)),
		Size = NumberSequence.new(2.5, 5),
		Transparency = NumberSequence.new(0.3, 1),
		Lifetime = NumberRange.new(0.5, 0.7),
		Speed = NumberRange.new(0.5, 1.5),
		RotSpeed = NumberRange.new(-90, 90),
		Rate = 40,
	})
	local shell = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 9, Transparency = 1, Position = from })
	local suckIn = emitter(shell, {
		Texture = TEX_SPARKLE,
		Color = ColorSequence.new(spell.Color:Lerp(WHITE, 0.4), spell.Color),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		LockedToPart = true,
		Size = NumberSequence.new(0.5, 0),
		Lifetime = NumberRange.new(0.25, 0.35),
		Speed = NumberRange.new(12, 16),
		Rate = 90,
	})
	local disk = mfx("Accretion", CFrame.new(from), 3, spell.Color, { Transparency = 0.15 })
	local spin = RunService.RenderStepped:Connect(function(dt)
		local p = orb.Position
		s1.Position, s2.Position, shell.Position = p, p, p
		im1.Rotation -= dt * 220
		im2.Rotation += dt * 320
		if disk and disk.Parent then
			disk.CFrame = MeshLibrary.VFXCFrame(disk, CFrame.new(p) * CFrame.Angles(math.rad(20), os.clock() * 8, math.rad(10)))
		end
	end)
	travel(orb, from, to, spell.Speed or 75, function()
		if disk then
			disk:Destroy()
		end
		-- abre o redemoinho até o raio e suga
		tween(bb1, 0.3, { Size = UDim2.fromScale(R * 2.2, R * 2.2) }, Enum.EasingStyle.Quad)
		tween(bb2, 0.3, { Size = UDim2.fromScale(R * 1.5, R * 1.5) }, Enum.EasingStyle.Quad)
		tween(orb, 0.3, { Size = Vector3.one * R * 0.45 })
		shell.Size = Vector3.one * R * 2
		suckIn.Speed = NumberRange.new(R * 2.5, R * 3.2)
		suckIn.Size = NumberSequence.new(1.2, 0)
		suckIn.Rate = 220
		task.delay(0.3, function()
			-- colapsa num ponto e estoura
			tween(bb1, 0.12, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(bb2, 0.12, { Size = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(orb, 0.12, { Size = Vector3.one * 0.2 })
			task.wait(0.12)
			spin:Disconnect()
			for _, p in { orb, s1, s2, shell } do
				p:Destroy()
			end
			impact(to, R, spell.Color, TEX_SMOKE, 2, spell.Element)
			local fh, fbb, fim = sprite(to, SP.Void, WHITE, R * 0.6, 2.2)
			tween(fbb, 0.4, { Size = UDim2.fromScale(R * 3, R * 3) }, Enum.EasingStyle.Quint)
			tween(fim, 0.4, { ImageTransparency = 1, Rotation = -120 })
			Debris:AddItem(fh, 0.45)
		end)
	end)
end

-- Corrente de trovões: o raio pula entre 3 pontos no ar antes de cair no alvo
local function chainLightning(from: Vector3, to: Vector3, spell)
	local points = { from }
	for i = 1, 3 do
		local t = i / 4
		local p = from:Lerp(to, t) + Vector3.new((math.random() - 0.5) * 30, math.random(4, 12), (math.random() - 0.5) * 30)
		table.insert(points, p)
	end
	table.insert(points, to)
	for i = 1, #points - 1 do
		task.delay((i - 1) * 0.08, function()
			lightning(points[i], points[i + 1], { Color = spell.Color, NoImpact = true, Radius = 1 })
			local node = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.5, Color = spell.Color2, Position = points[i + 1] })
			light(node, spell.Color, 14, 4, 0.3)
			tween(node, 0.3, { Size = Vector3.one * 0.5, Transparency = 1 })
			Debris:AddItem(node, 0.35)
			if i == #points - 1 then
				impact(to, spell.Radius, spell.Color, TEX_SPARKLE, 1.8, spell.Element)
			end
		end)
	end
end

-- Fênix ardente (03/12): pássaro de fogo do Blender — corpo com pescoço, cabeça, bico, crista e cauda em
-- leque (PhoenixBody) + duas ASAS DEITADAS de penas de fogo (FireWing) batendo; cópias ForceField por
-- cima dão o brilho tremulante, e as asas/corpo soltam fogo e brasas. Voa em arco e mergulha no alvo.
-- Sem as malhas importadas: blocos/asas antigos.
local function phoenix(from: Vector3, to: Vector3, spell)
	local model = {}
	local function piece(size: Vector3, color: Color3)
		local p = fxPart({ Size = size, Color = color })
		table.insert(model, p)
		return p
	end
	local function fire(parent: Instance, rate: number, size: number)
		emitter(parent, {
			Texture = TEX_FIRE,
			Color = ColorSequence.new(spell.Color2, spell.Color),
			LightEmission = 1,
			Size = NumberSequence.new(size, 0),
			Transparency = NumberSequence.new(0.15, 1),
			Lifetime = NumberRange.new(0.2, 0.35),
			Speed = NumberRange.new(0.5, 2),
			RotSpeed = NumberRange.new(-180, 180),
			Rate = rate,
		})
	end
	local body = piece(Vector3.new(1.4, 1.2, 3), spell.Color)
	local head = piece(Vector3.new(1, 1, 1), spell.Color2)
	local wingL = piece(Vector3.new(4, 0.2, 1.8), spell.Color)
	local wingR = piece(Vector3.new(4, 0.2, 1.8), spell.Color)
	local tail = piece(Vector3.new(0.6, 0.15, 3.5), spell.Color2)

	-- corpo (malha nova) + casca ForceField
	local meshBody = mfx("PhoenixBody", CFrame.new(from), 3, spell.Color, { Transparency = 0.05 })
	local bodyGlow = meshBody and mfx("PhoenixBody", CFrame.new(from), 3.2, spell.Color2, { Material = Enum.Material.ForceField, Transparency = 0.25 })
	if meshBody then
		table.insert(model, meshBody)
		fire(meshBody, 45, 1.6)
		if bodyGlow then
			table.insert(model, bodyGlow)
		end
	end
	-- asas: FireWing (deitada) ou a asa angelical antiga
	local useFire = true
	local meshWings, wingGlow = {}, {}
	for _, sx in { -1, 1 } do
		local w = mfx("FireWing", CFrame.new(from), 4.5, spell.Color, { Transparency = 0.05 })
		if not w then
			useFire = false
			w = mfx("Wing", CFrame.new(from), 4.5, spell.Color, { Transparency = 0.05 })
		end
		if w then
			table.insert(model, w)
			meshWings[sx] = w
			fire(w, 35, 1.3)
			if useFire then
				local g = mfx("FireWing", CFrame.new(from), 4.7, spell.Color2, { Material = Enum.Material.ForceField, Transparency = 0.3 })
				if g then
					table.insert(model, g)
					wingGlow[sx] = g
				end
			end
		end
	end
	-- cauda antiga (penas soltas) só se não houver o corpo novo
	local meshTail = {}
	if not meshBody then
		for k = -2, 2 do
			local f = mfx("Feather", CFrame.new(from), Vector3.new(3, 3, 4 - math.abs(k) * 0.5), if k % 2 == 0 then spell.Color2 else spell.Color, { Transparency = 0.05 })
			if f then
				table.insert(model, f)
				meshTail[k] = f
			end
		end
	end
	if meshWings[1] then
		wingL.Transparency = 1
		wingR.Transparency = 1
	end
	if meshBody then
		body.Transparency = 1
		head.Transparency = 1
		tail.Transparency = 1
	elseif meshTail[0] then
		tail.Transparency = 1
	end
	fire(body, if meshBody then 25 else 80, 2)
	-- brasas soltas ficando para trás
	emitter(body, {
		Texture = TEX_SPARKLE,
		Color = ColorSequence.new(spell.Color2, spell.Color),
		LightEmission = 1,
		Size = NumberSequence.new(0.5, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 4, 0),
		Rate = 40,
	})
	addTrail(body, spell.Color, 2.5, 0.5)
	light(body, spell.Color, 18, 4, 5)

	local control = (from + to) / 2 + Vector3.new(0, (to - from).Magnitude * 0.45 + 10, 0)
	local duration = math.max((to - from).Magnitude / (spell.Speed or 100) * 1.3, 0.3)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - start) / duration, 0, 1)
		local a = from:Lerp(control, t)
		local b = control:Lerp(to, t)
		local pos = a:Lerp(b, t)
		local t2 = math.min(t + 0.02, 1)
		local ahead = from:Lerp(control, t2):Lerp(control:Lerp(to, t2), t2)
		local cf = CFrame.lookAt(pos, if (ahead - pos).Magnitude > 0.01 then ahead else pos + (to - from))
		local flap = math.sin(os.clock() * 18) * 0.6
		body.CFrame = cf
		head.CFrame = cf * CFrame.new(0, 0.4, -1.8)
		wingL.CFrame = cf * CFrame.new(-0.7, 0.2, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-2, 0, 0)
		wingR.CFrame = cf * CFrame.new(0.7, 0.2, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(2, 0, 0)
		tail.CFrame = cf * CFrame.new(0, 0, 2.8)
		if meshBody then
			local bob = CFrame.Angles(math.rad(flap * -6), 0, 0)
			meshBody.CFrame = MeshLibrary.VFXCFrame(meshBody, cf * bob)
			if bodyGlow then
				bodyGlow.CFrame = MeshLibrary.VFXCFrame(bodyGlow, cf * bob)
			end
		end
		for sx, w in meshWings do
			local root = cf * CFrame.new(sx * 0.6, 0.4, 0.1)
			local wcf
			if useFire then
				-- asa deitada abre para +X; a esquerda é a mesma asa virada 180° em Z
				local mirror = if sx < 0 then CFrame.Angles(0, 0, math.pi) else CFrame.identity
				wcf = root * mirror * CFrame.Angles(0, 0, flap * 1.2 * sx)
			else
				local mirror = if sx < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
				wcf = root * mirror * CFrame.Angles(0, 0, flap * 1.2)
			end
			w.CFrame = MeshLibrary.VFXCFrame(w, wcf)
			local g = wingGlow[sx]
			if g then
				g.CFrame = MeshLibrary.VFXCFrame(g, wcf)
			end
		end
		for k, f in meshTail do
			f.CFrame = MeshLibrary.VFXCFrame(f, cf * CFrame.new(k * 0.15, 0, 1.2) * CFrame.Angles(0, math.pi + math.rad(k * 14), 0) * CFrame.Angles(math.rad(math.sin(os.clock() * 8 + k) * 6), 0, 0))
		end
		if t >= 1 then
			conn:Disconnect()
			for _, p in model do
				p:Destroy()
			end
			impact(to, spell.Radius, spell.Color, TEX_FIRE, 2, spell.Element)
		end
	end)
end

-- Exporta para as próximas partes
K.poison = poison
K.voidOrb = voidOrb
K.chainLightning = chainLightning
K.phoenix = phoenix

return K
