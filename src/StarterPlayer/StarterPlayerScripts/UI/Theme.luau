--!strict
-- Theme — visual da interface: fantasia sombria elegante (fundo escuro translúcido, bordas
-- finas douradas, toques de aurora verde/azul/violeta) e funções para montar elementos.

local Theme = {}

Theme.Colors = {
	Panel = Color3.fromRGB(14, 12, 20),
	PanelLight = Color3.fromRGB(28, 24, 38),
	Gold = Color3.fromRGB(212, 175, 95),
	GoldDim = Color3.fromRGB(120, 100, 60),
	Text = Color3.fromRGB(235, 228, 215),
	TextDim = Color3.fromRGB(160, 152, 140),
	Health = Color3.fromRGB(196, 44, 56),
	Mana = Color3.fromRGB(52, 110, 230),
	Stamina = Color3.fromRGB(70, 190, 100),
	AuroraA = Color3.fromRGB(60, 230, 160),
	AuroraB = Color3.fromRGB(70, 150, 255),
	AuroraC = Color3.fromRGB(170, 90, 255),
	Corpo = Color3.fromRGB(220, 120, 70),
	Arcano = Color3.fromRGB(140, 110, 255),
	Good = Color3.fromRGB(120, 230, 140),
	Bad = Color3.fromRGB(240, 100, 100),
}

Theme.Font = Enum.Font.Gotham
Theme.FontBold = Enum.Font.GothamBold
Theme.FontTitle = Enum.Font.Fantasy
Theme.PanelTransparency = 0.18

function Theme.corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 6)
	c.Parent = parent
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Colors.Gold
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

function Theme.auroraGradient(parent: Instance, rotation: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.Colors.AuroraA),
		ColorSequenceKeypoint.new(0.5, Theme.Colors.AuroraB),
		ColorSequenceKeypoint.new(1, Theme.Colors.AuroraC),
	})
	g.Rotation = rotation or 0
	g.Parent = parent
	return g
end

function Theme.panel(props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Theme.Colors.Panel
	f.BackgroundTransparency = Theme.PanelTransparency
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	Theme.corner(f, 8)
	Theme.stroke(f)
	return f
end

function Theme.label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.Font
	l.TextColor3 = Theme.Colors.Text
	l.TextSize = 14
	l.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

function Theme.button(props: { [string]: any }): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Theme.Colors.PanelLight
	b.BackgroundTransparency = 0.1
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Font = Theme.FontBold
	b.TextColor3 = Theme.Colors.Gold
	b.TextSize = 14
	for k, v in props do
		(b :: any)[k] = v
	end
	Theme.corner(b, 5)
	Theme.stroke(b, Theme.Colors.GoldDim, 1, 0.1)
	return b
end

-- Formata número com 2 casas (para multiplicadores: ×1,15)
function Theme.mult(n: number): string
	return "×" .. string.format("%.2f", n):gsub("%.", ",")
end

return Theme
