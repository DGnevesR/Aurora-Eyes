--!strict
-- TravelMenu — menu de viagem (tecla M; Fase 5 da jogabilidade): lista as regiões do TravelConfig
-- com o nível mínimo; "Viajar" pede ao servidor (RequestTravel), que confere tudo e leva o jogador
-- depois de alguns segundos concentrando (barra "Viajando...").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local TravelConfig = require(ReplicatedStorage.Configs.TravelConfig)
local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(script.Parent.Theme)
local Notifications = require(script.Parent.Notifications)

local player = Players.LocalPlayer
local A = Keys.Attr

local TravelMenu = {}

local open = false
local panel: Frame
local list: Frame
local channel: Frame
local channelFill: Frame
local rows: { { id: string, minLevel: number, button: TextButton, info: TextLabel } } = {}

function TravelMenu.isOpen(): boolean
	return open
end

local function level(): number
	local l = player:GetAttribute(A.Level)
	return if type(l) == "number" then l else 1
end

local function currentRegion(): string?
	local char = player.Character
	if not char then
		return nil
	end
	local p = char:GetPivot().Position
	local region = WorldConfig.regionAt(p.X, p.Z)
	return region.Id
end

local function refresh()
	local here = currentRegion()
	local lv = level()
	for _, row in rows do
		if row.id == here then
			row.button.Text = "Atual"
			row.button.AutoButtonColor = false
			row.button.TextColor3 = Theme.Colors.TextDim
		elseif lv < row.minLevel then
			row.button.Text = `Nv. {row.minLevel}`
			row.button.AutoButtonColor = false
			row.button.TextColor3 = Theme.Colors.Bad
		else
			row.button.Text = "Viajar"
			row.button.AutoButtonColor = true
			row.button.TextColor3 = Theme.Colors.Gold
		end
	end
end

function TravelMenu.close()
	open = false
	if panel then
		panel.Visible = false
	end
end

function TravelMenu.toggle()
	open = not open
	panel.Visible = open
	if open then
		refresh()
	end
end

local function showChannel()
	channel.Visible = true
	channelFill.Size = UDim2.fromScale(0, 1)
	local t = TweenService:Create(channelFill, TweenInfo.new(TravelConfig.ChannelTime, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
	t:Play()
	t.Completed:Connect(function()
		channel.Visible = false
	end)
end

local function travel(id: string, minLevel: number)
	if id == currentRegion() or level() < minLevel then
		return
	end
	local ok, msg = Remotes.func(Keys.Remotes.RequestTravel.Name):InvokeServer(id)
	if ok then
		TravelMenu.close()
		showChannel()
	elseif type(msg) == "string" then
		Notifications.show(msg, "bad")
	end
end

function TravelMenu.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "TravelMenu"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 14
	screen.Parent = player:WaitForChild("PlayerGui")

	-- destinos em ordem de região
	local dests = {}
	for _, r in WorldConfig.Regions do
		local min = (TravelConfig.MinLevel :: any)[r.Id]
		if min then
			table.insert(dests, { region = r, min = min })
		end
	end
	table.sort(dests, function(a, b)
		return a.min < b.min
	end)

	local ROW_H = 44
	panel = Theme.panel({
		Name = "Viagem",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 70 + #dests * (ROW_H + 6)),
		Visible = false,
	})
	panel.Parent = screen
	Theme.label({
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -32, 0, 30),
		Font = Theme.FontTitle,
		TextSize = 26,
		TextColor3 = Theme.Colors.Gold,
		Text = "Viagem",
	}).Parent = panel
	Theme.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(160, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Theme.Colors.TextDim,
		Text = "M para fechar",
	}).Parent = panel

	list = Instance.new("Frame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(12, 52)
	list.Size = UDim2.new(1, -24, 1, -60)
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list

	for i, d in dests do
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, ROW_H)
		row.BackgroundColor3 = Theme.Colors.PanelLight
		row.BorderSizePixel = 0
		Theme.corner(row, 4)
		row.Parent = list
		Theme.label({
			Position = UDim2.fromOffset(12, 4),
			Size = UDim2.new(1, -140, 0, 22),
			Font = Theme.FontTitle,
			TextSize = 20,
			Text = d.region.Name,
		}).Parent = row
		local info = Theme.label({
			Position = UDim2.fromOffset(12, 24),
			Size = UDim2.new(1, -140, 0, 16),
			TextSize = 13,
			TextColor3 = Theme.Colors.TextDim,
			Text = `Nível mínimo {d.min}` .. (if d.region.Element then ` · {d.region.Element}` else ""),
		})
		info.Parent = row
		local button = Theme.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(110, 32),
			Text = "Viajar",
		})
		button.Parent = row
		local id, min = d.region.Id, d.min
		button.Activated:Connect(function()
			travel(id, min)
		end)
		table.insert(rows, { id = id, minLevel = min, button = button, info = info })
	end

	-- barra "Viajando..." (centro-baixo, acima da stamina)
	channel = Instance.new("Frame")
	channel.Name = "Viajando"
	channel.AnchorPoint = Vector2.new(0.5, 0.5)
	channel.Position = UDim2.new(0.5, 0, 0.5, 90)
	channel.Size = UDim2.fromOffset(240, 14)
	channel.BackgroundColor3 = Theme.Colors.Panel
	channel.BorderSizePixel = 0
	channel.Visible = false
	Theme.corner(channel, 4)
	Theme.stroke(channel, Theme.Colors.Gold, 1, 0.2)
	channel.Parent = screen
	channelFill = Instance.new("Frame")
	channelFill.BackgroundColor3 = Theme.Colors.AuroraB
	channelFill.BorderSizePixel = 0
	channelFill.Size = UDim2.fromScale(0, 1)
	Theme.corner(channelFill, 4)
	channelFill.Parent = channel
	Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -2),
		Size = UDim2.fromOffset(240, 18),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 14,
		Text = "Viajando...",
	}).Parent = channel

	player:GetAttributeChangedSignal(A.Level):Connect(function()
		if open then
			refresh()
		end
	end)
end

return TravelMenu
