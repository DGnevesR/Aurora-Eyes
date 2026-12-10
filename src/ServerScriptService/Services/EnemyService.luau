--!strict
-- EnemyService — DESLIGADO (GameConfig.Flags.EnemiesEnabled = false).
-- Nenhum inimigo existe ainda: os mobs serão aprovados depois. Este arquivo só deixa
-- pronta a base: spawn por marcadores com a tag "EnemySpawn" e o gancho onEnemyDefeated.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyConfig = require(ReplicatedStorage.Configs.EnemyConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DamageService = require(ServerScriptService.Services.DamageService)

local EnemyService = {}

local defeatedHooks: { (player: Player, enemyId: string) -> () } = {}

-- Outros serviços (XP, drops, missões) se inscrevem aqui
function EnemyService.onEnemyDefeated(callback: (player: Player, enemyId: string) -> ())
	table.insert(defeatedHooks, callback)
end

function EnemyService.Start()
	DamageService.onDefeated(function(target, killer)
		local options = DamageService.getOptions(target)
		if killer and options and options.Kind == "Enemy" and options.Id then
			for _, hook in defeatedHooks do
				task.spawn(hook, killer, options.Id)
			end
		end
	end)

	if not GameConfig.Flags.EnemiesEnabled then
		return
	end
	-- Futuro: para cada marcador, criar o inimigo de EnemyConfig[marker:GetAttribute("EnemyId")]
	for _, marker in CollectionService:GetTagged(Keys.Tags.EnemySpawn) do
		local enemyId = marker:GetAttribute("EnemyId")
		if type(enemyId) == "string" and EnemyConfig[enemyId] then
			warn(`[EnemyService] spawn de {enemyId} ainda não implementado`)
		end
	end
end

return EnemyService
