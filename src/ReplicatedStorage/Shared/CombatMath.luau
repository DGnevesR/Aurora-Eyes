--!strict
-- CombatMath — fórmulas puras do combate físico (servidor = valor oficial; cliente = tempos de
-- animação e prévia). Números em Configs/CombatConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)

local BASE = StatsConfig.BaseAttributeValue

local CombatMath = {}

export type Weapon = {
	ItemId: string, -- "" = punhos
	BaseDamage: number,
	TypeId: string,
	Type: CombatConfig.WeaponType,
}

-- Resolve a arma a partir do ItemId equipado ("" ou inválido = punhos)
function CombatMath.weapon(itemId: string?): Weapon
	local def = if itemId then ItemConfig.Items[itemId] else nil
	if def and def.WeaponType and CombatConfig.WeaponTypes[def.WeaponType] then
		return {
			ItemId = itemId :: string,
			BaseDamage = def.BaseDamage or ItemConfig.UnarmedDamage,
			TypeId = def.WeaponType,
			Type = CombatConfig.WeaponTypes[def.WeaponType],
		}
	end
	return { ItemId = "", BaseDamage = ItemConfig.UnarmedDamage, TypeId = "Unarmed", Type = CombatConfig.WeaponTypes.Unarmed }
end

function CombatMath.critChance(attrs: { [string]: number }): number
	local c = CombatConfig.Crit
	return math.min(c.MaxChance, c.BaseChance + (attrs.Destreza or BASE) * c.PerDestreza)
end

-- Multiplicador de velocidade de ataque (só armas que escalam com Destreza)
function CombatMath.attackSpeed(attrs: { [string]: number }, weapon: Weapon): number
	if weapon.Type.Scaling ~= "Destreza" then
		return 1
	end
	local a = CombatConfig.AttackSpeed
	return math.clamp(1 + ((attrs.Destreza or BASE) - BASE) * a.PerDestreza, 1, a.Max)
end

-- Tempos de um golpe já com a velocidade de ataque: (até a hitbox, duração total)
function CombatMath.swingTimes(attrs: { [string]: number }, weapon: Weapon, heavy: boolean): (number, number)
	local speed = CombatMath.attackSpeed(attrs, weapon)
	local windup = (if heavy then weapon.Type.HeavyWindup else weapon.Type.Windup) / speed
	local total = windup + weapon.Type.Recovery / speed
	return windup, total
end

-- Dano bruto de um golpe (antes da defesa/resistência do alvo)
function CombatMath.physicalDamage(
	attrs: { [string]: number },
	multPhysical: number,
	weapon: Weapon,
	comboIndex: number,
	heavy: boolean,
	crit: boolean
): number
	local stat = attrs[weapon.Type.Scaling] or BASE
	local move = if heavy then weapon.Type.HeavyMult else (weapon.Type.Combo[comboIndex] or 1)
	local damage = weapon.BaseDamage * move * (1 + stat * CombatConfig.StatScaling) * multPhysical
	if crit then
		damage *= CombatConfig.Crit.Mult
	end
	return damage
end

function CombatMath.dodgeIFrames(attrs: { [string]: number }): number
	local d = CombatConfig.Dodge
	return math.min(d.IFramesMax, d.IFramesBase + ((attrs.Agilidade or BASE) - BASE) * d.IFramesPerAgilidade)
end

function CombatMath.dodgeDistance(attrs: { [string]: number }): number
	local d = CombatConfig.Dodge
	return d.Distance + ((attrs.Agilidade or BASE) - BASE) * d.DistancePerAgilidade
end

return CombatMath
