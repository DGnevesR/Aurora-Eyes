--!strict
-- ElementConfig — os 9 elementos, cores de interface e ranks (seção 5.1/5.2).
-- Fase 3: maestria (XP por acerto, em SpellConfig.MasteryPerHit) e Provação no Santuário Elemental.

local ElementConfig = {}

ElementConfig.Order = { "Fogo", "Gelo", "Natureza", "Vento", "Arcano", "Raio", "Estelar", "Vazio", "Sagrado" }

ElementConfig.Elements = {
	Fogo = { DisplayName = "Fogo", Color = Color3.fromRGB(255, 120, 30) },
	Gelo = { DisplayName = "Gelo", Color = Color3.fromRGB(130, 210, 255) },
	Natureza = { DisplayName = "Natureza", Color = Color3.fromRGB(90, 170, 60) },
	Vento = { DisplayName = "Vento", Color = Color3.fromRGB(200, 245, 255) },
	Arcano = { DisplayName = "Arcano", Color = Color3.fromRGB(180, 120, 255) },
	Raio = { DisplayName = "Raio", Color = Color3.fromRGB(255, 240, 90) },
	Estelar = { DisplayName = "Estelar", Color = Color3.fromRGB(255, 180, 255) },
	Vazio = { DisplayName = "Vazio", Color = Color3.fromRGB(110, 30, 200) },
	Sagrado = { DisplayName = "Sagrado", Color = Color3.fromRGB(255, 215, 90) },
} :: { [string]: { DisplayName: string, Color: Color3 } }

-- "Fisico" é o tipo de dano das armas; não é um elemento mágico, mas usa a mesma tabela de resistências
ElementConfig.DamageTypes = { "Fisico", "Fogo", "Gelo", "Natureza", "Vento", "Arcano", "Raio", "Estelar", "Vazio", "Sagrado" }

-- MasteryToNext = maestria para liberar a Provação do próximo rank (nil no último)
-- Color/Icon = como o rank aparece no Grimório
ElementConfig.Ranks = {
	{ Id = 1, Name = "Aprendiz", DamageMult = 1.00, MasteryToNext = 300, Color = Color3.fromRGB(170, 165, 155), Icon = "I" },
	{ Id = 2, Name = "Adepto", DamageMult = 1.15, MasteryToNext = 800, Color = Color3.fromRGB(110, 210, 130), Icon = "II" },
	{ Id = 3, Name = "Perito", DamageMult = 1.30, MasteryToNext = 1800, Color = Color3.fromRGB(90, 160, 255), Icon = "III" },
	{ Id = 4, Name = "Mestre", DamageMult = 1.50, MasteryToNext = 4000, Color = Color3.fromRGB(180, 110, 255), Icon = "IV" },
	{ Id = 5, Name = "Arquimago", DamageMult = 1.75, MasteryToNext = nil, Color = Color3.fromRGB(240, 200, 90), Icon = "V" },
} :: { { Id: number, Name: string, DamageMult: number, MasteryToNext: number?, Color: Color3, Icon: string } }

-- Provação do Elemento (Santuário Elemental): acertar todos os cristais com magias do elemento
-- dentro do tempo. Rank 5 (Arquimago) também pedirá uma missão especial (Fase 6).
ElementConfig.Trial = {
	Targets = 5, -- cristais por provação
	TimeLimit = 45, -- segundos
	MinDistance = 14, -- distância dos cristais ao santuário
	MaxDistance = 30,
	Height = { 3, 12 }, -- altura dos cristais acima do chão
	PromptRange = 12,
	Cooldown = 5, -- espera entre tentativas
}

return ElementConfig
