--!strict
-- InventoryMenu — tela de Inventário (tecla I).
--   Esquerda: EQUIPAMENTO — 10 slots em volta do boneco do jogador + quadro de ATRIBUTOS.
--   Direita: ARSENAL (armas e armaduras do jogador) e ITENS GERAIS (mochila: materiais, runas).
-- Clique num item do Arsenal → equipa; clique num slot equipado → tira. Quem decide é o servidor (EquipItem).

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Skin = require(script.Parent.Skin)
local ItemIcon = require(script.Parent.ItemIcon)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)

local player = Players.LocalPlayer
local A = Keys.Attr

local InventoryMenu = {}

local W, H = 1120, 650
local SLOT = 66
local CELL = 60
local STONE = Color3.fromRGB(30, 28, 30)
local WOOD = Color3.fromRGB(58, 40, 26)
local LINE = Color3.fromRGB(120, 96, 62)

local root: Frame? = nil
local slotUi: { [string]: { view: ViewportFrame, frame: Frame, stroke: UIStroke, empty: TextLabel } } = {}
local arsenalGrid: ScrollingFrame
local generalGrid: ScrollingFrame
local statText: { [string]: TextLabel } = {}
local coinText: TextLabel
local tooltip: TextLabel
local avatar: ViewportFrame

local function decode(attr: string): { [string]: any }
	local raw = player:GetAttribute(attr)
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, value = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(value) == "table" then value else {}
end

local function rarityColor(def: ItemConfig.ItemDef): Color3
	return ItemConfig.Rarities[def.Rarity] or ItemConfig.Rarities.Comum
end

-- Painel de pedra escura com filete dourado
local function panel(parent: Instance, props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = STONE
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	local s = Instance.new("UIStroke")
	s.Color = LINE
	s.Thickness = 2
	s.Parent = f
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = f
	f.Parent = parent
	return f
end

-- Título de seção com enfeites "◇──" dos dois lados
local function heading(parent: Instance, y: number, text: string, sub: string?)
	Skin.text({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 24,
		TextColor3 = Skin.Colors.Gold,
		Text = `◇── {text} ──◇`,
	}, true).Parent = parent
	if sub then
		Skin.text({
			Position = UDim2.fromOffset(0, y + 28),
			Size = UDim2.new(1, 0, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = 14,
			TextColor3 = Skin.Colors.GoldDim,
			Text = sub,
		}).Parent = parent
	end
end

local function showTip(text: string?)
	tooltip.Visible = text ~= nil
	tooltip.Text = text or ""
end

local function describe(itemId: string): string
	local def = ItemConfig.Items[itemId]
	if not def then
		return RuneConfig.itemName(itemId)
	end
	local lines = { `<b>{def.DisplayName}</b>`, `<font color="#{rarityColor(def):ToHex()}">{def.Rarity}</font> · {ItemConfig.SlotLabels[def.Slot] or def.Slot}` }
	if def.BaseDamage then
		table.insert(lines, `Dano: {def.BaseDamage}`)
	end
	if def.Defense then
		table.insert(lines, `Armadura: +{def.Defense}`)
	end
	if def.ShieldBlock then
		table.insert(lines, `Bloqueio: {math.floor(def.ShieldBlock * 100)}%`)
	end
	if def.MagicPower then
		table.insert(lines, `Poder mágico: +{math.floor(def.MagicPower * 100)}%`)
	end
	if def.ManaCostReduction then
		table.insert(lines, `Mana: −{math.floor(def.ManaCostReduction * 100)}%`)
	end
	return table.concat(lines, "\n")
end

local function hover(gui: GuiObject, getText: () -> string?)
	gui.MouseEnter:Connect(function()
		showTip(getText())
	end)
	gui.MouseLeave:Connect(function()
		showTip(nil)
	end)
end

-- Quadrado de item com fundo na cor da raridade (o modelo 3D por cima)
local function tile(parent: Instance, size: number, color: Color3?, order: number?): (TextButton, UIStroke)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = true
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = if color then Color3.fromRGB(26, 24, 26):Lerp(color, 0.28) else Color3.fromRGB(26, 24, 26)
	b.BorderSizePixel = 0
	b.LayoutOrder = order or 0
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 120))
	g.Rotation = 90
	g.Parent = b
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = if color then color:Lerp(Color3.new(0, 0, 0), 0.25) else Color3.fromRGB(90, 80, 70)
	s.Thickness = 2
	s.Parent = b
	b.Parent = parent
	return b, s
