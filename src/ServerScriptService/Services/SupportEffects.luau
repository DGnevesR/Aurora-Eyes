--!strict
-- SupportEffects — o que cada magia de suporte faz no servidor (cura, escudo, pressa, teleporte,
-- empurrão). O Dash é físico e roda no cliente (o personagem é dele); aqui só é validado.
-- O escudo entra como modificador de dano recebido no DamageService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local CombatHitbox = require(ServerScriptService.Services.CombatHitbox)
local DamageService = require(ServerScriptService.Services.DamageService)
local StatsService = require(ServerScriptService.Services.StatsService)

local SupportEffects = {}

local shields: { [Player]: { untilT: number, mult: number } } = {}
local hasteToken: { [Player]: number } = {}

local function parts(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function heal(player: Player, humanoid: Humanoid, support: SupportConfig.Support)
	local attrs = StatsService.getAttributes(player)
	local fraction = if attrs then SpellMath.healFraction(support, attrs) else support.Value / 100
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * fraction)
end

local function shield(player: Player, percent: number, duration: number)
	shields[player] = { untilT = os.clock() + duration, mult = 1 - percent / 100 }
end

local function haste(player: Player, percent: number, duration: number)
	local token = (hasteToken[player] or 0) + 1
	hasteToken[player] = token
	StatsService.setSpeedMod(player, "Haste", 1 + percent / 100)
	task.delay(duration, function()
		if hasteToken[player] == token then
			StatsService.setSpeedMod(player, "Haste", nil)
		end
	end)
end

-- Teleporte para frente, parando antes de paredes
local function blink(character: Model, humanoid: Humanoid, root: BasePart, distance: number)
	local look = root.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.01 then
		return
	end
	dir = dir.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true -- só paredes de verdade param o teleporte
	local hit = workspace:Raycast(root.Position, dir * distance, params)
	local travel = if hit then math.max(0, hit.Distance - 2.5) else distance
	local dest = root.Position + dir * travel
	-- apoia no chão se houver (evita ficar flutuando em desníveis)
	local ground = workspace:Raycast(dest + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), params)
	if ground then
		dest = Vector3.new(dest.X, ground.Position.Y + humanoid.HipHeight + root.Size.Y / 2, dest.Z)
	end
	character:PivotTo(CFrame.lookAt(dest, dest + dir))
end

-- Empurra para longe quem está perto (jogadores só com PvP; peças ancoradas não se mexem)
local function push(character: Model, root: BasePart, force: number)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local done: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(root.Position, SupportConfig.PushRadius, params) do
		local target = DamageService.resolveTarget(part)
		if target and not done[target] and CombatHitbox.isEnemyTarget(target) then
			done[target] = true
			local targetRoot = target:FindFirstChild("HumanoidRootPart")
			if targetRoot and targetRoot:IsA("BasePart") and not targetRoot.Anchored then
				local away = targetRoot.Position - root.Position
				local flat = Vector3.new(away.X, 0, away.Z)
				local dir = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
				targetRoot.AssemblyLinearVelocity = dir * force * 3 + Vector3.new(0, force, 0)
			end
		end
	end
end

function SupportEffects.apply(player: Player, support: SupportConfig.Support)
	local character, humanoid, root = parts(player)
	if not character or not humanoid or not root then
		return
	end
	local effect = support.Effect
	if effect == "Heal" then
		heal(player, humanoid, support)
	elseif effect == "Blessing" then
		heal(player, humanoid, support)
		shield(player, SupportConfig.BlessingShield, support.Duration or 5)
	elseif effect == "Shield" then
		shield(player, support.Value, support.Duration or 6)
	elseif effect == "Haste" then
		haste(player, support.Value, support.Duration or 8)
	elseif effect == "Blink" then
		blink(character, humanoid, root, support.Value)
	elseif effect == "Push" then
		push(character, root, support.Value)
	end
	-- "Dash": movimento feito pelo cliente (como a esquiva)
end

function SupportEffects.start()
	DamageService.addIncomingModifier(function(player)
		local s = shields[player]
		if s and os.clock() < s.untilT then
			return { Mult = s.mult }
		end
		return { Mult = 1 }
	end)
	Players.PlayerRemoving:Connect(function(player)
		shields[player] = nil
		hasteToken[player] = nil
	end)
end

return SupportEffects
