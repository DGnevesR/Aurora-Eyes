-- SignatureFx — camada de "assinatura" das magias (2026-12-13), por cima do efeito-base do SpellVFX.
-- Usa as malhas novas do Blender (blender/vfx_new.py) no estilo dos vídeos de referência
-- (docs/REFERENCIA_JOGABILIDADE.md): clarão → malha sólida que cresce rápido e some devagar →
-- partículas finas → decalque no chão. Sem as malhas importadas, só as partículas/luzes aparecem.
--   SignatureFx.Impact(spell, pos, dir)      — camadas no instante do impacto (chamado com atraso)
--   SignatureFx.Launch(spell, from, to, t)   — agenda o impacto e as camadas de viagem
--   SignatureFx.Flare(pos, color, size)      — estrela de 4 pontas virada para a câmera
--   SignatureFx.Crescent(cf, radius, color)  — crescente de corte (golpes e magias de vento)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local K = require(script.Parent.Kit)
local VfxConfig = require(ReplicatedStorage.Configs.VfxConfig)

local MeshLibrary, folder, fxPart, tween, sparks, light, groundBelow =
	K.MeshLibrary, K.folder, K.fxPart, K.tween, K.sparks, K.light, K.groundBelow
local TEX_SMOKE = K.TEX_SMOKE

local SignatureFx = {}
local CFG = VfxConfig.Signature
local WHITE = Color3.new(1, 1, 1)

------------------------------------------------------------------------
-- Ferramentas
------------------------------------------------------------------------
local function mesh(name: string, cf: CFrame, scale: Vector3 | number, color: Color3, material: Enum.Material?, transparency: number?): BasePart?
	if not MeshLibrary then
		return nil
	end
	local ok, p = pcall(MeshLibrary.VFX, name, cf, scale, color, material)
	if not ok or not p then
		return nil
	end
	p.Transparency = transparency or 0
	p.Parent = folder
	return p
end

local function vec(s: Vector3 | number): Vector3
	return if typeof(s) == "number" then Vector3.one * s else s :: Vector3
end

-- Cresce de s0 até s1 (rápido), segura e some (transparência → 1), depois destrói.
local function pop(p: BasePart?, cf: CFrame, s0: Vector3 | number, s1: Vector3 | number, grow: number, hold: number, fade: number, style: Enum.EasingStyle?)
	if not p then
		return
	end
	local a, b = vec(s0), vec(s1)
	p.Size = MeshLibrary.VFXSize(p, a)
	p.CFrame = MeshLibrary.VFXCFrame(p, cf, a)
	MeshLibrary.SetVFXScale(p, a)
	tween(p, grow, { Size = MeshLibrary.VFXSize(p, b), CFrame = MeshLibrary.VFXCFrame(p, cf, b) }, style or Enum.EasingStyle.Quint)
	MeshLibrary.SetVFXScale(p, b)
	task.delay(grow + hold, function()
		if p.Parent then
			tween(p, fade, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	task.delay(grow + hold + fade + 0.05, function()
		p:Destroy()
	end)
end

-- Gira uma malha em volta de `cf` (graus/s em X, Y e Z) enquanto existir.
local function spin(p: BasePart?, cf: CFrame, speed: Vector3)
	if not p then
		return
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not p.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		local r = CFrame.Angles(math.rad(speed.X * t), math.rad(speed.Y * t), math.rad(speed.Z * t))
		p.CFrame = MeshLibrary.VFXCFrame(p, cf * r)
	end)
end

local function anchor(pos: Vector3, life: number): BasePart
	local a = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(pos) })
	a.Parent = folder
	task.delay(life, function()
		a:Destroy()
	end)
	return a
end

