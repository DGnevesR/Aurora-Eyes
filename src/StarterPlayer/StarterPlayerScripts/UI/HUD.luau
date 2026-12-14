--!strict
-- HUD — canto de cima à esquerda: retrato com a placa do nível, barras ornamentadas de Vida e Mana,
-- título/XP e Aurora; stamina curta embaixo do personagem; aviso da Provação e botões de
-- atalho (necessários no celular). Hotbar em UI/Hotbar; minimapa em UI/Minimap; nomes em UI/Nameplates.
-- Só lê os atributos que o servidor replica.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local Skin = require(script.Parent.Skin)
local HudStatus = require(script.Parent.HudStatus)
local Theme = require(script.Parent.Theme)

local A = Keys.Attr
local player = Players.LocalPlayer

local HUD = {}

-- Ações que o InputController liga aos botões da tela (down = apertou / soltou)
HUD.Actions = {} :: { [string]: (down: boolean) -> () }
-- Cor da gema do emblema (a Hotbar chama com a cor do elemento da 1ª magia)
HUD.setEmblemColor = nil :: ((color: Color3) -> ())?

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
		add("Inventário", "ToggleInventory", UDim2.new(1, -144, 1, -180), 64)
	else
		add("Atributos (C)", "ToggleAttributes", UDim2.new(1, 0, 1, 0), 0)
		add("Grimório (G)", "ToggleGrimoire", UDim2.new(1, 0, 1, -40), 0)
		add("Inventário (I)", "ToggleInventory", UDim2.new(1, 0, 1, -80), 0)
	end
end

function HUD.Start()
	screen = Instance.new("ScreenGui")
	screen.Name = "HUD"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")

	-- Canto de cima à esquerda (como a referência): retrato em losango com a placa do nível, etiqueta VIDA,
	-- barra de Vida verde e de Mana azul com ponta em seta (UI/HudStatus); título/XP e Aurora embaixo.
	-- A stamina é uma barra curta embaixo do personagem (centro da tela).
	local status = HudStatus.build(screen)
	local top = status.top
	local health = status.health
	local mana = status.mana
	local levelText = status.level
	HUD.setEmblemColor = status.setEmblemColor

	local info = Skin.text({
		Name = "Info",
		Position = UDim2.fromOffset(112, 96),
		Size = UDim2.fromOffset(330, 18),
		TextSize = 13,
		FontFace = Skin.BodyBold,
		TextColor3 = Skin.Colors.Gold,
	}, true)
	info.Parent = top
	local auroraHolder = Instance.new("Frame")
	auroraHolder.Name = "AuroraBar"
	auroraHolder.Position = UDim2.fromOffset(116, 116)
	auroraHolder.Size = UDim2.fromOffset(200, 6)
	auroraHolder.BackgroundTransparency = 1
	auroraHolder.Parent = top
	local aurora = makeBar(auroraHolder, 1, Color3.new(1, 1, 1), 6, "")
	aurora.text.Visible = false
	Theme.auroraGradient(aurora.fill)

	-- stamina curta embaixo do personagem
	local staminaHolder = Instance.new("Frame")
	staminaHolder.Name = "Stamina"
	staminaHolder.AnchorPoint = Vector2.new(0.5, 0)
	staminaHolder.Position = UDim2.new(0.5, 0, 0.5, 120)
	staminaHolder.Size = UDim2.fromOffset(110, 7)
	staminaHolder.BackgroundTransparency = 1
	staminaHolder.Parent = screen
	local stamina = makeBar(staminaHolder, 1, Color3.fromRGB(70, 160, 235), 7, "")
	stamina.text.Visible = false

	local function refreshInfo()
		local title = player:GetAttribute(A.ClassTitle)
		levelText.Text = `Nv. {num(A.Level)}`
		info.Text = `{if type(title) == "string" then title else "..."}  ·  XP {num(A.XP)}`
	end
	local function refreshResources()
		HudStatus.setBar(mana, num(A.Mana), num(A.MaxMana))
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
			HudStatus.setBar(health, humanoid.Health, humanoid.MaxHealth)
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
end

return HUD
