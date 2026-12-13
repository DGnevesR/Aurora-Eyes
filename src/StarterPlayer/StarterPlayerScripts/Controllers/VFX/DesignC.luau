-- DesignC — design novo das magias Estelar, Vazio e Sagrado (2026-12-13, noite).
-- Estelar segue o vídeo 8 (flor de fitas → ponto de luz → gota de fitas → poeira de estrelas);
-- Vazio o vídeo 6 (núcleo escuro, treliça, órbitas, riscos de tinta, sulco, cratera e pedras);
-- Sagrado os vídeos 1 e 4 (lanças de luz, anel de runas, pilar descendo do céu, clarão).

local Debris = game:GetService("Debris")

local D = require(script.Parent.DesignCore)
local K = D.K
local MeshLibrary = K.MeshLibrary
local groundBelow, fxPart, tween = K.groundBelow, K.fxPart, K.tween
local NEON = Enum.Material.Neon
local WHITE, BLACK = D.WHITE, D.BLACK
local TEX_SPARKLE = K.TEX_SPARKLE

local R = {}

local function c2Of(s): Color3
	return s.Color2 or WHITE
end

-- Vazio: uma das duas cores é quase preta. Devolve (clara, escura) para usar Neon só na clara.
local function brightDark(s): (Color3, Color3)
	local a, b = s.Color, s.Color2 or BLACK
	local la = a.R * 0.3 + a.G * 0.59 + a.B * 0.11
	local lb = b.R * 0.3 + b.G * 0.59 + b.B * 0.11
	if la >= lb then
		return a:Lerp(WHITE, 0.15), b
	end
	return b, a
end

------------------------------------------------------------------------
-- Estelar
------------------------------------------------------------------------
local function crater(p: Vector3, r: number, c: Color3, c2: Color3, k: number)
	local g = groundBelow(p)
	D.flash(g + Vector3.new(0, 2, 0), c, r * k)
	D.flare(g + Vector3.new(0, 3, 0), c2, r * 0.7 * k, true)
	D.shock(g, r * 1.2 * k, c)
	D.ring(g, r * 1.4 * k, c2, 0.3)
	D.decal("Cracks", g, r * 1.2 * k, c, nil, 2.6)
	D.decal("Starburst", g, r * k, c2, nil, 1.8)
	D.burstMesh("PetalBloom", CFrame.new(g), r * 0.1 * k, r * 0.6 * k, c2, NEON, 0.15, 0.2, 0.1, 0.35)
	D.rocks(g, r * 0.5 * k, Color3.fromRGB(85, 75, 90), math.floor(9 * k))
	D.smoke(g, c:Lerp(Color3.fromRGB(40, 30, 60), 0.5), r * k, math.floor(16 * k), 2.4)
	D.embers(g, c2, math.floor(30 * k), r * k, 0.55, 2)
	D.shake(g, 0.35 * k)
end

