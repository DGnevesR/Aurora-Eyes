--!strict
-- HUD — barras de Vida/Mana/Stamina/Aurora, nível, título de classe, XP, aviso da Provação e
-- botões de atalho (necessários no celular). A hotbar de magias fica em UI/Hotbar.
-- Só lê os atributos que o servidor replica.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Theme = require(script.Parent.Theme)

local A = Keys.Attr
local player = Players.LocalPlayer

local HUD = {}

-- Ações que o InputController liga aos botões da tela (down = apertou / soltou)
HUD.Actions = {} :: { [string]: (down: boolean) -> () }

local screen: ScreenGui

type Bar = { fill: Frame, text: TextLabel }

local function makeBar(parent: Instance, order: number, color: Color3, height: number, label: string): Bar
	local holder = Instance.new("Frame")
	holder.Name = label
	holder.BackgroundColor3 = Color3.fromRGB(8, 6, 12)
	holder.BackgroundTransparency = 0.25
	holder.BorderSizePixel = 0
	holder.Size = UDim2.new(1, 0, 0, height)
	holder.LayoutOrder = order
	holder.Parent = parent
	Theme.corner(holder, 3)
	Theme.stroke(holder, Theme.Colors.GoldDim, 1, 0.3)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = holder
	Theme.corner(fill, 3)

	local text = Theme.label({
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(6, 0),
		TextSize = math.max(10, height - 4),
		Font = Theme.FontBold,
		TextStrokeTransparency = 0.5,
		ZIndex = 2,
		Text = label,
	})
	text.Parent = holder
	return { fill = fill, text = text }
end

