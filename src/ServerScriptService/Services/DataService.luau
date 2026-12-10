--!strict
-- DataService — carrega e salva o perfil de cada jogador com ProfileStore (trava de sessão,
-- salvamento automático, salvamento ao fechar). Outros serviços pedem os dados por aqui.
--
-- No Studio sem "Enable Studio Access to API Services", o ProfileStore usa um DataStore
-- falso (nada é salvo) e avisa no Output.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local ProfileStore = require(ServerScriptService.Packages.ProfileStore)
local Template = require(ServerScriptService.Data.DataTemplate)
local Migrations = require(ServerScriptService.Data.Migrations)

export type PlayerData = Template.PlayerData

local DataService = {}

local store = ProfileStore.New(GameConfig.Data.StoreName, Template)
local profiles: { [Player]: any } = {}
local loadedCallbacks: { (player: Player, data: PlayerData) -> () } = {}

-- Registra uma função chamada quando os dados de um jogador terminam de carregar
function DataService.onLoaded(callback: (player: Player, data: PlayerData) -> ())
	table.insert(loadedCallbacks, callback)
	for player, profile in profiles do
		task.spawn(callback, player, profile.Data)
	end
end

-- Dados do jogador (nil se ainda não carregou ou já saiu)
function DataService.get(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(GameConfig.Data.KeyPrefix .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		player:Kick("Não foi possível carregar seu progresso. Tente entrar de novo.")
		return
	end

	profile:AddUserId(player.UserId) -- GDPR

	-- Migrar ANTES do Reconcile, para a migração ver os campos antigos sem os valores padrão novos
	if not Migrations.run(profile.Data) then
		profile:EndSession()
		player:Kick("Seu progresso é de uma versão mais nova do jogo. Entre em outro servidor.")
		return
	end
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Seu progresso foi aberto em outro servidor.")
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
	player:SetAttribute(Keys.Attr.Loaded, true)
end

function DataService.Start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if profile then
			profiles[player] = nil
			profile:EndSession()
		end
	end)
end

return DataService