local function smoke(pos: Vector3, color: Color3, radius: number, amount: number)
	local a = anchor(pos, 4)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SMOKE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.3
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.3), NumberSequenceKeypoint.new(1, radius * 0.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(radius * 0.3, radius * 0.7)
	e.SpreadAngle = Vector2.new(80, 15)
	e.EmissionDirection = Enum.NormalId.Top
	e.Drag = 2
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Rate = 0
	e.Parent = a
	e:Emit(amount)
end

local function flat(pos: Vector3): CFrame
	return CFrame.new(pos + Vector3.new(0, 0.12, 0))
end

local function camPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

local function tooFar(pos: Vector3): boolean
	return (pos - camPos()).Magnitude > CFG.MaxDistance
end

------------------------------------------------------------------------
-- Peças públicas
------------------------------------------------------------------------
function SignatureFx.Flare(pos: Vector3, color: Color3, size: number)
	local cf = CFrame.lookAt(pos, camPos())
	local p = mesh("Star4", cf, size * 0.2, WHITE, Enum.Material.Neon, 0)
	pop(p, cf, size * 0.2, size, 0.08, 0.02, 0.25)
	local q = mesh("Star4", cf * CFrame.Angles(0, 0, math.rad(45)), size * 0.1, color, Enum.Material.Neon, 0.2)
	pop(q, cf * CFrame.Angles(0, 0, math.rad(45)), size * 0.1, size * 0.6, 0.1, 0, 0.3)
	light(anchor(pos, 1), color, size * 3, 4, 0.35)
end

function SignatureFx.Crescent(cf: CFrame, radius: number, color: Color3, heavy: boolean?)
	local name = if heavy then "CrescentDouble" else "Crescent"
	local p = mesh(name, cf, radius * 0.6, WHITE, Enum.Material.Neon, 0.05)
	pop(p, cf, radius * 0.6, radius, 0.09, 0.03, 0.18)
	local q = mesh(name, cf * CFrame.new(0, -0.05, 0.1), radius * 0.65, color, Enum.Material.Neon, 0.35)
	pop(q, cf * CFrame.new(0, -0.05, 0.1), radius * 0.65, radius * 1.08, 0.11, 0.02, 0.22)
end

-- Decalque no chão (estrela, rachaduras): aparece de uma vez e apaga devagar
local function decal(name: string, pos: Vector3, radius: number, color: Color3, yaw: number?)
	local cf = flat(pos) * CFrame.Angles(0, yaw or math.random() * math.pi * 2, 0)
	local p = mesh(name, cf, Vector3.new(radius * 0.7, 1, radius * 0.7), color, Enum.Material.Neon, 0.15)
	pop(p, cf, Vector3.new(radius * 0.7, 1, radius * 0.7), Vector3.new(radius, 1, radius), 0.12, CFG.DecalLife * 0.4, CFG.DecalLife * 0.6)
end

-- Pedras arremessadas que caem de volta (cratera), simuladas aqui (sem física do Roblox)
local function rocks(pos: Vector3, radius: number, color: Color3, count: number)
	for _ = 1, count do
		local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.xAxis
		local size = radius * (0.08 + math.random() * 0.1)
		local p = mesh("Rock", CFrame.new(pos), size, color, Enum.Material.Slate, 0)
		if not p then
			return
		end
		local vel = dir * radius * (0.8 + math.random()) + Vector3.new(0, radius * (1.4 + math.random()), 0)
		local spinAxis = Vector3.new(math.random(), math.random(), math.random())
		local start = pos + dir * radius * 0.2
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if t > 1.6 or not p.Parent then
				conn:Disconnect()
				if p.Parent then
					tween(p, 0.4, { Transparency = 1 })
					task.delay(0.45, function()
						p:Destroy()
					end)
				end
				return
			end
			local at = start + vel * t + Vector3.new(0, -workspace.Gravity * 0.35 * t * t, 0)
			if at.Y < pos.Y then
				at = Vector3.new(at.X, pos.Y, at.Z)
			end
			p.CFrame = MeshLibrary.VFXCFrame(p, CFrame.new(at) * CFrame.fromAxisAngle(spinAxis.Unit, t * 8))
		end)
	end
end

------------------------------------------------------------------------
-- Receitas por estilo (Visual) e elemento
------------------------------------------------------------------------
type Recipe = (spell: any, pos: Vector3, dir: Vector3) -> ()

local function iceBurst(spell, pos: Vector3, dir: Vector3)
	local r = spell.Radius or 10
	local yaw = math.atan2(-dir.X, -dir.Z)
	local cf = flat(pos) * CFrame.Angles(0, yaw, 0)
	SignatureFx.Flare(pos + Vector3.new(0, 2, 0), spell.Color, r * 0.6)
	decal("Starburst", pos, r * 1.1, spell.Color, yaw)
	local fan = mesh("CrystalFan", cf, 0.1, spell.Color2 or spell.Color, Enum.Material.Glass, 0.15)
	pop(fan, cf, Vector3.new(r * 0.2, r * 0.05, r * 0.2), Vector3.new(r * 0.75, r * 0.6, r * 0.75), 0.14, 0.7, 0.5, Enum.EasingStyle.Back)
	local inner = mesh("CrystalFan", cf, 0.1, WHITE, Enum.Material.Neon, 0.6)
	pop(inner, cf, Vector3.new(r * 0.15, r * 0.04, r * 0.15), Vector3.new(r * 0.68, r * 0.55, r * 0.68), 0.14, 0.15, 0.3, Enum.EasingStyle.Back)
	for i = 0, 1 do
		local ccf = flat(pos) * CFrame.new(0, 1 + i * 0.6, 0) * CFrame.Angles(0, yaw + i * 2.2, math.rad(8 - i * 16))
		SignatureFx.Crescent(ccf, r * (0.7 + i * 0.25), spell.Color, i == 0)
	end
	smoke(pos, Color3.fromRGB(190, 220, 255), r, 10)
	sparks(anchor(pos + Vector3.new(0, 1, 0), 2), spell.Color, 24, r * 2, 0.5)
