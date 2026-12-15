--!strict
-- SkyTestSection — seção "Céu (teste)" do menu de Configurações, SÓ NO STUDIO: controlar a hora do
-- dia, a fase da lua e a aurora para ver como ficam. A hora e a Lua de Sangue vão ao servidor
-- (remote DevSky → DayNightService, que confere RunService:IsStudio()); a fase da lua e a aurora
-- são só visuais e ficam no cliente (Controllers/SkyTest, lido por MoonSky e AuroraSky).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SkyTest = require(script.Parent.Parent.Controllers.SkyTest)
local Theme = require(script.Parent.Theme)

local SkyTestSection = {}

local GAP = 6
local BUTTON_H = 28
local ROW = BUTTON_H + GAP

local MOON_BUTTONS = {
	{ Text = "Automática", Phase = nil, Blood = "auto" },
	{ Text = "Padrão", Phase = "Padrao", Blood = false },
	{ Text = "Minguante", Phase = "Minguante", Blood = false },
	{ Text = "Cheia", Phase = "Cheia", Blood = false },
	{ Text = "De Sangue", Phase = nil, Blood = true },
}
local AURORA_BUTTONS = {
	{ Text = "Auto", Mode = "auto" },
	{ Text = "Ligada", Mode = "on" },
	{ Text = "Desligada", Mode = "off" },
}

local function send(action: string, value: any)
	Remotes.event(Keys.Remotes.DevSky.Name):FireServer(action, value)
end

local function formatHour(t: number): string
	local h = math.floor(t) % 24
	local m = math.floor((t - math.floor(t)) * 60)
	return string.format("%02d:%02d", h, m)
end

-- Monta a seção em `parent` a partir de startY; devolve o Y logo abaixo dela (para o canvas rolar).
function SkyTestSection.build(parent: Instance, startY: number): number
	if not RunService:IsStudio() then
		return startY
	end
	local y = startY
	local innerWidth = 226 -- largura útil do painel (SettingsMenu)

	-- Botões em grade de `cols` colunas; devolve os botões e o novo Y
	local function grid(items: { { [string]: any } }, cols: number): ({ TextButton }, number)
		local width = (innerWidth - GAP * (cols - 1)) / cols
		local buttons: { TextButton } = {}
		for i, item in items do
			local col = (i - 1) % cols
			local row = math.floor((i - 1) / cols)
			local b = Theme.button({
				Name = "Ceu_" .. i,
				Position = UDim2.fromOffset(col * (width + GAP), y + row * ROW),
				Size = UDim2.fromOffset(width, BUTTON_H),
				Text = item.Text,
				TextSize = 13,
			})
			b.Parent = parent
			buttons[i] = b
		end
		y += math.ceil(#items / cols) * ROW
		return buttons, y
	end

	local function title(text: string)
		Theme.label({
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, 18),
			Font = Theme.FontBold,
			TextColor3 = Theme.Colors.TextDim,
			Text = text,
		}).Parent = parent
		y += 22
	end

	-- Cabeçalho
	Theme.label({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 22),
		Font = Theme.FontTitle,
		TextSize = 19,
		TextColor3 = Theme.Colors.AuroraA,
		Text = "Céu (teste do Studio)",
	}).Parent = parent
	y += 28

	-- Hora do dia
	title("Hora do dia")
	local clockLabel = Theme.label({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, -150, 0, BUTTON_H),
		Font = Theme.FontBold,
		TextSize = 20,
		TextColor3 = Theme.Colors.Text,
		Text = "--:--",
	})
	clockLabel.Parent = parent
	local step = GameConfig.Debug.SkyStepHours
	local back = Theme.button({
		Position = UDim2.new(1, -144, 0, y),
		Size = UDim2.fromOffset(68, BUTTON_H),
		Text = "◀ " .. step .. "h",
		TextSize = 13,
	})
	back.Parent = parent
	local forward = Theme.button({
		Position = UDim2.new(1, -70, 0, y),
		Size = UDim2.fromOffset(70, BUTTON_H),
		Text = step .. "h ▶",
		TextSize = 13,
	})
	forward.Parent = parent
	back.Activated:Connect(function()
		send("Step", -step)
	end)
	forward.Activated:Connect(function()
		send("Step", step)
	end)
	y += ROW

	local hourItems = {}
	for _, h in GameConfig.Debug.SkyHours do
		table.insert(hourItems, { Text = `{h.Name} ({formatHour(h.Hour)})`, Hour = h.Hour })
	end
	local hourButtons = grid(hourItems, 2)
	for i, b in hourButtons do
		b.Activated:Connect(function()
			send("Hour", hourItems[i].Hour)
		end)
	end

	local frozen = false
	local freeze = Theme.button({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, BUTTON_H),
		Text = "Relógio: andando",
		TextSize = 13,
	})
	freeze.Parent = parent
	freeze.Activated:Connect(function()
		frozen = not frozen
		freeze.Text = if frozen then "Relógio: PARADO" else "Relógio: andando"
		freeze.TextColor3 = if frozen then Theme.Colors.AuroraA else Theme.Colors.Gold
		send("Freeze", frozen)
	end)
	y += ROW + 6

	-- Fase da lua
	title("Fase da lua")
	local moonButtons = grid(MOON_BUTTONS, 2)
	local function markMoon(selected: number)
		for i, b in moonButtons do
			b.TextColor3 = if i == selected then Theme.Colors.AuroraA else Theme.Colors.Gold
		end
	end
	for i, b in moonButtons do
		b.Activated:Connect(function()
			local item = MOON_BUTTONS[i]
			SkyTest.setMoonPhase(item.Phase)
			send("Blood", item.Blood)
			markMoon(i)
		end)
	end
	markMoon(1)
	Theme.label({
		Position = UDim2.fromOffset(0, y - 2),
		Size = UDim2.new(1, 0, 0, 30),
		TextSize = 12,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Theme.Colors.TextDim,
		Text = "A lua só aparece à noite: use Noite ou Madrugada.",
	}).Parent = parent
	y += 34

	-- Aurora
	title("Aurora")
	local auroraButtons = grid(AURORA_BUTTONS, 3)
	local function markAurora(selected: number)
		for i, b in auroraButtons do
			b.TextColor3 = if i == selected then Theme.Colors.AuroraA else Theme.Colors.Gold
		end
	end
	for i, b in auroraButtons do
		b.Activated:Connect(function()
			SkyTest.setAuroraMode(AURORA_BUTTONS[i].Mode :: any)
			markAurora(i)
		end)
	end
	markAurora(1)
	y += 8

	-- Hora atual (o servidor replica Lighting.ClockTime)
	task.spawn(function()
		while parent.Parent do
			clockLabel.Text = formatHour(Lighting.ClockTime)
			task.wait(0.25)
		end
	end)

	return y
end

return SkyTestSection