end

---------------------------------------------------------------- equipamento

local function buildSlot(parent: Instance, slot: string, x: number, y: number)
	Skin.text({
		Position = UDim2.fromOffset(x - 20, y),
		Size = UDim2.fromOffset(SLOT + 40, 16),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.BodyBold,
		TextSize = 12,
		TextColor3 = Skin.Colors.Cream,
		Text = string.upper(ItemConfig.SlotLabels[slot]),
	}, true).Parent = parent
	local b, stroke = tile(parent, SLOT)
	b.Position = UDim2.fromOffset(x, y + 18)
	local view = ItemIcon.view(b)
	local empty = Skin.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 11,
		TextTransparency = 0.5,
		TextColor3 = Skin.Colors.Cream,
		Text = "vazio",
	})
	empty.Parent = b
	slotUi[slot] = { view = view, frame = b :: any, stroke = stroke, empty = empty }
	b.Activated:Connect(function()
		if decode(A.Equipment)[slot] then
			Remotes.event(Keys.Remotes.EquipItem.Name):FireServer("", slot)
		end
	end)
	hover(b, function()
		local id = decode(A.Equipment)[slot]
		return if id then describe(id) .. "\n<i>Clique para tirar</i>" else ItemConfig.SlotLabels[slot]
	end)
end

-- Cópia do personagem dentro do círculo (refeita quando o equipamento muda)
local function refreshAvatar()
	avatar:ClearAllChildren()
	local character = player.Character
	if not character then
		return
	end
	character.Archivable = true
	local copy = character:Clone()
	if not copy then
		return
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	local world = Instance.new("WorldModel")
	world.Parent = avatar
	copy:PivotTo(CFrame.identity)
	copy.Parent = world
	local box, size = copy:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local dist = (size.Y / 2) / math.tan(math.rad(15)) * 1.5
	camera.CFrame = CFrame.lookAt(box.Position + Vector3.new(dist * 0.25, -0.2, -dist), box.Position)
	camera.Parent = avatar
	avatar.CurrentCamera = camera
end

local function refreshEquipment()
	local equipped = decode(A.Equipment)
	for slot, ui in slotUi do
		local id = equipped[slot]
		local def = if id then ItemConfig.Items[id] else nil
		ItemIcon.show(ui.view, if def then id else "", 1)
		ui.empty.Visible = def == nil
		local color = if def then rarityColor(def) else nil
		ui.frame.BackgroundColor3 = if color then Color3.fromRGB(26, 24, 26):Lerp(color, 0.28) else Color3.fromRGB(26, 24, 26)
		ui.stroke.Color = if color then color:Lerp(Color3.new(0, 0, 0), 0.25) else Color3.fromRGB(90, 80, 70)
	end
end

local function refreshStats()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local weapon = ItemConfig.Items[player:GetAttribute(A.MainHand) or ""]
	statText.Vida.Text = if humanoid then `Vida: {math.floor(humanoid.Health)} / {math.floor(humanoid.MaxHealth)}` else "Vida: —"
	statText.Armadura.Text = `Armadura: {player:GetAttribute(A.Defense) or 0}`
	statText.Dano.Text = `Dano: {if weapon and weapon.BaseDamage then weapon.BaseDamage else ItemConfig.UnarmedDamage}`
	statText.Vigor.Text = `Vigor: {player:GetAttribute(A.StatPrefix .. "Vigor") or 0}`
	statText.Velocidade.Text = `Velocidade: {if humanoid then math.floor(humanoid.WalkSpeed) else 16}`
	coinText.Text = tostring(player:GetAttribute(A.Coroas) or 0)
end

---------------------------------------------------------------- arsenal e mochila

local function clearGrid(grid: ScrollingFrame)
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local SLOT_RANK: { [string]: number } = {}
for i, slot in ItemConfig.SlotOrder do
	SLOT_RANK[slot] = i
