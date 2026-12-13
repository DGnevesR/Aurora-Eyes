--!strict
-- SpellMath — fórmulas puras de magia (servidor = valor oficial; cliente = prévia no Grimório/HUD).
-- Números em Configs/SpellConfig, SupportConfig e ElementConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)

local BASE = StatsConfig.BaseAttributeValue

local SpellMath = {}

-- Magia de combate ou de suporte pelo Id
function SpellMath.find(id: string): (SpellConfig.Spell?, SupportConfig.Support?)
	return SpellConfig.get(id), SupportConfig.get(id)
end

function SpellMath.rankMult(rank: number): number
	local r = ElementConfig.Ranks[math.clamp(rank, 1, #ElementConfig.Ranks)]
	return r.DamageMult
end

-- Atributo que escala a magia: Fé nos elementos sagrados, Intelecto no resto
function SpellMath.scalingStat(element: string): string
	return if SpellConfig.FaithElements[element] then "Fe" else "Intelecto"
end

-- Bônus dos itens equipados (cajado: MagicPower; grimório: ManaCostReduction)
function SpellMath.itemBonus(equipped: { string }, field: string): number
	local total = 0
	for _, id in equipped do
		local def = ItemConfig.Items[id] :: any
		if def and type(def[field]) == "number" then
			total += def[field]
		end
	end
	return total
end

-- Dano de uma magia de combate antes da defesa do alvo (seção 5.3)
function SpellMath.damage(
	attrs: { [string]: number },
	multMagic: number,
	spell: SpellConfig.Spell,
	rank: number,
	bloodMoon: boolean,
	magicPower: number?
): number
	local tier = SpellConfig.Tiers[spell.Tier]
	local stat = attrs[SpellMath.scalingStat(spell.Element)] or BASE
	local damage = tier.Power
		* (1 + stat * SpellConfig.StatScaling)
		* SpellMath.rankMult(rank)
		* multMagic
		* (1 + (magicPower or 0))
	if bloodMoon then
		damage *= SpellConfig.BloodMoonMult
	end
	return damage
end

-- Dano do Disparo do Cajado (sem rank: é o ataque básico)
function SpellMath.staffDamage(attrs: { [string]: number }, multMagic: number, magicPower: number?): number
	local bolt = SpellConfig.StaffBolt
	return bolt.Power * (1 + (attrs.Intelecto or BASE) * SpellConfig.StatScaling) * multMagic * (1 + (magicPower or 0))
end

function SpellMath.manaCost(baseMana: number, reduction: number?): number
	return math.max(0, math.floor(baseMana * (1 - math.clamp(reduction or 0, 0, 0.9)) + 0.5))
end

function SpellMath.combatMana(spell: SpellConfig.Spell, reduction: number?): number
	return SpellMath.manaCost(SpellConfig.Tiers[spell.Tier].Mana, reduction)
end

function SpellMath.cooldown(spell: SpellConfig.Spell): number
	return SpellConfig.Tiers[spell.Tier].Cooldown
end

-- Tempo entre soltar a magia e o impacto (projétil: distância / velocidade)
function SpellMath.travelTime(spell: { Speed: number?, ImpactDelay: number? }, distance: number): number
	if spell.Speed and spell.Speed > 0 then
		return distance / spell.Speed
	end
	return spell.ImpactDelay or 0
end

-- Cura: % da vida máxima, um pouco maior com Fé
function SpellMath.healFraction(support: SupportConfig.Support, attrs: { [string]: number }): number
	local faith = math.max(0, (attrs.Fe or BASE) - BASE)
	return support.Value / 100 * (1 + faith * SupportConfig.FaithHealScaling)
end

-- Multiplicador da carga (0 = soltou na hora, 1 = carga cheia); 1 se a magia não carrega
function SpellMath.chargeMult(spell: SpellConfig.Spell, fraction: number): number
	local c = spell.Charge
	if not c then
		return 1
	end
	return c.MinMult + (c.MaxMult - c.MinMult) * math.clamp(fraction, 0, 1)
end

-- Desbloqueada? (as Starter já vêm abertas sem precisar estar no save)
function SpellMath.isUnlocked(id: string, unlocked: { [string]: boolean }): boolean
	local spell, support = SpellMath.find(id)
	local def: any = spell or support
	return def ~= nil and (def.Starter == true or unlocked[id] == true)
end

-- Maestria necessária para a Provação do próximo rank (nil = rank máximo)
function SpellMath.masteryToNext(rank: number): number?
	local r = ElementConfig.Ranks[rank]
	return r and r.MasteryToNext
end

return SpellMath
