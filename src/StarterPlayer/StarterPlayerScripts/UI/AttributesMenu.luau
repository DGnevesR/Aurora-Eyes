--!strict
-- AttributesMenu — tela de atributos: distribuir XP em pontos (só no Altar), barra Corpo ⟷ Arcano
-- e prévia do efeito (vida, mana, multiplicadores, classe) ANTES de confirmar.
-- A prévia usa StatsMath (mesmas fórmulas do servidor); o servidor confere tudo de novo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local StatsMath = require(ReplicatedStorage.Shared.StatsMath)
local Theme = require(script.Parent.Theme)
local Notifications = require(script.Parent.Notifications)

local A = Keys.Attr
local player = Players.LocalPlayer

local AttributesMenu = {}

local screen: ScreenGui
local root: Frame
local busy = false
local refreshAll: () -> () = function() end

local State = require(script.Parent.AttributesState)
local buildRow = require(script.Parent.AttributeRow)

local pending = State.pending
local currentAttrs = State.currentAttrs
local previewAttrs = State.previewAttrs
local pendingTotal = State.pendingTotal
local xp = State.xp
local atAltar = State.atAltar

local function fmtPercent(n: number): string
	return string.format("%d%%", math.floor(n * 100 + 0.5))
end

local function arrow(before: string, after: string): string
	if before == after then
		return before
	end
	return `{before} <font color="#78E68C">→ {after}</font>`
end

function AttributesMenu.isOpen(): boolean
	return root ~= nil and root.Visible
end

function AttributesMenu.open()
	if root then
		root.Visible = true
		refreshAll()
	end
end

function AttributesMenu.close()
	if root then
		root.Visible = false
		table.clear(pending)
	end
end

function AttributesMenu.toggle()
	if AttributesMenu.isOpen() then
		AttributesMenu.close()
	else
		AttributesMenu.open()
	end
end

