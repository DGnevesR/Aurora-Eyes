--!strict
-- Hotbar — "Inventário": faixa ornamentada + 5 slots quadrados de bronze com a tecla embaixo:
--   Arma e Escudo (o item equipado num ViewportFrame; apagado quando guardado nas costas),
--   Magia 1 e Magia 2 (combate) e Magia de suporte (ícone pintado do atlas UI/Skin).
-- As teclas são as escolhidas nas Configurações (Controllers/Keybinds). Recarga visível, aviso de
-- mana insuficiente e o slot piscando quando a magia não sai.
-- No celular, tocar no slot faz a mesma coisa que a tecla (Hotbar.OnSlot → InputController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local Keybinds = require(script.Parent.Parent.Controllers.Keybinds)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local HUD = require(script.Parent.HUD)
local Skin = require(script.Parent.Skin)
local ItemIcon = require(script.Parent.ItemIcon)

local player = Players.LocalPlayer
local A = Keys.Attr

local Hotbar = {}

local SLOT = 66 -- lado do slot
local GAP = 6
local NORMAL = Color3.new(1, 1, 1)

-- Chamado ao tocar num slot (o InputController liga ao SpellController / ToggleEquip)
-- kind: "Weapon" | "Shield" | "Combat" | "Support"
Hotbar.OnSlot = nil :: ((kind: string, slot: number) -> ())?

type Slot = {
	kind: string,
	index: number,
	action: string, -- ação do KeybindConfig ("Weapon", "Spell1"...)
	frame: ImageButton,
	icon: ImageLabel,
	view: ViewportFrame?,
	cooldown: Frame,
	cdText: TextLabel,
	keyText: TextLabel,
	id: string,
}

local slots: { Slot } = {}

local function makeSlot(parent: Instance, kind: string, index: number, action: string, order: number): Slot
	local holder = Instance.new("Frame")
	holder.Name = action
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(SLOT, SLOT + 18)
	holder.LayoutOrder = order
	holder.Parent = parent

	-- ícone (ou item 3D) por baixo, moldura de bronze por cima
	local icon = Skin.icon("", {
		Name = "Icone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(SLOT / 2, SLOT / 2),
		Size = UDim2.fromOffset(SLOT - 16, SLOT - 16),
		BackgroundColor3 = Color3.fromRGB(18, 14, 16),
		BackgroundTransparency = 0.15,
	})
	icon.Parent = holder

	local view: ViewportFrame? = nil
	if kind == "Weapon" or kind == "Shield" then
		view = ItemIcon.view(icon)
		-- slot vazio: o nome do que vai ali, bem apagado
		Skin.text({
			Name = "Vazio",
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = Skin.BodyBold,
			TextSize = 11,
			TextTransparency = 0.45,
			Text = if kind == "Weapon" then "Arma" else "Escudo",
		}, true).Parent = icon
	end

	local cooldown = Instance.new("Frame")
	cooldown.Name = "Recarga"
	cooldown.AnchorPoint = Vector2.new(0, 1)
	cooldown.Position = UDim2.new(0, 0, 1, 0)
	cooldown.Size = UDim2.fromScale(1, 0)
	cooldown.BackgroundColor3 = Color3.new(0, 0, 0)
	cooldown.BackgroundTransparency = 0.35
	cooldown.BorderSizePixel = 0
	cooldown.ZIndex = 2
	cooldown.Parent = icon
	local frame = Skin.button("Slot", { Size = UDim2.fromOffset(SLOT, SLOT), ZIndex = 3 })
	frame.Parent = holder
	local cdText = Skin.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 20,
		ZIndex = 4,
		Text = "",
	}, true)
	cdText.Parent = frame
	local keyText = Skin.text({
		Name = "Tecla",
		Position = UDim2.fromOffset(0, SLOT),
		Size = UDim2.new(1, 0, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.BodyBold,
		TextSize = 13,
		TextColor3 = if kind == "Support" then Color3.fromRGB(150, 235, 200)
			elseif kind == "Combat" then Skin.Colors.Gold
			else Skin.Colors.Cream,
		Text = "",
	}, true)
	keyText.Parent = holder

	local slot: Slot = {
		kind = kind,
		index = index,
		action = action,
		frame = frame,
		icon = icon,
		view = view,
		cooldown = cooldown,
		cdText = cdText,
		keyText = keyText,
		id = "",
	}
	frame.Activated:Connect(function()
		if Hotbar.OnSlot then
			Hotbar.OnSlot(kind, index)
		end
	end)
	return slot
end

local function showItem(view: ViewportFrame, itemId: string)
	ItemIcon.show(view, itemId)
end

local function refreshKeys()
	for _, slot in slots do
		slot.keyText.Text = `[{Keybinds.label(slot.action)}]`
	end
end

local function refreshEquipment()
	for _, slot in slots do
		local view = slot.view
		if not view then
			continue
		end
		local equipped = player:GetAttribute(if slot.kind == "Weapon" then A.EquippedMain else A.EquippedOff)
		local held = player:GetAttribute(if slot.kind == "Weapon" then A.MainHand else A.OffHand)
		local id = if type(equipped) == "string" then equipped else ""
		if id ~= slot.id then
			slot.id = id
			showItem(view, id)
		end
		local empty = slot.icon:FindFirstChild("Vazio")
		if empty and empty:IsA("TextLabel") then
			empty.Visible = id == ""
		end
		-- guardado nas costas: item apagado
		local sheathed = id ~= "" and held ~= id
		view.ImageTransparency = if sheathed then 0.55 else 0
		view.ImageColor3 = if sheathed then Color3.fromRGB(120, 120, 130) else NORMAL
	end
end

local function refresh()
	local bars = { Combat = SpellState.hotbar("Combat"), Support = SpellState.hotbar("Support") }
	-- brilho do retrato do HUD com a cor do elemento da 1ª magia
	local first = SpellMath.find(bars.Combat[1] or "")
	local firstElement = first and ElementConfig.Elements[(first :: any).Element]
	if HUD.setEmblemColor and firstElement then
		HUD.setEmblemColor(firstElement.Color)
	end
	for _, slot in slots do
		local bar = (bars :: any)[slot.kind]
		if not bar then
			continue
		end
		local id = bar[slot.index] or ""
		slot.id = id
		Skin.setIcon(slot.icon, if id ~= "" then "S_" .. id else "")
		slot.icon.ImageTransparency = if id ~= "" and not SpellState.usable(id) then 0.6 else 0
	end
end

local function manaCost(id: string): number
	local items = {}
	for _, attr in { A.MainHand, A.OffHand } do
		local item = player:GetAttribute(attr)
		if type(item) == "string" and item ~= "" then
			table.insert(items, item)
		end
	end
	local reduction = SpellMath.itemBonus(items, "ManaCostReduction")
	local spell, support = SpellMath.find(id)
	if spell then
		return SpellMath.combatMana(spell, reduction)
	end
	return if support then SpellMath.manaCost(support.Mana, reduction) else 0
end

-- Recarga e mana a cada quadro (só nos slots de magia)
local function update()
	local mana = player:GetAttribute(A.Mana)
	local m = if type(mana) == "number" then mana else 0
	for _, slot in slots do
		if slot.view then
			continue
		end
		if slot.id == "" then
			slot.cooldown.Size = UDim2.fromScale(1, 0)
			slot.cdText.Text = ""
			continue
		end
		local left, fraction = SpellState.cooldown(slot.id)
		slot.cooldown.Size = UDim2.fromScale(1, fraction)
		slot.cdText.Text = if left > 0 then (if left >= 1 then tostring(math.ceil(left)) else string.format("%.1f", left)) else ""
		-- sem mana: ícone azulado e apagado
		slot.icon.ImageColor3 = if m < manaCost(slot.id) then Color3.fromRGB(110, 120, 170) else NORMAL
	end
end

local function flash(kind: string, index: number)
	for _, slot in slots do
		if slot.kind == kind and slot.index == index then
			slot.frame.ImageColor3 = Color3.fromRGB(255, 70, 50)
			TweenService:Create(slot.frame, TweenInfo.new(0.45), { ImageColor3 = NORMAL }):Play()
		end
	end
end

local function spacer(parent: Instance, order: number)
	local gap = Instance.new("Frame")
	gap.Size = UDim2.fromOffset(10, SLOT)
	gap.BackgroundTransparency = 1
	gap.LayoutOrder = order
	gap.Parent = parent
end

function Hotbar.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Hotbar"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.Parent = player:WaitForChild("PlayerGui")

	local nCombat, nSupport = GameConfig.Hotbar.Combat, GameConfig.Hotbar.Support
	local count = 2 + nCombat + nSupport
	local width = math.max(count * (SLOT + GAP) + 2 * 10 + 18, 320)
	local root = Instance.new("Frame")
	root.Name = "Inventario"
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.new(0.5, 0, 1, -6)
	root.Size = UDim2.fromOffset(width, SLOT + 18 + 40)
	root.BackgroundTransparency = 1
	root.Parent = screen
	-- telas estreitas: a barra encolhe para caber
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function fit()
		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize.X else 1280
		scale.Scale = math.min(1, (view - 20) / width)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	local banner = Skin.image("FaixaPequena", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(260, 44),
	})
	banner.Parent = root
	Skin.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 15,
		TextColor3 = Skin.Colors.Gold,
		Text = "INVENTÁRIO",
	}, true).Parent = banner

	local bar = Instance.new("Frame")
	bar.Name = "Slots"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 1)
	bar.Size = UDim2.new(1, 0, 0, SLOT + 18)
	bar.BackgroundTransparency = 1
	bar.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	table.insert(slots, makeSlot(bar, "Weapon", 1, "Weapon", nextOrder()))
	table.insert(slots, makeSlot(bar, "Shield", 1, "Shield", nextOrder()))
	spacer(bar, nextOrder())
	for i = 1, nCombat do
		table.insert(slots, makeSlot(bar, "Combat", i, `Spell{i}`, nextOrder()))
	end
	spacer(bar, nextOrder())
	for i = 1, nSupport do
		table.insert(slots, makeSlot(bar, "Support", i, `Support{i}`, nextOrder()))
	end

	refresh()
	refreshKeys()
	refreshEquipment()
	SpellState.Changed:Connect(refresh)
	SpellState.Failed:Connect(flash)
	Keybinds.Changed:Connect(refreshKeys)
	for _, attr in { A.EquippedMain, A.EquippedOff, A.MainHand, A.OffHand } do
		player:GetAttributeChangedSignal(attr):Connect(refreshEquipment)
	end
	RunService.RenderStepped:Connect(update)
end

return Hotbar
