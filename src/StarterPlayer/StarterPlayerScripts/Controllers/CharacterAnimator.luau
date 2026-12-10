--!strict
-- CharacterAnimator — animações de combate PROCEDURAIS (R15), sem assets de animação.
-- Soma rotações ao Transform das juntas, LOGO DEPOIS do Animator do Roblox (RunService.Stepped),
-- por cima das animações padrão de andar/correr. Funciona com Motor6D e com as juntas novas
-- (AnimationConstraint). Não mexer no C0/Attachment: avatares com redirecionamento de animação
-- (retargeting) desfazem essa mudança — o ombro ficava parado.
-- Cada cliente anima todos os personagens a partir dos eventos CombatFx do servidor; o jogador
-- local anima a si mesmo na hora do clique (previsão) para não sentir atraso.
-- Ideia herdada do Mage Legends (CharacterAnimator de lá): antecipação → golpe rápido → volta lenta.
-- Quando houver animações feitas no Blender/Animation Editor, troque os clipes aqui.

local RunService = game:GetService("RunService")

local CharacterAnimator = {}

type Pose = { [string]: Vector3 } -- junta → (x, y, z) em radianos
type Key = { t: number, pose: Pose }
type Clip = { keys: { Key }, hold: boolean? } -- hold = fica parado na última pose até stop()
-- joint = Motor6D ou AnimationConstraint (os dois têm Transform). lastOffset/lastWritten servem
-- para não acumular rotação quando nenhuma animação reescreve o Transform naquele quadro.
type Joint = { joint: any, lastOffset: CFrame?, lastWritten: CFrame? }
type Rig = {
	motors: { [string]: Joint },
	current: { [string]: Vector3 },
	clip: Clip?,
	elapsed: number,
	frozenUntil: number,
}

local JOINTS: { [string]: { string } } = {
	Root = { "LowerTorso", "Root" },
	Waist = { "UpperTorso", "Waist" },
	RShoulder = { "RightUpperArm", "RightShoulder" },
	LShoulder = { "LeftUpperArm", "LeftShoulder" },
	RElbow = { "RightLowerArm", "RightElbow" },
	LElbow = { "LeftLowerArm", "LeftElbow" },
}

local rigs: { [Model]: Rig } = {}

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- Golpe em 4 tempos: neutro → antecipação (até windup) → golpe (+0,09 s) → volta (até total)
local function swing(windupPose: Pose, strikePose: Pose, windup: number, total: number): Clip
	return {
		keys = {
			{ t = 0, pose = {} },
			{ t = windup, pose = windupPose },
			{ t = windup + 0.09, pose = strikePose },
			{ t = math.max(total, windup + 0.2), pose = {} },
		},
	}
end

local function hold(pose: Pose, blend: number): Clip
	return { keys = { { t = 0, pose = {} }, { t = blend, pose = pose } }, hold = true }
end

local function quick(pose: Pose, peak: number, total: number): Clip
	return { keys = { { t = 0, pose = {} }, { t = peak, pose = pose }, { t = total, pose = {} } } }
end

-- Biblioteca de poses (ajustadas olhando no Studio). Ombro/cotovelo: X positivo = levanta o braço
-- para a frente. Waist/Root: X positivo = inclina para trás, negativo = para a frente.
local POSES = {
	Swing1 = {
		windup = { RShoulder = v(2.3, 0, 0.6), RElbow = v(0.6, 0, 0), Waist = v(0, -0.55, 0) },
		strike = { RShoulder = v(0.7, 0, -0.9), RElbow = v(0.1, 0, 0), Waist = v(0, 0.55, 0) },
	},
	Swing2 = {
		windup = { RShoulder = v(1.5, 0, -1.3), RElbow = v(0.9, 0, 0), Waist = v(0, 0.6, 0) },
		strike = { RShoulder = v(1.4, 0, 1.1), RElbow = v(0.1, 0, 0), Waist = v(0, -0.6, 0) },
	},
	Swing3 = {
		windup = { RShoulder = v(3.0, 0, 0.1), RElbow = v(0.5, 0, 0), Waist = v(0.25, 0, 0) },
		strike = { RShoulder = v(0.5, 0, 0), Waist = v(-0.35, 0, 0), Root = v(-0.1, 0, 0) },
	},
	Heavy = {
		windup = { RShoulder = v(3.1, 0, 0.2), LShoulder = v(3.1, 0, -0.2), Waist = v(0.35, 0, 0) },
		strike = { RShoulder = v(0.4, 0, -0.2), LShoulder = v(0.4, 0, 0.2), Waist = v(-0.5, 0, 0), Root = v(-0.15, 0, 0) },
	},
	Block = { RShoulder = v(1.4, 0, -0.7), RElbow = v(1.2, 0, 0), LShoulder = v(1.3, 0, 0.7), LElbow = v(1.2, 0, 0) },
	BowAim = { LShoulder = v(1.55, 0, 0), RShoulder = v(1.6, 0, -0.5), RElbow = v(1.4, 0, 0), Waist = v(0, -0.35, 0) },
	Dodge = { Root = v(-0.55, 0, 0), Waist = v(-0.3, 0, 0), RShoulder = v(0.6, 0, 0.4), LShoulder = v(0.6, 0, -0.4) },
	Hurt = { Waist = v(0.3, 0.15, 0) },
	Parry = { RShoulder = v(2.0, 0, -0.9), Waist = v(0, 0.35, 0) },
	GuardBreak = { RShoulder = v(2.4, 0, 0.9), LShoulder = v(2.4, 0, -0.9), Waist = v(0.45, 0, 0) },
	Cast = { RShoulder = v(1.55, 0, -0.15), RElbow = v(0.25, 0, 0), Waist = v(0, -0.25, 0) },
	CastRelease = { RShoulder = v(1.7, 0, 0), Waist = v(-0.1, 0.15, 0) },
	Support = { RShoulder = v(2.7, 0, -0.35), LShoulder = v(2.7, 0, 0.35), Waist = v(0.15, 0, 0) },
}

