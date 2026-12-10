--!strict
-- LoreReader — mostra um Tomo de Lore (o servidor manda ShowLore com o TomeId).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(script.Parent.Theme)

local LoreReader = {}

local root: Frame? = nil
local title: TextLabel
local body: TextLabel

function LoreReader.isOpen(): boolean
	return root ~= nil and root.Visible
end

function LoreReader.close()
	if root then
		root.Visible = false
	end
end

function LoreReader.show(tomeId: string)
	local tome = RuneConfig.Tomes[tomeId]
	if not tome or not root then
		return
	end
	title.Text = tome.Title
	body.Text = tome.Text
	root.Visible = true
end

function LoreReader.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Tomo"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 7
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local panel = Theme.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(520, 340),
		BackgroundColor3 = Color3.fromRGB(38, 30, 24),
		Visible = false,
	})
	panel.Parent = screen
	root = panel
	Theme.stroke(panel, Theme.Colors.Gold, 1.5, 0.2)
	title = Theme.label({
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.new(1, -48, 0, 34),
		Font = Theme.FontTitle,
		TextSize = 26,
		TextColor3 = Theme.Colors.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	title.Parent = panel
	body = Theme.label({
		Position = UDim2.fromOffset(32, 62),
		Size = UDim2.new(1, -64, 1, -120),
		TextSize = 16,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Merriweather,
		TextColor3 = Color3.fromRGB(235, 222, 195),
	})
	body.Parent = panel
	local close = Theme.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(120, 32), Text = "Fechar" })
	close.Parent = panel
	close.Activated:Connect(LoreReader.close)

	Remotes.event(Keys.Remotes.ShowLore.Name).OnClientEvent:Connect(function(tomeId)
		if type(tomeId) == "string" then
			LoreReader.show(tomeId)
		end
	end)
end

return LoreReader
