-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "BlackHole": BlackHole e Apocalypse
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Rift) -- garante a ordem de carga
local RunService, TweenService, ImpactDebris, SpellVFX, TEX_SPARKLE, TEX_SMOKE = K.RunService, K.TweenService, K.ImpactDebris, K.SpellVFX, K.TEX_SPARKLE, K.TEX_SMOKE
local folder, fxPart, groundBelow, light, impact, nova = K.folder, K.fxPart, K.groundBelow, K.light, K.impact, K.nova
local pillar, starfall = K.pillar, K.starfall

-- Buraco negro: horizonte de eventos totalmente preto, anel de fótons brilhante, disco de
-- acreção quente girando (com a parte "dobrada" pela gravidade por cima, como nos filmes),
-- detritos espiralando para dentro, pulsos de gravidade e colapso final com clarão.
-- Buraco Negro (refeito 02/12, ajustado 03/12): forma-se em etapas — runas e poeira entram em espiral e
-- PEDRAS SÃO ARRANCADAS DO CHÃO embaixo dele (material/cor do próprio chão) e sugadas; o horizonte
-- abre no instante do DANO (ImpactDelay, igual ao servidor) com a explosão; gira um pouco e colapsa.
-- Disco de acreção roxo/magenta inclinado, anel de fótons, lente gravitacional. Dura ~1,45 s (era 3 s).
-- Texturas: tools/blackhole_textures.py. Enquanto não forem enviadas ao Roblox, usam a cópia local
-- do Studio (content/textures/MageAnime); para o jogo publicado, troque pelos rbxassetid.
local BH_TEX = {
	Disk = "rbxassetid://118582167371836",
	Ring = "rbxassetid://88042272562228",
	Lens = "rbxassetid://136623826354418",
	Glow = "rbxassetid://118139127934902",
	Runes = "rbxassetid://81136781973448",
}

-- imagem sempre de frente para a câmera; tamanho em studs (Size em escala)
local function bhBillboard(adornee: BasePart, tex: string, towardCamera: number, brightness: number): (BillboardGui, ImageLabel)
	local bb = Instance.new("BillboardGui")
	bb.Adornee = adornee
	bb.LightInfluence = 0
	bb.Brightness = brightness
	bb.StudsOffset = Vector3.new(0, 0, towardCamera)
	bb.Size = UDim2.fromScale(0.01, 0.01)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Image = tex
	img.Parent = bb
	bb.Parent = adornee
	return bb, img
end

-- imagem deitada numa face da peça (disco de acreção); gira pelo Rotation da imagem
local function bhSurface(part: BasePart, face: Enum.NormalId, tex: string, brightness: number): ImageLabel
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.Brightness = brightness
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(512, 512)
	sg.ClipsDescendants = false
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Image = tex
	img.Parent = sg
	sg.Parent = part
	return img
end

