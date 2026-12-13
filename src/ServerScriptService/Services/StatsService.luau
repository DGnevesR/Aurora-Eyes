--!strict
-- StatsService — dono dos números do jogador: atributos, XP, nível, título de classe,
-- multiplicadores Corpo/Arcano e os recursos Vida/Mana/Stamina (recarga no servidor).
-- O cliente só lê os atributos replicados em Player (Keys.Attr) e pede gastos de XP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local StatsMath = require(ReplicatedStorage.Shared.StatsMath)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)

local A = Keys.Attr
local TICK = 0.1 -- recarga roda a 10 Hz

type Runtime = {
	derived: StatsMath.Derived,
	mana: number,
	stamina: number,
	aurora: number,
	lastStaminaSpend: number,
	lastCombat: number,
	speedMods: { [string]: number }, -- "Sprint", "Block", "Charge"... multiplicam a velocidade
}

local StatsService = {}

local runtime: { [Player]: Runtime } = {}
-- Quem decide se o jogador pode gastar XP agora (o AltarService registra a regra)
local spendGate: (player: Player) -> boolean = function()
	return GameConfig.Flags.SpendXPAnywhere
end

local function setIfChanged(player: Player, key: string, value: any)
	if player:GetAttribute(key) ~= value then
		player:SetAttribute(key, value)
	end
end

local function round1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function speedOf(rt: Runtime): number
	local speed = rt.derived.WalkSpeed
	for _, mult in rt.speedMods do
		speed *= mult
	end
	return speed
end

-- Aplica os valores derivados no Humanoid (vida máxima, velocidade)
local function applyToCharacter(player: Player, rt: Runtime, refill: boolean)
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local oldMax = humanoid.MaxHealth
	humanoid.MaxHealth = rt.derived.MaxHealth
	if refill then
		humanoid.Health = rt.derived.MaxHealth
	elseif rt.derived.MaxHealth > oldMax then
		-- subir Vigor também enche a diferença
		humanoid.Health = math.min(rt.derived.MaxHealth, humanoid.Health + (rt.derived.MaxHealth - oldMax))
	end
	humanoid.WalkSpeed = speedOf(rt)
end

local function publish(player: Player, data: DataService.PlayerData, rt: Runtime)
	for _, name in StatsConfig.AttributeOrder do
		setIfChanged(player, A.StatPrefix .. name, data.Attributes[name])
	end
	local d = rt.derived
	setIfChanged(player, A.XP, data.XP)
	setIfChanged(player, A.Level, d.Level)
	setIfChanged(player, A.ClassTitle, d.ClassTitle)
	setIfChanged(player, A.PArcano, d.PArcano)
	setIfChanged(player, A.MultMagic, d.MultMagic)
	setIfChanged(player, A.MultPhysical, d.MultPhysical)
	setIfChanged(player, A.MaxMana, d.MaxMana)
	setIfChanged(player, A.MaxStamina, d.MaxStamina)
	setIfChanged(player, A.MaxAurora, StatsConfig.Aurora.Max)
end

local function publishResources(player: Player, rt: Runtime)
	setIfChanged(player, A.Mana, round1(rt.mana))
	setIfChanged(player, A.Stamina, round1(rt.stamina))
	setIfChanged(player, A.Aurora, round1(rt.aurora))
	setIfChanged(player, A.InCombat, StatsService.inCombat(player))
end

-- Recalcula tudo depois de mudar atributos
local function refresh(player: Player, refill: boolean)
	local data = DataService.get(player)
	local rt = runtime[player]
	if not data or not rt then
		return
	end
	rt.derived = StatsMath.derive(data.Attributes)
	rt.mana = math.min(rt.mana, rt.derived.MaxMana)
	rt.stamina = math.min(rt.stamina, rt.derived.MaxStamina)
	if refill then
		rt.mana = rt.derived.MaxMana
		rt.stamina = rt.derived.MaxStamina
	end
	publish(player, data, rt)
	publishResources(player, rt)
	applyToCharacter(player, rt, refill)
end

---------------------------------------------------------------------------
-- API pública
---------------------------------------------------------------------------

function StatsService.getAttributes(player: Player): StatsMath.Attributes?
	local data = DataService.get(player)
	return if data then data.Attributes else nil
end

function StatsService.getDerived(player: Player): StatsMath.Derived?
	local rt = runtime[player]
	return if rt then rt.derived else nil
end

function StatsService.setSpendGate(gate: (player: Player) -> boolean)
	spendGate = gate
end

-- Liga/desliga um modificador de velocidade (mult = nil remove)
function StatsService.setSpeedMod(player: Player, key: string, mult: number?)
	local rt = runtime[player]
	if not rt or rt.speedMods[key] == mult then
		return
	end
	rt.speedMods[key] = mult
	local humanoid = humanoidOf(player)
	if humanoid and humanoid.Health > 0 then
		humanoid.WalkSpeed = speedOf(rt)
	end
end

function StatsService.getStamina(player: Player): number
	local rt = runtime[player]
	return if rt then rt.stamina else 0
end

function StatsService.markCombat(player: Player)
	local rt = runtime[player]
	if rt then
		rt.lastCombat = os.clock()
	end
end

function StatsService.inCombat(player: Player): boolean
	local rt = runtime[player]
	return rt ~= nil and os.clock() - rt.lastCombat < StatsConfig.Combat.OutOfCombatDelay
end

