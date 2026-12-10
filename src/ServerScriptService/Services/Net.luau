--!strict
-- Net — cria os remotes, aplica limite de frequência por jogador e oferece validadores.
-- Todo handler de cliente passa por aqui: nunca conecte OnServerEvent direto em outro serviço.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)

local Net = {}

local folder: Folder
local remotes: { [string]: Instance } = {}
-- calls[player][remoteName] = { timestamps }
local calls: { [Player]: { [string]: { number } } } = {}

local function allowed(player: Player, name: string): boolean
	local limit = (GameConfig.RateLimits :: any)[name] or GameConfig.RateLimits.Default
	local perPlayer = calls[player]
	if not perPlayer then
		perPlayer = {}
		calls[player] = perPlayer
	end
	local list = perPlayer[name]
	if not list then
		list = {}
		perPlayer[name] = list
	end
	local now = os.clock()
	-- descarta chamadas fora da janela
	local i = 1
	while i <= #list do
		if now - list[i] > limit.Window then
			table.remove(list, i)
		else
			i += 1
		end
	end
	if #list >= limit.Max then
		return false
	end
	table.insert(list, now)
	return true
end

function Net.Init()
	folder = Instance.new("Folder")
	folder.Name = Keys.RemotesFolder
	for _, def in Keys.Remotes do
		local remote = Instance.new(def.Kind)
		remote.Name = def.Name
		remote.Parent = folder
		remotes[def.Name] = remote
	end
	folder.Parent = ReplicatedStorage

	Players.PlayerRemoving:Connect(function(player)
		calls[player] = nil
	end)
end

local function get(name: string): Instance
	local remote = remotes[name]
	assert(remote, `[Net] remote desconhecido: {name}`)
	return remote
end

-- Conecta um RemoteEvent vindo do cliente, com limite de frequência e proteção de erro
function Net.on(name: string, handler: (player: Player, ...any) -> ())
	local remote = get(name) :: RemoteEvent
	remote.OnServerEvent:Connect(function(player, ...)
		if not allowed(player, name) then
			return
		end
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] erro em {name} ({player.Name}): {err}`)
		end
	end)
end

-- Define o handler de um RemoteFunction; retorna (false, motivo) se limitado ou com erro
function Net.handle(name: string, handler: (player: Player, ...any) -> (boolean, string?))
	local remote = get(name) :: RemoteFunction
	remote.OnServerInvoke = function(player, ...)
		if not allowed(player, name) then
			return false, "Calma! Muitas tentativas."
		end
		local ok, result, message = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] erro em {name} ({player.Name}): {result}`)
			return false, "Erro no servidor."
		end
		return result, message
	end
end

function Net.fire(name: string, player: Player, ...: any)
	(get(name) :: RemoteEvent):FireClient(player, ...)
end

function Net.fireAll(name: string, ...: any)
	(get(name) :: RemoteEvent):FireAllClients(...)
end

-- Validadores (use em todo argumento vindo do cliente)
Net.Validate = {}

function Net.Validate.number(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function Net.Validate.integer(v: any, min: number, max: number): boolean
	return Net.Validate.number(v) and v % 1 == 0 and v >= min and v <= max
end

function Net.Validate.string(v: any, maxLen: number): boolean
	return type(v) == "string" and #v <= maxLen
end

function Net.Validate.vector3(v: any): boolean
	return typeof(v) == "Vector3" and Net.Validate.number(v.X) and Net.Validate.number(v.Y) and Net.Validate.number(v.Z)
end

-- Tabela simples { [string]: valor } com no máximo maxKeys chaves
function Net.Validate.dict(v: any, maxKeys: number): boolean
	if type(v) ~= "table" or getmetatable(v) ~= nil then
		return false
	end
	local count = 0
	for k in v do
		if type(k) ~= "string" then
			return false
		end
		count += 1
		if count > maxKeys then
			return false
		end
	end
	return true
end

return Net
