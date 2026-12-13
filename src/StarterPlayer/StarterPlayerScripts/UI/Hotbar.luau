--!strict
-- Hotbar — "Inventário de Magia": faixa ornamentada + slots quadrados de bronze com o ícone pintado da
-- magia (atlas UI/Skin) e a tecla embaixo: 8 de combate (1–8) e 2 de suporte (9 e 0). Recarga visível,
-- aviso de mana insuficiente e o slot piscando quando a magia não sai.
-- No celular, tocar no slot lança a magia (HUD.Actions.CastSlot).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local HUD = require(script.Parent.HUD)
local Skin = require(script.Parent.Skin)

local player = Players.LocalPlayer
local A = Keys.Attr

local Hotbar = {}

local SLOT = 66 -- lado do slot
local GAP = 6
local NORMAL = Color3.new(1, 1, 1)

-- Chamado ao tocar num slot (o InputController liga ao SpellController)
Hotbar.OnSlot = nil :: ((kind: string, slot: number) -> ())?

type Slot = {
	kind: string,
	index: number,
	frame: ImageButton,
	icon: ImageLabel,
	cooldown: Frame,
	cdText: TextLabel,
	id: string,
}

local slots: { Slot } = {}

local function makeSlot(parent: Instance, kind: string, index: number, key: number, order: number): Slot
	local holder = Instance.new("Frame")
	holder.Name = kind .. index
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(SLOT, SLOT + 18)
	holder.LayoutOrder = order
	holder.Parent = parent

	-- ícone por baixo, moldura de bronze por cima
	local icon = Skin.icon("", {
		Name = "Icone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(SLOT / 2, SLOT / 2),
		Size = UDim2.fromOffset(SLOT - 16, SLOT - 16),
		BackgroundColor3 = Color3.fromRGB(18, 14, 16),
		BackgroundTransparency = 0.15,
	})
	icon.Parent = holder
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
	Skin.text({
		Name = "Tecla",
		Position = UDim2.fromOffset(0, SLOT),
		Size = UDim2.new(1, 0, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.BodyBold,
		TextSize = 13,
		TextColor3 = if kind == "Support" then Color3.fromRGB(150, 235, 200) else Skin.Colors.Gold,
		Text = `[{key % 10}]`, -- a 10ª tecla é o "0"
	}, true).Parent = holder

	local slot: Slot = { kind = kind, index = index, frame = frame, icon = icon, cooldown = cooldown, cdText = cdText, id = "" }
	frame.Activated:Connect(function()
		if Hotbar.OnSlot then
			Hotbar.OnSlot(kind, index)
		end
	end)
	return slot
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
		local id = bars[slot.kind][slot.index] or ""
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

-- Recarga e mana a cada quadro
local function update()
	local mana = player:GetAttribute(A.Mana)
	local m = if type(mana) == "number" then mana else 0
	for _, slot in slots do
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

function Hotbar.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Hotbar"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.Parent = player:WaitForChild("PlayerGui")

	local nCombat, nSupport = GameConfig.Hotbar.Combat, GameConfig.Hotbar.Support
	local width = (nCombat + nSupport) * (SLOT + GAP) + 18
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
		Size = UDim2.fromOffset(300, 44),
	})
	banner.Parent = root
	Skin.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 15,
		TextColor3 = Skin.Colors.Gold,
		Text = "INVENTÁRIO DE MAGIA",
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

	for i = 1, nCombat do
		table.insert(slots, makeSlot(bar, "Combat", i, i, i))
	end
	local gap = Instance.new("Frame")
	gap.Size = UDim2.fromOffset(10, SLOT)
	gap.BackgroundTransparency = 1
	gap.LayoutOrder = nCombat + 1
	gap.Parent = bar
	for i = 1, nSupport do
		table.insert(slots, makeSlot(bar, "Support", i, nCombat + i, nCombat + 1 + i))
	end

	refresh()
	SpellState.Changed:Connect(refresh)
	SpellState.Failed:Connect(flash)
	RunService.RenderStepped:Connect(update)
end

return Hotbar
