--!strict
-- SpellService — magias no servidor (Fase 3). O cliente só PEDE (CastSpell / SetHotbar); aqui se
-- confere tudo: magia na hotbar, desbloqueada, rank do elemento, mana, recarga, se o jogador pode
-- agir, alcance e linha de visão. O dano sai no instante certo (conjuração + viagem) em SpellResolver.
--
-- Também cuida da hotbar (4 de combate + 2 de suporte), da maestria por elemento e do rank
-- (a Provação que sobe o rank fica em TrialService).
--
-- Replicação (atributos do Player): Spells, HotbarCombat, HotbarSupport, Rank_<Elem>, Mastery_<Elem>.
-- Efeitos para todos (SpellFx): "Cast" (id, de, até), "Staff" (de, até), "Support" (id), "Fail" (motivo,
-- só para quem lançou), "RankUp" (elemento, rank).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local CombatService = require(ServerScriptService.Services.CombatService)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local SpellResolver = require(ServerScriptService.Services.SpellResolver)
local StatsService = require(ServerScriptService.Services.StatsService)
local SupportEffects = require(ServerScriptService.Services.SupportEffects)

local A = Keys.Attr
local SpellService = {}

local cooldowns: { [Player]: { [string]: number } } = {}
local MAX_AIM_DISTANCE = 2000

local function fail(player: Player, reason: string, kind: string?, slot: number?)
	Net.fire(Keys.Remotes.SpellFx.Name, player, player, "Fail", reason, kind, slot)
end

local function notify(player: Player, text: string, kind: string)
	Net.fire(Keys.Remotes.Notify.Name, player, text, kind)
end

local function unlockedSet(data: any): { [string]: boolean }
	local set = {}
	for _, id in data.UnlockedSpells do
		set[id] = true
	end
	return set
end

local function equippedItems(player: Player): { string }
	local list = {}
	for _, attr in { A.MainHand, A.OffHand } do
		local id = player:GetAttribute(attr)
		if type(id) == "string" and id ~= "" then
			table.insert(list, id)
		end
	end
	return list
end