function R.MeteoroAstral(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 18
	local g = groundBelow(to)
	local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	local start = g - dir * 40 + Vector3.new(0, 80, 0)
	local fall = math.max((s.ImpactDelay or 0.8) - 0.05, 0.3)
	D.release(from, start, c, 3.5)
	local rock = D.mesh("Meteor", CFrame.new(start), 4, Color3.fromRGB(60, 40, 70), Enum.Material.Slate, 0)
	D.projectile({ Speed = (g - start).Magnitude / fall, Color = c, Color2 = c2 }, start, g, {
		size = 2.2, fire = true, orbits = 1,
		onStep = function(pos, _dir, t)
			if rock then
				rock.CFrame = MeshLibrary.VFXCFrame(rock, CFrame.new(pos) * CFrame.Angles(t * 5, t * 4, 0))
			end
		end,
		onArrive = function(p)
			if rock then
				rock:Destroy()
			end
			crater(p, r, c, c2, 1.1)
		end,
	})
end

function R.ChuvaDeEstrelas(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 20
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.7
	local hits, gap = s.Hits or 3, s.HitInterval or 0.25
	D.release(from, to, c, 3.5)
	local fall = 0.45
	local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	for h = 0, hits - 1 do
		for m = 1, 7 do
			task.delay(math.max(0, delay + h * gap - fall) + m * 0.02, function()
				local a = math.random() * math.pi * 2
				local land = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * math.sqrt(math.random()) * 0.9
				local start = land - dir * 25 + Vector3.new(math.random() * 10 - 5, 55, math.random() * 10 - 5)
				local star = D.mesh("Star", CFrame.new(start), 1.6, if m % 2 == 0 then c else c2, NEON, 0)
				D.projectile({ Speed = (land - start).Magnitude / fall, Color = c, Color2 = c2 }, start, land, {
					size = 0.5, helix = false, tunnel = false, rings = false,
					onStep = function(pos, _d, t)
						if star then
							star.CFrame = MeshLibrary.VFXCFrame(star, CFrame.lookAt(pos, D.camPos()) * CFrame.Angles(0, 0, t * 12))
						end
					end,
					onArrive = function(p)
						if star then
							star:Destroy()
						end
						D.flare(p + Vector3.new(0, 1, 0), c, 5)
						D.sparks(p, c2, 6, 14, 0.4)
					end,
				})
			end)
		end
		task.delay(delay + h * gap, function()
			D.ring(g, r * 1.2, c, 0.25, 0.4)
			D.shake(g, 0.1)
		end)
	end
	task.delay(delay + (hits - 1) * gap, function()
		D.decal("Starburst", g, r * 1.2, c, nil, 2.2)
		D.embers(g, c2, 30, r, 0.5, 2)
	end)
end

function R.NovaEstelar(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 22
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.4
	D.release(from, to, c, 3.5)
	-- 1) flor de fitas se abre e some
	D.burstMesh("PetalBloom", CFrame.new(g), r * 0.05, r * 0.5, c2, NEON, 0.1, delay * 0.5, 0.05, 0.2)
	-- 2) ponto de luz com risco vertical pairando
	task.delay(delay * 0.5, function()
		D.flare(g + Vector3.new(0, r * 0.35, 0), WHITE, r * 0.35, true)
	end)
	-- 3) gota de fitas com anel brilhante no centro
	task.delay(delay, function()
		local cf = CFrame.new(g)
		local drop = D.mesh("TearDrop", cf, Vector3.new(r * 0.2, r * 0.3, r * 0.2), c, NEON, 0.1)
		D.pop(drop, cf, Vector3.new(r * 0.2, r * 0.3, r * 0.2), Vector3.new(r * 0.8, r * 1.2, r * 0.8), 0.28, 0.35, 0.45, Enum.EasingStyle.Back)
		D.spin(drop, cf, Vector3.new(0, 160, 0))
		local ccf = cf * CFrame.new(0, r * 0.38, 0) * CFrame.Angles(math.rad(90), 0, 0)
		D.burstMesh("Ring", ccf, r * 0.05, r * 0.18, WHITE, NEON, 0, 0.25, 0.4, 0.3)
		D.burstMesh("Orbit", cf * CFrame.new(0, r * 0.38, 0) * CFrame.Angles(0.5, 0, 0.3), r * 0.1, r * 0.55, c2, NEON, 0.1, 0.25, 0.3, 0.3)
		D.flash(g + Vector3.new(0, r * 0.38, 0), c, r * 0.7)
		D.shock(g, r * 1.1, c2)
		D.rocks(g, r * 0.35, Color3.fromRGB(90, 80, 100), 6)
		D.shake(g, 0.3)
	end)
	-- 4) dissolve em poeira de estrelas subindo e deixa a rachadura em estrela
	task.delay(delay + 0.6, function()
		D.embers(g + Vector3.new(0, r * 0.3, 0), c2, 60, r * 0.8, 0.6, 2.5)
		D.decal("Cracks", g, r * 1.1, c, nil, 2.6)
		D.decal("Starburst", g, r * 0.8, WHITE, nil, 1.6, 0.4)
	end)
end

