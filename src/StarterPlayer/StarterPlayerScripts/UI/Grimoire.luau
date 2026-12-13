--!strict
-- Grimoire — menu do Grimório (tecla G), no visual ornamentado (UI/Skin): moldura de ferro com runas,
-- faixa do título com dragões, abas dos 9 elementos (medalhão, rank e maestria) e, no pergaminho, as
-- magias do elemento escolhido em cartões com os botões das teclas (o servidor confere em SetHotbar).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)
local UiAssets = require(ReplicatedStorage.Configs.UiAssets)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local GrimoireRow = require(script.Parent.GrimoireRow)
local Skin = require(script.Parent.Skin)

local player = Players.LocalPlayer

local Grimoire = {}

local W, H = 960, 640 -- tamanho do painel (encolhe com UIScale em telas pequenas)
local COL_W = 250 -- coluna das abas

local root: Frame? = nil
local elementButtons: { [string]: { button: ImageButton, rank: TextLabel, fill: Frame } } = {}
local list: ScrollingFrame
local header: TextLabel
local masteryText: TextLabel
local masteryFill: Frame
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
		ui.rank.TextColor3 = rank.Color:Lerp(Color3.new(1, 1, 1), 0.35)
		local m, cap = masteryInfo(element)
		ui.fill.Size = UDim2.fromScale(if cap then math.clamp(m / cap, 0, 1) else 1, 1)
		ui.button.Image = UiAssets.Images[if element == selected then "AbaAtiva" else "Aba"]
	end
end

local function refreshSpells()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local info = ElementConfig.Elements[selected]
	local rank = ElementConfig.Ranks[SpellState.rank(selected)]
	header.Text = string.upper(`{info.DisplayName} — {rank.Name}`)
	header.TextColor3 = info.Color:Lerp(Skin.Colors.Ink, 0.55)
	local m, cap = masteryInfo(selected)
	masteryFill.BackgroundColor3 = info.Color
	masteryFill.Size = UDim2.fromScale(if cap then math.clamp(m / cap, 0, 1) else 1, 1)
	if not cap then
		masteryText.Text = "Rank máximo."
	elseif m >= cap then
		masteryText.Text = "Maestria completa! Faça a Provação num Santuário Elemental."
	else
		masteryText.Text = `Maestria: {math.floor(m)} / {cap} EXP (acerte magias de {info.DisplayName})`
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
		Skin.text({ Size = UDim2.new(1, -8, 0, 30), Text = "Nenhuma magia deste elemento ainda.", TextColor3 = Skin.Colors.InkDim }).Parent = list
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

local function buildTab(column: Instance, i: number, element: string)
	local info = ElementConfig.Elements[element]
	local b = Skin.button("Aba", { Size = UDim2.new(1, 0, 0, 56), LayoutOrder = i }, 0.6)
	b.Parent = column
	Skin.icon("E_" .. element, { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(8, 6) }).Parent = b
	Skin.text({
		Position = UDim2.fromOffset(58, 6),
		Size = UDim2.new(1, -66, 0, 22),
		FontFace = Skin.Title,
		TextSize = 17,
		Text = info.DisplayName,
	}, true).Parent = b
	local rank = Skin.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(110, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 12,
		FontFace = Skin.BodyBold,
	}, true)
	rank.Parent = b
	local fill = Skin.progress(b, { Position = UDim2.new(0, 60, 1, -18), Size = UDim2.new(1, -76, 0, 7) }, info.Color)
	elementButtons[element] = { button = b, rank = rank, fill = fill }
	b.Activated:Connect(function()
		selected = element
		refresh()
	end)
