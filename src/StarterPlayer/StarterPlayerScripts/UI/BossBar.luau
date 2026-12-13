--!strict
-- BossBar — barra de chefe no topo (Fase 5 da jogabilidade): nome + barra vermelha grande + vida em
-- número. Aparece para o modelo com atributo BossName mais perto (até RANGE studs) quando ele já
-- apanhou ou o jogador está em combate. Por regra do projeto, só o Boneco de Treino usa por enquanto.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local Theme = require(script.Parent.Theme)

local player = Players.LocalPlayer
local A = Keys.Attr

local BossBar = {}

local RANGE = 70
local WIDTH = 520
local BAR_COLOR = Color3.fromRGB(190, 36, 44)
local LAG_COLOR = Color3.fromRGB(240, 200, 120)

local function candidates(): { Model }
	local list = {}
	for _, inst in CollectionService:GetTagged(Keys.Tags.TrainingDummy) do
		local model = if inst:IsA("Model") then inst else inst:FindFirstAncestorOfClass("Model")
		if model and model:GetAttribute("BossName") then
			table.insert(list, model)
		end
	end
	return list
end

function BossBar.Start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "BossBar"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 4
	screen.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.Name = "Chefe"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 122)
	frame.Size = UDim2.fromOffset(WIDTH, 46)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = screen

	local name = Theme.label({
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontTitle,
		TextSize = 20,
		TextColor3 = Theme.Colors.Gold,
		TextStrokeTransparency = 0.4,
	})
	name.Parent = frame

	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, 22)
	back.Size = UDim2.new(1, 0, 0, 16)
	back.BackgroundColor3 = Color3.fromRGB(20, 10, 12)
	back.BorderSizePixel = 0
	Theme.corner(back, 3)
	Theme.stroke(back, Color3.fromRGB(150, 120, 90), 1.5, 0.1)
	back.Parent = frame
	local lag = Instance.new("Frame") -- dano recente (amarelo que encolhe devagar)
	lag.BackgroundColor3 = LAG_COLOR
	lag.BorderSizePixel = 0
	lag.Size = UDim2.fromScale(1, 1)
	Theme.corner(lag, 3)
	lag.Parent = back
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = BAR_COLOR
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	Theme.corner(fill, 3)
	fill.ZIndex = 2
	fill.Parent = back
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	grad.Rotation = 90
	grad.Parent = fill
	local hp = Theme.label({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 13,
		ZIndex = 3,
		TextStrokeTransparency = 0.3,
	})
	hp.Parent = back

	local target: Model? = nil
	local lagFrac = 1
	local nextScan = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local char = player.Character
		local me = char and char:GetPivot().Position
		if now >= nextScan then
			nextScan = now + 0.25
			target = nil
			if me then
				local best = RANGE
				for _, model in candidates() do
					local humanoid = model:FindFirstChildOfClass("Humanoid")
					local d = (model:GetPivot().Position - me).Magnitude
					local active = humanoid and (humanoid.Health < humanoid.MaxHealth or player:GetAttribute(A.InCombat) == true)
					if humanoid and active and d < best then
						best, target = d, model
					end
				end
			end
		end
		local humanoid = target and target:FindFirstChildOfClass("Humanoid")
		if not target or not humanoid then
			frame.Visible = false
			lagFrac = 1
			return
		end
		frame.Visible = true
		local frac = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		fill.Size = UDim2.fromScale(frac, 1)
		lagFrac = if lagFrac > frac then math.max(frac, lagFrac - dt * 0.5) else frac
		lag.Size = UDim2.fromScale(lagFrac, 1)
		name.Text = tostring(target:GetAttribute("BossName"))
		hp.Text = `{math.floor(humanoid.Health + 0.5)} / {math.floor(humanoid.MaxHealth + 0.5)}`
	end)
end

return BossBar
