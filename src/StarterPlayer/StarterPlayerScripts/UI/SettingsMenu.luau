--!strict
-- SettingsMenu — aba lateral (borda direita) com o menu de Configurações. Por enquanto tem o
-- campo de Código: o texto vai para o servidor (RedeemCode), que decide tudo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CodeConfig = require(ReplicatedStorage.Configs.CodeConfig)
local Theme = require(script.Parent.Theme)
local Notifications = require(script.Parent.Notifications)

local SettingsMenu = {}

local PANEL_WIDTH = 260
local TAB_WIDTH = 36

local open = false
local toggleFn: (() -> ())? = nil

-- Aberto? (o CameraController solta o mouse enquanto estiver aberto)
function SettingsMenu.isOpen(): boolean
	return open
end

-- Abre/fecha (tecla P ou a aba ⚙)
function SettingsMenu.toggle()
	if toggleFn then
		toggleFn()
	end
end

function SettingsMenu.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "SettingsMenu"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 15
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Contêiner que desliza: aba (sempre visível) + painel
	local slider = Instance.new("Frame")
	slider.Name = "Slider"
	slider.BackgroundTransparency = 1
	slider.AnchorPoint = Vector2.new(0, 0.5)
	slider.Size = UDim2.fromOffset(TAB_WIDTH + PANEL_WIDTH, 220)
	local closedPos = UDim2.new(1, -TAB_WIDTH, 0.5, 0)
	local openPos = UDim2.new(1, -(TAB_WIDTH + PANEL_WIDTH), 0.5, 0)
	slider.Position = closedPos
	slider.Parent = screen

	local tab = Theme.button({
		Name = "Tab",
		Size = UDim2.fromOffset(TAB_WIDTH, 44),
		Position = UDim2.fromOffset(0, 16),
		Text = "⚙",
		TextSize = 22,
	})
	tab.Parent = slider

	local panel = Theme.panel({
		Name = "Panel",
		Size = UDim2.fromOffset(PANEL_WIDTH - 6, 220),
		Position = UDim2.fromOffset(TAB_WIDTH + 6, 0),
	})
	panel.Parent = slider
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = panel

	Theme.label({
		Size = UDim2.new(1, 0, 0, 26),
		Font = Theme.FontTitle,
		TextSize = 22,
		TextColor3 = Theme.Colors.Gold,
		Text = "Configurações",
	}).Parent = panel

	Theme.label({
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.TextDim,
		Text = "Código",
	}).Parent = panel

	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.Position = UDim2.fromOffset(0, 62)
	box.Size = UDim2.new(1, 0, 0, 34)
	box.BackgroundColor3 = Theme.Colors.PanelLight
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Font = Theme.Font
	box.TextSize = 15
	box.TextColor3 = Theme.Colors.Text
	box.PlaceholderText = "Digite o código"
	box.PlaceholderColor3 = Theme.Colors.TextDim
	box.Text = ""
	Theme.corner(box, 5)
	Theme.stroke(box, Theme.Colors.GoldDim, 1, 0.1)
	box.Parent = panel

	local redeem = Theme.button({
		Name = "Redeem",
		Position = UDim2.fromOffset(0, 106),
		Size = UDim2.new(1, 0, 0, 34),
		Text = "Resgatar",
	})
	redeem.Parent = panel

	local result = Theme.label({
		Position = UDim2.fromOffset(0, 148),
		Size = UDim2.new(1, 0, 0, 52),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Theme.Colors.TextDim,
		Text = "",
	})
	result.Parent = panel

	toggleFn = function()
		open = not open
		TweenService:Create(slider, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			Position = if open then openPos else closedPos,
		}):Play()
		if open then
			box:CaptureFocus()
		else
			box:ReleaseFocus()
		end
	end
	tab.Activated:Connect(toggleFn)

	local busy = false
	local function submit()
		local text = box.Text
		if busy or text == "" then
			return
		end
		if #text > CodeConfig.MaxLength then
			text = string.sub(text, 1, CodeConfig.MaxLength)
		end
		busy = true
		local ok, okRes, msg = pcall(function()
			return Remotes.func(Keys.Remotes.RedeemCode.Name):InvokeServer(text)
		end)
		busy = false
		local success = ok and okRes == true
		local message = if ok and type(msg) == "string" then msg else if success then "Código ativado!" else "Erro."
		result.Text = message
		result.TextColor3 = if success then Theme.Colors.Good else Theme.Colors.Bad
		Notifications.show(message, if success then "good" else "warn")
		if success then
			box.Text = ""
		end
	end

	redeem.Activated:Connect(submit)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			submit()
		end
	end)
end

return SettingsMenu