-- Tenta gastar stamina; retorna false (sem gastar nada) se não tiver o suficiente
function StatsService.spendStamina(player: Player, amount: number): boolean
	local rt = runtime[player]
	if not rt or rt.stamina < amount then
		return false
	end
	rt.stamina -= amount
	rt.lastStaminaSpend = os.clock()
	publishResources(player, rt)
	return true
end

function StatsService.spendMana(player: Player, amount: number): boolean
	local rt = runtime[player]
	if not rt or rt.mana < amount then
		return false
	end
	rt.mana -= amount
	publishResources(player, rt)
	return true
end

function StatsService.addAurora(player: Player, amount: number)
	local rt = runtime[player]
	if rt then
		rt.aurora = math.clamp(rt.aurora + amount, 0, StatsConfig.Aurora.Max)
		publishResources(player, rt)
	end
end

-- Enche Vida, Mana e Stamina (Altar, renascer)
function StatsService.restoreAll(player: Player)
	refresh(player, true)
end

-- Põe todos os atributos num valor (limitado ao máximo) e enche os recursos — código "begod"
function StatsService.setAllAttributes(player: Player, value: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local v = math.clamp(math.floor(value), StatsConfig.BaseAttributeValue, StatsConfig.MaxAttributeValue)
	for _, name in StatsConfig.AttributeOrder do
		data.Attributes[name] = v
	end
	refresh(player, true)
end

-- Dá XP ao jogador. `reason` serve para log/estatística (missão, POI, tomo...)
function StatsService.addXP(player: Player, amount: number, reason: string)
	local data = DataService.get(player)
	if not data or amount <= 0 then
		return
	end
	amount = math.floor(amount)
	data.XP += amount
	data.TotalXPEarned += amount
	setIfChanged(player, A.XP, data.XP)
	Net.fire(Keys.Remotes.Notify.Name, player, `+{amount} XP ({reason})`, "xp")
end

-- Gasta XP em pontos de atributo. request = { [atributo] = quantidade }
function StatsService.spendPoints(player: Player, request: any): (boolean, string?)
	local data = DataService.get(player)
	if not data then
		return false, "Dados ainda não carregados."
	end
	if not Net.Validate.dict(request, #StatsConfig.AttributeOrder) then
		return false, "Pedido inválido."
	end

	local total = 0
	for name, count in request do
		if StatsConfig.Attributes[name] == nil then
			return false, "Atributo inválido."
		end
		if not Net.Validate.integer(count, 0, StatsConfig.MaxPointsPerRequest) then
			return false, "Quantidade inválida."
		end
		if data.Attributes[name] + count > StatsConfig.MaxAttributeValue then
			return false, "Atributo no máximo."
		end
		total += count
	end
	if total < 1 or total > StatsConfig.MaxPointsPerRequest then
		return false, "Quantidade inválida."
	end
	if not spendGate(player) then
		return false, "Medite num Altar para gastar XP."
	end

	local level = StatsMath.level(data.Attributes)
	local cost = StatsMath.costForPoints(level, total)
	if data.XP < cost then
		return false, "XP insuficiente."
	end

	data.XP -= cost
	for name, count in request do
		data.Attributes[name] += count
	end
	refresh(player, false)
	return true, `+{total} ponto(s) por {cost} XP.`
end

---------------------------------------------------------------------------
-- Ciclo de vida
---------------------------------------------------------------------------

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local rt = runtime[player]
	if not humanoid or not rt then
		return
	end
	table.clear(rt.speedMods)
	refresh(player, true)
end

local function onLoaded(player: Player, data: DataService.PlayerData)
	local derived = StatsMath.derive(data.Attributes)
	runtime[player] = {
		derived = derived,
		mana = derived.MaxMana,
		stamina = derived.MaxStamina,
		aurora = 0,
		lastStaminaSpend = 0,
		lastCombat = -math.huge,
		speedMods = {},
	}
	publish(player, data, runtime[player])
	publishResources(player, runtime[player])

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function regenTick(dt: number)
	local now = os.clock()
	for player, rt in runtime do
		local d = rt.derived
		local changed = false

		if rt.mana < d.MaxMana then
			local mult = if StatsService.inCombat(player) then 1 else StatsConfig.Mana.OutOfCombatMultiplier
			rt.mana = math.min(d.MaxMana, rt.mana + d.ManaRegen * mult * dt)
			changed = true
		end

		if rt.stamina < d.MaxStamina and now - rt.lastStaminaSpend >= StatsConfig.Stamina.RegenDelay then
			rt.stamina = math.min(d.MaxStamina, rt.stamina + d.StaminaRegen * dt)
			changed = true
		end

		if StatsConfig.Health.OutOfCombatRegenEnabled and not StatsService.inCombat(player) then
			local humanoid = humanoidOf(player)
			if humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + StatsConfig.Health.OutOfCombatRegenPerSecond * dt)
			end
		end

		if changed or player:GetAttribute(A.InCombat) ~= StatsService.inCombat(player) then
			publishResources(player, rt)
		end
	end
end

function StatsService.Start()
	DataService.onLoaded(onLoaded)
	Players.PlayerRemoving:Connect(function(player)
		runtime[player] = nil
	end)

	Net.handle(Keys.Remotes.RequestSpendPoints.Name, StatsService.spendPoints)

	Net.on(Keys.Remotes.DevGiveXP.Name, function(player)
		if RunService:IsStudio() then
			StatsService.addXP(player, GameConfig.Debug.DevXPAmount, "teste do Studio")
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= TICK then
			regenTick(acc)
			acc = 0
		end
	end)
end

return StatsService
