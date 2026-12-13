--!strict
-- CharacterAnimator — anima personagens R6 com os clipes feitos no Blender (Anim/R6Clips, gerado por
-- blender/anim_r6.py). Sem assets de animação: escreve o Motor6D.Transform de cada junta todo quadro.
--   • Locomoção (todos os personagens, em todos os clientes): parado → andar → correr pela velocidade,
--     pulo/queda pelo estado do Humanoid, voo (PlatformStand) e aterrissagem.
--   • Ação por cima (combate/magia): o servidor manda CombatFx e cada cliente toca; o jogador local toca na
--     hora do clique (previsão). Andando, as pernas continuam na corrida e só o tronco/braços golpeiam.
--   • Golpes com "Hit": o tempo de preparação/recuperação da arma é encaixado no impacto do clipe.
--   • Fx dos clipes disparam os rastros 2D (VFX/Smear) no instante certo.
-- O script "Animate" padrão do Roblox é trocado por um vazio (StarterCharacterScripts/Animate).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Clips = require(script.Parent.Anim.R6Clips)
local ItemConfig = require(game:GetService("ReplicatedStorage").Configs.ItemConfig)
local Smear = require(script.Parent.VFX.Smear)
local FloatingBook = require(script.Parent.VFX.FloatingBook)

local CharacterAnimator = {}

type Clip = Clips.Clip
type Pose = { [string]: CFrame }
type Joint = { motor: Motor6D, rc: CFrame, rcInv: CFrame }
type Action = {
	name: string,
	clip: Clip,
	t: number, -- tempo real desde o início
	windup: number?, -- encaixe no impacto (golpes)
	total: number?,
	weight: number,
	fading: boolean,
	lastClipT: number,
	token: number,
}
type Rig = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	joints: { [string]: Joint },
	phase: number,
	idleT: number,
	airT: number,
	wMove: number,
	wRun: number,
	wAir: number,
	wFly: number,
	action: Action?,
	frozenUntil: number,
	wasAir: boolean,
	fallSpeed: number,
}

local MOTORS: { [string]: { string } } = {
	Root = { "HumanoidRootPart", "RootJoint" },
	Neck = { "Torso", "Neck" },
	RS = { "Torso", "Right Shoulder" },
	LS = { "Torso", "Left Shoulder" },
	RH = { "Torso", "Right Hip" },
	LH = { "Torso", "Left Hip" },
}
local JOINT_NAMES = { "Root", "Neck", "RS", "LS", "RH", "LH" }

-- Ritmo da passada: ciclos por segundo = velocidade / STRIDE (o clipe Walk dura 1 s; o Run, 0,6 s)
local WALK_STRIDE = 14
local RUN_STRIDE = 16.2
local RUN_FROM, RUN_FULL = 18, 24 -- studs/s: começa a misturar a corrida / corrida plena
local FADE_IN, FADE_OUT = 0.06, 0.16
local LAND_SPEED = 45 -- queda mais rápida que isto toca a aterrissagem

local SWINGS_ARMED = { "Swing1", "Swing2", "Swing3" }
local SWINGS_UNARMED = { "Jab", "Cross", "Uppercut" }

local rigs: { [Model]: Rig } = {}
local tokens = 0
local IDENTITY = CFrame.identity

---------------------------------------------------------------------------
-- Clipes
---------------------------------------------------------------------------
local function frameCF(frames: { number }, isRoot: boolean, i: number): CFrame
	local stride = if isRoot then 7 else 4
	local b = i * stride
	local qx, qy, qz, qw = frames[b + 1], frames[b + 2], frames[b + 3], frames[b + 4]
	if isRoot then
		return CFrame.new(frames[b + 5], frames[b + 6], frames[b + 7], qx, qy, qz, qw)
	end
	return CFrame.new(0, 0, 0, qx, qy, qz, qw)
end

-- Pose do clipe no tempo t (s). Loop dá a volta; senão fica no último quadro.
local function sample(clip: Clip, t: number, out: Pose?): Pose
	local pose = out or {}
	local n = math.floor(clip.Length * clip.Fps + 0.5) -- último índice
	local f = t * clip.Fps
	if clip.Loop then
		f = f % n
	else
		f = math.clamp(f, 0, n)
	end
	local i0 = math.floor(f)
	local a = f - i0
	local i1 = math.min(i0 + 1, n)
	for joint, frames in clip.Frames do
		local isRoot = joint == "Root"
		local c0 = frameCF(frames, isRoot, i0)
		pose[joint] = if a > 1e-3 then c0:Lerp(frameCF(frames, isRoot, i1), a) else c0
	end
	return pose
end

local function blend(a: Pose, b: Pose, w: number): Pose
	if w <= 0.001 then
		return a
	end
	local out: Pose = {}
	for _, j in JOINT_NAMES do
		local ca, cb = a[j] or IDENTITY, b[j] or IDENTITY
		out[j] = if w >= 0.999 then cb else ca:Lerp(cb, w)
	end
	return out
end

