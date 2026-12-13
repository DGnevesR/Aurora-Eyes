--!strict
-- SpellAim — de onde a magia sai e onde ela chega, no servidor (a mira do cliente é só um pedido).
-- Formas (SpellConfig.Form): sem forma = ponto mirado; "Self" = no corpo de quem lança; "Beam" = linha
-- reta até o alcance ou o primeiro obstáculo; "Dash" = ponto no chão até onde quem lança avança.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RigUtil = require(ReplicatedStorage.Shared.RigUtil)

local SpellAim = {}

local function rootOf(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function SpellAim.rootPosition(character: Model): Vector3?
	local root = rootOf(character)
	return root and root.Position
end

-- Ponta do cajado (Attachment "Tip"), senão a mão direita, senão o peito
function SpellAim.castOrigin(character: Model): Vector3?
	local equipped = character:FindFirstChild("EquippedItems")
	local tip = equipped and equipped:FindFirstChild("Tip", true)
	if tip and tip:IsA("Attachment") then
		return tip.WorldPosition
	end
	local hand = RigUtil.hand(character, "Right")
	if hand then
		return hand.Position
	end
	local root = rootOf(character)
	return if root then root.Position + Vector3.new(0, 1, 0) else nil
end

local function params(character: Model): RaycastParams
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { character }
	return p
end

-- Ponto do impacto: mira limitada ao alcance; para no primeiro obstáculo (linha de visão).
-- Magias que caem do céu (sem projétil) descem até o chão.
function SpellAim.impactPoint(character: Model, from: Vector3, aim: Vector3, range: number, projectile: boolean): Vector3
	local offset = aim - from
	local dist = math.min(offset.Magnitude, range)
	local dir = if offset.Magnitude > 0.01 then offset.Unit else Vector3.zAxis
	local p = params(character)
	local hit = workspace:Raycast(from, dir * dist, p)
	local point = if hit then hit.Position else from + dir * dist
	if not projectile and not hit then
		local ground = workspace:Raycast(point + Vector3.new(0, 4, 0), Vector3.new(0, -200, 0), p)
		if ground then
			point = ground.Position
		end
	end
	return point
end

-- Início e fim da magia conforme a forma
function SpellAim.endpoints(character: Model, spell: any, aim: Vector3): (Vector3, Vector3)
	local from = SpellAim.castOrigin(character) :: Vector3
	local form = spell.Form
	if form == "Self" then
		local root = SpellAim.rootPosition(character) or from
		return root, root
	elseif form == "Beam" then
		-- sempre vai até o alcance (ou parede), mesmo mirando perto; quase reto (não crava no pé)
		local offset = aim - from
		local dir = if offset.Magnitude > 0.01 then offset.Unit else Vector3.zAxis
		local MIN_Y = -0.04 -- inclinação máxima para baixo (o feixe corre rente, na altura do peito)
		if dir.Y < MIN_Y then
			local flat = Vector3.new(dir.X, 0, dir.Z)
			dir = if flat.Magnitude > 0.01 then (flat.Unit + Vector3.new(0, MIN_Y, 0)).Unit else dir
		end
		local far = from + dir * spell.Range
		return from, SpellAim.impactPoint(character, from, far, spell.Range, true)
	elseif form == "Dash" then
		-- avanço só no plano, parado antes de bater numa parede
		local root = SpellAim.rootPosition(character) or from
		local flat = Vector3.new(aim.X - root.X, 0, aim.Z - root.Z)
		local dir = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
		local p = params(character)
		local hit = workspace:Raycast(root, dir * spell.Range, p)
		local dist = if hit then math.max(0, (hit.Position - root).Magnitude - 2) else spell.Range
		return root, root + dir * dist
	end
	return from, SpellAim.impactPoint(character, from, aim, spell.Range, spell.Speed ~= nil)
end

return SpellAim
