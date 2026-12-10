--!strict
-- Hotbar — 4 magias de combate (teclas 1–4) + 2 de suporte (5–6), com cor do elemento, recarga
-- visível, aviso de mana insuficiente e o slot piscando quando a magia não sai.
-- No celular, tocar no slot lança a magia (HUD.Actions.CastSlot).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local Theme = require(script.Parent.Theme)

local player = Players.LocalPlayer
local A = Keys.Attr

local Hotbar = {}

-- Chamado ao tocar num slot (o InputController liga ao SpellController)
Hotbar.OnSlot = nil :: ((kind: string, slot: number) -> ())?

type Slot = {
	kind: string,
	index: number,
	frame: TextButton,
	icon: Frame,
	name: TextLabel,
	cooldown: Frame,
	cdText: TextLabel,
	stroke: UIStroke,
	id: string,
}

local slots: { Slot } = {}

local function shortName(name: string): string
	-- "Bola de Fogo Simples" → "Bola de Fogo"; nomes curtos ficam inteiros
	local words = string.split(name, " ")
	if #words <= 2 then
		return name
	end
	return words[1] .. " " .. words[2] .. " " .. words[3]
end

local function makeSlot(parent: Instance, kind: string, index: number, key: number, order: number): Slot
	local frame = Instance.new("TextButton")
	frame.Name = kind .. index
	frame.Text = ""
	frame.AutoButtonColor = false
	frame.Size = UDim2.fromOffset(56, 56)
	frame.LayoutOrder = order
	frame.BackgroundColor3 = Theme.Colors.Panel
	frame.BackgroundTransparency = Theme.PanelTransparency
	frame.BorderSizePixel = 0
	Theme.corner(frame, 8)
	local stroke = Instance.new("UIStroke")
	stroke.Color = if kind == "Support" then Theme.Colors.AuroraA else Theme.Colors.Gold
	stroke.Thickness = 1
	stroke.Transparency = 0.2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	frame.Parent = parent

	local icon = Instance.new("Frame")
	icon.Name = "Icone"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.42)
	icon.Size = UDim2.fromOffset(26, 26)
	icon.BorderSizePixel = 0
	icon.Rotation = 45
	icon.Visible = false
	Theme.corner(icon, 4)
	icon.Parent = frame

	local name = Theme.label({
		Name = "Nome",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(1, -4, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextScaled = true,
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.Text,
	})
	name.Parent = frame

	Theme.label({
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromOffset(4, 2),
		TextSize = 11,
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.TextDim,
		Text = tostring(key),
		ZIndex = 3,
	}).Parent = frame

	local cooldown = Instance.new("Frame")
	cooldown.Name = "Recarga"
	cooldown.AnchorPoint = Vector2.new(0, 1)
	cooldown.Position = UDim2.fromScale(0, 1)
	cooldown.Size = UDim2.fromScale(1, 0)
	cooldown.BackgroundColor3 = Color3.new(0, 0, 0)
	cooldown.BackgroundTransparency = 0.35
	cooldown.BorderSizePixel = 0
	cooldown.ZIndex = 2
	Theme.corner(cooldown, 8)
	cooldown.Parent = frame

	local cdText = Theme.label({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 18,
		ZIndex = 3,
		Text = "",
	})
	cdText.Parent = frame

	local slot: Slot = { kind = kind, index = index, frame = frame, icon = icon, name = name, cooldown = cooldown, cdText = cdText, stroke = stroke, id = "" }
	frame.Activated:Connect(function()
		if Hotbar.OnSlot then
			Hotbar.OnSlot(kind, index)
		end
	end)
	return slot
end

local function refresh()
	local bars = { Combat = SpellState.hotbar("Combat"), Support = SpellState.hotbar("Support") }
	for _, slot in slots do
		local id = bars[slot.kind][slot.index] or ""
		slot.id = id
		local spell, support = SpellMath.find(id)
		local def: any = spell or support
		if def then
			slot.icon.Visible = true
			slot.icon.BackgroundColor3 = def.Color
			local element = ElementConfig.Elements[def.Element]
			slot.frame.BackgroundColor3 = if element then element.Color:Lerp(Theme.Colors.Panel, 0.75) else Theme.Colors.Panel
			slot.name.Text = shortName(def.Name)
			slot.name.TextTransparency = if SpellState.usable(id) then 0 else 0.5
		else
			slot.icon.Visible = false
			slot.frame.BackgroundColor3 = Theme.Colors.Panel
			slot.name.Text = ""
		end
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
		slot.cdText.TextColor3 = Theme.Colors.Text
		slot.icon.BackgroundTransparency = if m < manaCost(slot.id) then 0.65 else 0
	end
end

local function flash(kind: string, index: number)
	for _, slot in slots do
		if slot.kind == kind and slot.index == index then
			slot.stroke.Color = Theme.Colors.Bad
			slot.stroke.Thickness = 3
			local goal = { Thickness = 1, Color = if kind == "Support" then Theme.Colors.AuroraA else Theme.Colors.Gold }
			TweenService:Create(slot.stroke, TweenInfo.new(0.45), goal):Play()
		end
	end
end

function Hotbar.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Hotbar"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.Parent = player:WaitForChild("PlayerGui")

	local bar = Instance.new("Frame")
	bar.Name = "Slots"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -12)
	bar.Size = UDim2.fromOffset(6 * 62 + 16, 56)
	bar.BackgroundTransparency = 1
	bar.Parent = screen
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	for i = 1, 4 do
		table.insert(slots, makeSlot(bar, "Combat", i, i, i))
	end
	local gap = Instance.new("Frame")
	gap.Size = UDim2.fromOffset(10, 56)
	gap.BackgroundTransparency = 1
	gap.LayoutOrder = 5
	gap.Parent = bar
	for i = 1, 2 do
		table.insert(slots, makeSlot(bar, "Support", i, 4 + i, 5 + i))
	end

	refresh()
	SpellState.Changed:Connect(refresh)
	SpellState.Failed:Connect(flash)
	RunService.RenderStepped:Connect(update)
end

return Hotbar
