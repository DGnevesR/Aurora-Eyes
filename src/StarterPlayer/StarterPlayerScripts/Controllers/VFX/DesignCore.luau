-- DesignCore — ferramentas do design novo das magias (2026-12-13, noite), no estilo dos vídeos de
-- referência (docs/REFERENCIA_JOGABILIDADE.md): clarão → malha sólida que cresce rápido e some devagar →
-- partículas finas → fumaça que fica → decalque no chão. Bordas mais claras que o centro (duas cascas).
-- As receitas de cada magia ficam em DesignA/B/C; o SpellDesign escolhe pelo Id. Só visual (cliente).

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local K = require(script.Parent.Kit)

local MeshLibrary = K.MeshLibrary
local fxPart, tween, sparks, light, groundBelow, folder = K.fxPart, K.tween, K.sparks, K.light, K.groundBelow, K.folder
local TEX_SMOKE, TEX_SPARKLE, TEX_FIRE = K.TEX_SMOKE, K.TEX_SPARKLE, K.TEX_FIRE

local D = {}
D.K = K
D.WHITE = Color3.new(1, 1, 1)
D.BLACK = Color3.new(0.02, 0.01, 0.04)

local function vec(s)
	return if typeof(s) == "number" then Vector3.one * s else s
end
D.vec = vec

function D.camPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

------------------------------------------------------------------------
-- Malhas
------------------------------------------------------------------------
function D.mesh(name: string, cf: CFrame, scale, color: Color3, material: Enum.Material?, transparency: number?): BasePart?
	if not MeshLibrary then
		return nil
	end
	-- Neon clareia demais (laranja vira amarelo): satura e escurece um pouco para manter o tom
	if (material or Enum.Material.Neon) == Enum.Material.Neon then
		local h, sat, v = color:ToHSV()
		if sat > 0.12 then
			color = Color3.fromHSV(h, math.min(1, sat * 1.2), v * 0.82)
		end
	end
	local ok, p = pcall(MeshLibrary.VFX, name, cf, scale, color, material)
	if not ok or not p then
		return nil
	end
	p.Transparency = transparency or 0
	p.Parent = folder
	return p
end

-- Cresce de s0 até s1, segura, some e destrói
function D.pop(p: BasePart?, cf: CFrame, s0, s1, grow: number, hold: number, fade: number, style: Enum.EasingStyle?)
	if not p then
		return
	end
	local a, b = vec(s0), vec(s1)
	p.Size = MeshLibrary.VFXSize(p, a)
	p.CFrame = MeshLibrary.VFXCFrame(p, cf, a)
	MeshLibrary.SetVFXScale(p, a)
	tween(p, grow, { Size = MeshLibrary.VFXSize(p, b), CFrame = MeshLibrary.VFXCFrame(p, cf, b) }, style or Enum.EasingStyle.Quint)
	MeshLibrary.SetVFXScale(p, b)
	task.delay(grow + hold, function()
		if p.Parent then
			tween(p, fade, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Debris:AddItem(p, grow + hold + fade + 0.05)
end

-- Malha que nasce, cresce e some de uma vez (atalho de mesh + pop)
function D.burstMesh(name: string, cf: CFrame, s0, s1, color: Color3, mat: Enum.Material?, tr: number?, grow: number, hold: number, fade: number, style: Enum.EasingStyle?): BasePart?
	local p = D.mesh(name, cf, s0, color, mat, tr)
	D.pop(p, cf, s0, s1, grow, hold, fade, style)
	return p
end

-- Gira em volta de `cf` (graus/s). `cf` pode ser uma função que devolve o CFrame atual (segue algo).
function D.spin(p: BasePart?, cf, speed: Vector3)
	if not p then
		return
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not p.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		local base = if typeof(cf) == "function" then cf() else cf
		local r = CFrame.Angles(math.rad(speed.X * t), math.rad(speed.Y * t), math.rad(speed.Z * t))
		p.CFrame = MeshLibrary.VFXCFrame(p, base * r)
	end)
end

------------------------------------------------------------------------
-- Partículas, luz, fumaça
------------------------------------------------------------------------
function D.anchor(pos: Vector3, life: number): BasePart
	local a = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(pos) })
	Debris:AddItem(a, life)
	return a
