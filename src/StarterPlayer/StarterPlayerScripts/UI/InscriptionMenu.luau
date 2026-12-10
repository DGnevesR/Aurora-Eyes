--!strict
-- InscriptionMenu — tela da Mesa de Inscrição (abre pelo prompt da mesa): à esquerda os
-- materiais da mochila; à direita as runas que o jogador já viu e ainda não conhece, com a
-- receita (tem/precisa) e o botão Fabricar. O servidor confere tudo em CraftRune.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)
local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local Notifications = require(script.Parent.Notifications)
local Theme = require(script.Parent.Theme)

local player = Players.LocalPlayer

local InscriptionMenu = {}

local root: Frame? = nil
local materials: ScrollingFrame
local list: ScrollingFrame
local openedAt: Vector3? = nil

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function sortedItems(inv: { [string]: number }): { string }
	local ids = {}
	for id, n in inv do
		if n > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return RuneConfig.itemName(a) < RuneConfig.itemName(b)
	end)
	return ids
end

local function recipeText(recipe: { [string]: number }, inv: { [string]: number }): (string, boolean)
	local ids = {}
	for itemId in recipe do
		table.insert(ids, itemId)
	end
	table.sort(ids, function(a, b)
		return RuneConfig.itemName(a) < RuneConfig.itemName(b)
	end)
	local parts = {}
	local ok = true
	for _, itemId in ids do
		local need = recipe[itemId]
		local have = inv[itemId] or 0
		local color = if have >= need then "#78E68C" else "#F06464"
		ok = ok and have >= need
		table.insert(parts, `<font color="{color}">{have}/{need}</font> {RuneConfig.itemName(itemId)}`)
	end
	return table.concat(parts, " · "), ok
end

local function craftable(): { any }
	local out = {}
	local function consider(def: any)
		if RuneConfig.recipe(def.Id) and SpellState.seen(def.Id) and not SpellState.isUnlocked(def.Id) then
			table.insert(out, def)
		end
	end
	for _, s in SpellConfig.Spells do
		consider(s)
	end
	for _, s in SupportConfig.Spells do
		consider(s)
	end
	return out
end

local function refresh()
	if not root or not root.Visible then
		return
	end
	local inv = SpellState.inventory()
	clear(materials)
	local ids = sortedItems(inv)
	for i, id in ids do
		Theme.label({
			Size = UDim2.new(1, -6, 0, 20),
			LayoutOrder = i,
			TextSize = 13,
			Text = `{inv[id]}× {RuneConfig.itemName(id)}`,
			TextColor3 = if RuneConfig.Materials[id] then RuneConfig.Materials[id].Color:Lerp(Theme.Colors.Text, 0.4) else Theme.Colors.Gold,
		}).Parent = materials
	end
	if #ids == 0 then
		Theme.label({ Size = UDim2.new(1, -6, 0, 40), TextWrapped = true, TextSize = 13, TextColor3 = Theme.Colors.TextDim, Text = "Mochila vazia. Colete cristais, veios e flores." }).Parent = materials
	end

	clear(list)
	local defs = craftable()
	for i, def in defs do
		local recipe = RuneConfig.recipe(def.Id) :: { [string]: number }
		local text, ok = recipeText(recipe, inv)
		local hasRune = (inv["Runa_" .. def.Id] or 0) > 0
		if hasRune then
			text = "Você já tem esta runa — é só inscrever (sem gastar materiais)."
		end
		local row = Theme.panel({ Size = UDim2.new(1, -8, 0, 62), LayoutOrder = i, BackgroundColor3 = Theme.Colors.PanelLight })
		row.Parent = list
		local element = ElementConfig.Elements[def.Element]
		Theme.label({
			Position = UDim2.fromOffset(12, 6),
			Size = UDim2.new(1, -140, 0, 20),
			Font = Theme.FontBold,
			TextSize = 15,
			RichText = true,
			Text = `{def.Name} <font color="#{element.Color:ToHex()}">({element.DisplayName} · T{RuneConfig.tierOf(def)})</font>`,
		}).Parent = row
		Theme.label({
			Position = UDim2.fromOffset(12, 28),
			Size = UDim2.new(1, -140, 0, 30),
			TextSize = 12,
			TextWrapped = true,
			RichText = true,
			Text = text,
		}).Parent = row
		local b = Theme.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(110, 32),
			Text = if hasRune then "Inscrever" else "Fabricar",
			TextColor3 = if ok or hasRune then Theme.Colors.Gold else Theme.Colors.TextDim,
		})
		b.Parent = row
		b.Activated:Connect(function()
			local remote = if hasRune then Keys.Remotes.InscribeRune.Name else Keys.Remotes.CraftRune.Name
			local done, msg = Remotes.func(remote):InvokeServer(def.Id)
			if not done and type(msg) == "string" then
				Notifications.show(msg, "bad")
			end
		end)
	end
	if #defs == 0 then
		Theme.label({
			Size = UDim2.new(1, -8, 0, 60),
			TextWrapped = true,
			TextColor3 = Theme.Colors.TextDim,
			Text = "Nenhuma runa para fabricar. Ache fragmentos (cristais de essência, baús, bibliotecas) para aprender novas runas.",
		}).Parent = list
	end
end

function InscriptionMenu.isOpen(): boolean
	return root ~= nil and root.Visible
end

function InscriptionMenu.open()
	if root then
		root.Visible = true
		local character = player.Character
		openedAt = if character then character:GetPivot().Position else nil
		refresh()
	end
end

function InscriptionMenu.close()
	if root then
		root.Visible = false
	end
end

local function scroller(parent: Instance, position: UDim2, size: UDim2, padding: number): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Position = position
	s.Size = size
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 5
	s.ScrollBarImageColor3 = Theme.Colors.GoldDim
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	s.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = s
	return s
end

function InscriptionMenu.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "MesaDeInscricao"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 6
	screen.Parent = player:WaitForChild("PlayerGui")

	local panel = Theme.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(780, 460),
		Visible = false,
	})
	panel.Parent = screen
	root = panel
	Theme.label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 32),
		Font = Theme.FontTitle,
		TextSize = 28,
		TextColor3 = Theme.Colors.Gold,
		Text = "Mesa de Inscrição",
	}).Parent = panel
	local close = Theme.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(30, 30), Text = "X" })
	close.Parent = panel
	close.Activated:Connect(InscriptionMenu.close)

	Theme.label({ Position = UDim2.fromOffset(18, 52), Size = UDim2.fromOffset(200, 20), Font = Theme.FontBold, TextColor3 = Theme.Colors.TextDim, Text = "Mochila" }).Parent = panel
	materials = scroller(panel, UDim2.fromOffset(18, 76), UDim2.new(0, 210, 1, -90), 2)
	Theme.label({ Position = UDim2.fromOffset(244, 52), Size = UDim2.fromOffset(300, 20), Font = Theme.FontBold, TextColor3 = Theme.Colors.TextDim, Text = "Runas que você pode fabricar" }).Parent = panel
	list = scroller(panel, UDim2.fromOffset(240, 76), UDim2.new(1, -254, 1, -90), 6)

	Remotes.event(Keys.Remotes.OpenInscription.Name).OnClientEvent:Connect(InscriptionMenu.open)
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
	-- fecha sozinho ao se afastar da mesa
	task.spawn(function()
		while screen.Parent do
			task.wait(0.5)
			local character = player.Character
			if InscriptionMenu.isOpen() and openedAt and character and (character:GetPivot().Position - openedAt).Magnitude > RuneConfig.TableRange + 4 then
				InscriptionMenu.close()
			end
		end
	end)
end

return InscriptionMenu