end

local function iceCrown(spell, pos: Vector3, _dir: Vector3)
	local r = spell.Radius or 12
	local cf = flat(pos)
	decal("Starburst", pos, r, spell.Color)
	local ring = mesh("CrystalCrown", cf, 0.1, spell.Color2 or spell.Color, Enum.Material.Glass, 0.1)
	pop(ring, cf, Vector3.new(r * 0.3, r * 0.1, r * 0.3), Vector3.new(r * 0.8, r * 0.7, r * 0.8), 0.16, 1.4, 0.5, Enum.EasingStyle.Back)
	local halo = mesh("Ring", cf * CFrame.new(0, 0.3, 0), r * 0.3, WHITE, Enum.Material.Neon, 0.2)
	pop(halo, cf * CFrame.new(0, 0.3, 0), Vector3.new(r * 0.3, 1, r * 0.3), Vector3.new(r * 1.05, 1, r * 1.05), 0.25, 0, 0.35)
	smoke(pos, Color3.fromRGB(200, 230, 255), r, 14)
end

local function voidCrater(spell, pos: Vector3, _dir: Vector3)
	local r = spell.Radius or 16
	local center = pos + Vector3.new(0, r * 0.25, 0)
	local cfc = CFrame.new(center)
	local lat = mesh("Lattice", cfc, r * 0.1, spell.Color2 or spell.Color, Enum.Material.Neon, 0.25)
	pop(lat, cfc, r * 0.1, r * 0.55, 0.18, 0.25, 0.35)
	spin(lat, cfc, Vector3.new(30, 90, 0))
	for i = 1, 3 do
		local ocf = cfc * CFrame.Angles(math.rad(i * 55), math.rad(i * 70), 0)
		local o = mesh("Orbit", ocf, r * 0.2, if i == 2 then WHITE else spell.Color, Enum.Material.Neon, 0.05)
		pop(o, ocf, r * 0.2, r * 0.75, 0.2, 0.35, 0.3)
		spin(o, ocf, Vector3.new(0, 220 + i * 60, 0))
	end
	local ink = mesh("InkStreaks", cfc, r * 0.2, Color3.new(0.03, 0.01, 0.06), Enum.Material.SmoothPlastic, 0)
	pop(ink, cfc, r * 0.2, r * 0.6, 0.15, 0.2, 0.25)
	SignatureFx.Flare(center, spell.Color, r * 0.7)
	decal("Cracks", pos, r * 1.2, spell.Color)
	rocks(pos, r * 0.6, Color3.fromRGB(80, 74, 90), CFG.RockCount)
	smoke(pos, (spell.Color :: Color3):Lerp(Color3.new(0, 0, 0), 0.4), r, 12)
end

local function pillarStrands(spell, pos: Vector3, _dir: Vector3)
	local r = spell.Radius or 16
	local cf = flat(pos)
	local h = r * 4
	local p = mesh("PillarStrands", cf, Vector3.new(r * 0.2, h, r * 0.2), spell.Color, Enum.Material.Neon, 0.1)
	pop(p, cf, Vector3.new(r * 0.15, h, r * 0.15), Vector3.new(r * 0.55, h, r * 0.55), 0.18, 0.35, 0.45)
	spin(p, cf, Vector3.new(0, 160, 0))
	local q = mesh("PillarStrands", cf, Vector3.new(r * 0.1, h, r * 0.1), WHITE, Enum.Material.Neon, 0.2)
	pop(q, cf, Vector3.new(r * 0.1, h, r * 0.1), Vector3.new(r * 0.35, h, r * 0.35), 0.14, 0.3, 0.4)
	spin(q, cf, Vector3.new(0, -240, 0))
	decal("Starburst", pos, r * 1.1, spell.Color2 or spell.Color)
	smoke(pos, spell.Color, r, 16)
end

