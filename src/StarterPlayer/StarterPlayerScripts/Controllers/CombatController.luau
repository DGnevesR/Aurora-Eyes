--!strict
-- CombatController — combate do jogador local: transforma teclas em pedidos ao servidor e
-- faz a parte "de sentir": animação imediata (previsão), esquiva física, hit-stop, tremor e sons.
-- O servidor (CombatService) confere tudo; aqui só se evita mandar pedidos que ele recusaria.
--
-- PC: clique = combo · segurar clique = carregar/pesado · botão direito = bloquear ·
--     Q = esquivar · Shift = correr · Ctrl = soltar/travar o mouse

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local CombatMath = require(ReplicatedStorage.Shared.CombatMath)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Animator = require(script.Parent.CharacterAnimator)
local CameraController = require(script.Parent.CameraController)
local SoundFX = require(script.Parent.SoundFX)
local MeleeFx = require(script.Parent.VFX.MeleeFx)
local ScreenFx = require(script.Parent.VFX.ScreenFx)
local VfxConfig = require(ReplicatedStorage.Configs.VfxConfig)

local player = Players.LocalPlayer
local A = Keys.Attr

local CombatController = {}

local action: RemoteEvent
local busyUntil = 0
local comboIndex = 0
local lastSwingEnd = 0
local lastDodge = -math.huge
local pressStart: number? = nil
local charging = false
local blocking = false
local stunnedUntil = 0

local function character(): (Model?, Humanoid?, BasePart?)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return char, humanoid, root
end

local function attrs(): { [string]: number }
	local out = {}
	for _, name in StatsConfig.AttributeOrder do
		local value = player:GetAttribute(A.StatPrefix .. name)
		out[name] = if type(value) == "number" then value else StatsConfig.BaseAttributeValue
	end
	return out
end

local function weapon(): CombatMath.Weapon
	local id = player:GetAttribute(A.MainHand)
	return CombatMath.weapon(if type(id) == "string" then id else "")
end

local function stamina(): number
	local s = player:GetAttribute(A.Stamina)
	return if type(s) == "number" then s else 0
end

local function canAct(): boolean
	local now = os.clock()
	return character() ~= nil and now >= stunnedUntil and now >= busyUntil - CombatConfig.InputBuffer
end

-- Direção de mira: do centro da tela até o que estiver lá (para o arco)
local function aimDirection(): Vector3?
	local char, _, root = character()
	local camera = workspace.CurrentCamera
	if not char or not root or not camera then
		return nil
	end
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local range = weapon().Type.Range or 100
	local hit = workspace:Raycast(ray.Origin, ray.Direction * (range + 20), params)
	local point = if hit then hit.Position else ray.Origin + ray.Direction * range
	local head = char:FindFirstChild("Head")
	local from = if head and head:IsA("BasePart") then head.Position else root.Position
	local dir = point - from
	return if dir.Magnitude > 0.01 then dir.Unit else ray.Direction
end

local function attack(heavy: boolean)
	local char = character()
	if not char or not canAct() or blocking then
		return
	end
	local w = weapon()
	local a = attrs()
	local windup, total = CombatMath.swingTimes(a, w, heavy)
	local now = os.clock()
	if heavy and stamina() < StatsConfig.Costs.HeavyAttack then
		SoundFX.play("Fail")
		action:FireServer("ChargeCancel")
		Animator.stop(char)
		return
	end
	busyUntil = now + total

	if w.Type.Ranged then
		lastSwingEnd = now + total
		Animator.bowAim(char)
		task.delay(total, function()
			if not charging then
				Animator.stop(char)
			end
		end)
		SoundFX.play("Bow", (char :: any).HumanoidRootPart)
		action:FireServer(if heavy then "Heavy" else "Light", aimDirection())
		return
	end

	if heavy then
		comboIndex = 0
	elseif now - lastSwingEnd <= CombatConfig.ComboResetTime and comboIndex < #w.Type.Combo then
		comboIndex += 1
	else
		comboIndex = 1
	end
	lastSwingEnd = now + total
	Animator.swing(char, comboIndex, heavy, windup, total)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		MeleeFx.lunge(root, windup, heavy)
	end
	MeleeFx.swingTrail(char, total)
	task.delay(windup * 0.8, function()
		SoundFX.play(if heavy then "SwingHeavy" else "Swing", (char :: any).HumanoidRootPart)
	end)
	action:FireServer(if heavy then "Heavy" else "Light")
