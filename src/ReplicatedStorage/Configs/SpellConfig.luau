--!strict
-- SpellConfig — magias de combate (seção 5.4 do prompt). Nome, elemento, Visual e cores vêm do
-- Mage Legends; dano/mana/recarga seguem o TIER (tabela Tiers); o rank mínimo vem do elemento.
-- Tempos (CastTime, Speed, ImpactDelay) são os do Mage Legends: os efeitos visuais dependem deles,
-- e o servidor usa os mesmos números para saber QUANDO o dano acontece.
--
-- Para criar uma magia nova: copie uma linha de Spells, dê um Id único e escolha um Visual existente
-- (lista em Visuals). Cada elemento deve acabar com pelo menos uma magia por rank.
--
-- Efeitos extras (opcionais):
--   Hits = N, HitInterval = s     → o dano total é dividido em N acertos (chuvas, vórtices)
--   Slow = { Mult, Duration }     → marca o alvo como lento (atributo SlowedUntil/SlowMult)
--   Dot = { Ticks, Interval, Fraction } → dano por tempo depois do impacto (Fraction do dano por tique)
--   Chain = { Jumps, Range, Falloff } → salta para os alvos mais próximos
--   Form = forma da magia (sem Form = cai no ponto mirado, como sempre):
--     "Self" → explode em volta do corpo de quem lança (Radius = área)
--     "Beam" → feixe reto da mão até o alcance/obstáculo; acerta tudo na linha (Radius = largura)
--     "Dash" → quem lança avança até o ponto mirado (Speed = studs/s) e acerta tudo no caminho
--   Charge = { Max, MinMult, MaxMult } → segurar a tecla carrega (até Max s): dano e tamanho vão de
--     MinMult (soltou na hora) a MaxMult (carga cheia). Quem carrega anda mais devagar (ChargeWalkMult).

