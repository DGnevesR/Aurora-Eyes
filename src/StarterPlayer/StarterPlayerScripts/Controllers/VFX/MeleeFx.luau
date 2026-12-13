--!strict
-- MeleeFx — sensação do corpo a corpo (Fase 4 da jogabilidade, estilo "Deepwoken"):
--   hit        → faíscas + corte branco em arco + clarão no ponto do acerto (maior no pesado/crítico)
--   parry      → estrela de luz dourada + anel + FOV abre um pouco
--   afterimage → fantasmas translúcidos do corpo durante a esquiva
--   lunge      → passinho à frente a cada golpe (o personagem é do cliente)
-- Só visual/local. Números em CombatConfig.Feedback.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local VfxConfig = require(ReplicatedStorage.Configs.VfxConfig)
local SpellVFX = require(script.Parent.SpellVFX) :: any -- garante o Kit carregado
local K = require(script.Parent.Kit) :: any
local SignatureFx = require(script.Parent.SignatureFx) :: any

local MeleeFx = {}

local fxPart, tween, burst, light = K.fxPart, K.tween, K.burst, K.light
local F = CombatConfig.Feedback
local WHITE = Color3.new(1, 1, 1)

local function anchorAt(pos: Vector3, life: number): BasePart
	local a = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, Position = pos })
	Debris:AddItem(a, life)
	return a
end

-- Acerto corpo a corpo em `pos`, golpe vindo de `from` (para orientar o corte)
function MeleeFx.hit(pos: Vector3, from: Vector3?, strong: boolean)
	local color = F.HitSparkColor
	local size = if strong then 1.6 else 1
	local a = anchorAt(pos, 1)
	burst(a, K.TEX_SPARKLE, ColorSequence.new(WHITE, color), if strong then 26 else 14, 0.6 * size, 30 * size, 0.3)
	light(a, color, 10 * size, 4, 0.18)
	-- clarão (bola que estoura e some)
	local flash = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, Color = WHITE, Position = pos })
	tween(flash, 0.12, { Size = Vector3.one * 3.2 * size, Transparency = 1 })
	Debris:AddItem(flash, 0.15)
	-- corte em arco: lâmina fina e larga que gira atravessando o alvo
	local dir = if from and (pos - from).Magnitude > 0.1 then (pos - from).Unit else Vector3.zAxis
	local base = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.rad(math.random(-60, 60)))
	local slash = fxPart({ Size = Vector3.new(5 * size, 0.08, 0.5), CFrame = base * CFrame.Angles(0, math.rad(-35), 0), Color = WHITE, Transparency = 0.05 })
	tween(slash, 0.14, { CFrame = base * CFrame.Angles(0, math.rad(35), 0), Size = Vector3.new(6.5 * size, 0.02, 0.15), Transparency = 1 })
	Debris:AddItem(slash, 0.16)
	if strong then
		local ring = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 1, 1), CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, math.rad(90), 0), Color = color, Transparency = 0.1 })
		tween(ring, 0.22, { Size = Vector3.new(0.05, 7, 7), Transparency = 1 })
		Debris:AddItem(ring, 0.25)
		if SpellVFX.CameraShake then
			K.Juice.FovPunch(2)
		end
		-- 13/12: crescente de corte de malha atravessando o alvo (vídeos 3 e 5)
		SignatureFx.Crescent(base, 4.5, color, true)
	end
end