local function build()
	screen = Instance.new("ScreenGui")
	screen.Name = "AttributesMenu"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10
	screen.Parent = player:WaitForChild("PlayerGui")

	root = Theme.panel({
		Name = "Janela",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(700, 470),
		Visible = false,
	})
	root.Parent = screen
	local scale = Instance.new("UISizeConstraint")
	scale.MaxSize = Vector2.new(700, 470)
	scale.Parent = root
	-- Encolhe em telas pequenas (celular)
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = root
	local function fit()
		local cam = workspace.CurrentCamera
		if cam then
			local vp = cam.ViewportSize
			uiScale.Scale = math.min(1, (vp.X - 20) / 700, (vp.Y - 60) / 470)
		end
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	Theme.label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 30),
		Font = Theme.FontTitle,
		TextSize = 26,
		TextColor3 = Theme.Colors.Gold,
		Text = "Atributos",
	}).Parent = root
	local closeBtn = Theme.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(30, 30),
		Text = "X",
	})
	closeBtn.Parent = root
	closeBtn.Activated:Connect(AttributesMenu.close)

	local header = Theme.label({
		Position = UDim2.fromOffset(18, 42),
		Size = UDim2.new(1, -36, 0, 20),
		TextSize = 14,
		RichText = true,
	})
	header.Parent = root

	-- Coluna esquerda: atributos
	local list = Instance.new("Frame")
	list.Name = "Lista"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(14, 70)
	list.Size = UDim2.new(0, 380, 1, -124)
	list.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rowUpdaters: { () -> () } = {}
	local function onChange()
		refreshAll()
	end
	for i, name in StatsConfig.AttributeOrder do
		table.insert(rowUpdaters, buildRow(list, i, name, onChange))
	end

	-- Coluna direita: especialização e prévia
	local side = Instance.new("Frame")
	side.Name = "Prévia"
	side.BackgroundTransparency = 1
	side.Position = UDim2.fromOffset(410, 70)
	side.Size = UDim2.new(1, -424, 1, -124)
	side.Parent = root

	-- Rótulos nas pontas da barra (a fonte não tem o caractere "⟷")
	Theme.label({
		Size = UDim2.new(0.5, 0, 0, 18),
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.Corpo,
		Text = "CORPO",
	}).Parent = side
	Theme.label({
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.5, 0, 0, 18),
		Font = Theme.FontBold,
		TextColor3 = Theme.Colors.Arcano,
		Text = "ARCANO",
		TextXAlignment = Enum.TextXAlignment.Right,
	}).Parent = side

	local specBar = Instance.new("Frame")
	specBar.Position = UDim2.fromOffset(0, 22)
	specBar.Size = UDim2.new(1, 0, 0, 14)
	specBar.BackgroundColor3 = Color3.new(1, 1, 1)
	specBar.BorderSizePixel = 0
	specBar.Parent = side
	Theme.corner(specBar, 7)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Theme.Colors.Corpo, Theme.Colors.Arcano)
	grad.Parent = specBar

	local function marker(color: Color3, width: number): Frame
		local m = Instance.new("Frame")
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Size = UDim2.fromOffset(width, 22)
		m.BackgroundColor3 = color
		m.BorderSizePixel = 0
		m.ZIndex = 3
		m.Parent = specBar
		Theme.corner(m, 2)
		return m
	end
	local ghost = marker(Theme.Colors.Good, 4)
	local current = marker(Color3.new(1, 1, 1), 4)

	local specText = Theme.label({
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 0, 40),
		TextSize = 13,
		RichText = true,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	specText.Parent = side

	local statsText = Theme.label({
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 1, -90),
		TextSize = 13,
		RichText = true,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.25,
	})
	statsText.Parent = side

	-- Rodapé
	local footer = Theme.label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -14),
		Size = UDim2.new(0, 300, 0, 26),
		TextSize = 14,
		RichText = true,
	})
	footer.Parent = root

	local confirm = Theme.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -12),
		Size = UDim2.fromOffset(130, 32),
		Text = "Confirmar",
	})
	confirm.Parent = root
	local clear = Theme.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -152, 1, -12),
		Size = UDim2.fromOffset(90, 32),
		Text = "Limpar",
		TextColor3 = Theme.Colors.TextDim,
	})
	clear.Parent = root
	clear.Activated:Connect(function()
		table.clear(pending)
		refreshAll()
	end)

	if RunService:IsStudio() then
		local dev = Theme.button({
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -250, 1, -12),
			Size = UDim2.fromOffset(120, 32),
			Text = "+XP (Studio)",
			TextColor3 = Theme.Colors.AuroraA,
		})
		dev.Parent = root
		dev.Activated:Connect(function()
			Remotes.event(Keys.Remotes.DevGiveXP.Name):FireServer()
		end)
	end

	confirm.Activated:Connect(function()
		if busy or pendingTotal() == 0 then
			return
		end
		busy = true
		local request = table.clone(pending)
		local ok, result, message = pcall(function()
			return Remotes.func(Keys.Remotes.RequestSpendPoints.Name):InvokeServer(request)
		end)
		busy = false
		if ok and result then
			table.clear(pending)
			Notifications.show(message or "Pontos aplicados.", "good")
		else
			Notifications.show(if ok and message then message else "Falha ao aplicar pontos.", "warn")
		end
		refreshAll()
	end)

	refreshAll = function()
		local attrs = currentAttrs()
		local preview = previewAttrs()
		local before = StatsMath.derive(attrs)
		local after = StatsMath.derive(preview)
		local total = pendingTotal()
		local cost = if total > 0 then StatsMath.costForPoints(before.Level, total) else 0
		local nextCost = StatsMath.pointCost(after.Level)

		local where = string.gsub(tostring(player:GetAttribute(A.AtAltar)), "[<>&]", { ["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;" })
		local status = if atAltar()
			then `<font color="#6EE6C8">Meditando em {where}</font>`
			else `<font color="#A0988C">Somente leitura — medite num Altar para gastar XP</font>`
		header.Text = `Nível <b>{before.Level}</b>   ·   XP: <b>{xp()}</b>   ·   próximo ponto: {nextCost} XP   ·   {status}`

		for _, update in rowUpdaters do
			update()
		end

		current.Position = UDim2.fromScale(before.PArcano, 0.5)
		ghost.Position = UDim2.fromScale(after.PArcano, 0.5)
		ghost.Visible = total > 0 and after.PArcano ~= before.PArcano
		specText.Text = `Magias: {arrow(Theme.mult(before.MultMagic), Theme.mult(after.MultMagic))}     `
			.. `Golpes: {arrow(Theme.mult(before.MultPhysical), Theme.mult(after.MultPhysical))}`

		statsText.Text = table.concat({
			`<b>Classe:</b> {arrow(before.ClassTitle, after.ClassTitle)}`,
			`Vida máx.: {arrow(tostring(before.MaxHealth), tostring(after.MaxHealth))}`,
			`Mana máx.: {arrow(tostring(before.MaxMana), tostring(after.MaxMana))}`,
			`Recarga de mana: {arrow(string.format("%.2f/s", before.ManaRegen), string.format("%.2f/s", after.ManaRegen))}`,
			`Stamina máx.: {arrow(tostring(before.MaxStamina), tostring(after.MaxStamina))}`,
			`Redução de dano: {arrow(fmtPercent(before.DefenseReduction), fmtPercent(after.DefenseReduction))}`,
			`Velocidade: {arrow(string.format("%.1f", before.WalkSpeed), string.format("%.1f", after.WalkSpeed))}`,
		}, "\n")

		local affordable = cost <= xp()
		footer.Text = if total > 0
			then `Custo: <b><font color="{if affordable then "#78E68C" else "#F06464"}">{cost} XP</font></b> ({total} ponto(s))`
			else ""
		confirm.Visible = atAltar()
		clear.Visible = atAltar()
	end

	-- Saiu do Altar (conectado antes do refresh): limpa a distribuição pendente
	player:GetAttributeChangedSignal(A.AtAltar):Connect(function()
		if not atAltar() then
			table.clear(pending)
		end
	end)
	local watched = { A.XP, A.AtAltar, A.Level }
	for _, name in StatsConfig.AttributeOrder do
		table.insert(watched, A.StatPrefix .. name)
	end
	for _, key in watched do
		player:GetAttributeChangedSignal(key):Connect(function()
			if AttributesMenu.isOpen() then
				refreshAll()
			end
		end)
	end
end

function AttributesMenu.Start()
	build()
	Remotes.event(Keys.Remotes.AltarOpened.Name).OnClientEvent:Connect(function()
		AttributesMenu.open()
	end)
end

return AttributesMenu
