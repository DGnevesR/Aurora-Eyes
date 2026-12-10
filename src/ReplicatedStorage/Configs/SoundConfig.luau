--!strict
-- SoundConfig — biblioteca de sons (IDs reaproveitados do Mage Legends: Creator Store/licenciados).
-- Pitch = faixa aleatória para não soar repetitivo. A Fase 9 completa (música, ambiente, volumes).

-- Cut = corta o som depois de N segundos (áudios longos usados como efeito curto)
export type SoundDef = { Id: number, Volume: number, Pitch: { number }?, Cut: number? }

local SoundConfig = {
	Swing = { Id = 9120713942, Volume = 0.35, Pitch = { 1.5, 1.8 } },
	SwingHeavy = { Id = 9120713942, Volume = 0.55, Pitch = { 1.0, 1.15 } },
	Hit = { Id = 98168954865521, Volume = 0.5, Pitch = { 0.9, 1.15 } },
	HitHeavy = { Id = 138533090376585, Volume = 0.6, Pitch = { 1.1, 1.25 } },
	Charge = { Id = 91185928326622, Volume = 0.45, Pitch = { 1.05, 1.2 } },
	Block = { Id = 106443875576213, Volume = 0.55, Pitch = { 1.1, 1.25 } },
	Parry = { Id = 100345690168189, Volume = 0.6, Pitch = { 1.3, 1.5 } },
	Dodge = { Id = 119573908217733, Volume = 0.45, Pitch = { 1.0, 1.15 } },
	Bow = { Id = 84168736164752, Volume = 0.5, Pitch = { 0.8, 0.95 } },
	Fail = { Id = 87437544236708, Volume = 0.4, Pitch = { 0.6, 0.7 } },
	Click = { Id = 87437544236708, Volume = 0.3, Pitch = { 0.95, 1.05 } },
	-- Magias (Fase 3, mesmos áudios do Mage Legends)
	CastArcane = { Id = 93989620006639, Volume = 0.95, Pitch = { 0.95, 1.1 } },
	CastStar = { Id = 80984744087391, Volume = 0.9, Pitch = { 0.95, 1.1 } },
	CastFire = { Id = 9117985933, Volume = 0.95, Pitch = { 0.9, 1.1 } },
	CastFire2 = { Id = 115361160519930, Volume = 0.7, Pitch = { 0.95, 1.1 }, Cut = 1.6 },
	CastIce = { Id = 97439969644039, Volume = 0.9, Pitch = { 1.0, 1.15 } },
	CastIce2 = { Id = 105830999775453, Volume = 0.7, Pitch = { 0.95, 1.1 } },
	CastLightning = { Id = 98753363372264, Volume = 0.85, Pitch = { 0.95, 1.1 } },
	CastLightning2 = { Id = 117106477063370, Volume = 0.7, Pitch = { 0.95, 1.1 }, Cut = 1.6 },
	CastWind = { Id = 9120713942, Volume = 0.95, Pitch = { 0.9, 1.1 } },
	CastVoid = { Id = 9119466852, Volume = 0.9, Pitch = { 0.8, 0.95 } },
	WandBolt = { Id = 139366885078517, Volume = 0.45, Pitch = { 1.3, 1.6 } },
	WandPop = { Id = 84168736164752, Volume = 0.35, Pitch = { 1.2, 1.5 } },
	ImpactFire = { Id = 139900006476219, Volume = 0.95, Pitch = { 0.9, 1.1 } },
	ImpactFire2 = { Id = 70761037399774, Volume = 0.6, Pitch = { 0.9, 1.1 }, Cut = 1.8 },
	ImpactIce = { Id = 9114855870, Volume = 0.95, Pitch = { 0.95, 1.15 } },
	ImpactLightning = { Id = 100345690168189, Volume = 0.95, Pitch = { 0.9, 1.1 } },
	ImpactLightning2 = { Id = 90125317450186, Volume = 0.6, Pitch = { 0.95, 1.1 }, Cut = 1.8 },
	ImpactThunder = { Id = 93403424380357, Volume = 0.85, Pitch = { 0.9, 1.05 } },
	ImpactWind = { Id = 9114376067, Volume = 0.85, Pitch = { 0.9, 1.1 } },
	ImpactNature = { Id = 9118692384, Volume = 0.95, Pitch = { 0.9, 1.1 } },
	ImpactArcane = { Id = 118074575456339, Volume = 0.9, Pitch = { 0.95, 1.1 } },
	ImpactStar = { Id = 117365336140725, Volume = 0.9, Pitch = { 1.0, 1.15 } },
	ImpactVoid = { Id = 121616718537690, Volume = 0.95, Pitch = { 0.75, 0.9 } },
	Boom = { Id = 138533090376585, Volume = 0.75, Pitch = { 0.85, 1.0 } },
	Heal = { Id = 135385970610304, Volume = 0.5, Pitch = { 1, 1.1 } },
	Shield = { Id = 106443875576213, Volume = 0.5, Pitch = { 0.9, 1 } },
	Dash = { Id = 119573908217733, Volume = 0.5, Pitch = { 0.95, 1.1 } },
	Teleport = { Id = 108156925383225, Volume = 0.5, Pitch = { 0.95, 1.05 } },
	Slam = { Id = 91288569991875, Volume = 0.6, Pitch = { 0.9, 1.05 } },
	RankUp = { Id = 1840076509, Volume = 0.6 },
} :: { [string]: SoundDef }

return SoundConfig
