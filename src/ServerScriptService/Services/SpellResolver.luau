--!strict
-- SpellResolver — o IMPACTO das magias no servidor: quem está na área, quanto dano, e os efeitos
-- extras do SpellConfig (vários acertos, lentidão, dano por tempo, corrente). Chamado pelo
-- SpellService no instante do impacto (conjuração + viagem). Cristais da Provação também contam.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local CombatHitbox = require(ServerScriptService.Services.CombatHitbox)
local DamageService = require(ServerScriptService.Services.DamageService)
local StatsService = require(ServerScriptService.Services.StatsService)

local SpellResolver = {}

-- TrialService avisa aqui quando um cristal da Provação é atingido (jogador, elemento, cristal)
local trialHook: ((player: Player, element: string, crystal: BasePart) -> ())? = nil

function SpellResolver.setTrialHook(fn: (player: Player, element: string, crystal: BasePart) -> ())
	trialHook = fn
end

local function overlap(caster: Model?): OverlapParams
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if caster then { caster } else {}
	return params
end

local function uniqueTargets(parts: { BasePart }, caster: Model?): { Model }
	local seen: { [Model]: boolean } = {}
	local list = {}
	for _, part in parts do
		local target = DamageService.resolveTarget(part)
		if target and target ~= caster and not seen[target] and CombatHitbox.isEnemyTarget(target) then
			seen[target] = true
			table.insert(list, target)
		end
	end
	return list
end

local function targetsIn(pos: Vector3, radius: number, caster: Model?): { Model }
	return uniqueTargets(workspace:GetPartBoundsInRadius(pos, radius, overlap(caster)), caster)
end

-- Tudo numa faixa reta de `from` até `to` com meia-largura `radius` (feixe, investida)
local function targetsOnLine(from: Vector3, to: Vector3, radius: number, caster: Model?): { Model }
	local length = (to - from).Magnitude
	if length < 0.5 then
		return targetsIn(to, radius, caster)
	end
	local cf = CFrame.lookAt((from + to) / 2, to)
	local size = Vector3.new(radius * 2, radius * 2, length + radius)
	return uniqueTargets(workspace:GetPartBoundsInBox(cf, size, overlap(caster)), caster)
end

local function hitCrystals(player: Player, element: string, pos: Vector3, radius: number)
	if not trialHook then
		return false
	end
	local any = false
	for _, crystal in CollectionService:GetTagged(Keys.Tags.TrialTarget) do
		if crystal:IsA("BasePart") and crystal:GetAttribute("OwnerUserId") == player.UserId then
			local reach = radius + crystal.Size.Magnitude / 2
			if (crystal.Position - pos).Magnitude <= reach then
				any = true
				trialHook(player, element, crystal)
			end
		end
	end
	return any
end

local function slow(target: Model, mult: number, duration: number)
	target:SetAttribute("SlowMult", mult)
	target:SetAttribute("SlowedUntil", workspace:GetServerTimeNow() + duration)
	local victim = Players:GetPlayerFromCharacter(target)
	if victim then
		StatsService.setSpeedMod(victim, "Slow", mult)
		task.delay(duration, function()
			if (target:GetAttribute("SlowedUntil") :: number? or 0) <= workspace:GetServerTimeNow() + 0.05 then
				StatsService.setSpeedMod(victim, "Slow", nil)
			end
		end)
	end
end

local function hit(player: Player, target: Model, amount: number, element: string, origin: Vector3)
	DamageService.apply(target, {
		Amount = amount,
		Type = element,
		Source = player,
		Origin = origin,
	})
end

-- Salta do alvo principal para os mais próximos ainda não atingidos
local function chain(player: Player, first: Model, amount: number, spell: SpellConfig.Spell, caster: Model?)
	local c = spell.Chain :: { Jumps: number, Range: number, Falloff: number }
	local done: { [Model]: boolean } = { [first] = true }
	local current = first
	for jump = 1, c.Jumps do
		local best: Model? = nil
		local bestDist = math.huge
		for _, other in targetsIn(current:GetPivot().Position, c.Range, caster) do
			local d = (other:GetPivot().Position - current:GetPivot().Position).Magnitude
			if not done[other] and d < bestDist then
				best, bestDist = other, d
			end
		end
		if not best then
			return
		end
		done[best] = true
		hit(player, best, amount * c.Falloff ^ jump, spell.Element, current:GetPivot().Position)
		current = best
	end
end

export type ImpactOptions = {
	Mult: number?, -- carga (SpellMath.chargeMult)
	LineFrom: Vector3?, -- feixe/investida: acerta a faixa de LineFrom até pos
}

-- Impacto de uma magia de combate. onHit é chamado uma vez se acertou alguma coisa (maestria).
function SpellResolver.impact(player: Player, spell: SpellConfig.Spell, pos: Vector3, rank: number, equipped: { string }, onHit: () -> (), opts: ImpactOptions?)
	local attrs = StatsService.getAttributes(player)
	local derived = StatsService.getDerived(player)
	if not attrs or not derived then
		return
	end
	local caster = player.Character
	local total = SpellMath.damage(
		attrs,
		derived.MultMagic,
		spell,
		rank,
		workspace:GetAttribute("BloodMoon") == true,
		SpellMath.itemBonus(equipped, "MagicPower")
	)
	local mult = (opts and opts.Mult) or 1
	local lineFrom = opts and opts.LineFrom
	total *= mult
	local radius = spell.Radius * math.sqrt(mult) -- carga também alarga a área
	local hits = spell.Hits or 1
	local perHit = total / hits
	local anyHit = false
	local struck: { [Model]: boolean } = {}

	for i = 1, hits do
		if i > 1 then
			task.wait(spell.HitInterval or 0.3)
		end
		if spell.Form == "Self" and caster then
			pos = caster:GetPivot().Position -- a coroa acompanha o corpo
		end
		local targets = if lineFrom then targetsOnLine(lineFrom, pos, radius, caster) else targetsIn(pos, radius, caster)
		for _, target in targets do
			anyHit = true
			struck[target] = true
			hit(player, target, perHit, spell.Element, pos)
			if i == 1 and spell.Slow then
				slow(target, spell.Slow.Mult, spell.Slow.Duration)
			end
		end
		if i == 1 then
			hitCrystals(player, spell.Element, pos, radius) -- cristal da Provação não dá maestria
			if spell.Chain and targets[1] then
				chain(player, targets[1], perHit, spell, caster)
			end
		end
	end

	if spell.Dot then
		local dot = spell.Dot
		for target in struck do
			task.spawn(function()
				for _ = 1, dot.Ticks do
					task.wait(dot.Interval)
					if not target.Parent then
						return
					end
					hit(player, target, total * dot.Fraction, spell.Element, pos)
				end
			end)
		end
	end
	if anyHit then
		StatsService.markCombat(player)
		onHit()
	end
end

-- Disparo do Cajado: pequeno, sem efeitos extras e sem maestria
function SpellResolver.staffImpact(player: Player, pos: Vector3, equipped: { string })
	local attrs = StatsService.getAttributes(player)
	local derived = StatsService.getDerived(player)
	if not attrs or not derived then
		return
	end
	local bolt = SpellConfig.StaffBolt
	local amount = SpellMath.staffDamage(attrs, derived.MultMagic, SpellMath.itemBonus(equipped, "MagicPower"))
	for _, target in targetsIn(pos, bolt.Radius, player.Character) do
		hit(player, target, amount, bolt.Element, pos)
	end
	hitCrystals(player, bolt.Element, pos, bolt.Radius)
end

return SpellResolver