end
local RARITY_RANK = { Comum = 1, Incomum = 2, Raro = 3, Epico = 4, Lendario = 5 }

local function refreshArsenal()
	clearGrid(arsenalGrid)
	local equipped = decode(A.Equipment)
	local worn: { [string]: number } = {}
	for _, id in equipped do
		worn[id] = (worn[id] or 0) + 1
	end
	local ids = {}
	for id, n in decode(A.Arsenal) do
		if ItemConfig.Items[id] and n > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local da, db = ItemConfig.Items[a], ItemConfig.Items[b]
		local wa = if da.Slot == "MainHand" or da.Slot == "OffHand" then 0 else 1
		local wb = if db.Slot == "MainHand" or db.Slot == "OffHand" then 0 else 1
		if wa ~= wb then
			return wa < wb
		end
		if SLOT_RANK[da.Slot] ~= SLOT_RANK[db.Slot] then
			return (SLOT_RANK[da.Slot] or 99) < (SLOT_RANK[db.Slot] or 99)
		end
		return (RARITY_RANK[da.Rarity] or 0) < (RARITY_RANK[db.Rarity] or 0)
	end)
	for i, id in ids do
		local def = ItemConfig.Items[id]
		local b = tile(arsenalGrid, CELL, rarityColor(def), i)
		ItemIcon.show(ItemIcon.view(b), id, 1)
		if worn[id] then
			Skin.text({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -3, 0, 1),
				Size = UDim2.fromOffset(16, 16),
				TextXAlignment = Enum.TextXAlignment.Right,
				FontFace = Skin.BodyBold,
				TextSize = 13,
				TextColor3 = Skin.Colors.Gold,
				Text = "E",
				ZIndex = 2,
			}, true).Parent = b
		end
		b.Activated:Connect(function()
			Remotes.event(Keys.Remotes.EquipItem.Name):FireServer(id)
		end)
		hover(b, function()
			return describe(id) .. (if worn[id] then "\n<i>Equipado</i>" else "\n<i>Clique para equipar</i>")
		end)
	end
end

-- Ícone de um item da mochila: runas/fragmentos usam o ícone da magia, essências o do elemento
local function generalIcon(parent: Instance, itemId: string)
	local kind, rest = string.match(itemId, "^(%a+)_(.+)$")
	local icon = if kind == "Runa" or kind == "Fragmento" then "S_" .. rest elseif kind == "Essencia" then "E_" .. rest else nil
	if icon and Skin.iconRect(icon) then
		Skin.icon(icon, { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 4) }).Parent = parent
		return
	end
	local mat = RuneConfig.Materials[itemId]
	local gem = Instance.new("Frame")
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.Position = UDim2.fromScale(0.5, 0.45)
	gem.Size = UDim2.fromOffset(26, 26)
	gem.Rotation = 45
	gem.BackgroundColor3 = if mat then mat.Color else Color3.fromRGB(150, 150, 150)
	gem.BorderSizePixel = 0
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(20, 16, 14)
	s.Thickness = 2
	s.Parent = gem
	gem.Parent = parent
end

local function refreshGeneral()
	clearGrid(generalGrid)
	local inv = SpellState.inventory()
	local ids = {}
	for id, n in inv do
		if n > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return RuneConfig.itemName(a) < RuneConfig.itemName(b)
	end)
	for i, id in ids do
		local b = tile(generalGrid, CELL, nil, i)
		generalIcon(b, id)
		Skin.text({
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -4, 1, -2),
			Size = UDim2.fromOffset(50, 16),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = Skin.BodyBold,
			TextSize = 13,
			Text = `x{inv[id]}`,
			ZIndex = 2,
		}, true).Parent = b
		hover(b, function()
			return `<b>{RuneConfig.itemName(id)}</b>\nQuantidade: {inv[id]}`
		end)
	end
	if #ids == 0 then
		Skin.text({ Size = UDim2.new(1, 0, 0, 30), TextColor3 = Skin.Colors.GoldDim, Text = "A mochila está vazia." }).Parent = generalGrid
	end
end

