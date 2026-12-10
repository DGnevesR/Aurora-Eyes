-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Judgement": Judgement e utilitários de textura/sprite/emissor
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Bolts) -- garante a ordem de carga
local RunService, Debris, AnimeVFX, TEX_SPARKLE, TEX_FIRE, TEX_SMOKE = K.RunService, K.Debris, K.AnimeVFX, K.TEX_SPARKLE, K.TEX_FIRE, K.TEX_SMOKE
local VT, fxPart, tween, mfx, mgrow, groundBelow = K.VT, K.fxPart, K.tween, K.mfx, K.mgrow, K.groundBelow
local light, impact = K.light, K.impact

local function judgement(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.6
	-- Círculo mágico girando no chão com o raio da área
	local circle = fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, spell.Radius * 2, spell.Radius * 2),
		CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = spell.Color,
		Transparency = 1, -- 03/12: invisível (o disco liso do raio parecia o círculo da mira ficando no chão)
	})
	-- 03/12: sem o disco dourado do miolo (ficava no chão depois do lançamento)
	tween(circle, delay, { CFrame = circle.CFrame * CFrame.Angles(math.rad(180), 0, 0) }, Enum.EasingStyle.Linear)
	Debris:AddItem(circle, delay + 0.6)
	-- Círculo de runas (malha) girando sobre o círculo simples
	local runeCf = CFrame.new(ground + Vector3.new(0, 0.3, 0))
	local runes = mfx("RuneCircle", runeCf, spell.Radius * 0.2, Color3.fromRGB(255, 220, 120), { Transparency = 0.05 })
	if runes then
		mgrow(runes, 0.3, runeCf, spell.Radius, nil, Enum.EasingStyle.Back)
		task.delay(0.3, function()
			mgrow(runes, math.max(delay - 0.3, 0.05) + 0.5, runeCf * CFrame.Angles(0, math.rad(240), 0), spell.Radius, nil, Enum.EasingStyle.Linear)
		end)
		task.delay(delay + 0.2, function()
			tween(runes, 0.5, { Transparency = 1 })
		end)
		Debris:AddItem(runes, delay + 0.8)
	end
	-- Espada divina gigante desce do céu e crava no centro
	local swordScale = spell.Radius * 0.9
	local skyCf = CFrame.new(ground + Vector3.new(0, 140, 0)) * CFrame.Angles(0, math.random() * 6, 0)
	local sword = mfx("Sword", skyCf, swordScale, Color3.fromRGB(255, 245, 210), { Transparency = 0.05 })
	if sword then
		local stuck = CFrame.new(ground + Vector3.new(0, swordScale * 0.95, 0)) * skyCf.Rotation
		mgrow(sword, delay, stuck, swordScale, nil, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.delay(delay + 0.5, function()
			mgrow(sword, 0.5, stuck + Vector3.new(0, swordScale * 0.3, 0), swordScale * 1.1, { Transparency = 1 })
		end)
		Debris:AddItem(sword, delay + 1.1)
	end
	-- 03/12 (v3): EXPLOSÃO do Julgamento (inspirada no Invencível), em PASSOS cronometrados.
	-- t = 0 quando a espada crava no chão:
	--   1) 0,00–0,07  o PILAR de luz desce do céu até o chão (núcleo branco + feixe rosa com estrias)
	--   2) 0,06       contato: impact() (som, destroços, onda no chão), clarão horizontal, riscos de velocidade
	--   3) 0,06–0,32  a CÚPULA nasce do ponto de contato e cresce até o raio da magia: bola 3D translúcida +
	--                 casca ForceField + superfície ANIMADA renderizada no Blender (32 quadros, energia subindo
	--                 e rachaduras douradas — tools/blender_judgement_dome_anim.py + tools/judgement_sheet.py)
	--   4) 0,12–0,62  RAIOS correm PELA superfície da cúpula: saem do topo, onde o pilar entra, e descem em
	--                 arco até o chão, sempre no tamanho atual da cúpula (presos à explosão, não soltos no ar)
	--   5) 0,62       ESTOURO: cúpula incha e some em 0,35 s; pilar afina; anel de fumaça rola da base p/ fora
	--   6) até 1,9    fumaça se dissipa
	task.delay(delay, function()
		tween(circle, 0.5, { Transparency = 1 })
		local R = spell.Radius
		local base = ground + Vector3.new(0, 0.2, 0)
		local white = Color3.new(1, 1, 1)
		local SKY = 400
		local TEX_SHEET = "rbxassetid://87554766426799"
		local TEX_BEAM = "rbxassetid://137293219443827"
		local TEX_FLARE = "rbxassetid://97333326573736"
		local t0 = os.clock()

		-- 1) PILAR: núcleo (cilindro) e dois feixes texturizados; a ponta de baixo desce do céu
		local core = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, R * 0.12, R * 0.12), CFrame = CFrame.new(base + Vector3.new(0, SKY, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = white })
		local beamHub = fxPart({ Size = Vector3.one, Transparency = 1, Position = base })
		local top = Instance.new("Attachment")
		top.Parent = beamHub -- parent ANTES de WorldPosition (senão vira deslocamento relativo)
		top.WorldPosition = base + Vector3.new(0, SKY, 0)
		local tip = Instance.new("Attachment")
		tip.Parent = beamHub
		tip.WorldPosition = top.WorldPosition
		local beams = {}
		for _, spec in { { R * 0.55, spell.Color, 2.5 }, { R * 0.26, spell.Color:Lerp(white, 0.55), 4 } } do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = top, tip
			b.Texture = TEX_BEAM
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = R * 3
			b.TextureSpeed = spec[3]
			b.FaceCamera = true
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Brightness = 1.4
			b.Segments = 1
			b.Color = ColorSequence.new(spec[2])
			b.Width0, b.Width1 = spec[1], spec[1]
			b.Parent = beamHub
			table.insert(beams, { b, spec[1] })
		end

		-- 3) CÚPULA (criada já, mas com tamanho ~0 até o contato)
		local dome = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, Position = base, Color = spell.Color, Transparency = 0.82 })
		local shell = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, Position = base, Color = spell.Color, Material = Enum.Material.ForceField, Transparency = 0.3 })
		local domeHolder = fxPart({ Size = Vector3.one, Transparency = 1, Position = base - Vector3.new(0, R * 0.03, 0) })
		local domeBB = Instance.new("BillboardGui")
		domeBB.Size = UDim2.fromScale(0.1, 0.05)
		domeBB.SizeOffset = Vector2.new(0, 0.5) -- base da imagem no chão
		domeBB.LightInfluence = 0
		domeBB.Brightness = 1.15
		domeBB.MaxDistance = 2000
		domeBB.Adornee = domeHolder
		domeBB.Parent = domeHolder
		local domeImg = Instance.new("ImageLabel")
		domeImg.BackgroundTransparency = 1
		domeImg.Size = UDim2.fromScale(1, 1)
		domeImg.Image = TEX_SHEET
		domeImg.ImageRectSize = Vector2.new(256, 128)
		domeImg.ImageTransparency = 0.08
		domeImg.ImageColor3 = spell.Color:Lerp(white, 0.45) -- puxa a cúpula para o vermelho da magia
		domeImg.Parent = domeBB
		light(dome, spell.Color, R * 3, 6, 0.9)

		-- Raio que corre pela superfície da cúpula (do topo até o chão, em arco)
		local function domeBolt(radius: number)
			local theta = math.random() * math.pi * 2
			local last = base + Vector3.new(0, radius, 0)
			local n = 16
			local thick = math.max(R * 0.022, 0.25)
			local boltColor = spell.Color:Lerp(white, 0.45)
			for i = 1, n do
				local phi = math.clamp((i + (math.random() - 0.5) * 0.6) / n, 0.02, 1) * math.rad(88)
				theta += (math.random() - 0.5) * 0.45
				local r = radius * (1.01 + math.random() * 0.04)
				local p = base + Vector3.new(math.sin(phi) * math.cos(theta) * r, math.cos(phi) * r, math.sin(phi) * math.sin(theta) * r)
				local seg = fxPart({ Size = Vector3.new(thick, thick, (p - last).Magnitude), CFrame = CFrame.lookAt((last + p) / 2, p), Color = boltColor })
				tween(seg, 0.16, { Transparency = 1, Size = seg.Size * Vector3.new(2.5, 2.5, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(seg, 0.18)
				last = p
			end
		end

		local contact, popped = false, false
		local CONTACT, POP, FPS = 0.06, 0.62, 30
		local nextBolt = 0.12
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			-- 1) ponta do pilar descendo (0 -> 0,07 s)
			local down = math.clamp(t / 0.07, 0, 1)
			local len = math.max(SKY * down, 1)
			if not popped then
				core.Size = Vector3.new(len, core.Size.Y, core.Size.Z)
				core.CFrame = CFrame.new(base + Vector3.new(0, SKY - len / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
				tip.WorldPosition = base + Vector3.new(0, SKY - len, 0)
			end
			-- 2) contato
			if not contact and t >= CONTACT then
				contact = true
				-- sem a explosão 2D genérica (contorno escuro brigava com a cúpula)
				impact(base + Vector3.new(0, 2, 0), R, spell.Color, TEX_SPARKLE, 4, spell.Element, false, true)
				-- clarão horizontal achatado
				local fh = fxPart({ Size = Vector3.one, Transparency = 1, Position = base + Vector3.new(0, R * 0.3, 0) })
				local fb = Instance.new("BillboardGui")
				fb.Size = UDim2.fromScale(R * 1.5, R * 0.3)
				fb.StudsOffset = Vector3.new(0, 0, R * 0.4)
				fb.LightInfluence = 0
				fb.Brightness = 1.3
				fb.MaxDistance = 2000
				fb.Adornee = fh
				fb.Parent = fh
				local fi = Instance.new("ImageLabel")
				fi.BackgroundTransparency = 1
				fi.Size = UDim2.fromScale(1, 1)
				fi.Image = TEX_FLARE
				fi.ImageColor3 = spell.Color:Lerp(white, 0.4)
				fi.Parent = fb
				tween(fb, 0.15, { Size = UDim2.fromScale(R * 4.5, R * 0.4) }, Enum.EasingStyle.Quint)
				task.delay(0.15, function()
					tween(fb, 0.35, { Size = UDim2.fromScale(R * 6, R * 0.15) })
					tween(fi, 0.35, { ImageTransparency = 1 })
				end)
				Debris:AddItem(fh, 0.55)
				-- riscos de velocidade saindo do centro
				local streaks = Instance.new("ParticleEmitter")
				streaks.Texture = TEX_SPARKLE
				streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
				streaks.Squash = NumberSequence.new(-3)
				streaks.Color = ColorSequence.new(white, spell.Color)
				streaks.LightEmission = 1
				streaks.Size = NumberSequence.new(R * 0.05, 0)
				streaks.Lifetime = NumberRange.new(0.25, 0.4)
				streaks.Speed = NumberRange.new(R * 4, R * 6)
				streaks.SpreadAngle = Vector2.new(180, 60)
				streaks.EmissionDirection = Enum.NormalId.Top
				streaks.Rate = 0
				streaks.Parent = fh
				streaks:Emit(60)
				-- 3) cúpula cresce até o raio
				tween(dome, 0.26, { Size = Vector3.one * R * 1.7 }, Enum.EasingStyle.Quint)
				tween(shell, 0.26, { Size = Vector3.one * R * 1.76 }, Enum.EasingStyle.Quint)
				tween(domeBB, 0.26, { Size = UDim2.fromScale(R * 1.74, R * 0.87) }, Enum.EasingStyle.Quint)
			end
			-- superfície animada da cúpula (laço de 32 quadros)
			local f = math.floor(t * FPS) % 32
			domeImg.ImageRectOffset = Vector2.new((f % 4) * 256, math.floor(f / 4) * 128)
			-- 4) raios pela superfície
			if contact and not popped and t >= nextBolt and t < POP then
				nextBolt = t + 0.03
				local radius = dome.Size.X / 2
				domeBolt(radius)
				if math.random() < 0.5 then
					domeBolt(radius)
				end
			end
			-- 5) estouro
			if not popped and t >= POP then
				popped = true
				tween(dome, 0.35, { Size = Vector3.one * R * 1.95, Transparency = 1, Color = spell.Color })
				tween(shell, 0.35, { Size = Vector3.one * R * 2, Transparency = 1 })
				tween(domeBB, 0.35, { Size = UDim2.fromScale(R * 2, R * 1) })
				tween(domeImg, 0.35, { ImageTransparency = 1, ImageColor3 = spell.Color })
				tween(core, 0.4, { Size = Vector3.new(core.Size.X, 0.2, 0.2), Transparency = 1, Color = spell.Color })
				for _, bw in beams do
					tween(bw[1], 0.4, { Width0 = 0.1, Width1 = 0.1 })
				end
				-- anel de fumaça cel-shaded rolando da base da cúpula para fora
				local smokeHolder = fxPart({ Size = Vector3.one, Transparency = 1, Position = base })
				for k = 1, 16 do
					local a = k / 16 * math.pi * 2
					local out = Vector3.new(math.cos(a), 0, math.sin(a))
					local p = base + out * R * 0.8 + Vector3.new(0, R * 0.1, 0)
					local att = Instance.new("Attachment")
					att.Parent = smokeHolder
					att.WorldCFrame = CFrame.lookAt(p, p + out + Vector3.new(0, 0.15, 0))
					local s = Instance.new("ParticleEmitter")
					s.Texture = "rbxassetid://112751847776148" -- fumaça anime (AnimeVFX)
					s.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
					s.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
					s.Color = ColorSequence.new(white, spell.Color:Lerp(white, 0.35))
					s.LightEmission = 0.3
					s.LightInfluence = 0
					s.Brightness = 1.5
					s.EmissionDirection = Enum.NormalId.Front
					s.SpreadAngle = Vector2.new(20, 12)
					s.Speed = NumberRange.new(R * 0.6, R * 1.1)
					s.Drag = 2.2
					s.Size = NumberSequence.new(R * 0.3, R * 0.55)
					s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1) })
					s.Lifetime = NumberRange.new(1, 1.3)
					s.Rotation = NumberRange.new(0, 360)
					s.Rate = 0
					s.Parent = att
					s:Emit(3)
				end
				Debris:AddItem(smokeHolder, 1.6)
			end
			-- transparência dos feixes some junto com o estouro
			if popped then
				local k = math.clamp((t - POP) / 0.4, 0, 1)
				for _, bw in beams do
					bw[1].Transparency = NumberSequence.new(k)
				end
			end
			if t > POP + 0.45 then
				conn:Disconnect()
				for _, p in { dome, shell, core, beamHub, domeHolder } do
					p:Destroy()
				end
			end
		end)
	end)
