--!strict
-- Nameplates — título (ClassTitle) + nome + mini barra de vida sobre a cabeça de cada jogador,
-- no lugar do nome padrão do Roblox. Só visual, local.

local Players = game:GetService("Players")

local Keys = require(game:GetService("ReplicatedStorage").Shared.Keys)
local Theme = require(script.Parent.Theme)

local Nameplates = {}

local function build(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not head or not humanoid or not humanoid:IsA("Humanoid") or not head:IsA("BasePart") then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local old = head:FindFirstChild("Placa")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Placa"
	gui.Size = UDim2.fromOffset(160, 46)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	gui.Adornee = head
	gui.Parent = head

	local title = Theme.label({
		Size = UDim2.new(1, 0, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 12,
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.TextDim,
		TextStrokeTransparency = 0.4,
	})
	title.Parent = gui
	local name = Theme.label({
		Position = UDim2.fromOffset(0, 13),
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 17,
		Font = Theme.FontTitle,
		TextColor3 = Theme.Colors.Text,
		TextStrokeTransparency = 0.3,
		Text = player.DisplayName,
	})
	name.Parent = gui
	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0.5, 0)
	back.Position = UDim2.new(0.5, 0, 0, 36)
	back.Size = UDim2.fromOffset(90, 5)
	back.BackgroundColor3 = Color3.fromRGB(20, 16, 18)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(200, 50, 56)
	fill.BorderSizePixel = 0
	fill.Parent = back

	local function refresh()
		local t = player:GetAttribute(Keys.Attr.ClassTitle)
		title.Text = if type(t) == "string" then t else ""
		fill.Size = UDim2.fromScale(math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1), 1)
	end
	player:GetAttributeChangedSignal(Keys.Attr.ClassTitle):Connect(refresh)
	humanoid.HealthChanged:Connect(refresh)
	refresh()
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(c)
		task.spawn(build, player, c)
	end)
	if player.Character then
		task.spawn(build, player, player.Character)
	end
end

function Nameplates.Start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return Nameplates