-- Replica magias, hotbar, ranks e maestria para o cliente
local function publish(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	player:SetAttribute(A.Spells, table.concat(data.UnlockedSpells, ","))
	player:SetAttribute(A.HotbarCombat, table.concat(data.Hotbar.Combat, ","))
	player:SetAttribute(A.HotbarSupport, table.concat(data.Hotbar.Support, ","))
	for _, element in ElementConfig.Order do
		local e = data.Elements[element]
		player:SetAttribute(A.RankPrefix .. element, e.Rank)
		player:SetAttribute(A.MasteryPrefix .. element, e.Mastery)
	end
end

-- De onde a magia sai: ponta do cajado (Attachment "Tip"), senão a mão direita
local function castOrigin(character: Model): Vector3?
	local equipped = character:FindFirstChild("EquippedItems")
	local tip = equipped and equipped:FindFirstChild("Tip", true)
	if tip and tip:IsA("Attachment") then
		return tip.WorldPosition
	end
	local hand = character:FindFirstChild("RightHand")
	if hand and hand:IsA("BasePart") then
		return hand.Position
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position + Vector3.new(0, 1, 0) else nil
end

-- Ponto do impacto: mira limitada ao alcance; para no primeiro obstáculo (linha de visão).
-- Magias que caem do céu (sem projétil) descem até o chão.
local function impactPoint(character: Model, from: Vector3, aim: Vector3, range: number, projectile: boolean): Vector3
	local offset = aim - from
	local dist = math.min(offset.Magnitude, range)
	local dir = if offset.Magnitude > 0.01 then offset.Unit else Vector3.zAxis
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(from, dir * dist, params)
	local point = if hit then hit.Position else from + dir * dist
	if not projectile and not hit then
		local ground = workspace:Raycast(point + Vector3.new(0, 4, 0), Vector3.new(0, -200, 0), params)
		if ground then
			point = ground.Position
		end
	end
	return point
end

local function readyCooldown(player: Player, key: string, seconds: number): boolean
	local list = cooldowns[player]
	if not list then
		return false
	end
	local now = os.clock()
	if (list[key] or 0) > now then
		return false
	end
	list[key] = now + seconds
	return true
end

local function aliveCharacter(player: Player): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if character and humanoid and humanoid.Health > 0 then character else nil
end

local function castCombat(player: Player, data: any, slot: number, aim: Vector3)
	local id = data.Hotbar.Combat[slot]
	local spell = if id then SpellConfig.get(id) else nil
	local character = aliveCharacter(player)
	if not spell or not character or not CombatService.canCast(player) then
		return
	end
	if not SpellMath.isUnlocked(spell.Id, unlockedSet(data)) then
		return fail(player, "Locked", "Combat", slot)
	end
	local rank = data.Elements[spell.Element].Rank
	if rank < spell.MinRank then
		return fail(player, "Rank", "Combat", slot)
	end
	local cost = SpellMath.combatMana(spell, SpellMath.itemBonus(equippedItems(player), "ManaCostReduction"))
	local list = cooldowns[player]
	if not list or (list[spell.Id] or 0) > os.clock() then
		return fail(player, "Cooldown", "Combat", slot)
	end
	if not StatsService.spendMana(player, cost) then
		return fail(player, "Mana", "Combat", slot)
	end
	readyCooldown(player, spell.Id, SpellMath.cooldown(spell))
	CombatService.occupy(player, spell.CastTime)

	local from = castOrigin(character) :: Vector3
	local to = impactPoint(character, from, aim, spell.Range, spell.Speed ~= nil)
	Net.fireAll(Keys.Remotes.SpellFx.Name, player, "Cast", spell.Id, from, to)
	task.delay(spell.CastTime, function()
		if not aliveCharacter(player) or CombatService.isStunned(player) then
			Net.fireAll(Keys.Remotes.SpellFx.Name, player, "Fizzle", spell.Id)
			return
		end
		local travel = SpellMath.travelTime(spell, (to - from).Magnitude)
		task.delay(travel, SpellResolver.impact, player, spell, to, rank, equippedItems(player), function()
			SpellService.addMastery(player, spell.Element, SpellConfig.MasteryPerHit[spell.Tier])
		end)
	end)
end

local function castStaff(player: Player, aim: Vector3)
	local character = aliveCharacter(player)
	local weapon = player:GetAttribute(A.MainHand)
	if not character or weapon ~= "Cajado" or not CombatService.canCast(player) then
		return
	end
	local bolt = SpellConfig.StaffBolt
	if not readyCooldown(player, bolt.Id, bolt.Cooldown - 0.05) then
		return
	end
	local from = castOrigin(character) :: Vector3
	local to = impactPoint(character, from, aim, bolt.Range, true)
	Net.fireAll(Keys.Remotes.SpellFx.Name, player, "Staff", from, to)
	task.delay(SpellMath.travelTime(bolt, (to - from).Magnitude), SpellResolver.staffImpact, player, to, equippedItems(player))
end

local function castSupport(player: Player, data: any, slot: number)
	local id = data.Hotbar.Support[slot]
	local support = if id then SupportConfig.get(id) else nil
	if not support or not aliveCharacter(player) or not CombatService.canCast(player) then
		return
	end
	if not SpellMath.isUnlocked(support.Id, unlockedSet(data)) then
		return fail(player, "Locked", "Support", slot)
	end
	if data.Elements[support.Element].Rank < support.MinRank then
		return fail(player, "Rank", "Support", slot)
	end
	local list = cooldowns[player]
	if not list or (list[support.Id] or 0) > os.clock() then
		return fail(player, "Cooldown", "Support", slot)
	end
	local cost = SpellMath.manaCost(support.Mana, SpellMath.itemBonus(equippedItems(player), "ManaCostReduction"))
	if not StatsService.spendMana(player, cost) then
		return fail(player, "Mana", "Support", slot)
	end
	readyCooldown(player, support.Id, support.Cooldown)
	SupportEffects.apply(player, support)
	Net.fireAll(Keys.Remotes.SpellFx.Name, player, "Support", support.Id)
end

local function onCast(player: Player, kind: any, slot: any, aim: any)
	local data = DataService.get(player)
	if not data or type(kind) ~= "string" then
		return
	end
	local aimOk = Net.Validate.vector3(aim) and (aim :: Vector3).Magnitude < 1e5
	if kind == "Staff" then
		if aimOk then
			castStaff(player, aim)
		end
	elseif kind == "Combat" then
		if aimOk and Net.Validate.integer(slot, 1, #data.Hotbar.Combat) then
			castCombat(player, data, slot, aim)
		end
	elseif kind == "Support" then
		if Net.Validate.integer(slot, 1, #data.Hotbar.Support) then
			castSupport(player, data, slot)
		end
	end
end

-- Coloca uma magia na hotbar (só desbloqueada e com rank). Se já estava em outro slot, troca.
local function onSetHotbar(player: Player, kind: any, slot: any, id: any)
	local data = DataService.get(player)
	if not data or (kind ~= "Combat" and kind ~= "Support") or not Net.Validate.string(id, 40) then
		return
	end
	local bar = data.Hotbar[kind]
	if not Net.Validate.integer(slot, 1, #bar) then
		return
	end
	if id ~= "" then
		local spell, support = SpellMath.find(id)
		local def: any = if kind == "Combat" then spell else support
		if not def or not SpellMath.isUnlocked(id, unlockedSet(data)) then
			return fail(player, "Locked")
		end
		if data.Elements[def.Element].Rank < def.MinRank then
			return fail(player, "Rank")
		end
		for i, other in bar do
			if other == id then
				bar[i] = bar[slot] -- troca de lugar
			end
		end
	end
	bar[slot] = id
	publish(player)
end

---------------------------------------------------------------------------
-- API para outros serviços (Trial, Runas na Fase 4, Dev)
---------------------------------------------------------------------------

-- Soma maestria (para no limite do rank: aí só a Provação sobe)
function SpellService.addMastery(player: Player, element: string, amount: number)
	local data = DataService.get(player)
	local e = data and data.Elements[element]
	if not e then
		return
	end
	local cap = SpellMath.masteryToNext(e.Rank)
	if not cap or e.Mastery >= cap then
		return
	end
	e.Mastery = math.min(cap, e.Mastery + amount)
	player:SetAttribute(A.MasteryPrefix .. element, e.Mastery)
	if e.Mastery >= cap then
		notify(player, `Maestria de {element} completa! Faça a Provação num Santuário Elemental.`, "good")
	end
end

-- Sobe um rank (chamado ao vencer a Provação)
function SpellService.rankUp(player: Player, element: string): boolean
	local data = DataService.get(player)
	local e = data and data.Elements[element]
	if not e or e.Rank >= #ElementConfig.Ranks then
		return false
	end
	e.Rank += 1
	e.Mastery = 0
	publish(player)
	local rankName = ElementConfig.Ranks[e.Rank].Name
	notify(player, `{element}: agora você é {rankName}!`, "good")
	Net.fireAll(Keys.Remotes.SpellFx.Name, player, "RankUp", element, e.Rank)
	return true
end

-- Maestria cheia para a Provação?
function SpellService.trialReady(player: Player, element: string): (boolean, number, number?)
	local data = DataService.get(player)
	local e = data and data.Elements[element]
	if not e then
		return false, 0, nil
	end
	local cap = SpellMath.masteryToNext(e.Rank)
	return cap ~= nil and e.Mastery >= cap, e.Mastery, cap
end

-- Inscreve uma runa (Fase 4): desbloqueia a magia para sempre
function SpellService.unlock(player: Player, id: string): boolean
	local data = DataService.get(player)
	local spell, support = SpellMath.find(id)
	if not data or not (spell or support) or table.find(data.UnlockedSpells, id) then
		return false
	end
	table.insert(data.UnlockedSpells, id)
	publish(player)
	return true
end

-- Só para testes no Studio (DevService)
function SpellService.devSetElement(player: Player, element: string, rank: number, mastery: number)
	local data = DataService.get(player)
	local e = data and data.Elements[element]
	if e then
		e.Rank = math.clamp(rank, 1, #ElementConfig.Ranks)
		e.Mastery = math.max(0, mastery)
		publish(player)
	end
end

function SpellService.Start()
	Net.on(Keys.Remotes.CastSpell.Name, onCast)
	Net.on(Keys.Remotes.SetHotbar.Name, onSetHotbar)
	SupportEffects.start()

	DataService.onLoaded(function(player)
		cooldowns[player] = {}
		publish(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		cooldowns[player] = nil
	end)
end

return SpellService
