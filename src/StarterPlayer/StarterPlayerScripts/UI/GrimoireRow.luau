--!strict
-- GrimoireRow — cartão de uma magia no pergaminho do Grimório: ícone, nome, tier/rank/mana/recarga/
-- poder, descrição, etiqueta da situação (equipada, bloqueada, rank insuficiente) e as teclas da hotbar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local SpellState = require(script.Parent.Parent.Controllers.SpellState)
local Notifications = require(script.Parent.Notifications)
local Skin = require(script.Parent.Skin)
local Keybinds = require(script.Parent.Parent.Controllers.Keybinds)

local GrimoireRow = {}

local CARD_H = 112
local KEY = 28 -- lado do botão de tecla

-- Tecla de um slot (a que o jogador escolheu nas Configurações)
local function keyOf(kind: string, i: number): string
	return Keybinds.label(if kind == "Combat" then `Spell{i}` else `Support{i}`)
end

local function fmt(n: number): string
	return (string.format("%g", n):gsub("%.", ","))
end

local function tag(parent: Instance, text: string, color: Color3): TextLabel
	local l = Skin.text({
		Name = "Etiqueta",
		Position = UDim2.fromOffset(96, CARD_H - 34),
		Size = UDim2.fromOffset(280, 20),
		FontFace = Skin.BodyBold,
		TextSize = 13,
		TextColor3 = color,
		Text = `[{text}]`,
	})
	l.Parent = parent
	return l
end

-- def = magia de combate ou de suporte; kind = "Combat"/"Support"
-- onAssign(kind, slot, id) é chamado ao clicar num botão de tecla
function GrimoireRow.build(parent: Instance, def: any, kind: string, order: number, onAssign: (string, number, string) -> ()): ImageLabel
	local card = Skin.image("Cartao", { Name = def.Id, Size = UDim2.new(1, -12, 0, CARD_H), LayoutOrder = order }, 0.6)
	card.Parent = parent

	local unlocked = SpellState.isUnlocked(def.Id)
	local usable = SpellState.usable(def.Id)

	-- ícone num quadro escuro
	local iconFrame = Instance.new("Frame")
	iconFrame.Name = "Quadro"
	iconFrame.Position = UDim2.fromOffset(14, 14)
	iconFrame.Size = UDim2.fromOffset(72, 72)
	iconFrame.BackgroundColor3 = Color3.fromRGB(30, 22, 16)
	iconFrame.BorderSizePixel = 0
	iconFrame.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = Skin.Colors.GoldDim
	stroke.Thickness = 2
	stroke.Parent = iconFrame
	local icon = Skin.icon("S_" .. def.Id, { Size = UDim2.fromScale(1, 1) })
	icon.ImageTransparency = if unlocked then 0 else 0.55
	icon.Parent = iconFrame

	local rank = ElementConfig.Ranks[def.MinRank]
	Skin.text({
		Position = UDim2.fromOffset(96, 10),
		Size = UDim2.new(1, -110, 0, 22),
		FontFace = Skin.Title,
		TextSize = 17,
		Text = def.Name,
	}).Parent = card
	local stats = if kind == "Combat"
		then `T{def.Tier} · {rank.Name} · Mana {SpellMath.combatMana(def)} · CD {fmt(SpellMath.cooldown(def))}s · Poder {SpellConfig.Tiers[def.Tier].Power}`
		else `Suporte · {rank.Name} · Mana {def.Mana} · CD {fmt(def.Cooldown)}s`
	Skin.text({
		Position = UDim2.fromOffset(96, 32),
		Size = UDim2.new(1, -110, 0, 16),
		FontFace = Skin.BodyBold,
		TextSize = 12,
		TextColor3 = Skin.Colors.InkDim,
		Text = stats,
	}).Parent = card
	Skin.text({
		Position = UDim2.fromOffset(96, 50),
		Size = UDim2.new(1, -110, 0, 26),
		TextSize = 12,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = def.Description,
	}).Parent = card

	local slotIndex = table.find(SpellState.hotbar(kind), def.Id)
	if not unlocked then
		if (SpellState.inventory()["Runa_" .. def.Id] or 0) > 0 then
			tag(card, "Você tem a runa!", Skin.Colors.Good)
			local b = Skin.button("Tecla", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -14, 1, -12),
				Size = UDim2.fromOffset(110, KEY),
			}, 0.6)
			b.Parent = card
			Skin.text({ Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Skin.BodyBold, Text = "Inscrever" }, true).Parent = b
			b.Activated:Connect(function()
				local ok, msg = Remotes.func(Keys.Remotes.InscribeRune.Name):InvokeServer(def.Id)
				if not ok and type(msg) == "string" then
					Notifications.show(msg, "bad")
				end
			end)
		elseif not RuneConfig.recipe(def.Id) then
			tag(card, "Bloqueado — Runa em masmorras/bibliotecas", Skin.Colors.Bad)
		elseif SpellState.seen(def.Id) then
			tag(card, "Bloqueado — Runa vista: fabrique na Mesa", Skin.Colors.Bad)
		else
			tag(card, "Bloqueado — Requer Runa", Skin.Colors.Bad)
		end
	elseif not usable then
		tag(card, `Bloqueado — Requer {rank.Name}`, Skin.Colors.Bad)
	elseif slotIndex then
		tag(card, `Equipado — Hotbar {keyOf(kind, slotIndex)}`, Skin.Colors.Good)
	end

	if usable then
		local count = if kind == "Combat" then GameConfig.Hotbar.Combat else GameConfig.Hotbar.Support
		for i = 1, count do
			local active = slotIndex == i
			local b = Skin.button(if active then "TeclaAtiva" else "Tecla", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -14 - (count - i) * (KEY + 3), 1, -12),
				Size = UDim2.fromOffset(KEY, KEY),
			}, 0.6)
			b.Parent = card
			Skin.text({
				Size = UDim2.fromScale(1, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = Skin.BodyBold,
				TextSize = 14,
				TextColor3 = if active then Color3.new(1, 1, 1) else Skin.Colors.Gold,
				Text = keyOf(kind, i),
			}, true).Parent = b
			b.Activated:Connect(function()
				onAssign(kind, i, def.Id)
			end)
		end
	end
	return card
end

return GrimoireRow
