-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Rift": Rift, Breath, Starfall
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Unique) -- garante a ordem de carga
local RunService, Debris, TEX_SPARKLE, TEX_FIRE, TEX_SMOKE, fxPart = K.RunService, K.Debris, K.TEX_SPARKLE, K.TEX_FIRE, K.TEX_SMOKE, K.fxPart
local tween, mfx, mgrow, attachMesh, sparks, groundBelow = K.tween, K.mfx, K.mgrow, K.attachMesh, K.sparks, K.groundBelow
local light, impact, travel, addTrail, SP, WHITE = K.light, K.impact, K.travel, K.addTrail, K.SP, K.WHITE
local emitter, spikes = K.emitter, K.spikes

-- Ruptura dimensional (03/12): uma RACHADURA corre pelo chão até o alvo (fenda negra com borda roxa,
-- faíscas e estilhaços subindo) e lá o espaço se RASGA — um rasgo vertical (textura do Blender: miolo
-- negro com estrelas, borda roxa recortada) se abre de frente para quem lançou, suga luz, cospe
-- estilhaços e fecha. O dano continua no mesmo instante (steps * 0,03 s).
local function rift(from: Vector3, to: Vector3, spell)
	local startG = groundBelow(from)
	local endG = groundBelow(to)
	local dir = endG - startG
	local length = dir.Magnitude
	local steps = math.max(4, math.floor(length / 5))
	local hit = steps * 0.03
	local R = spell.Radius
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.1 then
		flat = Vector3.new(0, 0, -1)
	end
	flat = flat.Unit
	-- 1) rachadura correndo pelo chão
	for i = 1, steps do
		task.delay(i * 0.03, function()
			local p = startG:Lerp(endG, i / steps) + Vector3.new((math.random() - 0.5) * 2, 0.1, (math.random() - 0.5) * 2)
			local cf = CFrame.lookAt(p, p + flat) * CFrame.Angles(0, math.rad(math.random(-22, 22)), 0)
			local glow = fxPart({ Size = Vector3.new(0.7, 0.15, 5.6), CFrame = cf, Color = spell.Color })
			local core = fxPart({ Size = Vector3.new(0.3, 0.2, 5.3), CFrame = cf + Vector3.new(0, 0.03, 0), Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
			tween(glow, 1.2, { Transparency = 1, Size = Vector3.new(0.2, 0.15, 5.6) })
			tween(core, 1.2, { Transparency = 1 })
			Debris:AddItem(glow, 1.25)
			Debris:AddItem(core, 1.25)
			sparks(glow, spell.Color, 5, 9, 0.5)
			if i % 2 == 0 then
				local shard = fxPart({ Size = Vector3.new(0.6, 2.4, 0.6), CFrame = CFrame.new(p) * CFrame.Angles(math.random(), math.random(), math.random()), Color = Color3.new(0.05, 0, 0.1), Material = Enum.Material.Glass })
				tween(shard, 0.6, { CFrame = shard.CFrame * CFrame.Angles(2, 1, 0) + Vector3.new(0, math.random(6, 12), 0), Transparency = 1 })
				Debris:AddItem(shard, 0.65)
			end
		end)
	end
	-- 2) o rasgo vertical no alvo, virado para quem lançou
	local center = endG + Vector3.new(0, R * 0.65, 0)
	local tearCf = CFrame.lookAt(center, center + flat)
	local tearW, tearH = R * 0.7, R * 1.3
	local tear = fxPart({ Size = Vector3.new(0.1, tearH, 0.05), CFrame = tearCf, Transparency = 1 })
	local images = {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 0
		sg.Brightness = 2
		sg.CanvasSize = Vector2.new(256, 512)
		sg.Parent = tear
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromScale(1, 1)
		im.Image = SP.Rift
		im.ImageColor3 = WHITE
		im.Parent = sg
		table.insert(images, im)
	end
	local pull = emitter(tear, {
		Texture = TEX_SPARKLE,
		Color = ColorSequence.new(WHITE, spell.Color),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = NumberSequence.new(0.6, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
		Speed = NumberRange.new(R * 1.2, R * 1.6),
	})
	light(tear, spell.Color, R * 2, 4, hit + 1)
	local openAt = math.max(hit - 0.22, 0)
	task.delay(openAt, function()
		tween(tear, 0.22, { Size = Vector3.new(tearW, tearH, 0.05) }, Enum.EasingStyle.Back)
		pull.Rate = 120
	end)
	-- moldura recortada (malha Rift) em volta do rasgo
	local gate = mfx("Rift", tearCf, Vector3.new(0.2, R * 0.1, 1), spell.Color, { Transparency = 0.1 })
	if gate then
		task.delay(openAt, function()
			mgrow(gate, 0.22, tearCf, Vector3.new(R * 0.42, R * 0.7, 1), nil, Enum.EasingStyle.Back)
		end)
		task.delay(hit + 0.45, function()
			mgrow(gate, 0.3, tearCf, Vector3.new(0.05, R * 0.72, 1), { Transparency = 1 })
		end)
		Debris:AddItem(gate, hit + 0.8)
	end
	task.delay(hit, function()
		impact(endG + Vector3.new(0, 1, 0), R, spell.Color, TEX_SMOKE, 2, spell.Element)
		-- cospe estilhaços negros para fora do rasgo
		for _ = 1, 10 do
			local s = fxPart({ Size = Vector3.new(0.5, 1.8, 0.5), CFrame = CFrame.new(center) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Color = Color3.new(0.05, 0, 0.1), Material = Enum.Material.Glass })
			local out = (Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5)).Unit * R * (0.6 + math.random() * 0.5)
			tween(s, 0.5, { CFrame = s.CFrame * CFrame.Angles(3, 2, 0) + out, Transparency = 1 })
			Debris:AddItem(s, 0.55)
		end
		sparks(tear, spell.Color, 30, R * 1.5, 0.8)
	end)
	-- fecha o rasgo
	task.delay(hit + 0.45, function()
		pull.Rate = 0
		tween(tear, 0.3, { Size = Vector3.new(0.05, tearH * 1.05, 0.05) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, im in images do
			tween(im, 0.3, { ImageTransparency = 1 })
		end
	end)
	Debris:AddItem(tear, hit + 0.9)
end

-- Sopro do dragão: cone de fogo saindo da varinha até o alvo
local function breath(from: Vector3, to: Vector3, spell)
	local nozzle = fxPart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.lookAt(from, to) })
	local flames = Instance.new("ParticleEmitter")
	flames.Texture = TEX_FIRE
	flames.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, spell.Color2),
		ColorSequenceKeypoint.new(0.5, spell.Color),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 20, 10)),
	})
	flames.LightEmission = 1
	flames.Size = NumberSequence.new(1, spell.Radius * 0.35)
	flames.Transparency = NumberSequence.new(0.1, 1)
	flames.Lifetime = NumberRange.new(0.5, 0.7)
	flames.Speed = NumberRange.new((to - from).Magnitude * 1.4, (to - from).Magnitude * 1.8)
	flames.SpreadAngle = Vector2.new(12, 12)
	flames.RotSpeed = NumberRange.new(-200, 200)
	flames.EmissionDirection = Enum.NormalId.Front
	flames.Rate = 220
	flames.Parent = nozzle
	light(nozzle, spell.Color, 25, 5, 0.9)
	local dist = (to - from).Magnitude
	for i = 1, 6 do
		task.delay(i * 0.07, function()
			local offset = CFrame.Angles(math.rad(math.random(-8, 8)), math.rad(math.random(-8, 8)), 0)
			local cf = CFrame.lookAt(from, to) * offset * CFrame.Angles(math.rad(-90), 0, 0)
			local fl = mfx("Flame", cf, Vector3.new(1, 2, 1), if i % 2 == 0 then spell.Color2 else spell.Color, { Transparency = 0.1 })
			if fl then
				mgrow(fl, 0.35, cf * CFrame.Angles(0, math.rad(120), 0), Vector3.new(spell.Radius * 0.35, dist, spell.Radius * 0.35), { Transparency = 0.6 }, Enum.EasingStyle.Quad)
				task.delay(0.35, function()
					tween(fl, 0.2, { Transparency = 1 })
				end)
				Debris:AddItem(fl, 0.6)
			end
		end)
	end
	task.delay(0.6, function()
		flames.Enabled = false
	end)
	Debris:AddItem(nozzle, 1.5)
	task.delay(0.35, function()
		impact(to, spell.Radius, spell.Color, TEX_FIRE, 1.5, spell.Element)
	end)
