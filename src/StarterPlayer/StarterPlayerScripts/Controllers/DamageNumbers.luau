--!strict
-- DamageNumbers — números de dano flutuantes (o servidor manda posição, valor, tipo e crítico).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DamageNumbers = {}

local PHYSICAL_COLOR = Color3.fromRGB(255, 240, 220)

local function show(position: Vector3, amount: number, damageType: string, crit: boolean)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.Position = position + Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10)
	anchor.Parent = workspace

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 40)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Adornee = anchor
	gui.Parent = anchor

	local element = ElementConfig.Elements[damageType]
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = false
	label.TextSize = if crit then 30 else 22
	label.TextColor3 = if element then element.Color else PHYSICAL_COLOR
	label.TextStrokeTransparency = 0.3
	label.Text = if crit then `{amount}!` else tostring(amount)
	label.Parent = gui

	local rise = TweenService:Create(gui, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = Vector3.new(0, 3, 0),
	})
	local fade = TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.45), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	rise:Play()
	fade:Play()
	fade.Completed:Connect(function()
		anchor:Destroy()
	end)
end

function DamageNumbers.Start()
	Remotes.event(Keys.Remotes.DamageNumber.Name).OnClientEvent:Connect(function(position, amount, damageType, crit)
		if typeof(position) == "Vector3" and type(amount) == "number" and type(damageType) == "string" then
			show(position, math.floor(amount), damageType, crit == true)
		end
	end)
end

return DamageNumbers
