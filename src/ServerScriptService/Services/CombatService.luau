--!strict
-- CombatService — combate físico no servidor (Fase 2).
-- O cliente só PEDE ações pelo remote CombatAction; aqui se confere estado, tempos, stamina e
-- se faz a hitbox (GetPartBoundsInBox / raycast do arco). Nunca se confia no "acertei" do cliente.
--
-- Ações: Light [dir] · ChargeStart · Heavy [dir] · ChargeCancel · BlockStart · BlockEnd ·
--        Dodge dir · SprintStart · SprintEnd
-- Efeitos para todos (CombatFx): Swing, Charge, Heavy, Shoot, Block, Unblock, Dodge, Parry,
--        Blocked, GuardBreak, Hurt

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local CombatMath = require(ReplicatedStorage.Shared.CombatMath)
local Keys = require(ReplicatedStorage.Shared.Keys)
local CombatHitbox = require(ServerScriptService.Services.CombatHitbox)
local DamageService = require(ServerScriptService.Services.DamageService)
local EquipmentService = require(ServerScriptService.Services.EquipmentService)
local Net = require(ServerScriptService.Services.Net)
local StatsService = require(ServerScriptService.Services.StatsService)

type State = {
	busyUntil: number, -- ataque/esquiva em andamento até este instante
	comboIndex: number,
	lastSwingEnd: number,
	chargeStart: number?,
	blocking: boolean,
	blockStart: number,
	parryUntil: number, -- janela de aparar aberta neste bloqueio
	parryReadyAt: number, -- próxima vez que um bloqueio pode abrir janela de aparar
	iframesUntil: number,
	lastDodge: number,
	sprinting: boolean,
	stunnedUntil: number,
}

local CombatService = {}

local states: { [Player]: State } = {}

local function newState(): State
	return {
		busyUntil = 0,
		comboIndex = 0,
		lastSwingEnd = 0,
		chargeStart = nil,
		blocking = false,
		blockStart = 0,
		parryUntil = 0,
		parryReadyAt = 0,
		iframesUntil = 0,
		lastDodge = -math.huge,
		sprinting = false,
		stunnedUntil = 0,
	}
end

local function fx(player: Player, action: string, ...: any)
	Net.fireAll(Keys.Remotes.CombatFx.Name, player, action, ...)
end

