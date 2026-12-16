--!strict
-- SpellController — magias do lado do cliente: transforma teclas 1–0 (e o clique com cajado) em
-- pedidos ao servidor e toca os efeitos que o servidor manda (SpellFx) para TODOS os jogadores:
-- círculo de runas na mão durante a conjuração (SpellVFX.Charge), depois a magia (SpellVFX.Launch).
-- Antes de pedir, confere o que dá para saber aqui (recarga, mana, desbloqueio) para responder na
-- hora com o ícone piscando e o som de falha; o servidor confere tudo de novo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local RigUtil = require(ReplicatedStorage.Shared.RigUtil)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)

local Animator = require(script.Parent.CharacterAnimator)
local FloatingBook = require(script.Parent.VFX.FloatingBook)
local SoundFX = require(script.Parent.SoundFX)
local SpellState = require(script.Parent.SpellState)
local SpellVFX = require(script.Parent.VFX.SpellVFX) :: any
local SpellForms = require(script.Parent.VFX.SpellForms)

local player = Players.LocalPlayer
local A = Keys.Attr

local SpellController = {}

local castRemote: RemoteEvent
local staffReadyAt = 0
local busyUntil = 0 -- conjurando: não pede outra magia por cima
local chargingSlot: number? = nil -- slot da magia que está sendo carregada (tecla segurada)
local auras: { [Model]: () -> () } = {} -- anéis de carga por personagem

local function stopAura(char: Model)
	local stop = auras[char]
	if stop then
		auras[char] = nil
		stop()
	end
end

local function startAura(char: Model, spell: any)
	stopAura(char)
	local max = if spell.Charge then spell.Charge.Max else 1
	auras[char] = SpellForms.chargeAura(char, spell.Color, max)
	FloatingBook.flip(char, max + 0.3, spell.Color)
end

local REASONS = {
	Mana = "Mana insuficiente",
	Cooldown = "Ainda recarregando",
	Locked = "Magia bloqueada (precisa da runa)",
	Rank = "Rank do elemento insuficiente",
}

-- Tabela no formato que o SpellVFX (Mage Legends) espera
local function view(def: any): any
	return {
		Id = def.Id,
		Visual = def.Visual,
		Radius = def.Radius,
		Color = def.Color,
		Color2 = def.Color2,
		Element = SpellConfig.VfxElement[def.Element] or "Arcane",
		ElementId = def.Element,
		Tier = def.Tier,
		CastTime = def.CastTime,
		Speed = def.Speed,
		ImpactDelay = def.ImpactDelay,
		Effect = def.Effect,
		Value = def.Value,
		Duration = def.Duration,
		Form = def.Form,
		Hits = def.Hits,
		HitInterval = def.HitInterval,
	}
end

local function alive(): (Model?, BasePart?)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	return char, root
end

-- Ponta do cajado (Tip) ou mão direita do personagem, ao vivo
local function originOf(character: Model): () -> Vector3
	return function()
		local equipped = character:FindFirstChild("EquippedItems")
		local tip = equipped and equipped:FindFirstChild("Tip", true)
		if tip and tip:IsA("Attachment") then
			return tip.WorldPosition
		end
		local hand = RigUtil.hand(character, "Right")
		if hand then
			return hand.Position
		end
		return character:GetPivot().Position
	end
end

-- Ponto mirado: o que está no centro da tela
local function aimPoint(range: number): Vector3?
	local char = alive()
	local camera = workspace.CurrentCamera
	if not char or not camera then
		return nil
	end
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local fxFolder = workspace:FindFirstChild("SpellFX")
	params.FilterDescendantsInstances = if fxFolder then { char, fxFolder } else { char }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * (range + 60), params)
	return if hit then hit.Position else ray.Origin + ray.Direction * (range + 60)
end

local function mana(): number
	local m = player:GetAttribute(A.Mana)
	return if type(m) == "number" then m else 0
end