------------------------------------------------------------------------
-- Vazio
------------------------------------------------------------------------
local function voidBlast(p: Vector3, r: number, c: Color3, c2: Color3, k: number)
	local g = groundBelow(p)
	local center = g + Vector3.new(0, r * 0.25 * k, 0)
	local cfc = CFrame.new(center)
	-- implosão escura → explosão em estrela
	local ball = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * r * 0.6 * k, Position = center, Color = BLACK, Material = Enum.Material.SmoothPlastic })
	tween(ball, 0.12, { Size = Vector3.one * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(ball, 0.13)
	task.delay(0.12, function()
		D.flare(center, c2, r * 0.8 * k, true)
		D.flash(center, c2, r * k, 0.3)
		local lat = D.mesh("Lattice", cfc, r * 0.1 * k, c2, NEON, 0.25)
		D.pop(lat, cfc, r * 0.1 * k, r * 0.6 * k, 0.18, 0.25, 0.35)
		D.spin(lat, cfc, Vector3.new(30, 90, 0))
		for i = 1, 3 do
			local ocf = cfc * CFrame.Angles(math.rad(i * 55), math.rad(i * 70), 0)
			local o = D.mesh("Orbit", ocf, r * 0.2 * k, if i == 2 then WHITE else c2, NEON, 0.05)
			D.pop(o, ocf, r * 0.2 * k, r * 0.8 * k, 0.2, 0.35, 0.3)
			D.spin(o, ocf, Vector3.new(0, 220 + i * 60, 0))
		end
		D.burstMesh("InkStreaks", cfc, r * 0.2 * k, r * 0.65 * k, BLACK, Enum.Material.SmoothPlastic, 0, 0.15, 0.2, 0.25)
		D.shock(g, r * 1.2 * k, c2)
		D.decal("Cracks", g, r * 1.3 * k, c2, nil, 2.6)
		D.rocks(g, r * 0.6 * k, Color3.fromRGB(70, 64, 82), math.floor(10 * k))
		D.smoke(g, c:Lerp(BLACK, 0.3), r * k, math.floor(16 * k), 2.6)
		D.shake(g, 0.35 * k)
	end)
end

function R.EsferaDoVazio(s, from, to)
	local c, dark = brightDark(s)
	local c2 = c:Lerp(WHITE, 0.45)
	D.release(from, to, c, 3)
	D.projectile(s, from, to, {
		size = 1.5, coreColor = BLACK, color = c, color2 = c2, lattice = true, ink = true, orbits = 3, helix = false, groove = c,
		onArrive = function(p)
			voidBlast(p, s.Radius or 18, dark, c, 1)
		end,
	})
end

function R.RupturaDimensional(s, from, to)
	local c, dark = brightDark(s)
	local c2 = c:Lerp(WHITE, 0.45)
	local r = s.Radius or 22
	local gf, gt = groundBelow(from), groundBelow(to)
	D.release(from, to, c, 3)
	local lastCrack = 0
	D.projectile({ Speed = s.Speed or 60, Color = c, Color2 = c2 }, gf + Vector3.new(0, 1.5, 0), gt + Vector3.new(0, 1.5, 0), {
		size = 0.8, coreColor = BLACK, head = "Rift", headScale = 6, headColor = c, ink = true, helix = false, tunnel = false, groove = c,
		onStep = function(pos, _dir, t)
			if t - lastCrack > 0.1 then
				lastCrack = t
				D.decal("Cracks", pos, 5, c, nil, 1.4)
				D.smoke(groundBelow(pos), Color3.fromRGB(40, 20, 60), 3, 2, 1)
			end
		end,
		onArrive = function(p, dir)
			local g = groundBelow(p)
			local cf = CFrame.lookAt(g + Vector3.new(0, r * 0.35, 0), g + Vector3.new(0, r * 0.35, 0) + dir)
			D.burstMesh("Rift", cf, r * 0.1, r * 0.55, c, NEON, 0.05, 0.25, 0.6, 0.5, Enum.EasingStyle.Back)
			local hole = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1, 1), CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = BLACK, Material = Enum.Material.SmoothPlastic })
			tween(hole, 0.25, { Size = Vector3.new(0.2, r * 0.8, r * 0.8) }, Enum.EasingStyle.Back)
			task.delay(0.85, function()
				tween(hole, 0.3, { Size = Vector3.new(0.2, 0, 0) })
			end)
			Debris:AddItem(hole, 1.2)
			voidBlast(p, r, dark, c, 0.8)
		end,
	})