end

------------------------------------------------------------------------
-- Efeitos adicionais (usados pelas 24 magias, coloridos por Color/Color2/Element)
------------------------------------------------------------------------
local function elementTexture(spell): string
	if VT then
		return VT.ForElement(spell.Element)
	end
	if spell.Element == "Fire" then
		return TEX_FIRE
	elseif spell.Element == "Void" or spell.Element == "Nature" then
		return TEX_SMOKE
	end
	return TEX_SPARKLE
end

local function trailEmitter(parent: Instance, spell, size: number, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = elementTexture(spell)
	e.Color = ColorSequence.new(spell.Color2 or Color3.new(1, 1, 1), spell.Color)
	e.LightEmission = if spell.Element == "Void" then 0.3 else 1
	e.Size = NumberSequence.new(size, 0)
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime = NumberRange.new(0.25, 0.5)
	e.Rate = rate
	e.Speed = NumberRange.new(0.5, 2)
	e.RotSpeed = NumberRange.new(-180, 180)
	e.Parent = parent
	return e
end

-- 03/12: texturas de efeito renderizadas no Blender (tools/blender_spell_textures.py) — por enquanto
-- rbxasset local do Studio; para o jogo publicado precisam ser enviadas ao Roblox.
local SP = {
	Star = "rbxassetid://84228268779940",
	Void = "rbxassetid://124224061213843",
	Rift = "rbxassetid://124647717899001",
	Wind = "rbxassetid://72690083563722",
}
local WHITE = Color3.new(1, 1, 1)

-- Imagem sempre virada para a câmera (BillboardGui em studs) presa numa peça invisível
local function sprite(pos: Vector3, tex: string, color: Color3, size: number, bright: number?): (BasePart, BillboardGui, ImageLabel)
	local holder = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, Position = pos })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(size, size)
	bb.LightInfluence = 0
	bb.Brightness = bright or 1.5
	bb.MaxDistance = 2000
	bb.Adornee = holder
	bb.Parent = holder
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.Image = tex
	im.ImageColor3 = color
	im.Parent = bb
	return holder, bb, im
end

-- Emissor de partículas a partir de uma tabela de propriedades (Rate 0 se não vier)
local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- Exporta para as próximas partes
K.judgement = judgement
K.elementTexture = elementTexture
K.trailEmitter = trailEmitter
K.SP = SP
K.WHITE = WHITE
K.sprite = sprite
K.emitter = emitter

return K