end

function D.smoke(pos: Vector3, color: Color3, radius: number, amount: number, life: number?)
	local a = D.anchor(pos, (life or 2) + 2.5)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SMOKE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.25
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.3), NumberSequenceKeypoint.new(1, radius * 0.75) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new((life or 2) * 0.6, life or 2)
	e.Speed = NumberRange.new(radius * 0.25, radius * 0.7)
	e.SpreadAngle = Vector2.new(85, 15)
	e.EmissionDirection = Enum.NormalId.Top
	e.Drag = 2.2
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Rate = 0
	e.Parent = a
	e:Emit(amount)
end

-- Brasas/poeira de estrelas que sobem (fogo, estelar, sagrado)
function D.embers(pos: Vector3, color: Color3, amount: number, speed: number, size: number, life: number?)
	local a = D.anchor(pos, (life or 1.6) + 0.5)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARKLE
	e.Color = ColorSequence.new(D.WHITE, color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime = NumberRange.new((life or 1.6) * 0.5, life or 1.6)
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(60, 60)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, speed * 0.4, 0)
	e.Drag = 2
	e.Rate = 0
	e.Parent = a
	e:Emit(amount)
end

-- Labaredas de fogo (textura de fogo) que sobem de um ponto
function D.fire(pos: Vector3, color: Color3, radius: number, amount: number, life: number?)
	local a = D.anchor(pos, (life or 0.9) + 0.6)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_FIRE
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, D.WHITE), ColorSequenceKeypoint.new(0.3, color), ColorSequenceKeypoint.new(1, color:Lerp(D.BLACK, 0.6)) })
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.35), NumberSequenceKeypoint.new(1, radius * 0.08) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new((life or 0.9) * 0.5, life or 0.9)
	e.Speed = NumberRange.new(radius * 0.6, radius * 1.4)
	e.SpreadAngle = Vector2.new(70, 70)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, radius, 0)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Rotation = NumberRange.new(0, 360)
	e.Rate = 0
	e.Parent = a
	e:Emit(amount)
end

function D.sparks(pos: Vector3, color: Color3, amount: number, speed: number, size: number)
	sparks(D.anchor(pos, 1.5), color, amount, speed, size)
end

function D.light(pos: Vector3, color: Color3, range: number, brightness: number, fade: number)
	light(D.anchor(pos, fade + 0.3), color, range, brightness, fade)
end

------------------------------------------------------------------------
-- Peças prontas
------------------------------------------------------------------------
-- Estrela de 4 pontas virada para a câmera + risco vertical (lens flare do vídeo 8)
function D.flare(pos: Vector3, color: Color3, size: number, streak: boolean?)
	local cf = CFrame.lookAt(pos, D.camPos())
	D.burstMesh("Star4", cf, size * 0.2, size, D.WHITE, Enum.Material.Neon, 0, 0.07, 0.03, 0.25)
	local cf2 = cf * CFrame.Angles(0, 0, math.rad(45))
	D.burstMesh("Star4", cf2, size * 0.1, size * 0.6, color, Enum.Material.Neon, 0.2, 0.1, 0, 0.3)
	if streak then
		local s = fxPart({ Size = Vector3.new(size * 0.04, size * 0.1, size * 0.04), CFrame = cf, Color = D.WHITE })
		tween(s, 0.12, { Size = Vector3.new(size * 0.05, size * 2.2, size * 0.05) }, Enum.EasingStyle.Quint)
		task.delay(0.15, function()
			tween(s, 0.3, { Size = Vector3.new(0, size * 2.6, 0), Transparency = 1 })
		end)
		Debris:AddItem(s, 0.5)
	end
	D.light(pos, color, size * 3, 5, 0.35)
end

