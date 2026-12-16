--!strict
-- SettingsMenu — aba lateral (borda direita) com o menu de Configurações. Por enquanto tem o
-- campo de Código (o texto vai para o servidor, RedeemCode, que decide tudo), as teclas dos
-- 5 slots da barra (Controllers/Keybinds → servidor valida e salva) e, só no Studio, a seção
-- "Céu (teste)" (UI/SkyTestSection: hora do dia, fase da lua e aurora). O painel rola.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CodeConfig = require(ReplicatedStorage.Configs.CodeConfig)
local KeybindConfig = require(ReplicatedStorage.Configs.KeybindConfig)
local Keybinds = require(script.Parent.Parent.Controllers.Keybinds)
local Theme = require(script.Parent.Theme)
local Notifications = require(script.Parent.Notifications)
local SkyTestSection = require(script.Parent.SkyTestSection)
local VisualProfile = require(script.Parent.Parent.Controllers.VisualProfile)

local SettingsMenu = {}

local PANEL_WIDTH = 260
local TAB_WIDTH = 36
local PANEL_HEIGHT = 460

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
	slider.Size = UDim2.fromOffset(TAB_WIDTH + PANEL_WIDTH, PANEL_HEIGHT)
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
		Size = UDim2.fromOffset(PANEL_WIDTH - 6, PANEL_HEIGHT),
		Position = UDim2.fromOffset(TAB_WIDTH + 6, 0),
	})
	panel.Parent = slider
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = panel

	-- Tudo rola dentro deste contêiner (a seção "Céu (teste)" do Studio estica o canvas)
	local content = Instance.new("ScrollingFrame")
	content.Name = "Conteudo"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Size = UDim2.new(1, 0, 1, 0)
	content.ScrollBarThickness = 4
	content.ScrollBarImageColor3 = Theme.Colors.GoldDim
	content.CanvasSize = UDim2.fromOffset(0, 0)
	content.Parent = panel

	Theme.label({
		Size = UDim2.new(1, 0, 0, 26),
		Font = Theme.FontTitle,
		TextSize = 22,
		TextColor3 = Theme.Colors.Gold,
		Text = "Configurações",
	}).Parent = content

	Theme.label({
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.TextDim,
		Text = "Código",
	}).Parent = content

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
	box.Parent = content

	local redeem = Theme.button({
		Name = "Redeem",
		Position = UDim2.fromOffset(0, 106),
		Size = UDim2.new(1, 0, 0, 34),
		Text = "Resgatar",
	})
	redeem.Parent = content

	local result = Theme.label({
		Position = UDim2.fromOffset(0, 148),
		Size = UDim2.new(1, 0, 0, 52),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Theme.Colors.TextDim,
		Text = "",
	})
	result.Parent = content

	-- Teclas da barra: clicar no botão e apertar a tecla nova (Esc cancela)
	Theme.label({
		Position = UDim2.fromOffset(0, 206),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.TextDim,
		Text = "Teclas da barra",
	}).Parent = content

	local capturing: string? = nil
	local keyButtons: { [string]: TextButton } = {}
	local function refreshKeys()
		for action, b in keyButtons do
			b.Text = if capturing == action then "aperte..." else Keybinds.label(action)
		end
	end
	for i, action in KeybindConfig.Actions do
		local y = 230 + (i - 1) * 36
		Theme.label({
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, -96, 0, 30),
			Text = KeybindConfig.Labels[action],
		}).Parent = content
		local b = Theme.button({
			Name = "Tecla_" .. action,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, y),
			Size = UDim2.fromOffset(88, 30),
			Text = "",
		})
		b.Parent = content
		keyButtons[action] = b
		b.Activated:Connect(function()
			box:ReleaseFocus()
			capturing = if capturing == action then nil else action
			refreshKeys()
		end)
	end
	local reset = Theme.button({
		Name = "PadraoTeclas",
		Position = UDim2.fromOffset(0, 230 + #KeybindConfig.Actions * 36 + 4),
		Size = UDim2.new(1, 0, 0, 30),
		Text = "Restaurar teclas padrão",
	})
	reset.Parent = content
	local keysEndY = 230 + #KeybindConfig.Actions * 36 + 4 + 30
	-- Perfil visual "Aurora Encantada" (Controllers/VisualProfile): liga/desliga para comparar
	local visual = Theme.button({
		Name = "VisualAurora",
		Position = UDim2.fromOffset(0, keysEndY + 12),
		Size = UDim2.new(1, 0, 0, 30),
		Text = "",
	})
	visual.Parent = content
	local function refreshVisual()
		visual.Text = if VisualProfile.isEnabled() then "Visual Aurora: ligado" else "Visual Aurora: desligado"
	end
	refreshVisual()
	VisualProfile.Changed.Event:Connect(refreshVisual)
	visual.Activated:Connect(VisualProfile.toggle)
	keysEndY += 12 + 30
	-- Só no Studio: hora do dia, fase da lua e aurora (devolve o Y onde a seção termina)
	local endY = SkyTestSection.build(content, keysEndY + 18)
	content.CanvasSize = UDim2.fromOffset(0, math.max(endY, keysEndY) + 12)
	reset.Activated:Connect(function()
		capturing = nil
		for _, action in KeybindConfig.Actions do
			local code = (Enum.KeyCode :: any)[KeybindConfig.Defaults[action]]
			if Keybinds.get(action) ~= code then
				Keybinds.request(action, code)
			end
		end
		refreshKeys()
	end)
	UserInputService.InputBegan:Connect(function(input)
		local action = capturing
		if not action or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		capturing = nil
		if input.KeyCode == Enum.KeyCode.Escape then
			refreshKeys()
			return
		end
		if Keybinds.isAllowed(input.KeyCode) then
			Keybinds.request(action, input.KeyCode)
		else
			Notifications.show("Essa tecla já é usada pelo jogo. Escolha outra.", "warn")
		end
		refreshKeys()
	end)
	Keybinds.Changed:Connect(refreshKeys)
	refreshKeys()

	toggleFn = function()
		open = not open
		TweenService:Create(slider, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			Position = if open then openPos else closedPos,
		}):Play()
		if not open then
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