local function grid(parent: Instance, y: number, height: number): ScrollingFrame
	local sf = Instance.new("ScrollingFrame")
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Position = UDim2.fromOffset(14, y)
	sf.Size = UDim2.new(1, -24, 0, height)
	sf.ScrollBarThickness = 6
	sf.ScrollBarImageColor3 = LINE
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CELL, CELL)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = sf
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingLeft = UDim.new(0, 3)
	pad.Parent = sf
	sf.Parent = parent
	return sf
end

---------------------------------------------------------------- abrir / fechar

local function refresh()
	if root and root.Visible then
		refreshEquipment()
		refreshArsenal()
		refreshGeneral()
		refreshStats()
		refreshAvatar()
	end
end

function InventoryMenu.isOpen(): boolean
	return root ~= nil and root.Visible
end

function InventoryMenu.open()
	if root then
		root.Visible = true
		refresh()
	end
end

function InventoryMenu.close()
	if root then
		root.Visible = false
		showTip(nil)
	end
end

function InventoryMenu.toggle()
	if InventoryMenu.isOpen() then
		InventoryMenu.close()
	else
		InventoryMenu.open()
	end
end

function InventoryMenu.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Inventario"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.Name = "Inventario"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.52)
	frame.Size = UDim2.fromOffset(W, H)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.ZIndex = 20
	frame.Parent = screen
	root = frame
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local function fit()
		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.min(1, (view.X - 20) / W, (view.Y - 60) / (H + 60))
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	-- madeira escura + moldura, como o Grimório
	local back = Instance.new("Frame")
	back.Name = "Fundo"
	back.Position = UDim2.fromOffset(18, 18)
	back.Size = UDim2.new(1, -36, 1, -36)
	back.BackgroundColor3 = WOOD
	back.BorderSizePixel = 0
	back.Parent = frame
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(96, 70, 48), Color3.fromRGB(34, 24, 18))
	grad.Rotation = 90
	grad.Parent = back
	Skin.image("Moldura", { Size = UDim2.fromScale(1, 1), ZIndex = 3 }, 0.62).Parent = frame

	local banner = Skin.image("Faixa", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(460, 130),
		ZIndex = 5,
	})
	banner.Parent = frame
	Skin.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 30,
		TextColor3 = Skin.Colors.Gold,
		Text = "INVENTÁRIO",
		ZIndex = 6,
	}, true).Parent = banner
	local close = Skin.button("Fechar", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -30, 0, 30),
		Size = UDim2.fromOffset(46, 46),
		ZIndex = 6,
	})
	close.Parent = frame
	close.Activated:Connect(InventoryMenu.close)

	-- Coroas de Prata (canto de cima)
	local coins = panel(frame, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -74, 0, 40),
		Size = UDim2.fromOffset(150, 30),
		BackgroundColor3 = Color3.fromRGB(20, 16, 14),
		ZIndex = 5,
	})
	local coin = Instance.new("Frame")
	coin.AnchorPoint = Vector2.new(1, 0.5)
	coin.Position = UDim2.new(1, -8, 0.5, 0)
	coin.Size = UDim2.fromOffset(18, 18)
	coin.BackgroundColor3 = Color3.fromRGB(205, 210, 220)
	coin.ZIndex = 6
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = coin
	coin.Parent = coins
	coinText = Skin.text({
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -40, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		FontFace = Skin.BodyBold,
		TextSize = 17,
		Text = "0",
		ZIndex = 6,
	}, true)
	coinText.Parent = coins

	-- EQUIPAMENTO
	local equip = panel(frame, { Name = "Equipamento", Position = UDim2.fromOffset(44, 84), Size = UDim2.fromOffset(500, H - 124), ZIndex = 4 })
	heading(equip, 8, "EQUIPAMENTO")
	local circle = Instance.new("Frame")
	circle.Name = "Circulo"
	circle.AnchorPoint = Vector2.new(0.5, 0)
	circle.Position = UDim2.new(0.5, 0, 0, 50)
	circle.Size = UDim2.fromOffset(280, 280)
	circle.BackgroundColor3 = Color3.fromRGB(22, 26, 30)
	circle.ZIndex = 4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(1, 0)
	cr.Parent = circle
	local ring = Instance.new("UIStroke")
	ring.Color = Color3.fromRGB(88, 84, 82)
	ring.Thickness = 10
	ring.Parent = circle
	local glow = Instance.new("UIGradient")
	glow.Color = ColorSequence.new(Color3.fromRGB(70, 90, 100), Color3.fromRGB(20, 22, 26))
	glow.Rotation = 90
	glow.Parent = circle
	circle.Parent = equip
	avatar = Instance.new("ViewportFrame")
	avatar.Name = "Boneco"
	avatar.AnchorPoint = Vector2.new(0.5, 0)
	avatar.Position = UDim2.new(0.5, 0, 0, 40)
	avatar.Size = UDim2.fromOffset(300, 330)
	avatar.BackgroundTransparency = 1
	avatar.Ambient = Color3.fromRGB(150, 150, 160)
	avatar.LightColor = Color3.fromRGB(255, 240, 220)
	avatar.LightDirection = Vector3.new(-1, -1, 1)
	avatar.ZIndex = 5
	avatar.Parent = equip
	local left = { "Head", "Chest", "Legs", "Feet", "Cape" }
	local right = { "MainHand", "OffHand", "Amulet", "Ring", "Hands" }
	for i, slot in left do
		buildSlot(equip, slot, 18, 46 + (i - 1) * 96)
	end
	for i, slot in right do
		buildSlot(equip, slot, 500 - 18 - SLOT, 46 + (i - 1) * 96)
	end

	-- ATRIBUTOS (pergaminho)
	local sheet = Skin.image("Pergaminho", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(300, 128),
		ZIndex = 6,
	}, 0.4)
	sheet.Parent = equip
	Skin.text({
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 17,
		Text = "◇ ATRIBUTOS ◇",
		ZIndex = 7,
	}).Parent = sheet
	local stats = { { "Vida", 0, 0 }, { "Armadura", 0, 1 }, { "Dano", 0, 2 }, { "Vigor", 1, 0 }, { "Velocidade", 1, 1 } }
	for _, st in stats do
		local label = Skin.text({
			Position = UDim2.fromOffset(22 + (st[2] :: number) * 140, 36 + (st[3] :: number) * 26),
			Size = UDim2.fromOffset(140, 22),
			TextSize = 14,
			FontFace = Skin.BodyBold,
			Text = st[1] :: string,
			ZIndex = 7,
		})
		label.Parent = sheet
		statText[st[1] :: string] = label
	end

	-- ARSENAL e ITENS GERAIS
	local rx = 44 + 500 + 16
	local rw = W - rx - 44
	local arsenal = panel(frame, { Name = "Arsenal", Position = UDim2.fromOffset(rx, 84), Size = UDim2.fromOffset(rw, 250), ZIndex = 4 })
	heading(arsenal, 6, "ARSENAL", "Armas & Armaduras")
	arsenalGrid = grid(arsenal, 58, 184)
	arsenalGrid.ZIndex = 4
	local general = panel(frame, { Name = "ItensGerais", Position = UDim2.fromOffset(rx, 84 + 250 + 14), Size = UDim2.fromOffset(rw, H - 124 - 264), ZIndex = 4 })
	heading(general, 6, "ITENS GERAIS", "Mochila & Materiais")
	generalGrid = grid(general, 58, H - 124 - 264 - 66)

	tooltip = Skin.text({
		Name = "Dica",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 44, 1, -8),
		Size = UDim2.fromOffset(500, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Color3.fromRGB(16, 13, 14),
		RichText = true,
		TextWrapped = true,
		TextSize = 14,
		Visible = false,
		ZIndex = 30,
	}, true)
	tooltip.Parent = frame
	local tp = Instance.new("UIPadding")
	tp.PaddingLeft = UDim.new(0, 8)
	tp.PaddingTop = UDim.new(0, 6)
	tp.PaddingBottom = UDim.new(0, 6)
	tp.Parent = tooltip

	-- dica embaixo do painel, fora do quadro
	tooltip.Position = UDim2.new(0, 44, 1, 40)
	tooltip.AnchorPoint = Vector2.new(0, 0)

	for _, attr in { A.Arsenal, A.Equipment, A.Defense, A.Coroas, A.Inventory, A.MainHand } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if root and root.Visible then
				task.defer(refresh)
			end
		end)
	end
end

return InventoryMenu
