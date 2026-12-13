--!strict
-- Smear — rastros 2D brancos "de anime" nos golpes (estilo do vídeo de referência R6): lascas planas e
-- serrilhadas que aparecem no caminho do golpe e somem em ~0,2 s. Só visual e só local (cada cliente
-- desenha o que vê). Disparado pelos Fx dos clipes (CharacterAnimator) no instante do impacto.
--   slashR2L / slashL2R / slashDown / slashUp — arco da arma
--   streakR / streakL / streakUp               — risco reto do soco/magia (mão direita/esquerda)
--   burst                                      — lascas saindo do chão (golpe pesado)
--   dash                                       — linhas de velocidade atrás (esquiva)

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RigUtil = require(game:GetService("ReplicatedStorage").Shared.RigUtil)

local Smear = {}

local COLOR = Color3.fromRGB(255, 255, 255)
local LIFE = 0.2
local folder: Folder? = nil
local rng = Random.new()

local function fxFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "_SmearFX"
	f.Parent = Workspace
	folder = f
	return f
end

local function shard(cf: CFrame, size: Vector3, delay: number, life: number, grow: Vector3?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = COLOR
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.Parent = fxFolder()
	task.delay(delay, function()
		if not p.Parent then
			return
		end
		p.Transparency = 0.05
		local goal: { [string]: any } = { Transparency = 1, Size = Vector3.new(size.X * 0.3, size.Y * 0.2, size.Z) }
		if grow then
			goal.Size = size + grow
		end
		local tween = TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal)
		tween:Play()
		tween.Completed:Once(function()
			p:Destroy()
		end)
	end)
end

-- Arco horizontal/vertical na frente do personagem. a0→a1 em radianos (0 = frente), plano dado por axis.
local function arc(origin: CFrame, a0: number, a1: number, radius: number, vertical: boolean)
	local n = 9
	for i = 0, n - 1 do
		local u = i / (n - 1)
		local a = a0 + (a1 - a0) * u
		local jag = rng:NextNumber(0.75, 1.25)
		local len = radius * 0.55 * jag
		local thick = 0.12 + 0.5 * math.sin(u * math.pi) -- grosso no meio, fino nas pontas
		local cf
		if vertical then
			-- gira em torno do eixo X do personagem (golpe de cima para baixo)
			cf = origin * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(0, 0, rng:NextNumber(-0.15, 0.15))
			shard(cf, Vector3.new(thick, len * 0.35, len), u * 0.05, LIFE)
		else
			cf = origin * CFrame.Angles(0, a, 0) * CFrame.new(0, rng:NextNumber(-0.25, 0.25), -radius) * CFrame.Angles(0, math.pi / 2, rng:NextNumber(-0.2, 0.2))
			shard(cf, Vector3.new(len, thick, 0.12), u * 0.05, LIFE)
		end
	end
end

local function streak(from: Vector3, dir: Vector3, up: Vector3)
	local right = dir:Cross(up).Unit
	for _ = 1, 6 do
		local len = rng:NextNumber(2.5, 5.5)
		local off = right * rng:NextNumber(-0.45, 0.45) + up * rng:NextNumber(-0.45, 0.45)
		local start = from + off + dir * rng:NextNumber(0, 1.5)
		local cf = CFrame.lookAt(start + dir * len / 2, start + dir * len)
		shard(cf, Vector3.new(rng:NextNumber(0.08, 0.22), rng:NextNumber(0.08, 0.22), len), rng:NextNumber(0, 0.04), LIFE * 0.8)
	end
	-- "estrela" de impacto na ponta
	local tip = from + dir * 3.5
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local spoke = (right * math.cos(a) + up * math.sin(a)).Unit
		local len = rng:NextNumber(1.2, 2.2)
		local cf = CFrame.lookAt(tip + spoke * len / 2, tip + spoke * len)
		shard(cf, Vector3.new(0.18, 0.18, len), 0.03, LIFE * 0.7)
	end
end

local function burst(at: Vector3)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local h = rng:NextNumber(1.2, 2.8)
		local pos = at + dir * rng:NextNumber(1.6, 2.6) + Vector3.new(0, h / 2 - 0.2, 0)
		local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(rng:NextNumber(-0.5, -0.2), 0, 0)
		shard(cf, Vector3.new(rng:NextNumber(0.4, 0.8), h, 0.15), rng:NextNumber(0, 0.05), 0.3, Vector3.new(0, 1.2, 0))
	end
end

local function dash(root: BasePart)
	local back = -root.CFrame.LookVector
	for _ = 1, 7 do
		local off = Vector3.new(rng:NextNumber(-1.4, 1.4), rng:NextNumber(-2, 1.5), 0)
		local start = root.CFrame:PointToWorldSpace(off) + back * rng:NextNumber(0.5, 1.5)
		local len = rng:NextNumber(3, 6)
		local cf = CFrame.lookAt(start + back * len / 2, start + back * len)
		shard(cf, Vector3.new(0.08, 0.08, len), rng:NextNumber(0, 0.06), 0.22)
	end
end

function Smear.play(character: Model, kind: string)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local cf = root.CFrame
	local chest = cf * CFrame.new(0, 0.6, 0)
	if kind == "slashR2L" then
		arc(chest, -1.3, 1.1, 3.6, false)
	elseif kind == "slashL2R" then
		arc(chest, 1.3, -1.1, 3.6, false)
	elseif kind == "slashDown" then
		arc(chest, 1.4, -0.9, 3.4, true)
	elseif kind == "slashUp" then
		arc(chest, -0.6, 1.3, 3.2, true)
	elseif kind == "streakR" or kind == "streakL" or kind == "streakUp" then
		local hand = RigUtil.hand(character, if kind == "streakL" then "Left" else "Right")
		local from = if hand then hand.Position else chest.Position
		if kind == "streakUp" then
			streak(from, Vector3.yAxis, cf.LookVector)
		else
			streak(from, cf.LookVector, Vector3.yAxis)
		end
	elseif kind == "burst" then
		burst((cf * CFrame.new(0, -3, -2.5)).Position)
	elseif kind == "dash" then
		dash(root)
	end
end

return Smear
