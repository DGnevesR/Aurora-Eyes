--!strict
-- RegionBanner — título grande ao entrar numa região (Fase 6 da jogabilidade): nome em letra de
-- título com linhas douradas dos lados e uma linha menor embaixo (elemento da região). Aparece,
-- fica WorldConfig.Ambience.BannerSeconds e some. Chamado pelo AmbienceController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Theme = require(script.Parent.Theme)

local RegionBanner = {}

local frame: Frame? = nil
local title: TextLabel
local subtitle: TextLabel
local lines: { Frame } = {}
local token = 0

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "RegionBanner"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 6
	screen.IgnoreGuiInset = true
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.3)
	f.Size = UDim2.fromOffset(620, 80)
	f.BackgroundTransparency = 1
	f.Parent = screen

	title = Theme.label({
		Size = UDim2.new(1, 0, 0, 50),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontTitle,
		TextSize = 44,
		TextColor3 = Theme.Colors.Text,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 0.5,
		TextTransparency = 1,
	})
	title.Parent = f
	subtitle = Theme.label({
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 15,
		TextColor3 = Theme.Colors.Gold,
		TextStrokeTransparency = 0.6,
		TextTransparency = 1,
	})
	subtitle.Parent = f
	for i = 1, 2 do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(if i == 1 then 0 else 1, 0.5)
		line.Position = UDim2.new(if i == 1 then 0 else 1, 0, 0, 26)
		line.Size = UDim2.fromOffset(0, 2)
		line.BackgroundColor3 = Theme.Colors.Gold
		line.BorderSizePixel = 0
		line.BackgroundTransparency = 1
		line.Parent = f
		lines[i] = line
	end
	frame = f
end

local function fade(alpha: number, time: number)
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(title, info, { TextTransparency = alpha, TextStrokeTransparency = 0.5 + alpha * 0.5 }):Play()
	TweenService:Create(subtitle, info, { TextTransparency = alpha }):Play()
	for _, line in lines do
		TweenService:Create(line, info, { BackgroundTransparency = alpha, Size = UDim2.fromOffset(if alpha < 1 then 110 else 0, 2) }):Play()
	end
end

function RegionBanner.show(name: string, sub: string?)
	if not frame then
		build()
	end
	token += 1
	local mine = token
	title.Text = name
	subtitle.Text = sub or ""
	fade(0, 0.6)
	task.delay(WorldConfig.Ambience.BannerSeconds, function()
		if token == mine then
			fade(1, 1)
		end
	end)
end

return RegionBanner
