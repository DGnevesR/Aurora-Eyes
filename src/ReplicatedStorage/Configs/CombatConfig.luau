--!strict
-- CombatConfig — todos os números do combate corpo a corpo e à distância (Fase 2).
-- Tempos em segundos, distâncias em studs. Os custos de stamina ficam em StatsConfig.Costs.

local CombatConfig = {}

-- Dano físico = BaseDamage(arma) × Combo[i] × (1 + Atributo × StatScaling) × MultFísico × (crítico ? CritMult : 1)
CombatConfig.StatScaling = 0.03

CombatConfig.Crit = {
	BaseChance = 0.05,
	PerDestreza = 0.005, -- +0,5% por ponto de Destreza
	MaxChance = 0.5,
	Mult = 1.6,
}

-- Armas leves (escala Destreza) ficam mais rápidas com Destreza
CombatConfig.AttackSpeed = {
	PerDestreza = 0.01, -- +1% por ponto acima de 5
	Max = 1.3,
}

CombatConfig.ComboResetTime = 0.9 -- passou disso depois do golpe, o combo volta ao 1º
CombatConfig.InputBuffer = 0.15 -- tolerância do servidor para pedidos um pouco adiantados

export type WeaponType = {
	DisplayName: string,
	Scaling: "Forca" | "Destreza",
	Combo: { number }, -- multiplicador de cada golpe do combo
	Windup: number, -- tempo até a hitbox
	Recovery: number, -- tempo depois da hitbox até poder agir de novo
	Hitbox: Vector3, -- caixa à frente do personagem
	HitboxOffset: number,
	HeavyMult: number,
	HeavyWindup: number,
	Ranged: boolean?,
	Range: number?, -- só armas à distância
	Hand: "Right" | "Left" | "Both",
}

CombatConfig.WeaponTypes = {
	Unarmed = {
		DisplayName = "Punhos", Scaling = "Forca", Combo = { 0.8, 0.8, 1.1 },
		Windup = 0.12, Recovery = 0.2, Hitbox = Vector3.new(5, 5, 5), HitboxOffset = 3,
		HeavyMult = 1.8, HeavyWindup = 0.18, Hand = "Right",
	},
	ShortSword = {
		DisplayName = "Espada", Scaling = "Forca", Combo = { 1.0, 1.0, 1.4 },
		Windup = 0.16, Recovery = 0.24, Hitbox = Vector3.new(7, 5, 7), HitboxOffset = 3.8,
		HeavyMult = 2.2, HeavyWindup = 0.22, Hand = "Right",
	},
	Greatsword = {
		DisplayName = "Espadão", Scaling = "Forca", Combo = { 1.0, 1.1, 1.6 },
		Windup = 0.3, Recovery = 0.4, Hitbox = Vector3.new(10, 6, 8), HitboxOffset = 4.5,
		HeavyMult = 2.6, HeavyWindup = 0.35, Hand = "Right",
	},
	Axe = {
		DisplayName = "Machado", Scaling = "Forca", Combo = { 1.0, 1.2, 1.5 },
		Windup = 0.24, Recovery = 0.32, Hitbox = Vector3.new(7, 6, 7), HitboxOffset = 3.8,
		HeavyMult = 2.5, HeavyWindup = 0.3, Hand = "Right",
	},
	Daggers = {
		DisplayName = "Adagas", Scaling = "Destreza", Combo = { 0.9, 0.9, 1.3 },
		Windup = 0.09, Recovery = 0.14, Hitbox = Vector3.new(5, 5, 6), HitboxOffset = 3.2,
		HeavyMult = 2.0, HeavyWindup = 0.14, Hand = "Both",
	},
	Bow = {
		DisplayName = "Arco", Scaling = "Destreza", Combo = { 1.0 },
		Windup = 0.12, Recovery = 0.3, Hitbox = Vector3.zero, HitboxOffset = 0,
		HeavyMult = 2.2, HeavyWindup = 0.05, Ranged = true, Range = 140, Hand = "Left",
	},
	Staff = {
		-- Na Fase 3 o clique com cajado vira o "Disparo do Cajado"; por enquanto bate como bastão
		DisplayName = "Cajado", Scaling = "Forca", Combo = { 0.8, 0.8, 1.0 },
		Windup = 0.18, Recovery = 0.28, Hitbox = Vector3.new(7, 5, 7), HitboxOffset = 3.8,
		HeavyMult = 1.8, HeavyWindup = 0.24, Hand = "Right",
	},
} :: { [string]: WeaponType }

CombatConfig.Heavy = {
	HoldThreshold = 0.25, -- segurar mais que isso começa a carregar (soltar antes = golpe leve)
	ChargeTime = 0.6, -- tempo mínimo de carga para sair o ataque pesado
	ChargeWalkMult = 0.55,
	HitboxScale = 1.2, -- hitbox do pesado = hitbox da arma × isto
}

CombatConfig.Block = {
	DamageReduction = 0.8, -- bloqueio corta 80% do dano
	ParryWindow = 0.2, -- bloquear até 0,2 s antes do golpe = aparar (0 de dano)
	ParryCooldown = 0.6, -- só abre outra janela de aparar depois disto (impede abrir/fechar a guarda sem parar)
	FacingDot = 0.2, -- só bloqueia golpes vindos da frente
	WalkMult = 0.5,
	GuardBreakStun = 0.8, -- sem stamina para segurar o golpe: guarda quebra
}

CombatConfig.Dodge = {
	Distance = 14,
	DistancePerAgilidade = 0.15,
	Duration = 0.32,
	IFramesBase = 0.22,
	IFramesPerAgilidade = 0.004,
	IFramesMax = 0.4,
	Cooldown = 0.5,
}

CombatConfig.Sprint = {
	SpeedMult = 1.5,
	MinStaminaToStart = 10,
}

CombatConfig.Feedback = {
	HitStop = 0.06, -- congela a animação de quem acertou
	HeavyHitStop = 0.12,
	ShakeLight = 0.25,
	ShakeHeavy = 0.6,
	ShakeTaken = 0.45,
	-- Sensação (Fase 4 da jogabilidade, VFX/MeleeFx)
	LungeSpeed = 16, -- passo à frente a cada golpe do combo (studs/s durante o windup)
	HeavyLungeSpeed = 26,
	AfterimageCount = 3, -- fantasmas da esquiva
	HitSparkColor = Color3.fromRGB(255, 236, 190),
	ParryColor = Color3.fromRGB(255, 230, 120),
}

CombatConfig.Camera = {
	ShoulderOffset = Vector3.new(1.8, 0.6, 0),
}

return CombatConfig
