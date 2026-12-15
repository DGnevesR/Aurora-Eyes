--!strict
-- GameConfig — chaves gerais do jogo (save, flags de sistemas, limites de rede, depuração).
-- Todos os números de gameplay ficam nos outros Configs; aqui só o que é "do jogo".

local GameConfig = {}

GameConfig.Data = {
	StoreName = "OlhosDeAurora_Player_v1", -- nome do DataStore (trocar invalida todos os saves!)
	SchemaVersion = 2, -- versão do esquema de dados; subir = escrever migração em Data/Migrations
	KeyPrefix = "Player_",
}

-- Barra de golpes: 8 magias de combate (teclas 1–8) + 2 de suporte (9 e 0) — v2 do save
-- (14/12/2026) A barra virou 5 slots: arma, escudo, 2 magias de combate e 1 de suporte (KeybindConfig).
-- O save continua com 8 + 2 posições; só as primeiras Combat / Support valem.
GameConfig.Hotbar = {
	Combat = 2,
	Support = 1,
}

GameConfig.Flags = {
	EnemiesEnabled = false, -- EnemyService fica desligado até os mobs serem aprovados
	-- Cria piso, ponto de nascimento, Altar e boneco de treino quando o Workspace não tem "Map"
	BuildSandboxIfNoMap = true,
	-- Permite gastar XP pelo menu fora do Altar (o prompt pede só no Altar por enquanto)
	SpendXPAnywhere = false,
	PvP = false, -- jogadores não se acertam (decidir depois)
}

-- Corpo do personagem: R6 (6 partes) para as animações feitas no Blender (blender/anim_r6.py).
-- Funciona mesmo sem publicar o jogo: o CharacterService põe um StarterCharacter R6 e veste o avatar.
GameConfig.Character = {
	ForceR6 = true,
	ApplyAvatar = false, -- true = veste roupa/acessórios do avatar do jogador (pode deformar o R6)
	-- Cores do corpo R6 padrão quando ApplyAvatar = false
	Colors = {
		Skin = Color3.fromRGB(234, 184, 146),
		Torso = Color3.fromRGB(40, 60, 120),
		Legs = Color3.fromRGB(30, 30, 40),
	},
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
	RedeemCode = { Max = 3, Window = 5 },
	RequestTravel = { Max = 2, Window = 2 },
	ToggleEquip = { Max = 4, Window = 1 },
	SetKeybind = { Max = 6, Window = 1 },
	EquipItem = { Max = 6, Window = 1 },
	DevSky = { Max = 10, Window = 1 },
}

GameConfig.Altar = {
	UseRange = 14, -- studs: distância máxima para gastar XP / descansar no Altar
	PromptKey = Enum.KeyCode.E,
}

GameConfig.Debug = {
	-- Só funciona dentro do Studio (o servidor confere RunService:IsStudio())
	DevXPAmount = 500,
	-- Horas dos botões do painel "Céu (teste)" nas Configurações (só no Studio)
	SkyHours = {
		{ Name = "Amanhecer", Hour = 5.5 },
		{ Name = "Meio-dia", Hour = 12 },
		{ Name = "Entardecer", Hour = 18 },
		{ Name = "Noite", Hour = 22 },
		{ Name = "Madrugada", Hour = 2 },
	},
	SkyStepHours = 1, -- passo dos botões ◀ ▶
}

return GameConfig