-- Esfera de clarão em duas cascas (branca por dentro, cor por fora)
function D.flash(pos: Vector3, color: Color3, radius: number, time: number?)
	local t = time or 0.22
	local core = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 0.3, Position = pos, Color = D.WHITE })
	tween(core, t, { Size = Vector3.one * radius * 0.9, Transparency = 1 }, Enum.EasingStyle.Quint)
	local shell = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 0.4, Position = pos, Color = color, Transparency = 0.45 })
	tween(shell, t * 1.4, { Size = Vector3.one * radius * 1.5, Transparency = 1 }, Enum.EasingStyle.Quint)
	Debris:AddItem(core, t + 0.05)
	Debris:AddItem(shell, t * 1.4 + 0.05)
end

-- Decalque no chão (estrela, rachaduras, floco, runas): aparece rápido e apaga devagar
function D.decal(name: string, pos: Vector3, radius: number, color: Color3, yaw: number?, life: number?, tr: number?)
	local g = groundBelow(pos)
	local cf = CFrame.new(g + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, yaw or math.random() * math.pi * 2, 0)
	local l = life or 1.8
	return D.burstMesh(name, cf, Vector3.new(radius * 0.6, 1, radius * 0.6), Vector3.new(radius, 1, radius), color, Enum.Material.Neon, tr or 0.15, 0.12, l * 0.45, l * 0.55)
end

-- Anel fino deitado que se abre (onda de choque)
function D.ring(pos: Vector3, radius: number, color: Color3, time: number?, height: number?, cfOverride: CFrame?)
	radius = math.min(radius, 34)
	local cf = cfOverride or CFrame.new(pos + Vector3.new(0, height or 0.3, 0))
	return D.burstMesh("Ring", cf, Vector3.new(radius * 0.15, 1, radius * 0.15), Vector3.new(radius, 1, radius), color, Enum.Material.Neon, 0.05, time or 0.3, 0, 0.25, Enum.EasingStyle.Quart)
end

-- Onda de choque em cone raso (malha Shockwave)
function D.shock(pos: Vector3, radius: number, color: Color3, time: number?)
	radius = math.min(radius, 26) -- discos maiores cobrem a tela inteira
	local g = groundBelow(pos)
	local cf = CFrame.new(g + Vector3.new(0, 0.2, 0))
	return D.burstMesh("Shockwave", cf, Vector3.new(radius * 0.2, radius * 0.12, radius * 0.2), Vector3.new(radius * 1.1, radius * 0.03, radius * 1.1), color, Enum.Material.Neon, 0.6, time or 0.35, 0, 0.3, Enum.EasingStyle.Quart)
end