local function setBar(bar: Bar, name: string, value: number, max: number)
	local ratio = if max > 0 then math.clamp(value / max, 0, 1) else 0
	TweenService:Create(bar.fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
	bar.text.Text = `{name}  {math.floor(value)} / {math.floor(max)}`
end

local function num(key: string): number
	local v = player:GetAttribute(key)
	return if type(v) == "number" then v else 0
end

-- Botões de atalho. No celular aparecem também os de combate (segurar = manter apertado).
local function buildButtons()
	local holder = Instance.new("Frame")
	holder.Name = "Botoes"
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = UDim2.new(1, -16, 1, -90)
	holder.Size = UDim2.fromOffset(200, 300)
	holder.BackgroundTransparency = 1
	holder.Parent = screen

	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local function add(text: string, action: string, position: UDim2, size: number)
		local b = Theme.button({
			Name = action,
			AnchorPoint = Vector2.new(1, 1),
			Position = position,
			Size = if touch then UDim2.fromOffset(size, size) else UDim2.fromOffset(120, 34),
			Text = text,
		})
		b.Parent = holder
		b.MouseButton1Down:Connect(function()
			local fn = HUD.Actions[action]
			if fn then
				fn(true)
			end
		end)
		b.MouseButton1Up:Connect(function()
			local fn = HUD.Actions[action]
			if fn then
				fn(false)
			end
		end)
		b.MouseLeave:Connect(function()
			local fn = HUD.Actions[action]
			if fn and touch then
				fn(false)
			end
		end)
	end

	if touch then
		add("Atacar", "Attack", UDim2.new(1, 0, 1, 0), 92)
		add("Bloquear", "Block", UDim2.new(1, -100, 1, 0), 70)
		add("Esquivar", "Dodge", UDim2.new(1, 0, 1, -100), 70)
		add("Correr", "Sprint", UDim2.new(1, -100, 1, -78), 64)
		add("Atributos", "ToggleAttributes", UDim2.new(1, 0, 1, -180), 64)
		add("Grimório", "ToggleGrimoire", UDim2.new(1, -72, 1, -180), 64)
	else
		add("Atributos (C)", "ToggleAttributes", UDim2.new(1, 0, 1, 0), 0)
		add("Grimório (G)", "ToggleGrimoire", UDim2.new(1, 0, 1, -40), 0)
	end
end

function HUD.Start()
	screen = Instance.new("ScreenGui")
	screen.Name = "HUD"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")

	-- Painel do personagem (canto inferior esquerdo)
	local panel = Theme.panel({
		Name = "Personagem",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromOffset(300, 150),
	})
	panel.Parent = screen

	local levelBadge = Theme.panel({
		Name = "Nivel",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Theme.Colors.PanelLight,
	})
	levelBadge.Parent = panel
	local levelText = Theme.label({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 18,
		TextColor3 = Theme.Colors.Gold,
	})
	levelText.Parent = levelBadge

	local titleText = Theme.label({
		Position = UDim2.fromOffset(58, 8),
		Size = UDim2.new(1, -66, 0, 22),
		Font = Theme.FontTitle,
		TextSize = 20,
		TextColor3 = Theme.Colors.Gold,
	})
	titleText.Parent = panel
	local xpText = Theme.label({
		Position = UDim2.fromOffset(58, 30),
		Size = UDim2.new(1, -66, 0, 18),
		TextSize = 13,
		TextColor3 = Theme.Colors.TextDim,
	})
	xpText.Parent = panel

	local bars = Instance.new("Frame")
	bars.Name = "Barras"
	bars.BackgroundTransparency = 1
	bars.Position = UDim2.fromOffset(10, 58)
	bars.Size = UDim2.new(1, -20, 1, -66)
	bars.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bars

	local health = makeBar(bars, 1, Theme.Colors.Health, 20, "Vida")
	local mana = makeBar(bars, 2, Theme.Colors.Mana, 16, "Mana")
	local stamina = makeBar(bars, 3, Theme.Colors.Stamina, 16, "Stamina")
	local aurora = makeBar(bars, 4, Color3.new(1, 1, 1), 12, "Aurora")
	Theme.auroraGradient(aurora.fill)

	local function refreshInfo()
		levelText.Text = tostring(num(A.Level))
		local title = player:GetAttribute(A.ClassTitle)
		titleText.Text = if type(title) == "string" then title else "..."
		xpText.Text = `XP: {num(A.XP)}`
	end
	local function refreshResources()
		setBar(mana, "Mana", num(A.Mana), num(A.MaxMana))
		setBar(stamina, "Stamina", num(A.Stamina), num(A.MaxStamina))
		setBar(aurora, "Aurora", num(A.Aurora), num(A.MaxAurora))
	end
	for _, key in { A.Level, A.ClassTitle, A.XP } do
		player:GetAttributeChangedSignal(key):Connect(refreshInfo)
	end
	for _, key in { A.Mana, A.MaxMana, A.Stamina, A.MaxStamina, A.Aurora, A.MaxAurora } do
		player:GetAttributeChangedSignal(key):Connect(refreshResources)
	end
	refreshInfo()
	refreshResources()

	local function bindHumanoid(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if not humanoid then
			return
		end
		local function update()
			setBar(health, "Vida", humanoid.Health, humanoid.MaxHealth)
		end
		humanoid.HealthChanged:Connect(update)
		humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
		update()
	end
	player.CharacterAdded:Connect(bindHumanoid)
	if player.Character then
		task.spawn(bindHumanoid, player.Character)
	end

	buildButtons()

	-- Provação em andamento: elemento, cristais que faltam e tempo
	local trial = Theme.label({
		Name = "Provacao",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(420, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 18,
		TextColor3 = Theme.Colors.Gold,
		TextStrokeTransparency = 0.4,
		Visible = false,
	})
	trial.Parent = screen
	task.spawn(function()
		while screen.Parent do
			local ends = player:GetAttribute(A.TrialEndsAt)
			local left = workspace:GetServerTimeNow()
			if type(ends) == "number" and ends > left then
				trial.Visible = true
				trial.Text = `Provação de {player:GetAttribute(A.TrialElement)} — cristais: {player:GetAttribute(A.TrialLeft)} — {math.ceil(ends - left)} s`
			else
				trial.Visible = false
			end
			task.wait(0.2)
		end
	end)

	-- Arma equipada (acima da hotbar)
	local weaponLabel = Theme.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -74),
		Size = UDim2.fromOffset(300, 18),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Theme.FontBold,
		TextSize = 13,
		TextColor3 = Theme.Colors.Gold,
		TextStrokeTransparency = 0.6,
	})
	weaponLabel.Parent = screen
	local function refreshWeapon()
		local id = player:GetAttribute(A.MainHand)
		local def = if type(id) == "string" then ItemConfig.Items[id] else nil
		weaponLabel.Text = if def then def.DisplayName else "Punhos"
	end
	player:GetAttributeChangedSignal(A.MainHand):Connect(refreshWeapon)
	refreshWeapon()
end

return HUD