local function bind(character: Model): Rig?
	local existing = rigs[character]
	if existing then
		return existing
	end
	local motors: { [string]: Joint } = {}
	for name, path in JOINTS do
		local partInst = character:FindFirstChild(path[1])
		local joint = partInst and partInst:FindFirstChild(path[2])
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			motors[name] = { joint = joint }
		end
	end
	if next(motors) == nil then
		return nil
	end
	local rig: Rig = { motors = motors, current = {}, clip = nil, elapsed = 0, frozenUntil = 0 }
	rigs[character] = rig
	character.Destroying:Connect(function()
		rigs[character] = nil
	end)
	return rig
end

local function sample(clip: Clip, t: number): Pose
	local keys = clip.keys
	if t >= keys[#keys].t then
		return if clip.hold then keys[#keys].pose else {}
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t >= a.t and t < b.t then
			local alpha = (t - a.t) / math.max(b.t - a.t, 1e-3)
			alpha = alpha * alpha * (3 - 2 * alpha) -- suaviza
			local out: Pose = {}
			for joint in JOINTS do
				local pa, pb = a.pose[joint], b.pose[joint]
				if pa or pb then
					out[joint] = (pa or Vector3.zero):Lerp(pb or Vector3.zero, alpha)
				end
			end
			return out
		end
	end
	return {}
end

local function play(character: Model, clip: Clip)
	local rig = bind(character)
	if rig then
		rig.clip = clip
		rig.elapsed = 0
	end
end

---------------------------------------------------------------------------
-- API
---------------------------------------------------------------------------

-- Golpe do combo (index 1..3) ou pesado, com os tempos da arma
function CharacterAnimator.swing(character: Model, index: number, heavy: boolean, windup: number, total: number)
	local set = if heavy then POSES.Heavy else (POSES :: any)["Swing" .. math.clamp(index, 1, 3)]
	play(character, swing(set.windup, set.strike, windup, total))
end

function CharacterAnimator.charge(character: Model)
	play(character, hold(POSES.Heavy.windup, 0.25))
end

function CharacterAnimator.block(character: Model)
	play(character, hold(POSES.Block, 0.1))
end

function CharacterAnimator.bowAim(character: Model)
	play(character, hold(POSES.BowAim, 0.12))
end

function CharacterAnimator.oneShot(character: Model, name: string)
	local pose = (POSES :: any)[name]
	if not pose then
		return
	end
	local durations = { Dodge = { 0.08, 0.32 }, Hurt = { 0.06, 0.3 }, Parry = { 0.05, 0.35 }, GuardBreak = { 0.08, 0.7 }, Support = { 0.12, 0.6 } }
	local d = durations[name] or { 0.08, 0.3 }
	play(character, quick(pose, d[1], d[2]))
end

-- Conjuração: braço estendido durante a carga (castTime), empurrão no soltar e volta
function CharacterAnimator.cast(character: Model, castTime: number)
	local t = math.max(castTime, 0.12)
	play(character, {
		keys = {
			{ t = 0, pose = {} },
			{ t = 0.1, pose = POSES.Cast },
			{ t = t, pose = POSES.Cast },
			{ t = t + 0.08, pose = POSES.CastRelease },
			{ t = t + 0.35, pose = {} },
		},
	})
end

-- Volta ao neutro (fim do bloqueio, carga cancelada)
function CharacterAnimator.stop(character: Model)
	local rig = rigs[character]
	if rig then
		rig.clip = nil
	end
end

-- Hit-stop: congela a animação por alguns instantes
function CharacterAnimator.freeze(character: Model, seconds: number)
	local rig = rigs[character]
	if rig then
		rig.frozenUntil = os.clock() + seconds
	end
end

function CharacterAnimator.Start()
	RunService.Stepped:Connect(function(_, dt)
		local now = os.clock()
		for character, rig in rigs do
			if not character.Parent then
				rigs[character] = nil
				continue
			end
			if now >= rig.frozenUntil then
				rig.elapsed += dt
			end
			local target = if rig.clip then sample(rig.clip, rig.elapsed) else {}
			if rig.clip and not rig.clip.hold and rig.elapsed > rig.clip.keys[#rig.clip.keys].t then
				rig.clip = nil
			end
			local alpha = 1 - math.exp(-dt * 30)
			for joint, entry in rig.motors do
				local goal = target[joint] or Vector3.zero
				local cur = (rig.current[joint] or Vector3.zero):Lerp(goal, alpha)
				rig.current[joint] = cur
				local transform: CFrame = entry.joint.Transform
				if entry.lastWritten and entry.lastOffset and transform:FuzzyEq(entry.lastWritten, 1e-5) then
					transform = entry.lastOffset:Inverse() * transform -- ninguém reescreveu: tira o nosso
				end
				if cur.Magnitude < 1e-4 then
					entry.lastOffset, entry.lastWritten = nil, nil
					if transform ~= entry.joint.Transform then
						entry.joint.Transform = transform
					end
				else
					local offset = CFrame.Angles(cur.X, cur.Y, cur.Z)
					local written = offset * transform
					entry.joint.Transform = written
					entry.lastOffset, entry.lastWritten = offset, written
				end
			end
		end
	end)
end

return CharacterAnimator