-- Raio quebrado (segmentos neon) de a até b
function D.bolt(a: Vector3, b: Vector3, color: Color3, width: number, life: number, jag: number?)
	local steps = math.max(3, math.floor((b - a).Magnitude / 3))
	local prev = a
	for i = 1, steps do
		local p = a:Lerp(b, i / steps)
		if i < steps then
			p += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (jag or 2.4)
		end
		local len = (p - prev).Magnitude
		local seg = fxPart({ Size = Vector3.new(width, width, len + width * 0.5), CFrame = CFrame.lookAt((prev + p) / 2, p), Color = if i % 3 == 0 then color else D.WHITE })
		tween(seg, life, { Size = Vector3.new(0, 0, len), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(seg, life + 0.05)
		prev = p
	end
end

-- Sulco de luz no chão (vídeo 6): linha brilhante de a até b que apaga devagar
function D.groove(a: Vector3, b: Vector3, color: Color3, width: number, life: number)
	local ga, gb = groundBelow(a) + Vector3.new(0, 0.12, 0), groundBelow(b) + Vector3.new(0, 0.12, 0)
	local len = (gb - ga).Magnitude
	if len < 0.5 then
		return
	end
	local p = fxPart({ Size = Vector3.new(width, 0.12, len), CFrame = CFrame.lookAt((ga + gb) / 2, gb), Color = color, Transparency = 0.1 })
	task.delay(life * 0.4, function()
		tween(p, life * 0.6, { Size = Vector3.new(0, 0.12, len), Transparency = 1 })
	end)
	Debris:AddItem(p, life + 0.05)
end

-- Pedras arremessadas que caem de volta (cratera)
function D.rocks(pos: Vector3, radius: number, color: Color3, count: number)
	for _ = 1, count do
		local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.xAxis
		local size = radius * (0.08 + math.random() * 0.1)
		local p = D.mesh("Rock", CFrame.new(pos), size, color, Enum.Material.Slate, 0)
		if not p then
			return
		end
		local vel = dir * radius * (0.8 + math.random()) + Vector3.new(0, radius * (1.4 + math.random()), 0)
		local axis = Vector3.new(math.random(), math.random(), math.random()).Unit
		local start = pos + dir * radius * 0.2
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if t > 1.6 or not p.Parent then
				conn:Disconnect()
				if p.Parent then
					tween(p, 0.4, { Transparency = 1 })
					Debris:AddItem(p, 0.45)
				end
				return
			end
			local at = start + vel * t + Vector3.new(0, -workspace.Gravity * 0.35 * t * t, 0)
			if at.Y < pos.Y then
				at = Vector3.new(at.X, pos.Y, at.Z)
			end
			p.CFrame = MeshLibrary.VFXCFrame(p, CFrame.new(at) * CFrame.fromAxisAngle(axis, t * 8))
		end)
	end
end

-- Tremor de câmera proporcional à distância (só perto da câmera)
function D.shake(pos: Vector3, amount: number)
	local d = (pos - D.camPos()).Magnitude
	if d < 140 and K.Juice then
		pcall(K.Juice.AddTrauma, amount * math.clamp(1 - d / 140, 0.2, 1))
	end
end

-- Escurece a tela (vídeo 4: fundo escuro no começo da ultimate) e devolve devagar
function D.darken(pos: Vector3, hold: number, tint: Color3?)
	if (pos - D.camPos()).Magnitude > 160 then
		return
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DesignDarken"
	cc.Parent = Lighting
	tween(cc, 0.18, { Brightness = -0.12, Saturation = -0.25, Contrast = 0.15, TintColor = tint or Color3.fromRGB(225, 218, 255) })
	task.delay(hold, function()
		tween(cc, 0.6, { Brightness = 0, Saturation = 0, Contrast = 0, TintColor = D.WHITE })
	end)
	Debris:AddItem(cc, hold + 0.7)
end

-- Clarão branco na tela inteira (fim da ultimate)
function D.whiteout(pos: Vector3, strength: number?)
	if (pos - D.camPos()).Magnitude > 180 then
		return
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DesignWhite"
	cc.Brightness = strength or 0.6
	cc.Parent = Lighting
	tween(cc, 0.45, { Brightness = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Debris:AddItem(cc, 0.5)
end

------------------------------------------------------------------------
-- Disparo e projétil
------------------------------------------------------------------------
-- Clarão na mão ao soltar a magia: estrela + anel virado para a frente
function D.release(from: Vector3, to: Vector3, color: Color3, size: number)
	local dir = to - from
	local cf = if dir.Magnitude > 0.1 then CFrame.lookAt(from, to) else CFrame.new(from)
	local near = (from - D.camPos()).Magnitude < 25 -- a própria mão fica perto da câmera: efeito menor
	local k = if near then 0.4 else 1
	D.flare(from + dir.Unit * 1.5, color, size * 0.6 * k)
	local rc = cf * CFrame.new(0, 0, -2) * CFrame.Angles(math.rad(90), 0, 0)
	D.burstMesh("Ring", rc, size * 0.1 * k, Vector3.new(size * 0.7 * k, 1, size * 0.7 * k), color, Enum.Material.Neon, 0.25, 0.14, 0, 0.14)
	D.sparks(from, color, 8, 12, 0.3)
end

-- Tempo até o impacto de uma magia com ou sem projétil
function D.impactTime(spell, from: Vector3, to: Vector3): number
	if spell.Speed then
		return math.max((to - from).Magnitude / spell.Speed, 0.05)
	end
	return spell.ImpactDelay or 0
end

local function ease(a: number): number
	return if K.VFXKit and K.VFXKit.TravelEase then K.VFXKit.TravelEase(a) else a
end
D.ease = ease

return D