end

function R.BuracoNegro(s, from, to)
	local c2, dark = brightDark(s)
	local c = c2:Lerp(dark, 0.35)
	local r = s.Radius or 25
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.6
	local hits, gap = s.Hits or 3, s.HitInterval or 0.3
	local life = delay + hits * gap
	local center = g + Vector3.new(0, r * 0.35, 0)
	local cfc = CFrame.new(center)
	D.release(from, to, c2, 4)
	D.darken(g, life, Color3.fromRGB(200, 170, 255))
	local hole = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one, Position = center, Color = BLACK, Material = Enum.Material.SmoothPlastic })
	tween(hole, delay, { Size = Vector3.one * r * 0.45 }, Enum.EasingStyle.Back)
	local rim = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, Position = center, Color = c2, Transparency = 0.55 })
	tween(rim, delay, { Size = Vector3.one * r * 0.55 }, Enum.EasingStyle.Back)
	local disk = D.mesh("Accretion", cfc * CFrame.Angles(math.rad(12), 0, 0), r * 0.1, c2, NEON, 0.1)
	D.pop(disk, cfc * CFrame.Angles(math.rad(12), 0, 0), r * 0.1, r * 0.95, delay, life - delay, 0.3)
	D.spin(disk, cfc * CFrame.Angles(math.rad(12), 0, 0), Vector3.new(0, 260, 0))
	for i = 1, 3 do
		local ocf = cfc * CFrame.Angles(math.rad(40 + i * 50), math.rad(i * 60), 0)
		local o = D.mesh("Orbit", ocf, r * 0.1, if i == 2 then WHITE else c2, NEON, 0.05)
		D.pop(o, ocf, r * 0.1, r * 0.55, delay, life - delay, 0.3)
		D.spin(o, ocf, Vector3.new(0, 300 + i * 50, 0))
	end
	-- partículas sendo sugadas para o centro
	local a = D.anchor(center, life + 0.6)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARKLE
	e.Color = ColorSequence.new(WHITE, c2)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.6) })
	e.Transparency = NumberSequence.new(0, 0.3)
	e.Shape = Enum.ParticleEmitterShape.Sphere
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.Lifetime = NumberRange.new(0.5, 0.6)
	e.Speed = NumberRange.new(-r * 1.5, -r * 1.2)
	e.Rate = 120
	e.Parent = a
	a.Size = Vector3.one * r * 1.4
	task.delay(life, function()
		e.Enabled = false
	end)
	for h = 0, hits - 1 do
		task.delay(delay + h * gap, function()
			D.ring(g, r * 1.2, c2, 0.25, 0.4)
			D.shake(g, 0.15)
		end)
	end
	task.delay(life, function()
		tween(hole, 0.12, { Size = Vector3.one * 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(rim, 0.12, { Size = Vector3.one * 0.3, Transparency = 1 })
		Debris:AddItem(hole, 0.15)
		Debris:AddItem(rim, 0.15)
		D.whiteout(g, 0.5)
		voidBlast(g, r, dark, c2, 1.2)
	end)
end

------------------------------------------------------------------------
-- Sagrado
------------------------------------------------------------------------
local function holyColumn(p: Vector3, r: number, c: Color3, c2: Color3, k: number)
	local g = groundBelow(p)
	local base = CFrame.new(g)
	D.burstMesh("PillarStrands", base, Vector3.new(r * 0.05, 60 * k, r * 0.05), Vector3.new(r * 0.4 * k, 60 * k, r * 0.4 * k), c, NEON, 0.05, 0.15, 0.3, 0.45)
	D.burstMesh("PillarStrands", base * CFrame.Angles(0, 1.1, 0), Vector3.new(r * 0.03, 60 * k, r * 0.03), Vector3.new(r * 0.22 * k, 60 * k, r * 0.22 * k), WHITE, NEON, 0.1, 0.12, 0.25, 0.4)
	D.burstMesh("Halo", base * CFrame.new(0, 2, 0), r * 0.1, r * 0.6 * k, c2, NEON, 0.1, 0.2, 0.2, 0.4)
	D.flare(g + Vector3.new(0, 4, 0), c, r * 0.7 * k, true)
	D.flash(g + Vector3.new(0, 2, 0), c2, r * 0.8 * k)
	D.decal("Starburst", g, r * 1.1 * k, c, nil, 2)
	D.ring(g, r * 1.3 * k, c2, 0.3)
	D.embers(g, c, math.floor(30 * k), r * k, 0.55, 2)
	D.shake(g, 0.25 * k)
end

function R.LancaDivina(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	D.release(from, to, c, 3)
	local lastFeather = 0
	D.projectile(s, from, to, {
		size = 0.7, head = "LightSpear", headScale = 9, headColor = c, headSpin = 200, orbits = 0,
		onStep = function(pos, dir, t)
			if t - lastFeather > 0.05 then
				lastFeather = t
				local cf = CFrame.lookAt(pos, pos + dir) * CFrame.new(math.random() * 2 - 1, math.random() * 2 - 1, 3) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
				D.burstMesh("Feather", cf, 0.8, 1.6, c2, NEON, 0.1, 0.15, 0.05, 0.35)
			end
		end,
		onArrive = function(p)
			holyColumn(p, s.Radius or 22, c, c2, 0.8)
		end,
	})
end

function R.JulgamentoDoCaos(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 28
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.6
	D.release(from, to, c, 4.5)
	D.darken(g, delay + 0.2, Color3.fromRGB(255, 190, 200))
	local cg = CFrame.new(g + Vector3.new(0, 0.3, 0))
	local circle = D.mesh("RuneCircle", cg, r, c, NEON, 0.1)
	D.pop(circle, cg, r * 0.2, r * 1.15, 0.35, delay + 0.5, 0.5, Enum.EasingStyle.Back)
	D.spin(circle, cg, Vector3.new(0, 40, 0))
	local inner = D.mesh("RuneCircle", cg * CFrame.new(0, 0.2, 0), r * 0.5, c2, NEON, 0.2)
	D.pop(inner, cg * CFrame.new(0, 0.2, 0), r * 0.1, r * 0.6, 0.35, delay + 0.5, 0.5)
	D.spin(inner, cg * CFrame.new(0, 0.2, 0), Vector3.new(0, -70, 0))
	local sk = D.mesh("SkyStreaks", CFrame.new(g + Vector3.new(0, 60, 0)), Vector3.new(r * 1.2, 60, r * 1.2), c2, NEON, 0.25)
	if sk then
		K.tween(sk, delay, { CFrame = MeshLibrary.VFXCFrame(sk, CFrame.new(g - Vector3.new(0, 8, 0))) }, Enum.EasingStyle.Linear)
		task.delay(delay * 0.8, function()
			K.tween(sk, 0.25, { Transparency = 1 })
		end)
		Debris:AddItem(sk, delay + 0.3)
	end
	task.delay(delay - 0.12, function()
		D.burstMesh("PillarStrands", CFrame.new(g), Vector3.new(r * 0.05, 120, r * 0.05), Vector3.new(r * 0.55, 120, r * 0.55), c, NEON, 0.05, 0.15, 0.45, 0.55)
	end)
	task.delay(delay, function()
		D.whiteout(g, 0.7)
		holyColumn(g, r, c, c2, 1.3)
		D.burstMesh("CutBurst", CFrame.new(g + Vector3.new(0, 6, 0)), r * 0.2, r * 1.1, WHITE, NEON, 0.1, 0.12, 0.08, 0.3)
		D.shock(g, r * 1.3, c)
		D.decal("Cracks", g, r * 1.3, c, nil, 3)
		D.rocks(g, r * 0.5, Color3.fromRGB(90, 70, 70), 10)
		D.smoke(g, c:Lerp(Color3.fromRGB(80, 30, 40), 0.5), r * 1.1, 22, 3)
		D.shake(g, 0.55)
	end)
end

return R
