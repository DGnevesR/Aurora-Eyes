--!strict
-- AttributeRow — uma linha da tela de atributos (nome, descrição, valor, botões − e +).
-- Os botões só mexem nos pontos pendentes; quem confirma é o AttributesMenu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local StatsMath = require(ReplicatedStorage.Shared.StatsMath)
local Theme = require(script.Parent.Theme)
local Notifications = require(script.Parent.Notifications)
local State = require(script.Parent.AttributesState)

local pending = State.pending
local currentAttrs = State.currentAttrs
local pendingTotal = State.pendingTotal
local xp = State.xp
local atAltar = State.atAltar

local function pathColor(path: string): Color3
	if path == "Corpo" then
		return Theme.Colors.Corpo
	elseif path == "Arcano" then
		return Theme.Colors.Arcano
	end
	return Theme.Colors.TextDim
end

local function build(parent: Instance, order: number, name: string, onChange: () -> ()): () -> ()
	local def = StatsConfig.Attributes[name]
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundColor3 = Theme.Colors.PanelLight
	row.BackgroundTransparency = 0.4
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, 0, 0, 34)
	row.LayoutOrder = order
	row.Parent = parent
	Theme.corner(row, 4)

	local tag = Instance.new("Frame")
	tag.BackgroundColor3 = pathColor(def.Path)
	tag.BorderSizePixel = 0
	tag.Size = UDim2.new(0, 3, 1, -8)
	tag.Position = UDim2.fromOffset(4, 4)
	tag.Parent = row

	Theme.label({
		Position = UDim2.fromOffset(14, 2),
		Size = UDim2.new(0, 120, 0, 18),
		Font = Theme.FontBold,
		TextSize = 15,
		Text = def.DisplayName,
	}).Parent = row
	Theme.label({
		Position = UDim2.fromOffset(14, 18),
		Size = UDim2.new(1, -150, 0, 14),
		TextSize = 11,
		TextColor3 = Theme.Colors.TextDim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = def.Description,
	}).Parent = row

	local value = Theme.label({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -66, 0.5, 0),
		Size = UDim2.fromOffset(70, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Theme.FontBold,
		TextSize = 16,
		RichText = true,
	})
	value.Parent = row

	local minus = Theme.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.fromOffset(26, 26),
		Text = "−",
		TextSize = 18,
	})
	minus.Parent = row
	local plus = Theme.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.fromOffset(26, 26),
		Text = "+",
		TextSize = 18,
	})
	plus.Parent = row

	minus.Activated:Connect(function()
		if (pending[name] or 0) > 0 then
			pending[name] -= 1
			if pending[name] == 0 then
				pending[name] = nil
			end
			onChange()
		end
	end)
	plus.Activated:Connect(function()
		if not atAltar() then
			Notifications.show("Medite num Altar para gastar XP.", "warn")
			return
		end
		local attrs = currentAttrs()
		local total = pendingTotal()
		if attrs[name] + (pending[name] or 0) >= StatsConfig.MaxAttributeValue or total >= StatsConfig.MaxPointsPerRequest then
			return
		end
		local cost = StatsMath.costForPoints(StatsMath.level(attrs), total + 1)
		if cost > xp() then
			Notifications.show("XP insuficiente.", "warn")
			return
		end
		pending[name] = (pending[name] or 0) + 1
		onChange()
	end)

	return function()
		local current = currentAttrs()[name]
		local add = pending[name] or 0
		value.Text = if add > 0 then `{current} <font color="#78E68C">+{add}</font>` else tostring(current)
		plus.Visible = atAltar()
		minus.Visible = atAltar()
	end
end

return build