end

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Grimorio"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- filhos sempre acima do pai (o pergaminho não cobre o texto)
	screen.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "Painel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(W, H)
	panel.BackgroundTransparency = 1
	panel.Visible = false
	panel.Parent = screen
	root = panel
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function fit()
		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.min(1, (view.X - 20) / W, (view.Y - 60) / (H + 60))
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	-- fundo de ferro escuro + moldura 9-slice + faixa de runas no topo
	local back = Instance.new("Frame")
	back.Name = "Fundo"
	back.Position = UDim2.fromOffset(18, 18)
	back.Size = UDim2.new(1, -36, 1, -36)
	back.BackgroundColor3 = Color3.fromRGB(24, 20, 22)
	back.BackgroundTransparency = 0.04
	back.BorderSizePixel = 0
	back.Parent = panel
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(70, 64, 66), Color3.fromRGB(26, 22, 24))
	grad.Rotation = 90
	grad.Parent = back
	Skin.image("Runas", {
		Position = UDim2.fromOffset(40, 34),
		Size = UDim2.new(1, -80, 0, 22),
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(234, 22),
		ImageTransparency = 0.15,
	}).Parent = panel
	Skin.image("Moldura", { Size = UDim2.fromScale(1, 1), ZIndex = 3 }, 0.62).Parent = panel

	-- faixa do título com o livro, por cima da borda de cima
	local banner = Skin.image("Faixa", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(520, 146),
		ZIndex = 5,
	})
	banner.Parent = panel
	Skin.image("Livro", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, -96, 0.5, -6),
		Size = UDim2.fromOffset(60, 45),
		ZIndex = 6,
	}).Parent = banner
	Skin.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 30, 0.5, 0),
		Size = UDim2.fromOffset(220, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 26,
		TextColor3 = Skin.Colors.Gold,
		Text = "GRIMÓRIO",
		ZIndex = 6,
	}, true).Parent = banner
	local close = Skin.button("Fechar", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -30, 0, 30),
		Size = UDim2.fromOffset(46, 46),
		ZIndex = 6,
	})
	close.Parent = panel
	close.Activated:Connect(Grimoire.close)

	-- coluna das abas dos elementos
	local column = Instance.new("Frame")
	column.Name = "Elementos"
	column.BackgroundTransparency = 1
	column.Position = UDim2.fromOffset(40, 70)
	column.Size = UDim2.new(0, COL_W, 1, -104)
	column.ZIndex = 4
	column.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = column
	for i, element in ElementConfig.Order do
		buildTab(column, i, element)
	end

	-- pergaminho com cabeçalho, maestria e a lista de cartões
	local page = Skin.image("Pergaminho", {
		Position = UDim2.fromOffset(COL_W + 54, 66),
		Size = UDim2.new(1, -(COL_W + 54) - 36, 1, -98),
		ZIndex = 4,
	}, 0.55)
	page.Parent = panel
	header = Skin.text({ Position = UDim2.fromOffset(34, 24), Size = UDim2.new(1, -68, 0, 28), FontFace = Skin.Title, TextSize = 22 })
	header.Parent = page
	masteryText = Skin.text({ Position = UDim2.fromOffset(34, 54), Size = UDim2.new(1, -68, 0, 18), TextSize = 13, TextColor3 = Skin.Colors.InkDim })
	masteryText.Parent = page
	masteryFill = Skin.progress(page, { Position = UDim2.fromOffset(34, 78), Size = UDim2.new(1, -68, 0, 9) }, Skin.Colors.Active)

	list = Instance.new("ScrollingFrame")
	list.Name = "Magias"
	list.Position = UDim2.fromOffset(26, 98)
	list.Size = UDim2.new(1, -46, 1, -120)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Skin.Colors.InkDim
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = page
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = list

	-- atalhos embaixo à direita
	Skin.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 1, 4),
		Size = UDim2.fromOffset(460, 22),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 14,
		RichText = true,
		Text = '<font color="#F0CC80"><b>G</b></font> Fechar Grimório  ·  <font color="#F0CC80"><b>C</b></font> Atributos  ·  <font color="#F0CC80"><b>P</b></font> Menu',
	}, true).Parent = panel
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
