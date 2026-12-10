--!strict
-- DamageService — interface "Damageable" e cálculo final de dano no servidor.
-- Tudo que pode levar dano (boneco de treino, inimigos futuros, jogadores) passa por apply().
--
-- Alvo = Model com Humanoid. Alvos que não são jogadores precisam ser registrados com
-- register(model, opções). Jogadores usam a Defesa dos atributos.
--
-- Dano final = bruto × (1 - redução da Defesa) × (1 - resistência ao tipo de dano)
-- (resistência negativa = fraqueza: -0.5 → +50% de dano)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local StatsMath = require(ReplicatedStorage.Shared.StatsMath)
local Net = require(ServerScriptService.Services.Net)
local StatsService = require(ServerScriptService.Services.StatsService)

export type DamageableOptions = {
	Defense: number?,
	Resistances: { [string]: number }?,
	Immortal: boolean?, -- vida nunca passa de 1 (boneco de treino)
	Kind: string?, -- "Dummy", "Enemy", ... (para quem escuta onDamaged)
	Id: string?, -- EnemyId futuro
}

export type DamageInfo = {
	Amount: number,
	Type: string, -- "Fisico" ou um elemento de ElementConfig
	Source: Player?,
	Crit: boolean?,
	Position: Vector3?, -- onde mostrar o número de dano
	Origin: Vector3?, -- de onde o golpe veio (para bloqueio de frente)
	Heavy: boolean?, -- ataque pesado: quebra a guarda
}

-- Resultado do gancho de defesa ativa (bloqueio, aparar, esquiva)
export type Incoming = {
	Mult: number, -- multiplica o dano (0 = anulado)
	Outcome: string?, -- "Dodged", "Parried", "Blocked", "GuardBroken"
}

export type DamageResult = {
	Final: number,
	Killed: boolean,
	Outcome: string?,
}

local DamageService = {}

local registry: { [Model]: DamageableOptions } = {}
local damagedListeners: { (target: Model, info: DamageInfo, result: DamageResult) -> () } = {}
local defeatedListeners: { (target: Model, killer: Player?) -> () } = {}
-- Ganchos para jogadores que levam dano: CombatService (bloqueio/aparar/esquiva) e
-- SpellService (Escudo Arcano). Os Mult se multiplicam; vale o primeiro Outcome.
local incomingModifiers: { (player: Player, info: DamageInfo) -> Incoming } = {}

function DamageService.addIncomingModifier(fn: (player: Player, info: DamageInfo) -> Incoming)
	table.insert(incomingModifiers, fn)
end

function DamageService.register(model: Model, options: DamageableOptions)
	registry[model] = options
	CollectionService:AddTag(model, Keys.Tags.Damageable)
	model.Destroying:Connect(function()
		registry[model] = nil
	end)
end

function DamageService.unregister(model: Model)
	registry[model] = nil
	CollectionService:RemoveTag(model, Keys.Tags.Damageable)
end

function DamageService.onDamaged(callback: (target: Model, info: DamageInfo, result: DamageResult) -> ())
	table.insert(damagedListeners, callback)
end

-- Gancho para inimigos (EnemyService) e objetivos de missão no futuro
function DamageService.onDefeated(callback: (target: Model, killer: Player?) -> ())
	table.insert(defeatedListeners, callback)
end

-- Devolve o Model "danificável" ao qual uma peça pertence (ou nil)
function DamageService.resolveTarget(part: BasePart): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if registry[model] or Players:GetPlayerFromCharacter(model) then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function mitigation(target: Model, damageType: string): (number, number)
	local player = Players:GetPlayerFromCharacter(target)
	if player then
		local derived = StatsService.getDerived(player)
		return if derived then derived.DefenseReduction else 0, 0
	end
	local options = registry[target]
	if not options then
		return 0, 0
	end
	local resist = if options.Resistances then options.Resistances[damageType] or 0 else 0
	return StatsMath.defenseReduction(options.Defense or 0), resist
end

function DamageService.apply(target: Model, info: DamageInfo): DamageResult?
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	if not Net.Validate.number(info.Amount) or info.Amount <= 0 then
		return nil
	end

	local targetPlayer = Players:GetPlayerFromCharacter(target)
	local incoming: Incoming = { Mult = 1 }
	if targetPlayer then
		for _, modifier in incomingModifiers do
			local r = modifier(targetPlayer, info)
			incoming.Mult *= r.Mult
			incoming.Outcome = incoming.Outcome or r.Outcome
			if incoming.Mult <= 0 then
				break -- já anulado (esquiva/aparar): não gasta stamina de bloqueio etc.
			end
		end
	end

	local reduction, resist = mitigation(target, info.Type)
	local final = math.max(0, math.floor(info.Amount * incoming.Mult * (1 - reduction) * (1 - resist) + 0.5))

	local options = registry[target]
	local newHealth = humanoid.Health - final
	if options and options.Immortal then
		newHealth = math.max(1, newHealth)
	end
	humanoid.Health = newHealth
	local killed = newHealth <= 0

	if targetPlayer then
		StatsService.markCombat(targetPlayer)
	end
	if info.Source then
		StatsService.markCombat(info.Source)
	end

	local result: DamageResult = { Final = final, Killed = killed, Outcome = incoming.Outcome }
	if final <= 0 then
		return result
	end

	-- Número flutuante para quem bateu e para quem apanhou
	local position = info.Position or (target:GetPivot().Position + Vector3.new(0, 2.5, 0))
	if info.Source then
		Net.fire(Keys.Remotes.DamageNumber.Name, info.Source, position, final, info.Type, info.Crit == true, "dealt", info.Heavy == true)
	end
	if targetPlayer and targetPlayer ~= info.Source then
		Net.fire(Keys.Remotes.DamageNumber.Name, targetPlayer, position, final, info.Type, info.Crit == true, "taken", info.Heavy == true)
	end

	for _, callback in damagedListeners do
		task.spawn(callback, target, info, result)
	end
	if killed then
		for _, callback in defeatedListeners do
			task.spawn(callback, target, info.Source)
		end
	end
	return result
end

function DamageService.getOptions(model: Model): DamageableOptions?
	return registry[model]
end

return DamageService