end

-- Chuva de estrelas: estrelas de cinco pontas caindo girando, com rastro brilhante
local function starfall(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.7
	for i = 1, 14 do
		task.delay(math.random() * delay, function()
			local a = math.random() * math.pi * 2
			local r = math.sqrt(math.random()) * spell.Radius
			local land = ground + Vector3.new(math.cos(a) * r, 0.5, math.sin(a) * r)
			local sky = land + Vector3.new(-25, 70, 10)
			local center = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.2, Color = spell.Color, Position = sky })
			local spikes = {}
			for k = 0, 4 do
				local spike = fxPart({ Size = Vector3.new(0.5, 2.2, 0.3), Color = if i % 2 == 0 then spell.Color else spell.Color2 })
				spike:SetAttribute("Angle", k * 72)
				table.insert(spikes, spike)
			end
			addTrail(center, spell.Color2, 1.5, 0.45)
			local starMesh = mfx("Star", CFrame.new(sky), 2.2, if i % 2 == 0 then spell.Color else spell.Color2, { Transparency = 0 })
			if starMesh then
				for _, sp in spikes do
					sp.Transparency = 1
				end
				attachMesh(center, starMesh, function(t)
					local cam = workspace.CurrentCamera
					local face = if cam then CFrame.lookAt(center.Position, cam.CFrame.Position).Rotation else CFrame.identity
					return face * CFrame.Angles(0, 0, t * 8)
				end)
			end
			local spin = RunService.RenderStepped:Connect(function()
				local base = CFrame.new(center.Position) * CFrame.Angles(0, 0, os.clock() * 8)
				for _, s in spikes do
					s.CFrame = base * CFrame.Angles(0, 0, math.rad(s:GetAttribute("Angle"))) * CFrame.new(0, 1.3, 0)
				end
			end)
			travel(center, sky, land, 120, function()
				spin:Disconnect()
				center:Destroy()
				for _, s in spikes do
					s:Destroy()
				end
				local sparkle = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = spell.Color2, Position = land })
				tween(sparkle, 0.3, { Size = Vector3.one * 7, Transparency = 1 })
				Debris:AddItem(sparkle, 0.35)
			end)
		end)
	end
	task.delay(delay, function()
		impact(ground + Vector3.new(0, 1, 0), spell.Radius, spell.Color, TEX_SPARKLE, 2, spell.Element)
	end)
end

-- Exporta para as próximas partes
K.rift = rift
K.breath = breath
K.starfall = starfall

return K
