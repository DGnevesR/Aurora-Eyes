--!strict
-- GameConfig — chaves gerais do jogo (save, flags de sistemas, limites de rede, depuração).
-- Todos os números de gameplay ficam nos outros Configs; aqui só o que é "do jogo".

local GameConfig = {}

GameConfig.Data = {
	StoreName = "OlhosDeAurora_Player_v1", -- nome do DataStore (trocar invalida todos os saves!)
	SchemaVersion = 1, -- versão do esquema de dados; subir = escrever migração em Data/Migrations
	KeyPrefix = "Player_",
}

GameConfig.Flags = {
	EnemiesEnabled = false, -- EnemyService fica desligado até os mobs serem aprovados
	-- Cria piso, ponto de nascimento, Altar e boneco de treino quando o Workspace não tem "Map"
	BuildSandboxIfNoMap = true,
	-- Permite gastar XP pelo menu fora do Altar (o prompt pede só no Altar por enquanto)
	SpendXPAnywhere = false,
	PvP = false, -- jogadores não se acertam (decidir depois)
}

-- Limite de frequência por jogador e por remote: no máximo Max chamadas por janela de Window segundos
GameConfig.RateLimits = {
	Default = { Max = 10, Window = 1 },
	RequestSpendPoints = { Max = 4, Window = 2 },
	CombatAction = { Max = 25, Window = 1 },
	DevGiveXP = { Max = 2, Window = 1 },
	CastSpell = { Max = 10, Window = 1 },
	SetHotbar = { Max = 8, Window = 1 },
	CraftRune = { Max = 4, Window = 1 },
	InscribeRune = { Max = 4, Window = 1 },
}

GameConfig.Altar = {
	UseRange = 14, -- studs: distância máxima para gastar XP / descansar no Altar
	PromptKey = Enum.KeyCode.E,
}

GameConfig.Debug = {
	-- Só funciona dentro do Studio (o servidor confere RunService:IsStudio())
	DevXPAmount = 500,
}

return GameConfig