local function manaReduction(): number
	local list = {}
	for _, attr in { A.MainHand, A.OffHand } do
		local id = player:GetAttribute(attr)
		if type(id) == "string" and id ~= "" then
			table.insert(list, id)
		end
	end
	return SpellMath.itemBonus(list, "ManaCostReduction")
end

local function refuse(kind: string, slot: number, reason: string)
	SpellState.fail(kind, slot, reason)
	SoundFX.play("Fail")
end

-- Impulso Arcano: movimento físico local (como a esquiva)
local function dash(root: BasePart, speed: number)
	local camera = workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.01 then
		return
	end
	dir = dir.Unit
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(dir.X * speed, dir.Z * speed)
	lv.MaxForce = 1e6
	lv.Parent = root
	task.delay(SupportConfig.DashTime, function()
		lv:Destroy()
		att:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Entradas
---------------------------------------------------------------------------

local function combatSpell(slot: number): SpellConfig.Spell?
	local id = SpellState.hotbar("Combat")[slot]
	return if id and id ~= "" then SpellConfig.get(id) else nil
end

-- A magia deste slot carrega? (aí a tecla conta ao SOLTAR)
function SpellController.isCharged(slot: number): boolean
	local spell = combatSpell(slot)
	return spell ~= nil and spell.Charge ~= nil
end

-- Apertou uma magia que carrega: anéis em volta do corpo e o servidor começa a contar
function SpellController.chargeStart(slot: number)
	local char = alive()
	local spell = combatSpell(slot)
	if not char or not spell or not spell.Charge or chargingSlot or os.clock() < busyUntil then
		return
	end
	if not SpellState.usable(spell.Id) then
		return refuse("Combat", slot, if SpellState.isUnlocked(spell.Id) then "Rank" else "Locked")
	end
	if SpellState.cooldown(spell.Id) > 0 then
		return refuse("Combat", slot, "Cooldown")
	end
	if mana() < SpellMath.combatMana(spell, manaReduction()) then
		return refuse("Combat", slot, "Mana")
	end
	chargingSlot = slot
	startAura(char, spell)
	castRemote:FireServer("ChargeStart", slot)
end

-- Soltou a tecla de uma magia que carrega
function SpellController.chargeRelease(slot: number)
	if chargingSlot ~= slot then
		return
	end
	chargingSlot = nil
	SpellController.castCombat(slot)
	local char = player.Character
	if char then
		stopAura(char) -- se o servidor recusar, a aura não fica presa
	end
end

function SpellController.castCombat(slot: number)
	local char = alive()
	local spell = combatSpell(slot)
	if not char or not spell or os.clock() < busyUntil then
		return
	end
	if not SpellState.usable(spell.Id) then
		return refuse("Combat", slot, if SpellState.isUnlocked(spell.Id) then "Rank" else "Locked")
	end
	if SpellState.cooldown(spell.Id) > 0 then
		return refuse("Combat", slot, "Cooldown")
	end
	if mana() < SpellMath.combatMana(spell, manaReduction()) then
		return refuse("Combat", slot, "Mana")
	end
	local aim = aimPoint(spell.Range)
	if not aim then
		return
	end
	busyUntil = os.clock() + spell.CastTime
	castRemote:FireServer("Combat", slot, aim)
end

function SpellController.castSupport(slot: number)
	local char, root = alive()
	local id = SpellState.hotbar("Support")[slot]
	local support = if id and id ~= "" then SupportConfig.get(id) else nil
	if not char or not root or not support then
		return
	end
	if not SpellState.usable(support.Id) then
		return refuse("Support", slot, if SpellState.isUnlocked(support.Id) then "Rank" else "Locked")
	end
	if SpellState.cooldown(support.Id) > 0 then
		return refuse("Support", slot, "Cooldown")
	end
	if mana() < SpellMath.manaCost(support.Mana, manaReduction()) then
		return refuse("Support", slot, "Mana")
	end
	castRemote:FireServer("Support", slot)
	if support.Effect == "Dash" then
		dash(root, support.Value) -- na hora, sem esperar o servidor
	end
end

-- Clique com cajado: Disparo do Cajado (substitui o combo corpo a corpo)
function SpellController.staffBolt()
	local bolt = SpellConfig.StaffBolt
	local now = os.clock()
	if not alive() or now < staffReadyAt or now < busyUntil then
		return
	end
	local aim = aimPoint(bolt.Range)
	if aim then
		staffReadyAt = now + bolt.Cooldown
		castRemote:FireServer("Staff", 0, aim)
	end
end

function SpellController.hasStaff(): boolean
	return ItemConfig.isStaff(player:GetAttribute(A.MainHand))
end

---------------------------------------------------------------------------
-- Efeitos vindos do servidor
---------------------------------------------------------------------------

local function onFx(who: Player, kind: string, a: any, b: any, c: any, d: any)
	local char = who.Character
	local isMe = who == player
	if kind == "Fail" then
		if isMe and type(a) == "string" then
			SoundFX.play("Fail")
			busyUntil = 0
			chargingSlot = nil
			if char then
				stopAura(char)
			end
			if type(b) == "string" and type(c) == "number" then
				SpellState.fail(b, c, a) -- pisca o slot
			end
		end
		return
	end
	if not char then
		return
	end
	if kind == "Cast" then
		local spell = SpellConfig.get(a)
		if not spell or typeof(b) ~= "Vector3" or typeof(c) ~= "Vector3" then
			return
		end
		if isMe then
			SpellState.startCooldown(spell.Id, SpellMath.cooldown(spell))
		end
		stopAura(char)
		local mult = if type(d) == "number" then math.clamp(d, 0.1, 5) else 1
		Animator.cast(char, spell.CastTime, spell.Color)
		local v = view(spell)
		if spell.CastTime > 0 and spell.Form ~= "Dash" then
			SpellVFX.Charge(originOf(char), spell.Color, spell.CastTime, (1 + spell.Tier * 0.25) * math.sqrt(mult), c)
		end
		task.delay(spell.CastTime, function()
			if not char.Parent then
				return
			end
			if spell.Form == "Dash" and isMe then
				SpellForms.dashMove(char, c, spell.Speed or 120)
			end
			if SpellForms.handles(spell.Visual) then
				local from = if spell.Form == "Dash" or spell.Form == "Self" then b else originOf(char)()
				SpellForms.play(char, v, from, c, mult)
			else
				SpellVFX.Launch(v, originOf(char)(), c)
			end
		end)
	elseif kind == "Charge" then
		local spell = SpellConfig.get(a)
		if spell and not isMe then -- o próprio jogador já começou a aura ao apertar
			startAura(char, spell)
		end
	elseif kind == "Staff" then
		if typeof(a) == "Vector3" and typeof(b) == "Vector3" then
			SpellVFX.Launch(view(SpellConfig.StaffBolt), a, b)
		end
	elseif kind == "Support" then
		local support = SupportConfig.get(a)
		if support then
			if isMe then
				SpellState.startCooldown(support.Id, support.Cooldown)
			end
			Animator.oneShot(char, "Support")
			FloatingBook.flip(char, 0.7, support.Color)
			SpellVFX.Support(char, view(support))
		end
	elseif kind == "Fizzle" then
		Animator.stop(char)
		stopAura(char)
		if isMe then
			chargingSlot = nil
		end
	elseif kind == "RankUp" then
		if isMe then
			SoundFX.play("RankUp")
		end
		SpellVFX.Support(char, { Effect = "Heal", Color = Color3.fromRGB(255, 220, 120), Value = 0 })
	end
end

function SpellController.reason(code: string): string
	return REASONS[code] or code
end

function SpellController.Start()
	castRemote = Remotes.event(Keys.Remotes.CastSpell.Name)
	Remotes.event(Keys.Remotes.SpellFx.Name).OnClientEvent:Connect(function(who, kind, a, b, c, d)
		if typeof(who) == "Instance" and who:IsA("Player") and type(kind) == "string" then
			onFx(who, kind, a, b, c, d)
		end
	end)
	player.CharacterAdded:Connect(function()
		busyUntil = 0
		chargingSlot = nil
	end)
end

return SpellController
