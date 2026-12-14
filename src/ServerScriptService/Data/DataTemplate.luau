--!strict
-- DataTemplate — esquema do save (versão GameConfig.Data.SchemaVersion).
-- ATENÇÃO: mudar a forma deste template exige aprovação do dono + migração em Migrations.luau.
-- Regras do ProfileStore: sem Instances/Vector3/Color3, sem tabelas mistas, sem arrays com buracos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)

local attributes: { [string]: number } = {}
for _, name in StatsConfig.AttributeOrder do
	attributes[name] = StatsConfig.BaseAttributeValue
end

local elements: { [string]: { Rank: number, Mastery: number } } = {}
for _, name in ElementConfig.Order do
	elements[name] = { Rank = 1, Mastery = 0 }
end

local Template = {
	SchemaVersion = GameConfig.Data.SchemaVersion,

	-- Evolução
	XP = 0, -- XP guardado (moeda de evolução)
	TotalXPEarned = 0, -- histórico (estatística / anti-exploit)
	Attributes = attributes, -- valor atual de cada atributo (começa em 5)

	-- Magia (Fase 3)
	Elements = elements, -- rank e maestria por elemento
	UnlockedSpells = { "BolaDeFogoSimples" } :: { string },
	Hotbar = {
		-- 8 slots (v2). Começa com as magias de forma nova + a Bola de Fogo
		Combat = { "FeixeArcano", "CoroaDeTrovoes", "LancasDaAurora", "InvestidaFlamejante", "BolaDeFogoSimples", "", "", "" } :: { string },
		Support = { "", "" } :: { string },
	},

	-- Itens (Fases 4 e 8)
	Inventory = {} :: { [string]: number }, -- ItemId → quantidade (consumíveis/materiais)
	Equipment = {} :: { [string]: string }, -- Slot → ItemId equipado
	Arsenal = {} :: { [string]: number }, -- armas e armaduras que o jogador tem: ItemId → quantidade (14/12/2026)
	Coroas = 0, -- Coroas de Prata

	-- Mundo e história (Fases 5 e 6)
	Quests = {} :: { [string]: any }, -- QuestId → { State, Progress }
	DiscoveredPOIs = {} :: { [string]: boolean },
	Gems = {} :: { [string]: boolean }, -- GemId → entregue
	Oaths = {} :: { string }, -- Juramentos ativos (Fase 7)
	LastAltar = "", -- nome do último Altar de Meditação usado
	StoryAct = 0, -- 0 = Prólogo
	EndingChoice = "", -- "" | "Libertar" | "Absorver"

	-- Preferências do jogador
	Settings = {
		SfxVolume = 1,
		MusicVolume = 0.7,
		Sensitivity = 1,
		CameraShake = true,
		Keybinds = {} :: { [string]: string }, -- ação da barra → nome do KeyCode (KeybindConfig; vazio = padrão)
	},
}

export type PlayerData = typeof(Template)

return Template