local function blackHole(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local center = ground + Vector3.new(0, spell.Radius * 0.55 + 4, 0)
	local delay = spell.ImpactDelay or 0.6 -- o servidor aplica o dano aqui: o horizonte abre junto
	local life = delay + 2.25 -- 03/12: tempo original (2,4) menos 0,15 s, a pedido
	local R = spell.Radius
	local H = R * 0.42 -- diâmetro do horizonte de eventos
	local tilt = CFrame.Angles(math.rad(18), 0, math.rad(10))
	local parts = {}
	local function keep(p)
		table.insert(parts, p)
		return p
	end

	-- Horizonte: esfera preta absoluta (Neon preto não recebe luz nem reflexo)
	local horizon = keep(fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, Color = Color3.new(0, 0, 0), Position = center }))
	-- Distorção (brilho tremulando em volta, sugere a luz sendo dobrada)
	local shimmer = keep(fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, Color = Color3.fromRGB(170, 90, 255), Material = Enum.Material.ForceField, Transparency = 0.7, Position = center }))
	-- Imagens de frente para a câmera (o número é o recuo/avanço em direção à câmera)
	local glowBB, glowImg = bhBillboard(horizon, BH_TEX.Glow, -H * 0.6, 1.2)
	glowImg.ImageTransparency = 0.25
	local lensBB, lensImg = bhBillboard(horizon, BH_TEX.Lens, -0.05, 2)
	local ringBB = bhBillboard(horizon, BH_TEX.Ring, 0, 3)
	-- Disco de acreção inclinado: anel externo (plasma roxo) + interno quente (magenta/branco), nas duas faces
	local diskPart = keep(fxPart({ Size = Vector3.new(0.1, 0.04, 0.1), Transparency = 1, CFrame = CFrame.new(center) * tilt }))
	local innerPart = keep(fxPart({ Size = Vector3.new(0.1, 0.04, 0.1), Transparency = 1, CFrame = CFrame.new(center) * tilt }))
	local disks = {
		{ Img = bhSurface(diskPart, Enum.NormalId.Top, BH_TEX.Disk, 1.4), Spin = 70 },
		{ Img = bhSurface(diskPart, Enum.NormalId.Bottom, BH_TEX.Disk, 1.4), Spin = -70 },
		{ Img = bhSurface(innerPart, Enum.NormalId.Top, BH_TEX.Disk, 2.4), Spin = 180 },
		{ Img = bhSurface(innerPart, Enum.NormalId.Bottom, BH_TEX.Disk, 2.4), Spin = -180 },
	}
	light(horizon, spell.Color2, R * 3, 3, life)

	-- Suporte que gira no plano do disco: tudo preso a ele (LockedToPart) entra em ESPIRAL
	local holder = keep(fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * R * 3, Transparency = 1, CFrame = CFrame.new(center) * tilt }))
	local function inward(tex: string, size: NumberSequence, speed: number, color: ColorSequence): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Texture = tex
		e.Color = color
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		e.Speed = NumberRange.new(speed)
		e.Lifetime = NumberRange.new(R * 1.45 / speed) -- some ao chegar no horizonte
		e.Size = size
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(1, 0.6) })
		e.LockedToPart = true
		e.Rate = 0
		e.Parent = holder
		return e
	end
	local runes = inward(BH_TEX.Runes, NumberSequence.new(2.2, 0.5), R * 1.6, ColorSequence.new(Color3.new(1, 1, 1)))
	runes.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	runes.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	runes.FlipbookFramerate = NumberRange.new(1)
	runes.FlipbookStartRandom = true
	runes.Rotation = NumberRange.new(-30, 30)
	local dust = inward(TEX_SPARKLE, NumberSequence.new(0.7, 0), R * 2.2, ColorSequence.new(Color3.fromRGB(255, 220, 255), Color3.fromRGB(170, 80, 255)))
	-- Fiapos de fumaça roxa orbitando o disco
	local smokes = {}
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(math.cos(a) * R * 0.8, 0, math.sin(a) * R * 0.8)
		att.Parent = holder
		local s = Instance.new("ParticleEmitter")
		s.Texture = TEX_SMOKE
		s.Color = ColorSequence.new(Color3.fromRGB(120, 40, 200), Color3.fromRGB(40, 10, 90))
		s.LightEmission = 0.5
		s.LightInfluence = 0
		s.Size = NumberSequence.new(R * 0.18, R * 0.4)
		s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
		s.Lifetime = NumberRange.new(0.6, 0.9)
		s.Speed = NumberRange.new(0.5, 1.5)
		s.RotSpeed = NumberRange.new(-60, 60)
		s.LockedToPart = true
		s.Rate = 0
		s.Parent = att
		table.insert(smokes, s)
	end

	-- PEDRAS ARRANCADAS DO CHÃO: saem do chão embaixo do buraco (com o material e a cor dele), tremem,
	-- soltam poeira e sobem em espiral até sumir no horizonte
	local surface = if ImpactDebris then ImpactDebris.Surface(to, 40) else nil
	local rockMat, rockColor = Enum.Material.Slate, Color3.fromRGB(95, 85, 80)
	if surface then
		local m = surface.Material
		if m == Enum.Material.Grass or m == Enum.Material.LeafyGrass or m == Enum.Material.Mud or m == Enum.Material.Ground then
			rockMat, rockColor = Enum.Material.Ground, surface.Color:Lerp(Color3.fromRGB(105, 80, 55), 0.55) -- torrão de terra
		elseif m ~= Enum.Material.Water and m ~= Enum.Material.Air then
			rockMat, rockColor = m, surface.Color
		end
	end
	local dustSrc = keep(fxPart({ Size = Vector3.one, Transparency = 1, Position = ground }))
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = TEX_SMOKE
	puff.Color = ColorSequence.new(rockColor:Lerp(Color3.new(1, 1, 1), 0.25))
	puff.LightEmission = 0
	puff.Size = NumberSequence.new(1.5, 4.5)
	puff.Transparency = NumberSequence.new(0.35, 1)
	puff.Lifetime = NumberRange.new(0.5, 0.8)
	puff.Speed = NumberRange.new(2, 6)
	puff.SpreadAngle = Vector2.new(70, 70)
	puff.EmissionDirection = Enum.NormalId.Top
	puff.Rate = 0
	puff.Parent = dustSrc
	local rocks = {}
	local sc = math.clamp(R / 25, 0.6, 1.6)
	for _ = 1, 18 do
		local a = math.random() * math.pi * 2
		local r0 = R * (0.25 + math.random() * 0.7)
		local p = groundBelow(Vector3.new(center.X + math.cos(a) * r0, ground.Y + 6, center.Z + math.sin(a) * r0))
		local size = Vector3.new(0.7 + math.random() * 1.5, 0.5 + math.random() * 1.0, 0.7 + math.random() * 1.3) * sc
		local rock: BasePart = Instance.new(if math.random() < 0.45 then "WedgePart" else "Part")
		rock.Anchored = true
		rock.CanCollide = false
		rock.CanQuery = false
		rock.CanTouch = false
		rock.CastShadow = true
		rock.Material = rockMat
		local v = 0.82 + math.random() * 0.3
		rock.Color = Color3.new(math.clamp(rockColor.R * v, 0, 1), math.clamp(rockColor.G * v, 0, 1), math.clamp(rockColor.B * v, 0, 1))
		rock.Size = size
		local yaw = CFrame.Angles(0, math.random() * 6.28, 0)
		rock.CFrame = CFrame.new(p - Vector3.new(0, size.Y, 0)) * yaw -- escondida dentro do chão
		rock.Parent = folder
		keep(rock)
		table.insert(rocks, {
			Part = rock, Start = p, Angle = a, R0 = r0, Size = size, Yaw = yaw,
			T0 = 0.12 + math.random() * 0.4, Dur = 0.6 + math.random() * 0.25, Puffed = false,
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
		})
	end

	local function setRates(phase: string)
		runes.Rate = if phase == "form" then 34 elseif phase == "open" then 12 else 0
		dust.Rate = if phase == "end" then 0 else 150
		for _, s in smokes do
			s.Rate = if phase == "open" then 4 else 0
		end
	end
	setRates("form")

	local start = os.clock()
	local opened, collapsing = false, false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t >= life then
			conn:Disconnect()
			for _, p in parts do
				p:Destroy()
			end
			return
		end
		-- 1) formação: cresce até ~55%; 2) abre de uma vez no instante do dano (Back); 3) colapsa no fim
		local form = if t < delay then 0.55 * (t / delay) ^ 1.5
			else 0.55 + 0.45 * TweenService:GetValue(math.clamp((t - delay) / 0.2, 0, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local collapse = math.clamp((life - t) / 0.25, 0, 1) ^ 0.7
		local k = form * collapse
		local diskK = math.clamp(t / (delay * 0.8), 0, 1) * collapse
		if not opened and t >= delay then
			opened = true
			setRates("open")
		end
		if not collapsing and t >= life - 0.25 then
			collapsing = true
			setRates("end")
		end

		horizon.Size = Vector3.one * math.max(H * k, 0.05)
		shimmer.Size = Vector3.one * math.max(H * 1.7 * k * (1 + math.sin(t * 11) * 0.05), 0.05)
		glowBB.Size = UDim2.fromScale(R * 3.4 * diskK, R * 3.4 * diskK)
		lensBB.Size = UDim2.fromScale(H * 2.2 * k, H * 2.2 * k)
		lensImg.Rotation = -t * 30
		ringBB.Size = UDim2.fromScale(H * 1.5 * k, H * 1.5 * k)
		-- disco: externo grande e lento, interno quente e rápido
		local outerD, innerD = R * 2.6 * diskK, R * 1.3 * diskK
		diskPart.Size = Vector3.new(math.max(outerD, 0.1), 0.04, math.max(outerD, 0.1))
		innerPart.Size = Vector3.new(math.max(innerD, 0.1), 0.04, math.max(innerD, 0.1))
		for _, d in disks do
			d.Img.Rotation = t * d.Spin
		end
		holder.CFrame = CFrame.new(center) * tilt * CFrame.Angles(0, t * 3, 0)

		-- pedras: tremem saindo do chão -> poeira -> sobem girando em espiral e somem no horizonte
		for _, r in rocks do
			local part = r.Part
			if t < r.T0 - 0.12 then
				continue
			elseif t < r.T0 then
				local q = (t - (r.T0 - 0.12)) / 0.12 -- emerge tremendo
				local jitter = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.35
				part.CFrame = CFrame.new(r.Start - Vector3.new(0, r.Size.Y * (1 - 0.7 * q), 0) + jitter) * r.Yaw
			else
				if not r.Puffed then
					r.Puffed = true
					dustSrc.Position = r.Start
					puff:Emit(4)
				end
				local u = math.clamp((t - r.T0) / r.Dur, 0, 1)
				local ang = r.Angle + u ^ 1.6 * 5
				local rad = r.R0 * (1 - u) ^ 1.2
				local hy = 1 - (1 - u) ^ 2
				local pos = Vector3.new(center.X + math.cos(ang) * rad, r.Start.Y + (center.Y - r.Start.Y) * hy, center.Z + math.sin(ang) * rad)
				local shrink = math.clamp((1 - u) / 0.25, 0, 1)
				part.Size = r.Size * math.max(shrink, 0.05)
				part.CFrame = CFrame.new(pos) * r.Yaw * CFrame.Angles(r.Spin.X * (t - r.T0), r.Spin.Y * (t - r.T0), r.Spin.Z * (t - r.T0))
				part.Transparency = if u >= 1 or collapsing then 1 else 0
			end
		end
	end)
	-- DANO (mesmo instante do servidor): o horizonte abre com a explosão e o tremor. Sem destroços
	-- voando para fora (o buraco PUXA, não empurra).
	task.delay(delay, function()
		SpellVFX.Shake(center, 2.5, 1)
	end)
	task.delay(life - 0.3, function()
		impact(center, R, spell.Color2, TEX_SPARKLE, 2.5, spell.Element, true)
	end)
end

-- Apocalipse arcano: pilar de luz + chuva de estrelas + nova, tudo junto
local function apocalypse(from: Vector3, to: Vector3, spell)
	starfall(from, to, { Color = spell.Color2, Color2 = spell.Color, Radius = spell.Radius, ImpactDelay = (spell.ImpactDelay or 0.9) * 0.8 })
	task.delay(0.2, function()
		pillar(from, to, spell)
	end)
end

-- Exporta para as próximas partes
K.BH_TEX = BH_TEX
K.bhBillboard = bhBillboard
K.bhSurface = bhSurface
K.blackHole = blackHole
K.apocalypse = apocalypse

return K
