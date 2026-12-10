--!strict
-- CombatHitbox — acertos do combate físico no servidor: caixa na frente do golpe (corpo a corpo)
-- e raycast da flecha. Separado do CombatService (estado/ações) para cada um ficar < 400 linhas.
-- Também diz quem pode ser alvo (isEnemyTarget), usado pelas magias.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local CombatMath = require(ReplicatedStorage.Shared.CombatMath)
local DamageService = require(ServerScriptService.Services.DamageService)
local StatsService = require(ServerScriptService.Services.StatsService)

local CombatHitbox = {}

-- Jogadores só são alvo com PvP ligado; o resto (boneco, inimigos futuros) sempre
function CombatHitbox.isEnemyTarget(target: Model): boolean
	if Players:GetPlayerFromCharacter(target) then
		return GameConfig.Flags.PvP
	end
	return true
end

-- Golpe corpo a corpo: caixa na frente do HumanoidRootPart, no instante do impacto
function CombatHitbox.melee(player: Player, character: Model, root: BasePart, weapon: CombatMath.Weapon, comboIndex: number, heavy: boolean, crit: boolean)
	local attrs = StatsService.getAttributes(player)
	local derived = StatsService.getDerived(player)
	if not attrs or not derived then
		return
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local size = if heavy then weapon.Type.Hitbox * CombatConfig.Heavy.HitboxScale else weapon.Type.Hitbox
	local box = root.CFrame * CFrame.new(0, 0, -weapon.Type.HitboxOffset)
	local amount = CombatMath.physicalDamage(attrs, derived.MultPhysical, weapon, comboIndex, heavy, crit)

	local hit: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInBox(box, size, params) do
		local target = DamageService.resolveTarget(part)
		if target and target ~= character and not hit[target] and CombatHitbox.isEnemyTarget(target) then
			hit[target] = true
			DamageService.apply(target, {
				Amount = amount,
				Type = "Fisico",
				Source = player,
				Crit = crit,
				Origin = root.Position,
				Heavy = heavy,
			})
		end
	end
end

-- Flecha: raycast na direção (já validada). Devolve início e fim do tiro (para o efeito).
function CombatHitbox.arrow(player: Player, character: Model, root: BasePart, weapon: CombatMath.Weapon, dir: Vector3, heavy: boolean, crit: boolean): (Vector3, Vector3)
	local head = character:FindFirstChild("Head")
	local origin = if head and head:IsA("BasePart") then head.Position else root.Position
	local range = weapon.Type.Range or 100
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(origin, dir * range, params)
	local finish = if result then result.Position else origin + dir * range
	local attrs = StatsService.getAttributes(player)
	local derived = StatsService.getDerived(player)
	if result and attrs and derived then
		local target = DamageService.resolveTarget(result.Instance)
		if target and CombatHitbox.isEnemyTarget(target) then
			DamageService.apply(target, {
				Amount = CombatMath.physicalDamage(attrs, derived.MultPhysical, weapon, 1, heavy, crit),
				Type = "Fisico",
				Source = player,
				Crit = crit,
				Origin = origin,
				Heavy = heavy,
				Position = result.Position,
			})
		end
	end
	return origin, finish
end

return CombatHitbox
