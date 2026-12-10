--!strict
-- StatsMath — fórmulas puras (sem estado, sem serviços). Usado pelo servidor (valor oficial)
-- e pelo cliente (prévia na tela de atributos). Todos os números vêm de StatsConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)

export type Attributes = { [string]: number }

local StatsMath = {}

local BASE = StatsConfig.BaseAttributeValue

-- Pontos gastos num atributo (acima do valor inicial)
function StatsMath.spent(attrs: Attributes, name: string): number
	return math.max(0, (attrs[name] or BASE) - BASE)
end

function StatsMath.totalSpent(attrs: Attributes): number
	local total = 0
	for _, name in StatsConfig.AttributeOrder do
		total += StatsMath.spent(attrs, name)
	end
	return total
end

-- Nível do personagem = total de pontos gastos + 1
function StatsMath.level(attrs: Attributes): number
	return StatsMath.totalSpent(attrs) + 1
end

-- XP para subir 1 ponto estando no nível dado
function StatsMath.pointCost(level: number): number
	return math.floor(StatsConfig.XPCost.Base * StatsConfig.XPCost.Growth ^ (level - 1))
end

-- XP total para comprar `count` pontos a partir do nível `level`
function StatsMath.costForPoints(level: number, count: number): number
	local total = 0
	for i = 0, count - 1 do
		total += StatsMath.pointCost(level + i)
	end
	return total
end

-- Proporção Arcano (seção 4.4): 0 = 100% Corpo, 1 = 100% Arcano
function StatsMath.pArcano(attrs: Attributes): number
	local arcano, corpo = 0, 0
	for name, def in StatsConfig.Attributes do
		if def.Path == "Arcano" then
			arcano += StatsMath.spent(attrs, name)
		elseif def.Path == "Corpo" then
			corpo += StatsMath.spent(attrs, name)
		end
	end
	if arcano + corpo == 0 then
		return StatsConfig.Specialization.NeutralRatio
	end
	return arcano / (arcano + corpo)
end

function StatsMath.multipliers(attrs: Attributes): (number, number)
	local p = StatsMath.pArcano(attrs)
	local s = StatsConfig.Specialization
	return s.Min + s.Range * p, s.Min + s.Range * (1 - p) -- MultMagia, MultFísico
end

function StatsMath.maxHealth(attrs: Attributes): number
	return StatsConfig.Health.Base + (attrs.Vigor or BASE) * StatsConfig.Health.PerVigor
end

function StatsMath.maxMana(attrs: Attributes): number
	return StatsConfig.Mana.Base + (attrs.Sabedoria or BASE) * StatsConfig.Mana.PerSabedoria
end

function StatsMath.manaRegen(attrs: Attributes): number
	return StatsConfig.Mana.RegenBase + (attrs.Sabedoria or BASE) * StatsConfig.Mana.RegenPerSabedoria
end

function StatsMath.maxStamina(attrs: Attributes): number
	return StatsConfig.Stamina.Base + (attrs.Folego or BASE) * StatsConfig.Stamina.PerFolego
end

function StatsMath.staminaRegen(attrs: Attributes): number
	return StatsConfig.Stamina.RegenPerSecond + (attrs.Folego or BASE) * StatsConfig.Stamina.RegenPerFolego
end

-- Fração do dano que a Defesa corta (retorno decrescente)
function StatsMath.defenseReduction(defense: number): number
	local d = StatsConfig.Defense
	if defense <= 0 then
		return 0
	end
	return math.min(d.MaxReduction, defense / (defense + d.K))
end

function StatsMath.walkSpeed(attrs: Attributes): number
	local m = StatsConfig.Movement
	local speed = m.BaseWalkSpeed + ((attrs.Agilidade or BASE) - BASE) * m.WalkSpeedPerAgilidade
	return math.clamp(speed, m.BaseWalkSpeed, m.MaxWalkSpeed)
end

-- Título de classe (seção 4.5): pega os 2 candidatos com mais pontos gastos e procura a classe do par.
-- Se o par exato não existir, escolhe a classe cujos 2 atributos somam mais pontos.
-- Empate é decidido pela ordem de StatsConfig.ClassCandidates / StatsConfig.Classes.
function StatsMath.classTitle(attrs: Attributes): (string, string?)
	if StatsMath.totalSpent(attrs) < StatsConfig.ClassMinSpentPoints then
		return StatsConfig.DefaultTitle, nil
	end

	local ranked = table.clone(StatsConfig.ClassCandidates)
	local order: { [string]: number } = {}
	for i, name in StatsConfig.ClassCandidates do
		order[name] = i
	end
	table.sort(ranked, function(a, b)
		local sa, sb = StatsMath.spent(attrs, a), StatsMath.spent(attrs, b)
		if sa ~= sb then
			return sa > sb
		end
		return order[a] < order[b]
	end)
	local first, second = ranked[1], ranked[2]

	for _, class in StatsConfig.Classes do
		local a, b = class.Pair[1], class.Pair[2]
		if (a == first and b == second) or (a == second and b == first) then
			return class.DisplayName, class.Id
		end
	end

	local best, bestScore = nil :: any, -1
	for _, class in StatsConfig.Classes do
		local score = StatsMath.spent(attrs, class.Pair[1]) + StatsMath.spent(attrs, class.Pair[2])
		if score > bestScore then
			best, bestScore = class, score
		end
	end
	if best == nil or bestScore <= 0 then
		return StatsConfig.DefaultTitle, nil
	end
	return best.DisplayName, best.Id
end

-- Pacote completo de valores derivados (usado no servidor e na prévia do cliente)
export type Derived = {
	Level: number,
	MaxHealth: number,
	MaxMana: number,
	ManaRegen: number,
	MaxStamina: number,
	StaminaRegen: number,
	DefenseReduction: number,
	WalkSpeed: number,
	PArcano: number,
	MultMagic: number,
	MultPhysical: number,
	ClassTitle: string,
	ClassId: string?,
}

function StatsMath.derive(attrs: Attributes): Derived
	local multMagic, multPhysical = StatsMath.multipliers(attrs)
	local title, classId = StatsMath.classTitle(attrs)
	return {
		Level = StatsMath.level(attrs),
		MaxHealth = StatsMath.maxHealth(attrs),
		MaxMana = StatsMath.maxMana(attrs),
		ManaRegen = StatsMath.manaRegen(attrs),
		MaxStamina = StatsMath.maxStamina(attrs),
		StaminaRegen = StatsMath.staminaRegen(attrs),
		DefenseReduction = StatsMath.defenseReduction(attrs.Defesa or BASE),
		WalkSpeed = StatsMath.walkSpeed(attrs),
		PArcano = StatsMath.pArcano(attrs),
		MultMagic = multMagic,
		MultPhysical = multPhysical,
		ClassTitle = title,
		ClassId = classId,
	}
end

return StatsMath