-- Rastro colorido da arma equipada (cores TrailA/TrailB do modelo do Blender) durante o golpe.
-- As pontas do rastro ficam no começo e no fim da lâmina (medidos uma vez por modelo).
local function weaponTrail(model: Model): Trail?
	local existing = model:FindFirstChild("GolpeRastro")
	if existing and existing:IsA("Trail") then
		return existing
	end
	local a = model:GetAttribute("TrailA")
	local b = model:GetAttribute("TrailB")
	local handle = model.PrimaryPart
	if typeof(a) ~= "Color3" or typeof(b) ~= "Color3" or not handle then
		return nil
	end
	local up = handle.CFrame.UpVector
	local reach = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= handle then
			local along = (d.Position - handle.Position):Dot(up) + math.max(d.Size.X, d.Size.Y, d.Size.Z) * 0.5
			reach = math.max(reach, along)
		end
	end
	if reach < 1.5 then
		return nil
	end
	local T = VfxConfig.WeaponTrail
	local a0 = Instance.new("Attachment")
	a0.Name = "RastroBase"
	a0.Position = Vector3.new(0, reach * 0.3, 0)
	a0.Parent = handle
	local a1 = Instance.new("Attachment")
	a1.Name = "RastroPonta"
	a1.Position = Vector3.new(0, reach * 0.97, 0)
	a1.Parent = handle
	local trail = Instance.new("Trail")
	trail.Name = "GolpeRastro"
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(a, b)
	trail.LightEmission = 1
	trail.LightInfluence = 0 -- sem isso a luz da cena deixa o rastro escuro
	trail.Brightness = 2
	trail.FaceCamera = false
	trail.Lifetime = T.Lifetime
	trail.MinLength = 0.05
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.3)
	trail.Enabled = false
	trail.Parent = model
	return trail
end

-- Liga o rastro da arma do personagem durante `duration` segundos
function MeleeFx.swingTrail(character: Model, duration: number)
	local holder = character:FindFirstChild("EquippedItems")
	if not holder then
		return
	end
	for _, m in holder:GetChildren() do
		if m:IsA("Model") then
			local trail = weaponTrail(m)
			if trail then
				trail.Enabled = true
				task.delay(duration, function()
					if trail.Parent then
						trail.Enabled = false
					end
				end)
			end
		end
	end
end

-- Aparar: estrela dourada na frente de quem aparou
function MeleeFx.parry(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pos = (root.CFrame * CFrame.new(0, 1, -2)).Position
	local a = anchorAt(pos, 1)
	burst(a, K.TEX_SPARKLE, ColorSequence.new(WHITE, F.ParryColor), 30, 0.8, 26, 0.4)
	light(a, F.ParryColor, 16, 6, 0.3)
	for i = 0, 3 do
		local ray = fxPart({ Size = Vector3.new(0.18, 0.18, 4.5), CFrame = CFrame.lookAt(pos, pos + root.CFrame.LookVector) * CFrame.Angles(0, 0, math.rad(i * 45)) * CFrame.Angles(math.rad(90), 0, 0), Color = WHITE })
		tween(ray, 0.25, { Size = Vector3.new(0, 0, 7), Transparency = 1 })
		Debris:AddItem(ray, 0.28)
	end
	local ring = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.lookAt(pos, pos + root.CFrame.LookVector) * CFrame.Angles(0, math.rad(90), 0), Color = F.ParryColor })
	tween(ring, 0.3, { Size = Vector3.new(0.05, 9, 9), Transparency = 1 })
	Debris:AddItem(ring, 0.32)
	if SpellVFX.CameraShake then
		K.Juice.FovPunch(-4)
	end
end

-- Fantasmas da esquiva: cópias translúcidas das partes do corpo que ficam para trás e somem
function MeleeFx.afterimage(character: Model, duration: number)
	local count = F.AfterimageCount
	for n = 1, count do
		task.delay((n - 1) * duration / count, function()
			if not character.Parent then
				return
			end
			for _, p in character:GetChildren() do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
					local ghost = fxPart({ Size = p.Size, CFrame = p.CFrame, Color = Color3.fromRGB(170, 210, 255), Transparency = 0.45 })
					tween(ghost, 0.3, { Transparency = 1 })
					Debris:AddItem(ghost, 0.32)
				end
			end
		end)
	end
end

-- Passo à frente durante o windup do golpe
function MeleeFx.lunge(root: BasePart, duration: number, heavy: boolean)
	local speed = if heavy then F.HeavyLungeSpeed else F.LungeSpeed
	local look = root.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.01 or speed <= 0 then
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
	lv.MaxForce = 4e4
	lv.Parent = root
	task.delay(duration, function()
		lv:Destroy()
		att:Destroy()
	end)
end

return MeleeFx
