--!strict
-- Skin — peças da interface ornamentada (imagens do Blender em Configs/UiAssets): molduras 9-slice,
-- ícones do atlas, fontes serifadas e cores de pergaminho. Theme continua para os menus antigos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiAssets = require(ReplicatedStorage.Configs.UiAssets)
local UiAtlas = require(ReplicatedStorage.Shared.UiAtlas)

local Skin = {}

Skin.Title = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
Skin.Body = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular)
Skin.BodyBold = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

Skin.Colors = {
	Ink = Color3.fromRGB(62, 36, 18), -- texto sobre pergaminho
	InkDim = Color3.fromRGB(112, 78, 48),
	Gold = Color3.fromRGB(240, 204, 128),
	GoldDim = Color3.fromRGB(176, 140, 84),
	Cream = Color3.fromRGB(246, 232, 204),
	Dark = Color3.fromRGB(16, 13, 14),
	Good = Color3.fromRGB(58, 132, 40),
	Bad = Color3.fromRGB(170, 40, 30),
	Active = Color3.fromRGB(255, 150, 50),
	Health = Color3.fromRGB(196, 30, 30),
	Mana = Color3.fromRGB(40, 110, 230),
}

-- Imagem da interface; molduras com SliceCenter viram 9-slice (sliceScale encolhe as bordas)
function Skin.image(name: string, props: { [string]: any }?, sliceScale: number?): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Image = UiAssets.Images[name] or ""
	local slice = UiAssets.Slice[name]
	if slice then
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = slice
		img.SliceScale = sliceScale or 1
	end
	for k, v in props or {} do
		(img :: any)[k] = v
	end
	return img
end

-- Botão com imagem (mesmas regras do Skin.image)
function Skin.button(name: string, props: { [string]: any }?, sliceScale: number?): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.AutoButtonColor = true
	b.Image = UiAssets.Images[name] or ""
	local slice = UiAssets.Slice[name]
	if slice then
		b.ScaleType = Enum.ScaleType.Slice
		b.SliceCenter = slice
		b.SliceScale = sliceScale or 1
	end
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	return b
end

-- Ícone do atlas: "E_Fogo", "S_<MagiaId>", "M_Altar"…; nil se não existir
function Skin.iconRect(icon: string): Vector2?
	return UiAtlas.Icons[icon]
end

function Skin.icon(icon: string, props: { [string]: any }?): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = icon
	img.BackgroundTransparency = 1
	Skin.setIcon(img, icon)
	for k, v in props or {} do
		(img :: any)[k] = v
	end
	return img
end

function Skin.setIcon(img: ImageLabel | ImageButton, icon: string)
	local at = UiAtlas.Icons[icon]
	img.Image = if at then UiAssets.Images.Icones else ""
	img.ImageRectOffset = at or Vector2.zero
	img.ImageRectSize = Vector2.new(UiAtlas.Cell, UiAtlas.Cell)
end

-- Texto com fonte serifada; stroke = contorno escuro (texto sobre o jogo)
function Skin.text(props: { [string]: any }, stroke: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Skin.Body
	l.TextColor3 = Skin.Colors.Ink
	l.TextSize = 14
	l.TextXAlignment = Enum.TextXAlignment.Left
	if stroke then
		l.TextColor3 = Skin.Colors.Cream
		l.TextStrokeColor3 = Color3.new(0, 0, 0)
		l.TextStrokeTransparency = 0.35
	end
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

-- Barra de progresso simples (trilho escuro + preenchimento com brilho); devolve o preenchimento
function Skin.progress(parent: Instance, props: { [string]: any }, color: Color3): Frame
	local track = Instance.new("Frame")
	track.Name = "Trilho"
	track.BackgroundColor3 = Color3.fromRGB(40, 26, 16)
	track.BackgroundTransparency = 0.2
	track.BorderSizePixel = 0
	for k, v in props do
		(track :: any)[k] = v
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = Skin.Colors.GoldDim
	stroke.Transparency = 0.2
	stroke.Parent = track
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = track
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Preenchimento"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	local c2 = c:Clone()
	c2.Parent = fill
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45), color:Lerp(Color3.new(0, 0, 0), 0.25))
	g.Rotation = 90
	g.Parent = fill
	return fill
end

return Skin