local function stellarDrop(spell, pos: Vector3, _dir: Vector3)
	local r = spell.Radius or 20
	local cf = flat(pos)
	local bloom = mesh("PetalBloom", cf, r * 0.1, spell.Color2 or WHITE, Enum.Material.Neon, 0.1)
	pop(bloom, cf, r * 0.1, r * 0.55, 0.2, 0.1, 0.35)
	local drop = mesh("TearDrop", cf, Vector3.new(r * 0.2, r * 0.3, r * 0.2), spell.Color, Enum.Material.Neon, 0.15)
	pop(drop, cf, Vector3.new(r * 0.2, r * 0.3, r * 0.2), Vector3.new(r * 0.75, r * 1.1, r * 0.75), 0.3, 0.3, 0.45, Enum.EasingStyle.Back)
	spin(drop, cf, Vector3.new(0, 140, 0))
	local core = mesh("Ring", cf * CFrame.new(0, r * 0.35, 0) * CFrame.Angles(math.rad(90), 0, 0), r * 0.05, WHITE, Enum.Material.Neon, 0)
	pop(core, cf * CFrame.new(0, r * 0.35, 0) * CFrame.Angles(math.rad(90), 0, 0), r * 0.05, r * 0.16, 0.25, 0.4, 0.3)
	SignatureFx.Flare(pos + Vector3.new(0, r * 0.35, 0), spell.Color, r * 0.5)
	decal("Cracks", pos, r, spell.Color)
	sparks(anchor(pos + Vector3.new(0, r * 0.3, 0), 2.5), spell.Color2 or WHITE, 40, r * 1.2, 0.6)
end

local function boltFlare(spell, pos: Vector3, _dir: Vector3)
	local r = spell.Radius or 10
	SignatureFx.Flare(pos + Vector3.new(0, 1.5, 0), spell.Color, r * 0.55)
	decal("Starburst", pos, r * 0.9, spell.Color2 or spell.Color)
end

local function meteorCrater(spell, pos: Vector3, _dir: Vector3)
	local r = spell.Radius or 18
	decal("Cracks", pos, r * 1.1, spell.Color)
	rocks(pos, r * 0.5, Color3.fromRGB(90, 80, 75), CFG.RockCount)
	SignatureFx.Flare(pos + Vector3.new(0, 2, 0), spell.Color2 or spell.Color, r * 0.5)
end

local function windCrescents(spell, pos: Vector3, dir: Vector3)
	local r = spell.Radius or 8
	local yaw = math.atan2(-dir.X, -dir.Z)
	for i = 0, 2 do
		task.delay(i * 0.06, function()
			local cf = flat(pos) * CFrame.new(0, 1.2 + i * 0.4, 0) * CFrame.Angles(0, yaw + (i - 1) * 0.5, math.rad((i - 1) * 14))
			SignatureFx.Crescent(cf, r * (0.9 + i * 0.15), spell.Color, i == 1)
		end)
	end
end

local RECIPES: { [string]: Recipe } = {
	IceSpear = iceBurst,
	VoidOrb = voidCrater,
	BlackHole = voidCrater,
	Rift = voidCrater,
	Pillar = pillarStrands,
	Judgement = pillarStrands,
	Nova = stellarDrop,
	Starfall = meteorCrater,
	Meteor = meteorCrater,
	Apocalypse = stellarDrop,
	Lightning = boltFlare,
	ChainLightning = boltFlare,
	Fireball = boltFlare,
	Wave = windCrescents,
	Vortex = windCrescents,
}

-- Por elemento, quando o estilo é genérico (Spikes/Rain/Barrage...)
local BY_ELEMENT: { [string]: Recipe } = {
	Gelo = iceCrown,
	Vazio = voidCrater,
	Estelar = stellarDrop,
}

local function recipeFor(spell): Recipe?
	local base = RECIPES[spell.Visual]
	if spell.Visual == "Spikes" or spell.Visual == "Rain" then
		return BY_ELEMENT[spell.ElementId] or boltFlare
	end
	return base or BY_ELEMENT[spell.ElementId]
end

function SignatureFx.Impact(spell, pos: Vector3, dir: Vector3)
	if not CFG.Enabled or tooFar(pos) then
		return
	end
	local fn = recipeFor(spell)
	if fn then
		local ok, err = pcall(fn, spell, groundBelow(pos), if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, -1))
		if not ok then
			warn("[SignatureFx] " .. tostring(spell.Visual) .. ": " .. tostring(err))
		end
	end
end

function SignatureFx.Launch(spell, from: Vector3, to: Vector3, impactAt: number)
	if not CFG.Enabled or spell.Visual == "WandBolt" then
		return
	end
	local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	task.delay(math.max(impactAt, 0), SignatureFx.Impact, spell, to, dir)
end

return SignatureFx
