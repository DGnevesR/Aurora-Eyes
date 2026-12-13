-- ScreenFx — efeitos de tela (somente cliente).
--   ScreenFx.ImpactFrame(colorA, colorB, short?) — "impact frame" de anime (vídeo 5 da referência):
--     1) quadro BRANCO com riscos de velocidade pretos saindo do centro;
--     2) quadro PRETO com os mesmos riscos em branco (inverte);
--     3) fase colorida: fundo saturado translúcido, riscos coloridos e uma estrela de 4 pontas
--        que cresce e some. Tudo em ~0,4 s. Números em Configs/VfxConfig.ImpactFrame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local VfxConfig = require(ReplicatedStorage.Configs.VfxConfig)
local okVT, VT = pcall(require, script.Parent.VfxTextures)

local ScreenFx = {}

local CFG = VfxConfig.ImpactFrame
local lastAt = -math.huge

local function gui(): ScreenGui?
	local player = Players.LocalPlayer
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local g = Instance.new("ScreenGui")
	g.Name = "ImpactFrame"
	g.IgnoreGuiInset = true
	g.DisplayOrder = 50
	g.ResetOnSpawn = false
	g.Parent = pg
	return g
end

local function fill(parent: Instance, color: Color3, transparency: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency
	f.Parent = parent
	return f
end

-- Riscos de velocidade: barras finas giradas, começando longe do centro (deixa o miolo limpo)
local function speedLines(parent: Instance, color: Color3, count: number, seed: number): Frame
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local rnd = Random.new(seed)
	for i = 1, count do
		local ang = (i / count) * 360 + rnd:NextNumber(-4, 4)
		local len = rnd:NextNumber(0.35, 0.75)
		local thick = rnd:NextInteger(2, 7)
		local pivot = Instance.new("Frame")
		pivot.AnchorPoint = Vector2.new(0.5, 0.5)
		pivot.Position = UDim2.fromScale(0.5, 0.5)
		pivot.Size = UDim2.fromScale(0, 0)
		pivot.BackgroundTransparency = 1
		pivot.Rotation = ang
		pivot.Parent = holder
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0, 0.5)
		bar.Position = UDim2.new(0, rnd:NextInteger(90, 220), 0, 0)
		bar.Size = UDim2.new(len, 0, 0, thick)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.Parent = pivot
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		g.Parent = bar
	end
	return holder
end

local function star(parent: Instance, color: Color3): ImageLabel
	local img = Instance.new("ImageLabel")
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(0.1, 0.1)
	img.SizeConstraint = Enum.SizeConstraint.RelativeYY
	img.BackgroundTransparency = 1
	img.Image = if okVT and VT.Ids and VT.Ids.Star then VT.Ids.Star else "rbxasset://textures/particles/sparkles_main.dds"
	img.ImageColor3 = color
	img.Rotation = 45
	img.Parent = parent
	return img
end

function ScreenFx.ImpactFrame(colorA: Color3, colorB: Color3, short: boolean?)
	if not CFG.Enabled or os.clock() - lastAt < CFG.Cooldown then
		return
	end
	lastAt = os.clock()
	local g = gui()
	if not g then
		return
	end
	local mono = if short then CFG.MonoTime * 0.6 else CFG.MonoTime
	task.spawn(function()
		-- 1) branco com riscos pretos
		local white = fill(g, Color3.new(1, 1, 1), 0)
		speedLines(white, Color3.new(0, 0, 0), CFG.Lines, 7)
		task.wait(mono)
		white:Destroy()
		-- 2) preto com riscos brancos
		local black = fill(g, Color3.new(0, 0, 0), 0)
		speedLines(black, Color3.new(1, 1, 1), CFG.Lines, 7)
		task.wait(mono)
		black:Destroy()
		-- 3) cor: fundo translúcido, riscos coloridos e estrela
		local tint = fill(g, colorB, 0.35)
		local lines = speedLines(tint, colorA, math.floor(CFG.Lines * 0.7), 13)
		local s = star(g, Color3.new(1, 1, 1))
		local info = TweenInfo.new(CFG.ColorTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(tint, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(s, info, { Size = UDim2.fromScale(if short then 0.9 else 1.6, if short then 0.9 else 1.6), ImageTransparency = 1, Rotation = 60 }):Play()
		for _, pivot in lines:GetChildren() do
			local bar = pivot:FindFirstChildOfClass("Frame")
			if bar then
				TweenService:Create(bar, info, { BackgroundTransparency = 1, Position = bar.Position + UDim2.fromOffset(120, 0) }):Play()
			end
		end
		task.wait(CFG.ColorTime + 0.05)
		g:Destroy()
	end)
end

return ScreenFx
