--!strict
-- Compass — faixa de bússola no topo da tela (N · NE · E · SE · S · SO · O · NO) que gira com a câmera.
-- Norte = -Z do mundo. Só visual, local.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)

local Compass = {}

local WIDTH = 520 -- pixels da faixa
local SPAN = 180 -- graus visíveis (±90)
local DIRS = {
	{ 0, "N" }, { 45, "NE" }, { 90, "L" }, { 135, "SE" },
	{ 180, "S" }, { 225, "SO" }, { 270, "O" }, { 315, "NO" },
}

function Compass.Start()
	local player = Players.LocalPlayer
	local screen = Instance.new("ScreenGui")
	screen.Name = "Bussola"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.Parent = player:WaitForChild("PlayerGui")

	local strip = Instance.new("Frame")
	strip.Name = "Faixa"
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.Position = UDim2.new(0.5, 0, 0, 6)
	strip.Size = UDim2.fromOffset(WIDTH, 22)
	strip.BackgroundColor3 = Color3.fromRGB(10, 9, 12)
	strip.BackgroundTransparency = 0.45
	strip.BorderSizePixel = 0
	strip.ClipsDescendants = true
	strip.Parent = screen
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(0.85, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = strip

	-- marcador central
	local mark = Instance.new("Frame")
	mark.AnchorPoint = Vector2.new(0.5, 0)
	mark.Position = UDim2.new(0.5, 0, 1, 0)
	mark.Size = UDim2.fromOffset(2, 6)
	mark.BackgroundColor3 = Theme.Colors.Gold
	mark.BorderSizePixel = 0
	mark.Parent = strip

	local labels: { { deg: number, label: TextLabel } } = {}
	for _, d in DIRS do
		local main = #d[2] == 1
		local l = Theme.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(30, 20),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = Theme.FontBold,
			TextSize = if main then 15 else 11,
			TextColor3 = if d[2] == "N" then Color3.fromRGB(240, 90, 80) else (if main then Theme.Colors.Text else Theme.Colors.TextDim),
			TextStrokeTransparency = 0.5,
			Text = d[2],
		})
		l.Parent = strip
		table.insert(labels, { deg = d[1] :: number, label = l })
	end
	-- risquinhos a cada 15°
	local ticks: { { deg: number, f: Frame } } = {}
	for deg = 0, 345, 15 do
		if deg % 45 ~= 0 then
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Size = UDim2.fromOffset(1, 6)
			f.BackgroundColor3 = Theme.Colors.TextDim
			f.BorderSizePixel = 0
			f.Parent = strip
			table.insert(ticks, { deg = deg, f = f })
		end
	end

	local ppd = WIDTH / SPAN
	RunService.RenderStepped:Connect(function()
		local look = workspace.CurrentCamera.CFrame.LookVector
		local heading = math.deg(math.atan2(look.X, -look.Z)) % 360
		local function place(deg: number, gui: GuiObject)
			local delta = ((deg - heading + 540) % 360) - 180
			gui.Visible = math.abs(delta) < SPAN / 2
			gui.Position = UDim2.new(0.5, delta * ppd, 0.5, 0)
		end
		for _, e in labels do
			place(e.deg, e.label)
		end
		for _, e in ticks do
			place(e.deg, e.f)
		end
	end)
end

return Compass
