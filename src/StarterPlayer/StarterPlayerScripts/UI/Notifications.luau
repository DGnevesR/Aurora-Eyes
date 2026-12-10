--!strict
-- Notifications — avisos curtos no topo da tela (XP ganho, erros, confirmações).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Notifications = {}

local holder: Frame? = nil
local MAX_VISIBLE = 4
local DURATION = 2.6

local COLORS: { [string]: Color3 } = {
	xp = Theme.Colors.AuroraA,
	good = Theme.Colors.Good,
	warn = Theme.Colors.Bad,
	info = Theme.Colors.Text,
}

local function ensure(): Frame
	if holder then
		return holder
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "Notifications"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 20
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 12)
	frame.Size = UDim2.fromOffset(420, 200)
	frame.BackgroundTransparency = 1
	frame.Parent = screen
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	holder = frame
	return frame
end

local counter = 0

function Notifications.show(text: string, kind: string?)
	local frame = ensure()
	counter += 1

	local items = {}
	for _, child in frame:GetChildren() do
		if child:IsA("Frame") then
			table.insert(items, child)
		end
	end
	if #items >= MAX_VISIBLE then
		table.sort(items, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		items[1]:Destroy()
	end

	local toast = Theme.panel({
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = counter,
	})
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = toast
	local label = Theme.label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Font = Theme.FontBold,
		TextColor3 = COLORS[kind or "info"] or Theme.Colors.Text,
		Text = text,
	})
	label.Parent = toast
	toast.Parent = frame

	task.delay(DURATION, function()
		if toast.Parent then
			local tween = TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1 })
			tween:Play()
			tween.Completed:Wait()
			toast:Destroy()
		end
	end)
end

return Notifications