---------------------------------------------------------------------------
-- Rig
---------------------------------------------------------------------------
local function bind(character: Model): Rig?
	local existing = rigs[character]
	if existing then
		return existing
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		return nil
	end
	local joints: { [string]: Joint } = {}
	for name, path in MOTORS do
		local part = character:FindFirstChild(path[1])
		local motor = part and part:FindFirstChild(path[2])
		if not motor or not motor:IsA("Motor6D") then
			return nil -- ainda chegando pela rede
		end
		local rc = motor.C0.Rotation
		joints[name] = { motor = motor, rc = rc, rcInv = rc:Inverse() }
	end
	local rig: Rig = {
		character = character,
		humanoid = humanoid,
		root = root,
		joints = joints,
		phase = 0,
		idleT = math.random() * 2,
		airT = 0,
		wMove = 0,
		wRun = 0,
		wAir = 0,
		wFly = 0,
		action = nil,
		frozenUntil = 0,
		wasAir = false,
		fallSpeed = 0,
	}
	rigs[character] = rig
	character.Destroying:Connect(function()
		rigs[character] = nil
	end)
	return rig
end

-- Id da arma na mão direita ("" se nenhuma). O modelo se chama "<ItemId>_RightHand".
local function weaponId(character: Model): string?
	local folder = character:FindFirstChild("EquippedItems")
	if not folder then
		return nil
	end
	for _, child in folder:GetChildren() do
		if string.sub(child.Name, -10) == "_RightHand" then
			return string.sub(child.Name, 1, -11)
		end
	end
	return nil
end

local function hasWeapon(character: Model): boolean
	return weaponId(character) ~= nil
end

local function play(character: Model, name: string, windup: number?, total: number?): Action?
	local rig = bind(character)
	local clip = Clips[name]
	if not rig or not clip then
		return nil
	end
	tokens += 1
	local prev = rig.action
	local action: Action = {
		name = name,
		clip = clip,
		t = 0,
		windup = windup,
		total = total,
		weight = if prev and not prev.fading then prev.weight else 0,
		fading = false,
		lastClipT = -1,
		token = tokens,
	}
	rig.action = action
	return action
end

-- Tempo do clipe a partir do tempo real (encaixa preparação/recuperação no impacto)
local function clipTime(action: Action): number
	local clip = action.clip
	if clip.Hit and action.windup then
		local hit = clip.Hit
		local windup = math.max(action.windup, 0.02)
		local total = math.max(action.total or clip.Length, windup + 0.05)
		if action.t < windup then
			return action.t * hit / windup
		end
		return hit + (action.t - windup) * (clip.Length - hit) / (total - windup)
	end
	return action.t
end

local function actionEnd(action: Action): number
	if action.clip.Hit and action.windup then
		return math.max(action.total or action.clip.Length, action.windup + 0.05)
	end
	return action.clip.Length
end

---------------------------------------------------------------------------
-- Quadro
---------------------------------------------------------------------------
local function step(rig: Rig, dt: number, now: number)
	local humanoid, root = rig.humanoid, rig.root
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local state = humanoid:GetState()
	local air = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
	local fly = humanoid.PlatformStand

	-- pesos suaves
	local k = 1 - math.exp(-dt * 12)
	rig.wMove += ((if speed > 1.2 and not air then 1 else 0) - rig.wMove) * k
	rig.wRun += (math.clamp((speed - RUN_FROM) / (RUN_FULL - RUN_FROM), 0, 1) - rig.wRun) * k
	rig.wAir += ((if air and not fly then 1 else 0) - rig.wAir) * (1 - math.exp(-dt * 16))
	rig.wFly += ((if fly then 1 else 0) - rig.wFly) * (1 - math.exp(-dt * 6))

	-- aterrissagem forte
	if air then
		rig.airT += dt
		rig.fallSpeed = math.max(rig.fallSpeed, -vel.Y)
	elseif rig.wasAir then
		if rig.fallSpeed > LAND_SPEED and not rig.action then
			play(rig.character, "Land")
		end
		rig.airT, rig.fallSpeed = 0, 0
	end
	rig.wasAir = air

	-- locomoção
	rig.idleT += dt
	local cycles = speed / (WALK_STRIDE + (RUN_STRIDE - WALK_STRIDE) * rig.wRun)
	rig.phase = (rig.phase + dt * math.clamp(cycles, 0.4, 2.4)) % 1
	local pose = sample(Clips.Idle, rig.idleT)
	if rig.wMove > 0.01 then
		local moving = sample(Clips.Walk, rig.phase * Clips.Walk.Length)
		if rig.wRun > 0.01 then
			moving = blend(moving, sample(Clips.Run, rig.phase * Clips.Run.Length), rig.wRun)
		end
		pose = blend(pose, moving, rig.wMove)
	end
	if rig.wAir > 0.01 then
		local airPose = if vel.Y > 2 then sample(Clips.Jump, rig.airT) else sample(Clips.Fall, rig.airT)
		pose = blend(pose, airPose, rig.wAir)
	end
	if rig.wFly > 0.01 then
		pose = blend(pose, sample(Clips.Fly, rig.idleT), rig.wFly)
	end

	-- ação por cima
	local action = rig.action
	if action then
		if now >= rig.frozenUntil then
			action.t += dt
		end
		local finished = not action.clip.Hold and action.t >= actionEnd(action)
		if finished or action.fading then
			action.fading = true
			action.weight -= dt / FADE_OUT
		else
			action.weight = math.min(1, action.weight + dt / FADE_IN)
		end
		local ct = clipTime(action)
		for _, fx in action.clip.Fx do
			if action.lastClipT < fx.T and ct >= fx.T then
				Smear.play(rig.character, fx.Kind)
			end
		end
		action.lastClipT = ct
		if action.weight <= 0 then
			rig.action = nil
		else
			local w = action.weight * action.weight * (3 - 2 * action.weight)
			local act = sample(action.clip, ct)
			local legsW = 1 - rig.wMove -- andando, as pernas seguem a locomoção
			local out: Pose = {}
			for _, j in JOINT_NAMES do
				local base = pose[j] or IDENTITY
				local target = act[j]
				if not target then
					out[j] = base
				elseif j == "RH" or j == "LH" then
					out[j] = base:Lerp(target, w * legsW)
				elseif j == "Root" then
					-- rotação da ação; altura/deslocamento só parado
					local rot = base.Rotation:Lerp(target.Rotation, w * (1 - 0.4 * rig.wMove))
					local pos = base.Position:Lerp(target.Position, w * legsW)
					out[j] = CFrame.new(pos) * rot
				else
					out[j] = base:Lerp(target, w)
				end
			end
			pose = out
		end
	end

	-- escreve nas juntas: T = Rc⁻¹ · R · Rc (R está no espaço da parte-mãe)
	for name, joint in rig.joints do
		local r = pose[name] or IDENTITY
		joint.motor.Transform = joint.rcInv * r * joint.rc
	end
