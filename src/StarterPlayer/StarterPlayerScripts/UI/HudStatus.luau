--!strict
-- HudStatus — bloco de status do canto de cima à esquerda, no estilo da referência:
-- retrato do jogador num losango de aço com filete ciano e a placa "Nv." embaixo,
-- barra de Vida verde e barra de Mana azul (com gema) em molduras
-- de aço com a ponta em seta. Tudo feito com peças de UI (sem imagens novas).
-- O HUD chama HudStatus.build(screen) e atualiza as barras com HudStatus.setBar.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local HudStatus = {}

local ROOT2 = math.sqrt(2)

local C = {
	Outline = Color3.fromRGB(10, 12, 16),
	SteelTop = Color3.fromRGB(236, 242, 248),
	SteelMid = Color3.fromRGB(164, 174, 186),
	SteelBottom = Color3.fromRGB(92, 100, 114),
	Track = Color3.fromRGB(18, 22, 28),
	Teal = Color3.fromRGB(64, 214, 224),
	PortraitBg = Color3.fromRGB(34, 34, 38),
	Health = Color3.fromRGB(78, 196, 58),
	Mana = Color3.fromRGB(46, 128, 236),
}

local NUM_FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)

export type ArrowBar = {
	fill: Frame,
	tip: Frame,
	text: TextLabel,
	prefix: string,
	color: Color3,
}

export type Status = {
	top: Frame,
	health: ArrowBar,
	mana: ArrowBar,
	level: TextLabel,
	setEmblemColor: (color: Color3) -> (),
}

local function frame(parent: Instance, props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	f.Parent = parent
	return f
end

local function steelGradient(parent: Instance, rotation: number)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.SteelTop),
		ColorSequenceKeypoint.new(0.5, C.SteelMid),
		ColorSequenceKeypoint.new(1, C.SteelBottom),
	})
	g.Rotation = rotation
	g.Parent = parent
end

-- brilho de cima para baixo (claro em cima, escuro embaixo); rotation compensa peças giradas
local function shade(parent: Instance, color: Color3, rotation: number)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Color3.new(1, 1, 1), 0.5)),
		ColorSequenceKeypoint.new(0.45, color),
		ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.4)),
	})
	g.Rotation = rotation
	g.Parent = parent
end

-- quadrado girado 45° (losango) com a diagonal dada, centrado em (cx, cy)
local function diamond(parent: Instance, cx: number, cy: number, diag: number, color: Color3, z: number, name: string): Frame
	local side = diag / ROOT2
	return frame(parent, {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(side, side),
		Rotation = 45,
		BackgroundColor3 = color,
		ZIndex = z,
	})
end

