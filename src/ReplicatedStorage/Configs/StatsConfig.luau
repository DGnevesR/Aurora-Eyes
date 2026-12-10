--!strict
-- StatsConfig — atributos, recursos (Vida/Mana/Stamina), custo de XP, especialização e classes.
-- Todas as fórmulas usam estes números através de Shared/StatsMath.

local StatsConfig = {}

-- Ordem de exibição na tela de atributos
StatsConfig.AttributeOrder = {
	"Vigor",
	"Folego",
	"Defesa",
	"Agilidade",
	"Forca",
	"Destreza",
	"Intelecto",
	"Sabedoria",
	"Fe",
}

export type Path = "Neutro" | "Corpo" | "Arcano"

StatsConfig.Attributes = {
	Vigor = { DisplayName = "Vigor", Path = "Neutro", Description = "Vida máxima." },
	Folego = { DisplayName = "Fôlego", Path = "Neutro", Description = "Stamina máxima e recarga." },
	Defesa = { DisplayName = "Defesa", Path = "Neutro", Description = "Reduz o dano recebido (retorno decrescente)." },
	Agilidade = { DisplayName = "Agilidade", Path = "Neutro", Description = "Velocidade e janela de esquiva." },
	Forca = { DisplayName = "Força", Path = "Corpo", Description = "Dano de armas pesadas e do ataque pesado." },
	Destreza = { DisplayName = "Destreza", Path = "Corpo", Description = "Dano de armas leves, crítico e velocidade de ataque." },
	Intelecto = { DisplayName = "Intelecto", Path = "Arcano", Description = "Poder mágico (dano das magias)." },
	Sabedoria = { DisplayName = "Sabedoria", Path = "Arcano", Description = "Mana máxima, recarga de mana e conjuração mais rápida." },
	Fe = { DisplayName = "Fé", Path = "Arcano", Description = "Poder de cura, magias Sagradas e resistência a efeitos." },
} :: { [string]: { DisplayName: string, Path: Path, Description: string } }

StatsConfig.BaseAttributeValue = 5 -- todos começam em 5 (esses 5 não contam como "pontos gastos")
StatsConfig.MaxAttributeValue = 99

-- Custo do próximo ponto: floor(Base × Growth ^ (nível - 1)); nível = pontos gastos + 1
StatsConfig.XPCost = {
	Base = 80,
	Growth = 1.07,
}
StatsConfig.MaxPointsPerRequest = 50 -- teto de pontos num único "Confirmar" (validação do servidor)

StatsConfig.Health = {
	Base = 100,
	PerVigor = 10,
	-- Regeneração lenta fora de combate (opcional; desligada por padrão)
	OutOfCombatRegenEnabled = false,
	OutOfCombatRegenPerSecond = 1,
}

StatsConfig.Mana = {
	Base = 50,
	PerSabedoria = 5,
	RegenBase = 2,
	RegenPerSabedoria = 0.15,
	OutOfCombatMultiplier = 2, -- 2× mais rápido fora de combate
}

StatsConfig.Stamina = {
	Base = 100,
	PerFolego = 4,
	RegenPerSecond = 15,
	RegenPerFolego = 0, -- deixe > 0 se Fôlego também acelerar a recarga
	RegenDelay = 0.8, -- segundos sem gastar antes de começar a recarregar
}

StatsConfig.Costs = {
	HeavyAttack = 25,
	Dodge = 20,
	SprintPerSecond = 8,
	BlockBase = 10,
	BlockDamageFraction = 0.25, -- parte do dano bloqueado que vira gasto de stamina
}

StatsConfig.Combat = {
	OutOfCombatDelay = 5, -- segundos sem lutar para contar como "fora de combate"
}

-- Defesa: redução = Defesa / (Defesa + K), limitada a MaxReduction
StatsConfig.Defense = {
	K = 60,
	MaxReduction = 0.6,
}

-- Agilidade: velocidade de caminhada = Base + (Agilidade - 5) × PerPoint, limitada a Max
StatsConfig.Movement = {
	BaseWalkSpeed = 16,
	WalkSpeedPerAgilidade = 0.15,
	MaxWalkSpeed = 24,
}

-- Especialização Corpo ⟷ Arcano (seção 4.4)
-- Mult = Min + Range × proporção; sem pontos gastos nos caminhos, proporção = NeutralRatio
StatsConfig.Specialization = {
	Min = 0.70,
	Range = 0.60,
	NeutralRatio = 0.5,
}

-- Aurora (Modo Aurora entra na Fase 7; a barra já existe no HUD)
StatsConfig.Aurora = {
	Max = 100,
}

-- Classes (seção 4.5). O título nasce dos 2 atributos com mais pontos gastos.
-- Pares podem incluir atributos neutros (Vigor, Agilidade) — eles não entram na proporção 4.4.
StatsConfig.ClassMinSpentPoints = 3 -- abaixo disso o título é DefaultTitle
StatsConfig.DefaultTitle = "Errante"
StatsConfig.ClassCandidates = { "Forca", "Destreza", "Intelecto", "Sabedoria", "Fe", "Vigor", "Agilidade" }

StatsConfig.Classes = {
	{ Id = "Mago", DisplayName = "Mago", Pair = { "Intelecto", "Sabedoria" }, Passive = "-10% custo de mana no elemento principal" },
	{ Id = "Guerreiro", DisplayName = "Guerreiro", Pair = { "Forca", "Vigor" }, Passive = "Ataque pesado não é interrompido" },
	{ Id = "LaminaSombria", DisplayName = "Lâmina Sombria", Pair = { "Destreza", "Agilidade" }, Passive = "Crítico ao acertar pelas costas" },
	{ Id = "Cacador", DisplayName = "Caçador", Pair = { "Destreza", "Forca" }, Passive = "+15% dano a longa distância" },
	{ Id = "Paladino", DisplayName = "Paladino", Pair = { "Forca", "Fe" }, Passive = "Curar também dá escudo" },
	{ Id = "CavaleiroRunico", DisplayName = "Cavaleiro Rúnico", Pair = { "Forca", "Intelecto" }, Passive = "Pode encantar a arma com um elemento" },
	{ Id = "MongeAurora", DisplayName = "Monge da Aurora", Pair = { "Agilidade", "Fe" }, Passive = "Esquiva perfeita recupera mana" },
	{ Id = "Clerigo", DisplayName = "Clérigo", Pair = { "Fe", "Sabedoria" }, Passive = "Curas +25%" },
} :: { { Id: string, DisplayName: string, Pair: { string }, Passive: string } }

return StatsConfig