local function rootOf(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- Pode começar uma ação nova? (vivo, sem atordoamento, ataque anterior quase acabando)
local function canAct(player: Player, state: State, now: number): boolean
	if not rootOf(player) then
		return false
	end
	return now >= state.stunnedUntil and now >= state.busyUntil - CombatConfig.InputBuffer
end

local function setBlocking(player: Player, state: State, on: boolean)
	if state.blocking == on then
		return
	end
	state.blocking = on
	local now = os.clock()
	state.blockStart = now
	if on and now >= state.parryReadyAt then
		state.parryUntil = now + CombatConfig.Block.ParryWindow
		state.parryReadyAt = now + CombatConfig.Block.ParryCooldown
	end
	StatsService.setSpeedMod(player, "Block", if on then CombatConfig.Block.WalkMult else nil)
	player:SetAttribute(Keys.Attr.Blocking, on)
	fx(player, if on then "Block" else "Unblock")
end

local function setSprinting(player: Player, state: State, on: boolean)
	if state.sprinting == on then
		return
	end
	state.sprinting = on
	StatsService.setSpeedMod(player, "Sprint", if on then CombatConfig.Sprint.SpeedMult else nil)
	player:SetAttribute(Keys.Attr.Sprinting, on)
end

local function clearCharge(player: Player, state: State)
	if state.chargeStart then
		state.chargeStart = nil
		StatsService.setSpeedMod(player, "Charge", nil)
	end
end

-- Golpe corpo a corpo: sai no fim da antecipação, se o atacante ainda puder (vivo, sem atordoamento)
local function resolveMelee(player: Player, weapon: CombatMath.Weapon, comboIndex: number, heavy: boolean, crit: boolean)
	local character, _, root = rootOf(player)
	local state = states[player]
	if not character or not root or not state or os.clock() < state.stunnedUntil then
		return
	end
	CombatHitbox.melee(player, character, root, weapon, comboIndex, heavy, crit)
end

local function shoot(player: Player, weapon: CombatMath.Weapon, dir: Vector3, heavy: boolean, crit: boolean)
	local character, _, root = rootOf(player)
	if not character or not root then
		return
	end
	local origin, finish = CombatHitbox.arrow(player, character, root, weapon, dir, heavy, crit)
	fx(player, "Shoot", origin, finish, heavy)
end

-- Direção de mira vinda do cliente: Vector3 finito, não nulo; volta normalizada
local function validDir(dir: any): Vector3?
	if not Net.Validate.vector3(dir) or dir.Magnitude < 0.01 or dir.Magnitude > 2 then
		return nil
	end
	return dir.Unit
end

local function attack(player: Player, state: State, heavy: boolean, rawDir: any)
	local now = os.clock()
	if not canAct(player, state, now) or state.blocking then
		return
	end
	local weapon = EquipmentService.getWeapon(player)
	local dir = validDir(rawDir)
	if weapon.Type.Ranged and not dir then
		return -- mira inválida: recusa antes de gastar stamina
	end
	if heavy then
		local started = state.chargeStart
		if not started or now - started < CombatConfig.Heavy.ChargeTime - CombatConfig.InputBuffer then
			return
		end
		if not StatsService.spendStamina(player, StatsConfig.Costs.HeavyAttack) then
			clearCharge(player, state)
			fx(player, "ChargeCancel")
			return
		end
	end
	clearCharge(player, state)

	local attrs = StatsService.getAttributes(player)
	if not attrs then
		return
	end
	local windup, total = CombatMath.swingTimes(attrs, weapon, heavy)
	local crit = math.random() < CombatMath.critChance(attrs)
	state.busyUntil = now + total
	StatsService.markCombat(player)

	if weapon.Type.Ranged and dir then
		state.lastSwingEnd = now + total
		task.delay(windup, shoot, player, weapon, dir, heavy, crit)
		return
	end

	local comboIndex = 1
	if not heavy then
		if now - state.lastSwingEnd <= CombatConfig.ComboResetTime and state.comboIndex < #weapon.Type.Combo then
			comboIndex = state.comboIndex + 1
		end
		state.comboIndex = comboIndex
	else
		state.comboIndex = 0
	end
	state.lastSwingEnd = now + total
	fx(player, if heavy then "Heavy" else "Swing", comboIndex, weapon.TypeId)
	task.delay(windup, resolveMelee, player, weapon, comboIndex, heavy, crit)
end

local HANDLERS: { [string]: (player: Player, state: State, arg: any) -> () } = {
	Light = function(player, state, dir)
		attack(player, state, false, dir)
	end,
	Heavy = function(player, state, dir)
		attack(player, state, true, dir)
	end,
	ChargeStart = function(player, state)
		if canAct(player, state, os.clock()) and not state.blocking and not state.chargeStart then
			state.chargeStart = os.clock()
			setSprinting(player, state, false)
			StatsService.setSpeedMod(player, "Charge", CombatConfig.Heavy.ChargeWalkMult)
			fx(player, "Charge")
		end
	end,
	ChargeCancel = function(player, state)
		if state.chargeStart then
			clearCharge(player, state)
			fx(player, "ChargeCancel")
		end
	end,
	BlockStart = function(player, state)
		if canAct(player, state, os.clock()) then
			clearCharge(player, state)
			setSprinting(player, state, false)
			setBlocking(player, state, true)
		end
	end,
	BlockEnd = function(player, state)
		setBlocking(player, state, false)
	end,
	Dodge = function(player, state, rawDir)
		local now = os.clock()
		local dir = validDir(rawDir)
		if not dir or not canAct(player, state, now) or now - state.lastDodge < CombatConfig.Dodge.Cooldown then
			return
		end
		local attrs = StatsService.getAttributes(player)
		if not attrs or not StatsService.spendStamina(player, StatsConfig.Costs.Dodge) then
			return
		end
		clearCharge(player, state)
		setBlocking(player, state, false)
		state.lastDodge = now
		state.iframesUntil = now + CombatMath.dodgeIFrames(attrs)
		state.busyUntil = now + CombatConfig.Dodge.Duration
		fx(player, "Dodge", Vector3.new(dir.X, 0, dir.Z))
	end,
	SprintStart = function(player, state)
		if not state.blocking and StatsService.getStamina(player) >= CombatConfig.Sprint.MinStaminaToStart then
			setSprinting(player, state, true)
		end
	end,
	SprintEnd = function(player, state)
		setSprinting(player, state, false)
	end,
}

-- Defesa ativa de jogadores: esquiva (i-frames), aparar, bloquear, quebra de guarda
local function defend(player: Player, info: DamageService.DamageInfo): DamageService.Incoming
	local state = states[player]
	local _, _, root = rootOf(player)
	if not state or not root then
		return { Mult = 1 }
	end
	local now = os.clock()
	if now < state.iframesUntil then
		fx(player, "Dodged")
		return { Mult = 0, Outcome = "Dodged" }
	end
	local origin = info.Origin
	if state.blocking and origin then
		local toAttacker = origin - root.Position
		local facing = toAttacker.Magnitude < 0.01 or root.CFrame.LookVector:Dot(toAttacker.Unit) >= CombatConfig.Block.FacingDot
		if facing then
			if now <= state.parryUntil then
				fx(player, "Parry")
				return { Mult = 0, Outcome = "Parried" }
			end
			local shield = EquipmentService.getShield(player) -- escudo na mão: bloqueia mais e cansa menos
			local cost = (StatsConfig.Costs.BlockBase + info.Amount * StatsConfig.Costs.BlockDamageFraction)
				* (if shield then shield.ShieldStaminaMult or 1 else 1)
			if info.Heavy or not StatsService.spendStamina(player, cost) then
				setBlocking(player, state, false)
				state.stunnedUntil = now + CombatConfig.Block.GuardBreakStun
				fx(player, "GuardBreak")
				return { Mult = 1, Outcome = "GuardBroken" }
			end
			fx(player, "Blocked")
			local reduction = if shield then shield.ShieldBlock or CombatConfig.Block.DamageReduction else CombatConfig.Block.DamageReduction
			return { Mult = 1 - reduction, Outcome = "Blocked" }
		end
	end
	fx(player, "Hurt")
	return { Mult = 1 }
end

-- Defesa ativa + armadura (a armadura só reduz dano físico)
local function incoming(player: Player, info: DamageService.DamageInfo): DamageService.Incoming
	local result = defend(player, info)
	if info.Type == "Fisico" and result.Mult > 0 then
		result.Mult *= EquipmentService.armorMult(player)
	end
	return result
end

-- Para testes no Studio (DevService) e futuros inimigos
function CombatService.getState(player: Player): State?
	return states[player]
end

-- Magias: o jogador pode agir agora? (vivo, sem atordoamento, sem ataque em andamento, sem bloquear)
function CombatService.canCast(player: Player): boolean
	local state = states[player]
	return state ~= nil and not state.blocking and canAct(player, state, os.clock())
end

-- Magias: ocupa o jogador durante a conjuração (não ataca nem esquiva no meio)
function CombatService.occupy(player: Player, seconds: number)
	local state = states[player]
	if state then
		clearCharge(player, state)
		state.busyUntil = math.max(state.busyUntil, os.clock() + seconds)
	end
end

function CombatService.isStunned(player: Player): boolean
	local state = states[player]
	return state ~= nil and os.clock() < state.stunnedUntil
end

function CombatService.Start()
	Net.on(Keys.Remotes.CombatAction.Name, function(player, action, arg)
		local state = states[player]
		local handler = if type(action) == "string" then HANDLERS[action] else nil
		if state and handler then
			handler(player, state, arg)
		end
	end)

	DamageService.addIncomingModifier(incoming)

	local function track(player: Player)
		states[player] = newState()
		player.CharacterAdded:Connect(function()
			states[player] = newState()
			player:SetAttribute(Keys.Attr.Blocking, false)
			player:SetAttribute(Keys.Attr.Sprinting, false)
		end)
	end
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	-- Corrida gasta stamina enquanto o jogador se move
	task.spawn(function()
		local TICK = 0.1
		while true do
			task.wait(TICK)
			for player, state in states do
				if state.sprinting then
					local _, humanoid = rootOf(player)
					if not humanoid then
						setSprinting(player, state, false)
					elseif humanoid.MoveDirection.Magnitude > 0.1
						and not StatsService.spendStamina(player, StatsConfig.Costs.SprintPerSecond * TICK)
					then
						setSprinting(player, state, false)
					end
				end
			end
		end
	end)
end

return CombatService