export type Spell = {
	Id: string,
	Name: string,
	Element: string, -- ElementConfig.Order
	Tier: number, -- 1..5 (poder, mana e recarga)
	MinRank: number, -- rank mínimo do elemento (1 = Aprendiz ... 5 = Arquimago)
	Visual: string,
	Range: number, -- distância máxima da mira (studs)
	Radius: number, -- área do impacto (studs)
	CastTime: number, -- conjuração (círculo de runas na mão) antes de soltar
	Speed: number?, -- projétil: studs/s
	ImpactDelay: number?, -- sem projétil: tempo até o impacto
	Color: Color3,
	Color2: Color3,
	Description: string,
	Starter: boolean?, -- já vem desbloqueada
	Hits: number?,
	HitInterval: number?,
	Slow: { Mult: number, Duration: number }?,
	Dot: { Ticks: number, Interval: number, Fraction: number }?,
	Chain: { Jumps: number, Range: number, Falloff: number }?,
	Form: string?, -- "Self" | "Beam" | "Dash"
	Charge: { Max: number, MinMult: number, MaxMult: number }?,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local SpellConfig = {}

-- Poder base, mana e recarga por tier (seção 5.4)
SpellConfig.Tiers = {
	{ Power = 20, Mana = 12, Cooldown = 1.5 },
	{ Power = 35, Mana = 22, Cooldown = 3 },
	{ Power = 55, Mana = 35, Cooldown = 5 },
	{ Power = 80, Mana = 50, Cooldown = 8 },
	{ Power = 120, Mana = 85, Cooldown = 14 },
}

-- Fórmula (seção 5.3): Poder × (1 + Intelecto × StatScaling) × MultRank × MultMagia × (Lua de Sangue ? BloodMoonMult : 1)
SpellConfig.StatScaling = 0.03
SpellConfig.BloodMoonMult = 1.15
SpellConfig.FaithElements = { Sagrado = true } -- Fé substitui Intelecto nestes elementos (e nas curas)

-- Visuais que existem no SpellVFX (nomes do Mage Legends)
SpellConfig.Visuals = {
	"Fireball", "IceSpear", "Lightning", "Meteor", "Judgement", "Wave", "Barrage", "Spikes", "Vortex", "Rain",
	"Nova", "Pillar", "Poison", "VoidOrb", "ChainLightning", "Phoenix", "Rift", "Breath", "Starfall",
	"BlackHole", "Apocalypse", "WandBolt",
	-- feitos no Olhos de Aurora (VFX/SpellForms)
	"SpearRain", "ThunderCrown", "ArcBeam", "FlameDash",
}

-- Carga e formas (Fase 3 da jogabilidade)
SpellConfig.ChargeWalkMult = 0.55 -- velocidade de quem está carregando
SpellConfig.ChargeTimeout = 6 -- carga esquecida (segurou e não soltou) é descartada depois disso
SpellConfig.DashSlack = 1.35 -- o servidor aceita o avanço até Range × isto (atraso de rede)

-- Os efeitos usam os nomes de elemento do Mage Legends (partículas e sons por elemento)
SpellConfig.VfxElement = {
	Fogo = "Fire", Gelo = "Ice", Natureza = "Nature", Vento = "Wind", Arcano = "Arcane",
	Raio = "Lightning", Estelar = "Star", Vazio = "Void", Sagrado = "Holy",
}

SpellConfig.Spells = {
	-- Fogo
	{ Id = "BolaDeFogoSimples", Name = "Bola de Fogo Simples", Element = "Fogo", Tier = 1, MinRank = 1, Visual = "Fireball", Range = 60, Radius = 6, CastTime = 0.25, Speed = 90, Color = rgb(255, 120, 30), Color2 = rgb(255, 230, 140), Description = "Uma bola de fogo básica.", Starter = true },
	{ Id = "SoproDoDragao", Name = "Sopro do Dragão", Element = "Fogo", Tier = 3, MinRank = 3, Visual = "Breath", Range = 120, Radius = 22, CastTime = 0.5, ImpactDelay = 0.35, Color = rgb(255, 90, 20), Color2 = rgb(255, 220, 90), Description = "Uma onda de fogo de dragão." },
	{ Id = "FenixArdente", Name = "Fênix Ardente", Element = "Fogo", Tier = 4, MinRank = 4, Visual = "Phoenix", Range = 125, Radius = 22, CastTime = 0.55, Speed = 100, Color = rgb(255, 140, 30), Color2 = rgb(255, 240, 150), Description = "Pássaros de fogo mergulham sobre o alvo." },
	{ Id = "ChuvaDeFogoCelestial", Name = "Chuva de Fogo Celestial", Element = "Fogo", Tier = 5, MinRank = 5, Visual = "Rain", Range = 130, Radius = 26, CastTime = 0.7, ImpactDelay = 0.7, Color = rgb(255, 120, 30), Color2 = rgb(255, 220, 120), Description = "Bolas de fogo caem do céu como chuva.", Hits = 3, HitInterval = 0.35 },
	-- Gelo
	{ Id = "LancaDeGelo", Name = "Lança de Gelo", Element = "Gelo", Tier = 1, MinRank = 1, Visual = "IceSpear", Range = 80, Radius = 10, CastTime = 0.3, Speed = 140, Color = rgb(130, 210, 255), Color2 = rgb(240, 250, 255), Description = "Uma lança de cristal de gelo veloz." },
	{ Id = "Nevasca", Name = "Nevasca", Element = "Gelo", Tier = 2, MinRank = 2, Visual = "Rain", Range = 85, Radius = 14, CastTime = 0.45, ImpactDelay = 0.5, Color = rgb(170, 225, 255), Color2 = rgb(255, 255, 255), Description = "Uma chuva de estilhaços de gelo cai do céu.", Hits = 3, HitInterval = 0.3 },
	{ Id = "PrisaoGlacial", Name = "Prisão Glacial", Element = "Gelo", Tier = 3, MinRank = 3, Visual = "Spikes", Range = 85, Radius = 15, CastTime = 0.45, ImpactDelay = 0.2, Color = rgb(150, 220, 255), Color2 = rgb(230, 245, 255), Description = "Pilares de gelo aprisionam a área (lentidão).", Slow = { Mult = 0.5, Duration = 3 } },
	-- Natureza
	{ Id = "EspinhosDeRaiz", Name = "Espinhos de Raiz", Element = "Natureza", Tier = 1, MinRank = 1, Visual = "Spikes", Range = 70, Radius = 10, CastTime = 0.35, ImpactDelay = 0.15, Color = rgb(90, 170, 60), Color2 = rgb(140, 100, 60), Description = "Raízes pontiagudas brotam do chão." },
	{ Id = "EsferaVenenosa", Name = "Esfera Venenosa", Element = "Natureza", Tier = 2, MinRank = 2, Visual = "Poison", Range = 75, Radius = 11, CastTime = 0.3, Speed = 85, Color = rgb(120, 230, 60), Color2 = rgb(200, 255, 120), Description = "Esfera tóxica que explode em nuvem venenosa (dano por tempo).", Dot = { Ticks = 4, Interval = 1, Fraction = 0.2 } },
	-- Vento
	{ Id = "RajadaDeVento", Name = "Rajada de Vento", Element = "Vento", Tier = 1, MinRank = 1, Visual = "Wave", Range = 65, Radius = 8, CastTime = 0.25, Speed = 70, Color = rgb(200, 245, 255), Color2 = rgb(255, 255, 255), Description = "Uma onda de vento cortante que avança pelo chão." },
	{ Id = "FuracaoEsmeralda", Name = "Furacão Esmeralda", Element = "Vento", Tier = 3, MinRank = 3, Visual = "Vortex", Range = 80, Radius = 13, CastTime = 0.4, ImpactDelay = 0.3, Color = rgb(60, 220, 140), Color2 = rgb(200, 255, 220), Description = "Um furacão verde que gira e suga tudo ao redor.", Hits = 3, HitInterval = 0.3 },
	-- Arcano
	{ Id = "FaiscasArcanas", Name = "Faíscas Arcanas", Element = "Arcano", Tier = 1, MinRank = 1, Visual = "Barrage", Range = 70, Radius = 8, CastTime = 0.3, Speed = 110, Color = rgb(180, 120, 255), Color2 = rgb(255, 220, 255), Description = "Cinco mísseis mágicos que perseguem o alvo." },
	{ Id = "ApocalipseArcano", Name = "Apocalipse Arcano", Element = "Arcano", Tier = 5, MinRank = 5, Visual = "Apocalypse", Range = 160, Radius = 32, CastTime = 1.0, ImpactDelay = 0.9, Color = rgb(255, 255, 255), Color2 = rgb(255, 60, 200), Description = "O fim de tudo: luz, fogo e estrelas de uma só vez." },
	-- Raio
	{ Id = "RaioArcano", Name = "Raio Arcano", Element = "Raio", Tier = 1, MinRank = 1, Visual = "Lightning", Range = 90, Radius = 12, CastTime = 0.35, ImpactDelay = 0.05, Color = rgb(255, 240, 90), Color2 = rgb(255, 255, 255), Description = "Um raio instantâneo saindo da mão/cajado." },
	{ Id = "CorrenteDeTrovoes", Name = "Corrente de Trovões", Element = "Raio", Tier = 2, MinRank = 2, Visual = "ChainLightning", Range = 95, Radius = 14, CastTime = 0.35, Speed = 160, Color = rgb(120, 200, 255), Color2 = rgb(255, 255, 160), Description = "Esferas elétricas em sequência.", Chain = { Jumps = 3, Range = 18, Falloff = 0.7 } },
	{ Id = "TempestadeEletrica", Name = "Tempestade Elétrica", Element = "Raio", Tier = 4, MinRank = 4, Visual = "Pillar", Range = 100, Radius = 17, CastTime = 0.5, ImpactDelay = 0.45, Color = rgb(255, 245, 120), Color2 = rgb(140, 200, 255), Description = "Uma coluna de raios desce das nuvens." },
	-- Estelar
	{ Id = "MeteoroAstral", Name = "Meteoro Astral", Element = "Estelar", Tier = 2, MinRank = 2, Visual = "Meteor", Range = 110, Radius = 18, CastTime = 0.6, ImpactDelay = 0.8, Color = rgb(170, 80, 255), Color2 = rgb(255, 200, 255), Description = "Um meteoro em chamas cai sobre o alvo." },
	{ Id = "ChuvaDeEstrelas", Name = "Chuva de Estrelas", Element = "Estelar", Tier = 3, MinRank = 3, Visual = "Starfall", Range = 115, Radius = 20, CastTime = 0.6, ImpactDelay = 0.7, Color = rgb(255, 220, 120), Color2 = rgb(200, 150, 255), Description = "Dezenas de estrelas cadentes atingem a área.", Hits = 3, HitInterval = 0.25 },
	{ Id = "NovaEstelar", Name = "Nova Estelar", Element = "Estelar", Tier = 4, MinRank = 4, Visual = "Nova", Range = 115, Radius = 22, CastTime = 0.65, ImpactDelay = 0.4, Color = rgb(255, 180, 255), Color2 = rgb(255, 255, 255), Description = "Uma estrela explode em anéis de luz." },
	-- Vazio
	{ Id = "EsferaDoVazio", Name = "Esfera do Vazio", Element = "Vazio", Tier = 2, MinRank = 2, Visual = "VoidOrb", Range = 115, Radius = 18, CastTime = 0.45, Speed = 75, Color = rgb(110, 30, 200), Color2 = rgb(20, 0, 40), Description = "Uma esfera de escuridão que devora a luz." },
	{ Id = "RupturaDimensional", Name = "Ruptura Dimensional", Element = "Vazio", Tier = 3, MinRank = 3, Visual = "Rift", Range = 120, Radius = 22, CastTime = 0.55, Speed = 60, Color = rgb(160, 50, 255), Color2 = rgb(10, 0, 20), Description = "Uma fenda no espaço rasga o chão." },
	{ Id = "BuracoNegro", Name = "Buraco Negro", Element = "Vazio", Tier = 5, MinRank = 5, Visual = "BlackHole", Range = 125, Radius = 25, CastTime = 0.7, ImpactDelay = 0.6, Color = rgb(40, 0, 70), Color2 = rgb(200, 120, 255), Description = "Um buraco negro que esmaga tudo ao redor.", Hits = 3, HitInterval = 0.3 },
	-- Sagrado
	{ Id = "LancaDivina", Name = "Lança Divina", Element = "Sagrado", Tier = 2, MinRank = 2, Visual = "IceSpear", Range = 140, Radius = 22, CastTime = 0.55, Speed = 180, Color = rgb(255, 215, 90), Color2 = rgb(255, 255, 230), Description = "Uma lança dourada de luz pura." },
	{ Id = "JulgamentoDoCaos", Name = "Julgamento do Caos", Element = "Sagrado", Tier = 5, MinRank = 5, Visual = "Judgement", Range = 145, Radius = 28, CastTime = 0.8, ImpactDelay = 0.6, Color = rgb(255, 40, 100), Color2 = rgb(255, 210, 60), Description = "Um pilar do caos desce dos céus." },
	-- Formas novas (Fase 3 da jogabilidade): em volta do corpo, chuva do céu, feixe e investida
	{ Id = "CoroaDeTrovoes", Name = "Coroa de Trovões", Element = "Raio", Tier = 2, MinRank = 1, Visual = "ThunderCrown", Form = "Self", Range = 0, Radius = 16, CastTime = 0.3, ImpactDelay = 0.08, Color = rgb(110, 180, 255), Color2 = rgb(235, 250, 255), Description = "Raios explodem em volta do seu corpo.", Starter = true, Hits = 2, HitInterval = 0.25 },
	{ Id = "LancasDaAurora", Name = "Lanças da Aurora", Element = "Sagrado", Tier = 2, MinRank = 1, Visual = "SpearRain", Range = 110, Radius = 14, CastTime = 0.3, ImpactDelay = 0.55, Color = rgb(255, 225, 120), Color2 = rgb(255, 255, 235), Description = "Segure para carregar: lanças de luz caem do céu.", Starter = true, Hits = 4, HitInterval = 0.18, Charge = { Max = 1.2, MinMult = 0.7, MaxMult = 1.6 } },
	{ Id = "FeixeArcano", Name = "Feixe Arcano", Element = "Arcano", Tier = 2, MinRank = 1, Visual = "ArcBeam", Form = "Beam", Range = 95, Radius = 3, CastTime = 0.15, ImpactDelay = 0.05, Color = rgb(190, 110, 255), Color2 = rgb(255, 235, 255), Description = "Segure para carregar: um feixe que atravessa tudo na linha.", Starter = true, Charge = { Max = 1.5, MinMult = 0.6, MaxMult = 2 } },
	{ Id = "InvestidaFlamejante", Name = "Investida Flamejante", Element = "Fogo", Tier = 1, MinRank = 1, Visual = "FlameDash", Form = "Dash", Range = 38, Radius = 6, CastTime = 0.1, Speed = 120, Color = rgb(255, 110, 30), Color2 = rgb(255, 225, 120), Description = "Avança em chamas e queima tudo no caminho.", Starter = true },
} :: { Spell }

-- Ataque básico do cajado: troca o clique quando há um cajado equipado (sem mana, recarga curta)
SpellConfig.StaffBolt = {
	Id = "DisparoDoCajado", Name = "Disparo do Cajado", Element = "Arcano", Visual = "WandBolt",
	Range = 70, Radius = 3.5, Speed = 170, CastTime = 0, Cooldown = 0.45, Power = 8,
	Color = rgb(190, 140, 255), Color2 = rgb(255, 255, 255),
}

-- Maestria (seção 5.2): cada magia que acerta algo dá XP de maestria do seu elemento
SpellConfig.MasteryPerHit = { 6, 9, 13, 18, 25 } -- por tier

local byId: { [string]: Spell } = {}
for _, spell in SpellConfig.Spells do
	assert(not byId[spell.Id], "SpellConfig: Id repetido " .. spell.Id)
	byId[spell.Id] = spell
end

function SpellConfig.get(id: string): Spell?
	return byId[id]
end

return SpellConfig
