--!strict
-- AuroraSky — aurora boreal no céu à noite (referências: fitas de cortina dobrando no céu).
-- Cada fita é uma corrente de Beams curvos (Catmull-Rom → Bézier do Beam) com duas camadas:
-- a cortina (raios + borda brilhante, verde-água/ciano) e o véu por cima (lilás/violeta).
-- As texturas vêm do Blender (blender/aurora_tex.py → Aurora_Ceu.fbx → ids em WorldConfig.Aurora).
-- Movimento: as dobras mudam de forma devagar, as fitas giram pelo céu, os raios rolam ao longo
-- da fita e as cores correm pela paleta. Tudo segue a câmera (fica "no céu"). Só visual, local.
-- Chamado por AmbienceController.update a cada quadro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local SkyTest = require(script.Parent.SkyTest)

local AuroraSky = {}

local A = WorldConfig.Aurora
local UP = Vector3.yAxis
local TAU = math.pi * 2
-- A forma de cada fita é a curva de Catmull-Rom pelos A.Points pontos; ela é subdividida aqui (A.Subdivide)
-- em vez de depender só da curva do Beam, que fica limitada com a aurora longe e deixava as dobras retas.
local COUNT = (A.Points - 1) * A.Subdivide + 1

type Layer = { atts: { Attachment }, beams: { Beam } }
type Ribbon = {
	angle: number, -- direção no céu (rad)
	phase: number, -- forma das dobras
	colorPhase: number,
	pulsePhase: number,
	curtain: Layer,
	veil: Layer,
}

local folder: Folder? = nil
local ribbons: { Ribbon } = {}
local alpha = 0
local colorClock = 0
local hidden = false
local scale = 1 -- na Lua de Sangue a aurora chega mais perto (a névoa vermelha engolia ela longe)
local scaleApplied = -1

-- Paleta cíclica: t em [0, 1) percorre as cores e volta à primeira
local function palette(colors: { Color3 }, t: number): Color3
	local n = #colors
	local x = (t % 1) * n
	local i = math.floor(x)
	local f = x - i
	f = f * f * (3 - 2 * f)
	return colors[i % n + 1]:Lerp(colors[(i + 1) % n + 1], f)
end

local function newLayer(parent: BasePart, texture: string, width: number, zoffset: number): Layer
	local atts: { Attachment } = {}
	for i = 1, COUNT do
		local att = Instance.new("Attachment")
		att.Name = "P" .. i
		att.Parent = parent
		atts[i] = att
	end
	local beams: { Beam } = {}
	for i = 1, COUNT - 1 do
		local b = Instance.new("Beam")
		b.Attachment0 = atts[i]
		b.Attachment1 = atts[i + 1]
		b.Texture = texture
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = A.TextureLength
		b.TextureSpeed = A.TextureSpeed
		b.Width0 = width
		b.Width1 = width
		b.FaceCamera = false
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = A.Brightness
		b.Segments = A.Segments
		b.ZOffset = zoffset
		b.Transparency = NumberSequence.new(1)
		b.Parent = parent
		beams[i] = b
	end
	return { atts = atts, beams = beams }
end

local function build()
	scaleApplied = -1
	local f = Instance.new("Folder")
	f.Name = "AuroraBoreal"
	local p = Instance.new("Part")
	p.Name = "Ancora"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.identity
	p.Parent = f
	table.clear(ribbons)
	local rng = Random.new(1307)
	for r = 1, A.Ribbons do
		ribbons[r] = {
			angle = (r - 1) / A.Ribbons * TAU + rng:NextNumber(-0.35, 0.35),
			phase = rng:NextNumber(0, TAU),
			colorPhase = rng:NextNumber(),
			pulsePhase = rng:NextNumber(0, TAU),
			curtain = newLayer(p, A.Textures.Cortina, A.CurtainHeight, 0),
			veil = newLayer(p, A.Textures.Veu, A.VeilHeight, -1),
		}
	end
	f.Parent = workspace.CurrentCamera -- objetos na câmera só existem para este jogador
	folder = f
	colorClock = math.huge -- pinta as cores já no primeiro quadro
end

-- Pontos da linha de baixo de uma fita (no chão do céu, em volta da câmera)
local function ribbonPoints(rb: Ribbon, base: Vector3, now: number): { Vector3 }
	local angle = rb.angle + now * A.Drift
	local dir = Vector3.new(math.sin(angle), 0, -math.cos(angle)) -- da câmera até a fita
	local tangent = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local center = base + dir * A.Distance + UP * (A.Height + math.sin(now * 0.05 + rb.phase) * A.Bob)
	local pts: { Vector3 } = {}
	local n = A.Points
	local sway = now * A.Sway
	for i = 1, n do
		local s = (i - 1) / (n - 1) - 0.5 -- -0.5..0.5 ao longo da fita
		local w = s * A.FoldWaves * TAU
		local fold = math.sin(w + rb.phase + sway) * 0.72 + math.sin(w * 2.3 - rb.phase - sway * 1.7) * 0.28
		-- as pontas se curvam para longe (a fita parece fazer a volta no céu)
		local bend = (s * s) * A.Distance * 0.5
		pts[i] = center + tangent * (s * A.Length) + dir * (fold * A.Fold + bend)
	end
	return pts
end