-- 4.850 → "4,850" (como na referência)
local function fmt(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

-- Barra com moldura de aço e ponta em seta à direita: contorno escuro → aço → trilho escuro → preenchimento
local function arrowBar(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, prefix: string, z: number): ArrowBar
	local holder = frame(parent, {
		Name = prefix,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		ZIndex = z,
	})
	local half = h / 2
	local bodyW = w - half
	-- camadas: (inset, cor, z)
	local function layer(inset: number, col: Color3, zz: number, name: string): (Frame, Frame)
		local body = frame(holder, {
			Name = name,
			Position = UDim2.fromOffset(inset, inset),
			Size = UDim2.fromOffset(bodyW - inset, h - inset * 2),
			BackgroundColor3 = col,
			ZIndex = zz,
		})
		local tip = diamond(holder, bodyW - inset * 0.4, half, h - inset * 2 * 1.2, col, zz, name .. "Ponta")
		return body, tip
	end
	layer(-1, C.Outline, z, "Contorno")
	local sb, st = layer(0.5, C.SteelMid, z + 1, "Aco")
	steelGradient(sb, 90)
	steelGradient(st, 45)
	local track, tip = layer(3.5, C.Track, z + 2, "Trilho")

	local fill = frame(track, {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		ZIndex = z + 3,
	})
	shade(fill, color, 90)
	-- reflexo na metade de cima
	frame(fill, {
		Name = "Brilho",
		Size = UDim2.fromScale(1, 0.42),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.78,
		ZIndex = z + 4,
	})
	shade(tip, color, 45)

	local text = Instance.new("TextLabel")
	text.Name = "Texto"
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(0, 0)
	text.Size = UDim2.new(1, -(half + 10), 1, 0)
	text.TextXAlignment = Enum.TextXAlignment.Right
	text.FontFace = NUM_FONT
	text.TextSize = math.floor(h * 0.62)
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeColor3 = Color3.fromRGB(8, 20, 8)
	text.TextStrokeTransparency = 0.25
	text.ZIndex = z + 6
	text.Text = prefix
	text.Parent = holder

	return { fill = fill, tip = tip, text = text, prefix = prefix, color = color }
end

function HudStatus.setBar(bar: ArrowBar, value: number, max: number)
	local ratio = if max > 0 then math.clamp(value / max, 0, 1) else 0
	TweenService:Create(bar.fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
	-- a ponta da seta só fica colorida com a barra cheia
	bar.tip.BackgroundColor3 = if ratio >= 0.995 then bar.color else C.Track
	local grad = bar.tip:FindFirstChildOfClass("UIGradient")
	if grad then
		grad.Enabled = ratio >= 0.995
	end
	bar.text.Text = `{bar.prefix}: {fmt(value)} / {fmt(max)}`
end

-- Retrato em losango: contorno → aço (com pontas ciano) → vão escuro → filete ciano → foto recortada
local function portrait(top: Frame, cx: number, cy: number, diag: number): (Color3) -> ()
	diamond(top, cx, cy, diag + 4, C.Outline, 10, "RetratoContorno")
	local steel = diamond(top, cx, cy, diag, C.SteelMid, 11, "RetratoAco")
	steelGradient(steel, 45)
	diamond(top, cx, cy, diag - 14, C.Outline, 12, "RetratoVao")
	local line = diamond(top, cx, cy, diag - 17, C.Teal, 13, "RetratoFilete")

	-- CanvasGroup girado recorta a foto em losango
	local inner = diag - 22
	local side = inner / ROOT2
	local group = Instance.new("CanvasGroup")
	group.Name = "Rosto"
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromOffset(cx, cy)
	group.Size = UDim2.fromOffset(side, side)
	group.Rotation = 45
	group.BackgroundColor3 = C.PortraitBg -- fundo neutro, sem tom azulado
	group.BorderSizePixel = 0
	group.ZIndex = 14
	group.Parent = top
	local face = Instance.new("ImageLabel")
	face.Name = "Foto"
	face.BackgroundTransparency = 1
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(ROOT2, ROOT2)
	face.Rotation = -45
	face.ScaleType = Enum.ScaleType.Crop
	face.ZIndex = 15
	face.Parent = group
	task.spawn(function()
		local player = Players.LocalPlayer
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok then
			face.Image = url
		end
	end)

	-- pontinhas ciano nas três pontas de cima/lado do losango
	local r = diag / 2
	diamond(top, cx, cy - r + 3, 10, C.Teal, 16, "PontaCima")
	diamond(top, cx - r + 3, cy, 10, C.Teal, 16, "PontaEsq")
	diamond(top, cx + r - 3, cy, 10, C.Teal, 16, "PontaDir")
	-- a cor do elemento (Hotbar) tinge só o filete; as pontas ficam ciano como na referência
	return function(color: Color3)
		line.BackgroundColor3 = color
	end
end

function HudStatus.build(screen: ScreenGui): Status
	local top = frame(screen, {
		Name = "Status",
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.fromOffset(420, 150),
		BackgroundTransparency = 1,
	})

	-- posições copiadas da referência (losango à esquerda, barras saindo de trás dele)
	local cx, cy, diag = 62, 66, 110
	local health = arrowBar(top, 96, 38, 300, 28, C.Health, "HP", 2)
	local mana = arrowBar(top, 100, 68, 262, 22, C.Mana, "MP", 2)

	-- gema azul no começo da barra de Mana (encostada no losango)
	local gx, gy = 102, 79
	diamond(top, gx, gy, 24, C.Outline, 17, "GemaContorno")
	local gs = diamond(top, gx, gy, 21, C.SteelMid, 18, "GemaAco")
	steelGradient(gs, 45)
	local gem = diamond(top, gx, gy, 14, C.Mana, 19, "Gema")
	shade(gem, Color3.fromRGB(90, 170, 255), 45)

	local setEmblem = portrait(top, cx, cy, diag)

	-- placa do nível embaixo da ponta de baixo do losango
	local plate = frame(top, {
		Name = "Placa",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(cx, cy + diag / 2 - 14),
		Size = UDim2.fromOffset(72, 24),
		BackgroundColor3 = C.Track,
		ZIndex = 20,
	})
	local plateCorner = Instance.new("UICorner")
	plateCorner.CornerRadius = UDim.new(0, 6)
	plateCorner.Parent = plate
	local plateStroke = Instance.new("UIStroke")
	plateStroke.Color = C.SteelMid
	plateStroke.Thickness = 2
	plateStroke.Parent = plate
	local level = Instance.new("TextLabel")
	level.Name = "Nivel"
	level.BackgroundTransparency = 1
	level.Size = UDim2.fromScale(1, 1)
	level.FontFace = NUM_FONT
	level.TextSize = 15
	level.TextColor3 = Color3.new(1, 1, 1)
	level.TextStrokeTransparency = 0.5
	level.ZIndex = 21
	level.Text = "Nv. 1"
	level.Parent = plate

	return {
		top = top,
		health = health,
		mana = mana,
		level = level,
		setEmblemColor = setEmblem,
	}
end

return HudStatus
