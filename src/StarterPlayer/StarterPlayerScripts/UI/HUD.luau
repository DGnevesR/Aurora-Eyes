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

	-- Canto de cima à esquerda (como a referência): retrato do jogador num aro de bronze com a placa do
	-- nível, barra de Vida vermelha com coração e barra de Mana azul em molduras de metal; título/XP e
	-- Aurora embaixo. A stamina é uma barra curta embaixo do personagem (centro da tela).
	local top = Instance.new("Frame")
	top.Name = "Status"
	top.Position = UDim2.fromOffset(14, 8)
	top.Size = UDim2.fromOffset(470, 150)
	top.BackgroundTransparency = 1
	top.Parent = screen

	local face = Instance.new("ImageLabel")
	face.Name = "Rosto"
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromOffset(60, 60)
	face.Size = UDim2.fromOffset(82, 82)
	face.BackgroundColor3 = Color3.fromRGB(30, 26, 30)
	face.BorderSizePixel = 0
	face.Parent = top
	Theme.corner(face, 41)
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok then
			face.Image = url
		end
	end)
	local ring = Skin.image("Retrato", { Size = UDim2.fromOffset(120, 120), ZIndex = 2 })
	ring.Parent = top
	local plate = Skin.image("Placa", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(60, 108),
		Size = UDim2.fromOffset(96, 32),
		ZIndex = 3,
	}, 0.6)
	plate.Parent = top
	local levelText = Skin.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 15,
		TextColor3 = Skin.Colors.Gold,
		ZIndex = 4,
	}, true)
	levelText.Parent = plate

	-- barra = moldura "Barra" (9-slice, ponta à direita) com o trilho e o preenchimento por baixo
	local function frameBar(y: number, width: number, height: number, color: Color3, name: string): Bar
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.Position = UDim2.fromOffset(128, y)
		holder.Size = UDim2.fromOffset(width, height)
		holder.BackgroundTransparency = 1
		holder.Parent = top
		local k = height / 64 -- escala do 9-slice (a imagem tem 64 px de altura)
		local track = Instance.new("Frame")
		track.Name = "Trilho"
		track.Position = UDim2.fromOffset(math.floor(22 * k), math.floor(20 * k))
		track.Size = UDim2.new(1, -math.floor(22 * k + 76 * k), 0, math.ceil(24 * k) + 1)
		track.BackgroundColor3 = Color3.fromRGB(14, 10, 12)
		track.BorderSizePixel = 0
		track.Parent = holder
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = color
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(1, 1)
		fill.Parent = track
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color:Lerp(Color3.new(1, 1, 1), 0.45)),
			ColorSequenceKeypoint.new(0.45, color),
			ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.45)),
		})
		grad.Rotation = 90
		grad.Parent = fill
		Skin.image("Barra", { Size = UDim2.fromScale(1, 1), ZIndex = 2 }, k).Parent = holder
		local text = Skin.text({
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, -math.floor(60 * k), 1, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = Skin.BodyBold,
			TextSize = math.max(11, math.floor(height * 0.34)),
			ZIndex = 3,
			Text = name,
		}, true)
		text.Parent = holder
		return { fill = fill, text = text }
	end
	local health = frameBar(14, 330, 46, Skin.Colors.Health, "Vida")
	local mana = frameBar(60, 290, 36, Skin.Colors.Mana, "Mana")
	Skin.text({
		Position = UDim2.fromOffset(150, 0),
		Size = UDim2.fromOffset(60, 14),
		FontFace = Skin.BodyBold,
		TextSize = 12,
		TextColor3 = Skin.Colors.Gold,
		Text = "VIDA",
	}, true).Parent = top

	-- cor do emblema = brilho do aro do retrato (cor do elemento da 1ª magia)
	local ringGlow = Instance.new("UIStroke")
	ringGlow.Thickness = 3
	ringGlow.Transparency = 0.35
	ringGlow.Color = Theme.Colors.AuroraB
	ringGlow.Parent = face
	HUD.setEmblemColor = function(color: Color3)
		ringGlow.Color = color
	end

	local info = Skin.text({
		Name = "Info",
		Position = UDim2.fromOffset(136, 100),
		Size = UDim2.fromOffset(330, 18),
		TextSize = 13,
		FontFace = Skin.BodyBold,
		TextColor3 = Skin.Colors.Gold,
	}, true)
	info.Parent = top
	local auroraHolder = Instance.new("Frame")
	auroraHolder.Name = "AuroraBar"
	auroraHolder.Position = UDim2.fromOffset(136, 122)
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
end

return HUD
