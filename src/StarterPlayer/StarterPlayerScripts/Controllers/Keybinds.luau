--!strict
-- Keybinds (cliente) — teclas atuais dos 5 slots da barra. Lê o atributo Keybinds que o servidor
-- replica (KeybindService) e avisa quando muda; o pedido de troca vai pelo remote SetKeybind.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local KeybindConfig = require(ReplicatedStorage.Configs.KeybindConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local Keybinds = {}

local changed = Instance.new("BindableEvent")
Keybinds.Changed = changed.Event -- dispara sem argumentos quando qualquer tecla muda

local binds: { [string]: Enum.KeyCode } = {}

local function keyCode(name: string?): Enum.KeyCode?
	if type(name) ~= "string" then
		return nil
	end
	local ok, code = pcall(function()
		return (Enum.KeyCode :: any)[name]
	end)
	return if ok then code else nil
end

local function parse()
	local raw = player:GetAttribute(Keys.Attr.Keybinds)
	local saved: { [string]: string } = {}
	if type(raw) == "string" then
		for pair in string.gmatch(raw, "[^;]+") do
			local action, key = string.match(pair, "^(%w+)=(%w+)$")
			if action and key then
				saved[action] = key
			end
		end
	end
	for _, action in KeybindConfig.Actions do
		binds[action] = keyCode(saved[action]) or keyCode(KeybindConfig.Defaults[action]) :: Enum.KeyCode
	end
	changed:Fire()
end

-- Tecla atual da ação ("Weapon", "Shield", "Spell1", "Spell2", "Support1")
function Keybinds.get(action: string): Enum.KeyCode
	return binds[action] or keyCode(KeybindConfig.Defaults[action]) or Enum.KeyCode.Unknown
end

-- Texto curto da tecla para a tela ("1", "R", "F1")
function Keybinds.label(action: string): string
	local code = Keybinds.get(action)
	local text = UserInputService:GetStringForKeyCode(code)
	return if text ~= "" then string.upper(text) else code.Name
end

-- Pede ao servidor para trocar a tecla (ele valida, salva e replica)
function Keybinds.request(action: string, code: Enum.KeyCode)
	Remotes.event(Keys.Remotes.SetKeybind.Name):FireServer(action, code.Name)
end

function Keybinds.isAllowed(code: Enum.KeyCode): boolean
	return KeybindConfig.Allowed[code.Name] == true
end

parse()
player:GetAttributeChangedSignal(Keys.Attr.Keybinds):Connect(parse)

return Keybinds