end

---------------------------------------------------------------------------
-- Entradas (chamadas pelo InputController e pelos botões do celular)
---------------------------------------------------------------------------

function CombatController.attackPressed()
	if not canAct() or blocking then
		return
	end
	local myPress = os.clock()
	pressStart = myPress
	task.delay(CombatConfig.Heavy.HoldThreshold, function()
		local char = character()
		if pressStart == myPress and char and canAct() and not blocking then
			charging = true
			if weapon().Type.Ranged then
				Animator.bowAim(char)
			else
				Animator.charge(char)
			end
			SoundFX.play("Charge", (char :: any).HumanoidRootPart)
			action:FireServer("ChargeStart")
		end
	end)
end

function CombatController.attackReleased()
	local started = pressStart
	pressStart = nil
	if not started then
		return
	end
	local held = os.clock() - started
	if charging then
		charging = false
		if held >= CombatConfig.Heavy.HoldThreshold + CombatConfig.Heavy.ChargeTime then
			attack(true)
		else
			local char = character()
			if char then
				Animator.stop(char)
			end
			action:FireServer("ChargeCancel")
		end
	else
		attack(false)
	end
end

function CombatController.setBlocking(on: boolean)
	local char = character()
	if on == blocking or not char then
		return
	end
	if on and not canAct() then
		return
	end
	blocking = on
	if on then
		pressStart = nil
		charging = false
		Animator.block(char)
	else
		Animator.stop(char)
	end
	action:FireServer(if on then "BlockStart" else "BlockEnd")
end

function CombatController.dodge()
	local char, humanoid, root = character()
	local now = os.clock()
	if not char or not humanoid or not root or not canAct() then
		return
	end
	if now - lastDodge < CombatConfig.Dodge.Cooldown or stamina() < StatsConfig.Costs.Dodge then
		SoundFX.play("Fail")
		return
	end
	local dir = humanoid.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = -root.CFrame.LookVector -- parado: pula para trás
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	lastDodge = now
	busyUntil = now + CombatConfig.Dodge.Duration
	blocking = false
	charging = false
	pressStart = nil
	action:FireServer("Dodge", dir)

	-- movimento físico (o personagem é do cliente)
	local duration = CombatConfig.Dodge.Duration
	local speed = CombatMath.dodgeDistance(attrs()) / duration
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
	task.delay(duration, function()
		lv:Destroy()
		att:Destroy()
	end)
	Animator.oneShot(char, "Dodge")
	MeleeFx.afterimage(char, duration)
	SoundFX.play("Dodge", root)
end

function CombatController.setSprinting(on: boolean)
	if on and (blocking or stamina() < CombatConfig.Sprint.MinStaminaToStart) then
		return
	end
	action:FireServer(if on then "SprintStart" else "SprintEnd")
end

function CombatController.isSprinting(): boolean
	return player:GetAttribute(A.Sprinting) == true
end

---------------------------------------------------------------------------
-- Efeitos vindos do servidor
---------------------------------------------------------------------------

local function arrowTracer(from: Vector3, to: Vector3, heavy: boolean)
	local arrow = Instance.new("Part")
	arrow.Anchored = true
	arrow.CanCollide = false
	arrow.CanQuery = false
	arrow.CanTouch = false
	arrow.Material = Enum.Material.Neon
	arrow.Color = if heavy then Color3.fromRGB(120, 230, 255) else Color3.fromRGB(240, 225, 190)
	arrow.Size = Vector3.new(0.12, 0.12, 2.2)
	arrow.CFrame = CFrame.lookAt(from, to)
	arrow.Parent = workspace
	local travel = math.max(0.05, (to - from).Magnitude / 220)
	local start = os.clock()
	task.spawn(function()
		while arrow.Parent do
			local t = math.min(1, (os.clock() - start) / travel)
			arrow.CFrame = CFrame.lookAt(from:Lerp(to, t), to)
			if t >= 1 then
				break
			end
			task.wait()
		end
		task.wait(0.05)
		arrow:Destroy()
	end)
end

