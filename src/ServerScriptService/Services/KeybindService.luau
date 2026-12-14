--!strict
-- KeybindService — teclas da barra escolhidas pelo jogador (menu de Configurações).
-- Salva em data.Settings.Keybinds (ação → nome do KeyCode) e replica no atributo Keybinds
-- ("Weapon=One;Shield=Two;..."). Só aceita ações e teclas de KeybindConfig; tecla repetida troca
-- de lugar com a outra ação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local KeybindConfig = require(ReplicatedStorage.Configs.KeybindConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)

local KeybindService = {}

local function current(data: any): { [string]: string }
	local saved = if type(data.Settings) == "table" and type(data.Settings.Keybinds) == "table" then data.Settings.Keybinds else {}
	local binds = {}
	for _, action in KeybindConfig.Actions do
		local key = saved[action]
		binds[action] = if type(key) == "string" and KeybindConfig.Allowed[key] then key else KeybindConfig.Defaults[action]
	end
	return binds
end

local function publish(player: Player, binds: { [string]: string })
	local parts = {}
	for _, action in KeybindConfig.Actions do
		table.insert(parts, `{action}={binds[action]}`)
	end
	player:SetAttribute(Keys.Attr.Keybinds, table.concat(parts, ";"))
end

local function onSet(player: Player, action: any, key: any)
	local data = DataService.get(player)
	if not data or type(action) ~= "string" or KeybindConfig.Defaults[action] == nil then
		return
	end
	if not Net.Validate.string(key, 16) or not KeybindConfig.Allowed[key] then
		return
	end
	local binds = current(data)
	local old = binds[action]
	for other, k in binds do
		if other ~= action and k == key then
			binds[other] = old -- a outra ação fica com a tecla antiga
		end
	end
	binds[action] = key
	data.Settings.Keybinds = binds
	publish(player, binds)
end

function KeybindService.Start()
	Net.on(Keys.Remotes.SetKeybind.Name, onSet)
	DataService.onLoaded(function(player, data)
		if type(data.Settings.Keybinds) ~= "table" then
			data.Settings.Keybinds = {}
		end
		publish(player, current(data))
	end)
end

return KeybindService