end

---------------------------------------------------------------------------
-- API (mesma de antes: CombatController / SpellController chamam)
---------------------------------------------------------------------------

-- Anima também um modelo que não é de jogador (NPC R6, boneco de teste). true se deu certo.
function CharacterAnimator.track(character: Model): boolean
	return bind(character) ~= nil
end

-- Golpe do combo (index 1..3) ou pesado, com os tempos da arma. Sem arma = socos.
function CharacterAnimator.swing(character: Model, index: number, heavy: boolean, windup: number, total: number)
	local id = weaponId(character)
	local armed = id ~= nil
	-- golpe pesado com estilo próprio da arma (ItemConfig.HeavyStyle, ex.: "Iai" = saque de katana)
	local def = id and ItemConfig.Items[id]
	local styled = def and def.HeavyStyle and ("Heavy" .. def.HeavyStyle)
	local name = if heavy
		then (if styled and Clips[styled] then styled elseif armed then "Heavy" else "HeavyPunch")
		else (if armed then SWINGS_ARMED else SWINGS_UNARMED)[math.clamp(index, 1, 3)]
	play(character, name, windup, total)
end

function CharacterAnimator.charge(character: Model)
	play(character, if hasWeapon(character) then "Charge" else "ChargePunch")
end

function CharacterAnimator.block(character: Model)
	play(character, "Block")
end

function CharacterAnimator.bowAim(character: Model)
	play(character, "BowAim")
end

-- Dodge, Hurt, Parry, GuardBreak, Support
function CharacterAnimator.oneShot(character: Model, name: string)
	play(character, name)
end

-- Conjuração: mão estendida durante a carga (castTime), empurrão no soltar e volta
function CharacterAnimator.cast(character: Model, castTime: number, color: Color3?)
	FloatingBook.flip(character, math.max(castTime, 0.1) + 0.4, color)
	local action = play(character, "CastStart")
	if not action then
		return
	end
	local token = action.token
	task.delay(math.max(castTime, 0.1), function()
		local rig = rigs[character]
		if rig and rig.action and rig.action.token == token then
			play(character, "CastRelease")
		end
	end)
end

-- Volta à locomoção (fim do bloqueio, carga cancelada)
function CharacterAnimator.stop(character: Model)
	local rig = rigs[character]
	if rig and rig.action then
		rig.action.fading = true
	end
end

-- Hit-stop: congela a ação por alguns instantes
function CharacterAnimator.freeze(character: Model, seconds: number)
	local rig = rigs[character]
	if rig then
		rig.frozenUntil = os.clock() + seconds
	end
end

local function watch(player: Player)
	local function onCharacter(character: Model)
		-- as juntas chegam aos poucos: tenta por alguns segundos
		task.spawn(function()
			for _ = 1, 40 do
				if not character.Parent or bind(character) then
					return
				end
				task.wait(0.15)
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

function CharacterAnimator.Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	RunService.Stepped:Connect(function(_, dt)
		local now = os.clock()
		for character, rig in rigs do
			if not character.Parent or rig.humanoid.Health <= 0 then
				if not character.Parent then
					rigs[character] = nil
				end
				continue
			end
			step(rig, dt, now)
		end
	end)
end

return CharacterAnimator