-- Subdivide os pontos de controle pela curva de Catmull-Rom (passa por todos eles)
local function smooth(ctrl: { Vector3 }): { Vector3 }
	local n = #ctrl
	local out: { Vector3 } = {}
	for i = 1, n - 1 do
		local p0 = ctrl[math.max(i - 1, 1)]
		local p1, p2 = ctrl[i], ctrl[i + 1]
		local p3 = ctrl[math.min(i + 2, n)]
		for s = 0, A.Subdivide - 1 do
			local u = s / A.Subdivide
			local u2, u3 = u * u, u * u * u
			table.insert(out, 0.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 + (3 * p1 - p0 - 3 * p2 + p3) * u3))
		end
	end
	table.insert(out, ctrl[n])
	return out
end

-- Coloca os Attachments da camada nos pontos (eixo X = tangente, Y = para cima) e curva os Beams
local function placeLayer(layer: Layer, pts: { Vector3 }, lift: number)
	local n = #pts
	local tangents: { Vector3 } = {}
	for i = 1, n do
		local a = pts[math.max(i - 1, 1)]
		local b = pts[math.min(i + 1, n)]
		tangents[i] = (b - a) * (if i == 1 or i == n then 1 else 0.5)
	end
	for i = 1, n do
		local t = tangents[i]
		local axis = if t.Magnitude > 1e-3 then t.Unit else Vector3.xAxis
		local pos = pts[i] + UP * lift
		layer.atts[i].WorldCFrame = CFrame.fromMatrix(pos, axis, UP)
	end
	for i = 1, n - 1 do
		local beam = layer.beams[i]
		beam.CurveSize0 = tangents[i].Magnitude / 3
		beam.CurveSize1 = tangents[i + 1].Magnitude / 3
	end
end

-- Cores e transparência (ao longo da fita): pontas somem, brilho respira, cor corre pela paleta
local function paintLayer(layer: Layer, colors: { Color3 }, rb: Ribbon, now: number, a: number, veil: boolean, boost: number, bright: number)
	local n = COUNT
	local pulse = 1 - A.Pulse * (0.5 + 0.5 * math.sin(now * 0.4 + rb.pulsePhase + (if veil then 1.3 else 0)))
	local shift = rb.colorPhase + now * A.ColorSpeed * (if veil then 0.8 else 1)
	local function at(i: number): (Color3, number)
		local s = (i - 1) / (n - 1)
		local edge = math.min(s, 1 - s) / 0.22 -- some nas pontas
		local fade = math.clamp(edge, 0, 1)
		fade = fade * fade * (3 - 2 * fade)
		local col = palette(colors, shift + s * A.ColorSpread)
		local visible = math.min(1, a * A.Opacity * boost * pulse * fade * (if veil then 0.85 else 1))
		return col, 1 - visible
	end
	for i = 1, n - 1 do
		local c0, t0 = at(i)
		local c1, t1 = at(i + 1)
		local beam = layer.beams[i]
		beam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c0), ColorSequenceKeypoint.new(1, c1) })
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(1, t1) })
		beam.Brightness = bright
		beam.Enabled = t0 < 0.999 or t1 < 0.999
	end
end

function AuroraSky.update(dt: number, now: number)
	local camera = workspace.CurrentCamera
	local mode = SkyTest.auroraMode() -- teste do menu de Configurações (só no Studio): ligada/desligada
	local night = if mode == "on" then true elseif mode == "off" then false else workspace:GetAttribute("Night") == true
	local target = if night then 1 else 0
	alpha += (target - alpha) * math.min(1, dt * A.FadeSpeed)
	if alpha < 0.002 and target == 0 then
		if not hidden then
			hidden = true -- de dia não desenha nada
			for _, rb in ribbons do
				for _, layer in { rb.curtain, rb.veil } do
					for _, b in layer.beams do
						b.Enabled = false
					end
				end
			end
		end
		return
	end
	hidden = false
	if not folder or folder.Parent ~= camera then
		if folder then
			folder:Destroy()
		end
		build()
	end

	local base = camera.CFrame.Position
	local target = if workspace:GetAttribute("BloodMoon") == true then A.BloodScale else 1
	scale += (target - scale) * math.min(1, dt * A.FadeSpeed)
	if math.abs(scale - scaleApplied) > 0.002 then
		scaleApplied = scale -- larguras e textura acompanham o tamanho (o ângulo visto não muda)
		for _, rb in ribbons do
			for _, pair in { { rb.curtain, A.CurtainHeight }, { rb.veil, A.VeilHeight } } do
				for _, b in (pair[1] :: Layer).beams do
					b.Width0 = (pair[2] :: number) * scale
					b.Width1 = (pair[2] :: number) * scale
					b.TextureLength = A.TextureLength * scale
				end
			end
		end
	end
	for _, rb in ribbons do
		local pts = smooth(ribbonPoints(rb, base, now))
		for i, p in pts do
			pts[i] = base + (p - base) * scale
		end
		placeLayer(rb.curtain, pts, A.CurtainHeight * 0.5 * scale)
		placeLayer(rb.veil, pts, (A.CurtainHeight * (1 - A.VeilOverlap) + A.VeilHeight * 0.5) * scale)
	end

	colorClock += dt
	if colorClock >= 1 / A.ColorRate then
		colorClock = 0
		local blood = workspace:GetAttribute("BloodMoon") == true
		local colors = if blood then A.BloodColors else A.Colors
		local veilColors = if blood then A.BloodVeilColors else A.VeilColors
		for _, rb in ribbons do
			local boost = if blood then A.BloodBoost else 1
			local bright = if blood then A.BloodBrightness else A.Brightness
			paintLayer(rb.curtain, colors, rb, now, alpha, false, boost, bright)
			paintLayer(rb.veil, veilColors, rb, now, alpha, true, boost, bright)
		end
	end
end

return AuroraSky