local function onFx(who: Player, kind: string, a: any, b: any, c: any)
	local char = who.Character
	if not char then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local isMe = who == player

	if kind == "Shoot" then
		if typeof(a) == "Vector3" and typeof(b) == "Vector3" then
			arrowTracer(a, b, c == true)
		end
		return
	end
	if isMe then
		-- O jogador local já animou isto na hora; só reage ao que vem de fora
		if kind == "Parry" then
			Animator.oneShot(char, "Parry")
			MeleeFx.parry(char)
			SoundFX.play("Parry", root)
			CameraController.shake(CombatConfig.Feedback.ShakeLight)
		elseif kind == "Blocked" then
			SoundFX.play("Block", root)
			CameraController.shake(CombatConfig.Feedback.ShakeLight)
		elseif kind == "GuardBreak" then
			blocking = false
			stunnedUntil = os.clock() + CombatConfig.Block.GuardBreakStun
			Animator.oneShot(char, "GuardBreak")
			SoundFX.play("HitHeavy", root)
			CameraController.shake(CombatConfig.Feedback.ShakeHeavy)
		elseif kind == "Hurt" then
			Animator.oneShot(char, "Hurt")
		elseif kind == "ChargeCancel" then
			Animator.stop(char)
		end
		return
	end

	-- Outros jogadores
	local w = CombatMath.weapon(who:GetAttribute(A.MainHand) :: string?)
	if kind == "Swing" or kind == "Heavy" then
		local windup, total = CombatMath.swingTimes({}, w, kind == "Heavy")
		Animator.swing(char, tonumber(a) or 1, kind == "Heavy", windup, total)
		MeleeFx.swingTrail(char, total)
		SoundFX.play(if kind == "Heavy" then "SwingHeavy" else "Swing", root)
	elseif kind == "Charge" then
		Animator.charge(char)
	elseif kind == "Block" then
		Animator.block(char)
	elseif kind == "Unblock" or kind == "ChargeCancel" then
		Animator.stop(char)
	elseif kind == "Dodge" or kind == "Hurt" or kind == "Parry" or kind == "GuardBreak" then
		Animator.oneShot(char, kind)
		if kind == "Dodge" then
			MeleeFx.afterimage(char, CombatConfig.Dodge.Duration)
		elseif kind == "Parry" then
			MeleeFx.parry(char)
		end
	elseif kind == "Blocked" then
		SoundFX.play("Block", root)
	end
end

function CombatController.Start()
	action = Remotes.event(Keys.Remotes.CombatAction.Name)
	Remotes.event(Keys.Remotes.CombatFx.Name).OnClientEvent:Connect(function(who, kind, a, b, c)
		if typeof(who) == "Instance" and who:IsA("Player") and type(kind) == "string" then
			onFx(who, kind, a, b, c)
		end
	end)

	-- Acertos: hit-stop + tremor + som (quem bateu); tremor (quem apanhou)
	Remotes.event(Keys.Remotes.DamageNumber.Name).OnClientEvent:Connect(function(position, _amount, damageType, crit, role, heavy)
		local char = player.Character
		if not char or typeof(position) ~= "Vector3" then
			return
		end
		local strong = heavy == true or crit == true
		if damageType == "Fisico" then
			local root = char:FindFirstChild("HumanoidRootPart")
			MeleeFx.hit(position, if root and root:IsA("BasePart") then root.Position else nil, strong)
		end
		if role == "dealt" and crit == true and VfxConfig.ImpactFrame.MeleeOnCrit then
			ScreenFx.ImpactFrame(Color3.fromRGB(255, 255, 255), CombatConfig.Feedback.HitSparkColor, true)
		end
		if role == "dealt" then
			Animator.freeze(char, if strong then CombatConfig.Feedback.HeavyHitStop else CombatConfig.Feedback.HitStop)
			CameraController.shake(if strong then CombatConfig.Feedback.ShakeHeavy else CombatConfig.Feedback.ShakeLight)
			SoundFX.play(if strong then "HitHeavy" else "Hit", position)
		elseif role == "taken" then
			CameraController.shake(CombatConfig.Feedback.ShakeTaken)
			SoundFX.play("Hit", position)
		end
	end)

	player.CharacterAdded:Connect(function()
		busyUntil, comboIndex, lastSwingEnd, stunnedUntil = 0, 0, 0, 0
		pressStart, charging, blocking = nil, false, false
	end)
end

return CombatController
