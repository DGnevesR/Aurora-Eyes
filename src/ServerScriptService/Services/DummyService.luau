--!strict
-- DummyService — bonecos de treino: parados, sem IA e sem ataque. Mostram barra de vida e DPS,
-- e voltam à vida cheia depois de alguns segundos sem apanhar.
-- Qualquer Model com a tag "TrainingDummy" (e um Humanoid) vira boneco; spawnDummy() cria um
-- placeholder simples (trocável por um modelo do Blender com o mesmo nome de tag).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local DummyConfig = require(ReplicatedStorage.Configs.DummyConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DamageService = require(ServerScriptService.Services.DamageService)

type DummyState = {
	model: Model,
	humanoid: Humanoid,
	hits: { { t: number, amount: number } },
	lastHit: number,
	healthFill: Frame,
	healthText: TextLabel,
	dpsText: TextLabel,
}

local DummyService = {}

local dummies: { [Model]: DummyState } = {}

local function makeBillboard(adornee: BasePart): (BillboardGui, Frame, TextLabel, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = "DummyInfo"
	gui.Size = UDim2.fromOffset(180, 52)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	gui.Adornee = adornee

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 16)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(230, 200, 120)
	title.TextStrokeTransparency = 0.5
	title.Text = "Boneco de Treino"
	title.Parent = gui

	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, 18)
	back.Size = UDim2.new(1, 0, 0, 14)
	back.BackgroundColor3 = Color3.fromRGB(20, 16, 24)
	back.BackgroundTransparency = 0.2
	back.BorderSizePixel = 0
	back.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(200, 165, 90)
	stroke.Thickness = 1
	stroke.Parent = back

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back

	local hp = Instance.new("TextLabel")
	hp.BackgroundTransparency = 1
	hp.Size = UDim2.fromScale(1, 1)
	hp.Font = Enum.Font.GothamBold
	hp.TextSize = 11
	hp.TextColor3 = Color3.new(1, 1, 1)
	hp.TextStrokeTransparency = 0.4
	hp.ZIndex = 2
	hp.Parent = back

	local dps = Instance.new("TextLabel")
	dps.BackgroundTransparency = 1
	dps.Position = UDim2.fromOffset(0, 34)
	dps.Size = UDim2.new(1, 0, 0, 16)
	dps.Font = Enum.Font.Gotham
	dps.TextSize = 12
	dps.TextColor3 = Color3.fromRGB(170, 230, 255)
	dps.TextStrokeTransparency = 0.5
	dps.Text = "DPS: 0"
	dps.Parent = gui

	return gui, fill, hp, dps
end

local function updateBar(state: DummyState)
	local h = state.humanoid
	state.healthFill.Size = UDim2.fromScale(math.clamp(h.Health / h.MaxHealth, 0, 1), 1)
	state.healthText.Text = `{math.floor(h.Health)} / {math.floor(h.MaxHealth)}`
end

local function setup(model: Instance)
	if not model:IsA("Model") or dummies[model] then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not humanoid or not root then
		warn(`[DummyService] {model:GetFullName()} precisa de Humanoid e de uma peça`)
		return
	end
	if model:GetAttribute("BossName") == nil then
		model:SetAttribute("BossName", "Boneco de Treino") -- barra de chefe do topo (UI/BossBar)
	end
	humanoid.MaxHealth = DummyConfig.MaxHealth
	humanoid.Health = DummyConfig.MaxHealth
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.BreakJointsOnDeath = false

	local head = model:FindFirstChild("Head")
	local gui, fill, hpText, dpsText = makeBillboard(if head and head:IsA("BasePart") then head else root)
	gui.Parent = model

	local state: DummyState = {
		model = model,
		humanoid = humanoid,
		hits = {},
		lastHit = 0,
		healthFill = fill,
		healthText = hpText,
		dpsText = dpsText,
	}
	dummies[model] = state
	updateBar(state)

	DamageService.register(model, {
		Defense = DummyConfig.Defense,
		Resistances = DummyConfig.Resistances,
		Immortal = true,
		Kind = "Dummy",
	})
	model.Destroying:Connect(function()
		dummies[model] = nil
	end)
end

-- Cria um boneco placeholder (Parts simples) no CFrame dado
function DummyService.spawnDummy(cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "BonecoDeTreino"

	local function part(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cframe * offset
		p.Anchored = true
		p.Color = color
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local wood = Color3.fromRGB(120, 85, 55)
	local straw = Color3.fromRGB(205, 175, 110)
	part("Poste", Vector3.new(0.8, 6, 0.8), CFrame.new(0, 3, 0), wood, Enum.Material.Wood)
	local root = part("HumanoidRootPart", Vector3.new(2.6, 3, 1.4), CFrame.new(0, 4.3, 0), straw, Enum.Material.Fabric)
	part("Head", Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 6.6, 0), straw, Enum.Material.Fabric)
	part("Braco", Vector3.new(5.5, 0.6, 0.6), CFrame.new(0, 5, 0), wood, Enum.Material.Wood)
	part("Base", Vector3.new(3, 0.4, 3), CFrame.new(0, 0.2, 0), wood, Enum.Material.Wood)
	model.PrimaryPart = root

	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.Parent = model

	CollectionService:AddTag(model, Keys.Tags.TrainingDummy)
	model.Parent = parent
	return model
end

local function updateDummies()
	local now = os.clock()
	for _, state in dummies do
		-- descarta golpes fora da janela do DPS
		local i = 1
		while i <= #state.hits do
			if now - state.hits[i].t > DummyConfig.DPSWindow then
				table.remove(state.hits, i)
			else
				i += 1
			end
		end
		local sum = 0
		for _, hit in state.hits do
			sum += hit.amount
		end
		local span = if #state.hits > 0 then math.max(1, now - state.hits[1].t) else 1
		state.dpsText.Text = `DPS: {math.floor(sum / span + 0.5)}`

		if now - state.lastHit > DummyConfig.ResetDelay and state.humanoid.Health < state.humanoid.MaxHealth then
			state.humanoid.Health = state.humanoid.MaxHealth
			updateBar(state)
		end
	end
end

function DummyService.Start()
	for _, model in CollectionService:GetTagged(Keys.Tags.TrainingDummy) do
		setup(model)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.TrainingDummy):Connect(setup)

	DamageService.onDamaged(function(target, _info, result)
		local state = dummies[target]
		if not state then
			return
		end
		state.lastHit = os.clock()
		table.insert(state.hits, { t = state.lastHit, amount = result.Final })
		-- sem vida "de verdade": ao chegar em 1, volta ao máximo na hora
		if state.humanoid.Health <= 1 then
			state.humanoid.Health = state.humanoid.MaxHealth
		end
		updateBar(state)
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			updateDummies()
		end
	end)
end

return DummyService
