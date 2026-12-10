--!strict
-- Grimoire — menu do Grimório (tecla G): os 9 elementos com ícone/cor do rank e barra de maestria;
-- à direita, as magias do elemento escolhido (combate e suporte) com o que falta para usar e os
-- botões para montar a hotbar (o servidor confere em SetHotbar).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local GrimoireRow = require(script.Parent.GrimoireRow)
local Theme = require(script.Parent.Theme)

local player = Players.LocalPlayer

local Grimoire = {}

local root: Frame? = nil
local elementButtons: { [string]: { button: TextButton, rank: TextLabel, fill: Frame } } = {}
local list: ScrollingFrame
local header: TextLabel
local masteryText: TextLabel
local selected = ElementConfig.Order[1]

local function assign(kind: string, slot: number, id: string)
	Remotes.event(Keys.Remotes.SetHotbar.Name):FireServer(kind, slot, id)
end

local function masteryInfo(element: string): (number, number?)
	return SpellState.mastery(element), SpellMath.masteryToNext(SpellState.rank(element))
end

local function refreshElements()
	for element, ui in elementButtons do
		local rank = ElementConfig.Ranks[SpellState.rank(element)]
		ui.rank.Text = `{rank.Icon} {rank.Name}`
		ui.rank.TextColor3 = rank.Color
		local m, cap = masteryInfo(element)
		ui.fill.Size = UDim2.fromScale(if cap then math.clamp(m / cap, 0, 1) else 1, 1)
		ui.button.BackgroundColor3 = if element == selected then Theme.Colors.PanelLight else Theme.Colors.Panel
	end
end

local function refreshSpells()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local info = ElementConfig.Elements[selected]
	local rank = ElementConfig.Ranks[SpellState.rank(selected)]
	header.Text = `{info.DisplayName} — <font color="#{rank.Color:ToHex()}">{rank.Name}</font>`
	local m, cap = masteryInfo(selected)
	if not cap then
		masteryText.Text = "Rank máximo."
	elseif m >= cap then
		masteryText.Text = "Maestria completa! Faça a Provação num Santuário Elemental."
	else
		masteryText.Text = `Maestria: {math.floor(m)} / {cap} (acerte magias de {info.DisplayName})`
	end

	local order = 0
	local combat = {}
	for _, spell in SpellConfig.Spells do
		if spell.Element == selected then
			table.insert(combat, spell)
		end
	end
	table.sort(combat, function(a, b)
		return a.Tier < b.Tier
	end)
	for _, spell in combat do
		order += 1
		GrimoireRow.build(list, spell, "Combat", order, assign)
	end
	for _, support in SupportConfig.Spells do
		if support.Element == selected then
			order += 1
			GrimoireRow.build(list, support, "Support", order, assign)
		end
	end
	if order == 0 then
		local empty = Theme.label({ Size = UDim2.new(1, -8, 0, 30), Text = "Nenhuma magia deste elemento ainda.", TextColor3 = Theme.Colors.TextDim })
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.new(1, -8, 0, 30)
		empty.Parent = holder
		holder.Parent = list
	end
end

local function refresh()
	if root and root.Visible then
		refreshElements()
		refreshSpells()
	end
end

function Grimoire.isOpen(): boolean
	return root ~= nil and root.Visible
end

function Grimoire.open()
	if root then
		root.Visible = true
		refresh()
	end
end

function Grimoire.close()
	if root then
		root.Visible = false
	end
end

function Grimoire.toggle()
	if Grimoire.isOpen() then
		Grimoire.close()
	else
		Grimoire.open()
	end
end

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Grimorio"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.Parent = player:WaitForChild("PlayerGui")

	local panel = Theme.panel({
		Name = "Painel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(820, 500),
		Visible = false,
	})
	panel.Parent = screen
	root = panel
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(820, 500)
	size.Parent = panel

	Theme.label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 32),
		Font = Theme.FontTitle,
		TextSize = 28,
		TextColor3 = Theme.Colors.Gold,
		Text = "Grimório",
	}).Parent = panel
	local close = Theme.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(30, 30), Text = "X" })
	close.Parent = panel
	close.Activated:Connect(Grimoire.close)

	-- Coluna dos elementos
	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.Position = UDim2.fromOffset(14, 52)
	column.Size = UDim2.new(0, 210, 1, -66)
	column.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = column
	for i, element in ElementConfig.Order do
		local info = ElementConfig.Elements[element]
		local b = Theme.button({ Size = UDim2.new(1, 0, 0, 44), Text = "", LayoutOrder = i })
		b.Parent = column
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(12, 12)
		dot.Position = UDim2.fromOffset(10, 9)
		dot.BackgroundColor3 = info.Color
		dot.BorderSizePixel = 0
		Theme.corner(dot, 6)
		dot.Parent = b
		Theme.label({ Position = UDim2.fromOffset(28, 4), Size = UDim2.new(1, -36, 0, 18), Font = Theme.FontBold, Text = info.DisplayName }).Parent = b
		local rank = Theme.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(100, 18), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, Font = Theme.FontBold })
		rank.Parent = b
		local track = Instance.new("Frame")
		track.Position = UDim2.new(0, 10, 1, -12)
		track.Size = UDim2.new(1, -20, 0, 5)
		track.BackgroundColor3 = Color3.fromRGB(8, 6, 12)
		track.BorderSizePixel = 0
		track.Parent = b
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		fill.BackgroundColor3 = info.Color
		fill.BorderSizePixel = 0
		fill.Parent = track
		elementButtons[element] = { button = b, rank = rank, fill = fill }
		b.Activated:Connect(function()
			selected = element
			refresh()
		end)
	end

	-- Detalhes do elemento escolhido
	header = Theme.label({ Position = UDim2.fromOffset(240, 52), Size = UDim2.new(1, -260, 0, 26), Font = Theme.FontBold, TextSize = 20, RichText = true })
	header.Parent = panel
	masteryText = Theme.label({ Position = UDim2.fromOffset(240, 78), Size = UDim2.new(1, -260, 0, 18), TextSize = 13, TextColor3 = Theme.Colors.TextDim })
	masteryText.Parent = panel

	list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(236, 104)
	list.Size = UDim2.new(1, -250, 1, -118)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = Theme.Colors.GoldDim
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 6)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list
end

function Grimoire.Start()
	build()
	-- vários atributos mudam juntos: refaz a lista uma vez só no fim do quadro
	local queued = false
	SpellState.Changed:Connect(function()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				refresh()
			end)
		end
	end)
end

return Grimoire
