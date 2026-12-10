--!strict
-- GrimoireRow — uma linha do Grimório: nome, tier/rank exigido, números (mana, recarga, poder),
-- situação (bloqueada, rank insuficiente, na hotbar) e os botões para colocar num slot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Notifications = require(script.Parent.Notifications)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local Theme = require(script.Parent.Theme)

local GrimoireRow = {}

local function fmt(n: number): string
	return (string.format("%g", n):gsub("%.", ","))
end

-- def = magia de combate ou de suporte; kind = "Combat"/"Support"
-- onAssign(kind, slot, id) é chamado ao clicar num botão de slot
function GrimoireRow.build(parent: Instance, def: any, kind: string, order: number, onAssign: (string, number, string) -> ()): Frame
	local row = Theme.panel({
		Name = def.Id,
		Size = UDim2.new(1, -8, 0, 64),
		LayoutOrder = order,
		BackgroundColor3 = Theme.Colors.PanelLight,
	})
	row.Parent = parent

	local swatch = Instance.new("Frame")
	swatch.Size = UDim2.fromOffset(18, 18)
	swatch.Position = UDim2.fromOffset(12, 23)
	swatch.Rotation = 45
	swatch.BackgroundColor3 = def.Color
	swatch.BorderSizePixel = 0
	Theme.corner(swatch, 3)
	swatch.Parent = row

	local rank = ElementConfig.Ranks[def.MinRank]
	local tierText = if kind == "Combat" then `T{def.Tier} · ` else "Suporte · "
	Theme.label({
		Position = UDim2.fromOffset(40, 6),
		Size = UDim2.new(1, -220, 0, 20),
		Font = Theme.FontBold,
		TextSize = 15,
		Text = def.Name,
	}).Parent = row
	Theme.label({
		Position = UDim2.fromOffset(40, 26),
		Size = UDim2.new(1, -220, 0, 16),
		TextSize = 12,
		RichText = true,
		TextColor3 = Theme.Colors.TextDim,
		Text = `{tierText}<font color="#{rank.Color:ToHex()}">{rank.Icon} {rank.Name}</font> · ` .. (if kind == "Combat"
			then `Mana {SpellMath.combatMana(def)} · Recarga {fmt(SpellMath.cooldown(def))} s · Poder {SpellConfig.Tiers[def.Tier].Power}`
			else `Mana {def.Mana} · Recarga {fmt(def.Cooldown)} s`),
	}).Parent = row
	Theme.label({
		Position = UDim2.fromOffset(40, 43),
		Size = UDim2.new(1, -220, 0, 16),
		TextSize = 12,
		TextColor3 = Theme.Colors.TextDim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = def.Description,
	}).Parent = row

	-- Situação + botões de slot à direita
	local status = Theme.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 6),
		Size = UDim2.fromOffset(170, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 12,
		Font = Theme.FontBold,
	})
	status.Parent = row

	local unlocked = SpellState.isUnlocked(def.Id)
	local usable = SpellState.usable(def.Id)
	local slotIndex = table.find(SpellState.hotbar(kind), def.Id)
	if not unlocked then
		row.BackgroundTransparency = 0.45
		if (SpellState.inventory()["Runa_" .. def.Id] or 0) > 0 then
			-- runa encontrada: inscreve aqui mesmo
			status.Text = "Você tem a runa!"
			status.TextColor3 = Theme.Colors.Good
			local b = Theme.button({
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -10, 1, -8),
				Size = UDim2.fromOffset(110, 26),
				Text = "Inscrever",
				TextColor3 = Theme.Colors.Gold,
			})
			b.Parent = row
			b.Activated:Connect(function()
				local ok, msg = Remotes.func(Keys.Remotes.InscribeRune.Name):InvokeServer(def.Id)
				if not ok and type(msg) == "string" then
					Notifications.show(msg, "bad")
				end
			end)
		elseif not RuneConfig.recipe(def.Id) then
			status.Text = "Runa: masmorras/bibliotecas"
			status.TextColor3 = Theme.Colors.Bad
		elseif SpellState.seen(def.Id) then
			status.Text = "Runa vista: fabrique na Mesa"
			status.TextColor3 = Theme.Colors.Gold
		else
			status.Text = "Runa desconhecida"
			status.TextColor3 = Theme.Colors.Bad
		end
	elseif not usable then
		status.Text = `Precisa de {rank.Name}`
		status.TextColor3 = Theme.Colors.Bad
	elseif slotIndex then
		status.Text = `Na hotbar (tecla {if kind == "Combat" then slotIndex else 4 + slotIndex})`
		status.TextColor3 = Theme.Colors.Good
	else
		status.Text = "Colocar na tecla:"
		status.TextColor3 = Theme.Colors.TextDim
	end

	if usable then
		local count = if kind == "Combat" then 4 else 2
		for i = 1, count do
			local key = if kind == "Combat" then i else 4 + i
			local b = Theme.button({
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -10 - (count - i) * 34, 1, -8),
				Size = UDim2.fromOffset(30, 26),
				Text = tostring(key),
				TextColor3 = if slotIndex == i then Theme.Colors.Good else Theme.Colors.Gold,
			})
			b.Parent = row
			b.Activated:Connect(function()
				onAssign(kind, i, def.Id)
			end)
		end
	end
	return row
end

return GrimoireRow
