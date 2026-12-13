-- DesignB — design novo das magias de Gelo, Raio e Arcano (2026-12-13, noite).
-- Gelo segue o vídeo 3 (cristais em leque, domo, anel de cristais, flocos, lascas rentes ao chão);
-- Raio os vídeos 1 e 2 (raios em volta, clarões); Arcano o vídeo 4 (escuro → riscos → pilar → clarão).

local Debris = game:GetService("Debris")

local D = require(script.Parent.DesignCore)
local K = D.K
local MeshLibrary = K.MeshLibrary
local groundBelow = K.groundBelow
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local WHITE = D.WHITE
local FROST = Color3.fromRGB(200, 228, 255)

local R = {}

local function c2Of(s): Color3
	return s.Color2 or WHITE
end

------------------------------------------------------------------------
-- Gelo
------------------------------------------------------------------------
local function iceBurst(p: Vector3, dir: Vector3, r: number, c: Color3, c2: Color3)
	local g = groundBelow(p)
	local yaw = math.atan2(-dir.X, -dir.Z)
	local cf = CFrame.new(g) * CFrame.Angles(0, yaw, 0)
	D.flare(g + Vector3.new(0, 2, 0), c, r * 0.6)
	D.flash(g + Vector3.new(0, 1, 0), c, r * 0.6, 0.15)
	D.decal("Starburst", g, r * 1.15, c, yaw, 2)
	D.decal("Snowflake", g, r * 0.8, c2, yaw + 0.4, 2.4, 0.25)
	D.burstMesh("ShardSpray", cf, Vector3.new(r * 0.2, r * 0.3, r * 0.2), Vector3.new(r * 1.1, r * 0.5, r * 1.1), c2, NEON, 0.1, 0.1, 0.1, 0.3)
	D.burstMesh("CrystalFan", cf, Vector3.new(r * 0.2, r * 0.05, r * 0.2), Vector3.new(r * 0.8, r * 0.65, r * 0.8), c2, GLASS, 0.15, 0.14, 0.9, 0.5, Enum.EasingStyle.Back)
	D.burstMesh("CrystalFan", cf, Vector3.new(r * 0.15, r * 0.04, r * 0.15), Vector3.new(r * 0.72, r * 0.6, r * 0.72), WHITE, NEON, 0.6, 0.14, 0.15, 0.3, Enum.EasingStyle.Back)
	for i = 0, 1 do
		local ccf = CFrame.new(g + Vector3.new(0, 1 + i * 0.7, 0)) * CFrame.Angles(0, yaw + i * 2.2, math.rad(8 - i * 16))
		D.burstMesh(if i == 0 then "CrescentDouble" else "Crescent", ccf, r * 0.5, r * (0.8 + i * 0.25), WHITE, NEON, 0.05, 0.09, 0.03, 0.2)
	end
	D.smoke(g, FROST, r, 12, 2.2)
	D.sparks(g + Vector3.new(0, 1, 0), c, 26, r * 2, 0.5)
	D.shake(p, 0.18)
end

function R.LancaDeGelo(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	D.release(from, to, c, 2.5)
	local lastFlake = 0
	D.projectile(s, from, to, {
		size = 0.6, head = "IceSpear", headScale = 5, headColor = c2, headMat = GLASS, headTr = 0.1, headSpin = 300, orbits = 0,
		onStep = function(pos, _dir, t)
			if t - lastFlake > 0.06 then
				lastFlake = t
				local cf = CFrame.new(pos + Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
				D.burstMesh("Snowflake", cf, 0.3, 0.9, c2, NEON, 0.1, 0.1, 0.05, 0.35)
			end
		end,
		onArrive = function(p, dir)
			iceBurst(p, dir, s.Radius or 10, c, c2)
		end,
	})
end

function R.Nevasca(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 14
	local g = groundBelow(to)
	local sky = g + Vector3.new(0, 40, 0)
	local delay = s.ImpactDelay or 0.5
	local hits, gap = s.Hits or 3, s.HitInterval or 0.3
	local life = delay + hits * gap + 0.5
	D.release(from, sky, c, 3)
	D.smoke(sky, Color3.fromRGB(225, 235, 245), r * 1.5, 16, life)
	local flake = D.mesh("Snowflake", CFrame.new(sky), r, c2, NEON, 0.3)
	D.pop(flake, CFrame.new(sky), r * 0.2, r * 1.1, 0.3, life - 0.5, 0.4, Enum.EasingStyle.Back)
	D.spin(flake, CFrame.new(sky), Vector3.new(0, 70, 0))
	D.decal("Snowflake", g, r * 1.2, c, nil, life + 1, 0.4)
	local fall = 0.35
	for h = 0, hits - 1 do
		for m = 1, 6 do
			task.delay(math.max(0, delay + h * gap - fall) + m * 0.025, function()
				local a = math.random() * math.pi * 2
				local land = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * math.sqrt(math.random()) * 0.9
				local start = sky + Vector3.new(math.random() * 8 - 4, -2, math.random() * 8 - 4)
				D.projectile({ Speed = (land - start).Magnitude / fall, Color = c, Color2 = c2 }, start, land, {
					size = 0.35, head = "IceSpear", headScale = 3.5, headColor = c2, headMat = GLASS, helix = false, tunnel = false, rings = false,
					onArrive = function(p)
						D.burstMesh("CrystalCrown", CFrame.new(p) * CFrame.Angles(0, math.random() * 6, 0), 0.5, Vector3.new(2.6, 2.2, 2.6), c2, GLASS, 0.2, 0.1, 0.6, 0.4, Enum.EasingStyle.Back)
						D.sparks(p, c, 6, 12, 0.35)
					end,
				})
			end)
		end
		task.delay(delay + h * gap, function()
			D.ring(g, r * 1.2, c, 0.25, 0.4)
			D.shake(g, 0.08)
		end)
	end
	task.delay(delay, function()
		D.smoke(g, FROST, r, 18, 2.5)
	end)
end

function R.PrisaoGlacial(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 15
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.2
	D.release(from, to, c, 3)
	D.groove(from, to, c, 1.5, 1.5)
	task.delay(delay, function()
		local base = CFrame.new(g)
		D.flare(g + Vector3.new(0, 3, 0), c, r * 0.7, true)
		D.decal("Starburst", g, r * 1.2, c, nil, 2.6)
		D.burstMesh("CrystalCrown", base, Vector3.new(r * 0.3, r * 0.1, r * 0.3), Vector3.new(r * 0.85, r * 0.8, r * 0.85), c2, GLASS, 0.1, 0.16, 1.5, 0.5, Enum.EasingStyle.Back)
		D.burstMesh("CrystalCrown", base * CFrame.Angles(0, 0.26, 0), Vector3.new(r * 0.2, r * 0.08, r * 0.2), Vector3.new(r * 0.55, r * 0.55, r * 0.55), WHITE, NEON, 0.55, 0.16, 0.3, 0.4, Enum.EasingStyle.Back)
		-- domo de gelo com meridianos brilhando (vídeo 3, 16,4 s)
		local dome = base * CFrame.new(0, r * 0.15, 0)
		D.burstMesh("Meridians", dome, r * 0.2, r * 0.8, c, NEON, 0.15, 0.2, 1.1, 0.5, Enum.EasingStyle.Back)
		local glass = K.fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = dome.Position, Color = c, Material = GLASS, Transparency = 0.6 })
		K.tween(glass, 0.2, { Size = Vector3.one * r * 1.6 }, Enum.EasingStyle.Back)
		task.delay(1.3, function()
			K.tween(glass, 0.5, { Transparency = 1 })
		end)
		Debris:AddItem(glass, 1.85)
		D.burstMesh("ShardSpray", base, Vector3.new(r * 0.3, r * 0.3, r * 0.3), Vector3.new(r * 1.3, r * 0.5, r * 1.3), c2, NEON, 0.1, 0.12, 0.1, 0.3)
		D.ring(g, r * 1.3, WHITE, 0.3)
		D.smoke(g, FROST, r, 18, 2.5)
		D.embers(g, c2, 20, r * 0.5, 0.45, 2)
		D.shake(g, 0.22)
	end)
end

------------------------------------------------------------------------
-- Raio
------------------------------------------------------------------------
local function strike(p: Vector3, r: number, c: Color3, c2: Color3, k: number)
	local g = groundBelow(p)
	local top = g + Vector3.new(math.random() * 4 - 2, 45 * k, math.random() * 4 - 2)
	D.bolt(top, g, c2, 0.9 * k, 0.25, 3)
	D.bolt(top, g, WHITE, 0.45 * k, 0.18, 2)
	D.flare(g + Vector3.new(0, 1.5, 0), c, r * 0.5 * k, true)
	D.decal("Cracks", g, r * k, c, nil, 1.4)
	D.ring(g, r * 1.1 * k, c2, 0.2, 0.3)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.random()
		local cf = CFrame.lookAt(g + Vector3.new(0, 0.5, 0), g + Vector3.new(math.cos(a), -0.15, math.sin(a)))
		D.burstMesh("Lightning", cf, r * 0.2 * k, Vector3.new(r * 0.25, r * 0.25, r * 0.7) * k, if i % 2 == 0 then WHITE else c, NEON, 0, 0.06, 0.05, 0.15)
	end
	D.sparks(g + Vector3.new(0, 1, 0), c, math.floor(20 * k), 30 * k, 0.45)
	D.light(g + Vector3.new(0, 4, 0), c, r * 4, 8, 0.3)
	D.shake(g, 0.2 * k)
end

function R.RaioArcano(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 12
	D.release(from, to, c, 3)
	task.delay(s.ImpactDelay or 0.05, function()
		D.bolt(from, to, WHITE, 0.6, 0.22, 2)
		D.bolt(from, to, c, 1.1, 0.3, 3)
		for _ = 1, 2 do
			local mid = from:Lerp(to, 0.4 + math.random() * 0.4)
			D.bolt(mid, mid + Vector3.new(math.random() * 12 - 6, -math.random() * 6, math.random() * 12 - 6), c, 0.35, 0.2, 1.5)
		end
		strike(to, r, c, c2, 0.8)
	end)
end

function R.CorrenteDeTrovoes(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 14
	D.release(from, to, c, 3)
	local lastZap = 0
	D.projectile(s, from, to, {
		size = 0.9, lattice = true, orbits = 2, helix = false,
		onStep = function(pos, _dir, t)
			if t - lastZap > 0.05 then
				lastZap = t
				D.bolt(pos, pos + Vector3.new(math.random() * 6 - 3, math.random() * 6 - 3, math.random() * 6 - 3), if math.random() < 0.5 then c else c2, 0.2, 0.1, 0.8)
			end
		end,
		onArrive = function(p)
			D.flash(p, c, r * 0.6, 0.15)
			strike(p, r, c, c2, 0.9)
			-- elos da corrente: pulos para perto
			local prev = p
			for j = 1, 3 do
				task.delay(j * 0.1, function()
					local a = math.random() * math.pi * 2
					local nxt = groundBelow(prev + Vector3.new(math.cos(a), 0, math.sin(a)) * 10) + Vector3.new(0, 2, 0)
					D.bolt(prev, nxt, c2, 0.4, 0.2, 1.6)
					D.flare(nxt, c, 4)
					prev = nxt
				end)
			end
		end,
	})
end

function R.TempestadeEletrica(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 17
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.45
	D.release(from, to, c, 3.5)
	D.darken(g, delay + 0.4, Color3.fromRGB(190, 210, 255))
	local cloud = g + Vector3.new(0, 48, 0)
	D.smoke(cloud, Color3.fromRGB(40, 42, 60), r * 1.6, 18, delay + 1.2)
	D.burstMesh("RuneCircle", CFrame.new(cloud - Vector3.new(0, 3, 0)), r * 0.3, r * 1.2, c2, NEON, 0.3, 0.25, delay + 0.4, 0.4, Enum.EasingStyle.Back)
	for i = 1, 4 do
		task.delay(delay * i / 5, function()
			local a = math.random() * math.pi * 2
			D.bolt(cloud, g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.8, c, 0.4, 0.15, 3)
		end)
	end
	task.delay(delay, function()
		local base = CFrame.new(g)
		D.burstMesh("PillarStrands", base, Vector3.new(r * 0.1, 50, r * 0.1), Vector3.new(r * 0.5, 50, r * 0.5), c, NEON, 0.1, 0.15, 0.35, 0.4)
		D.burstMesh("PillarStrands", base * CFrame.Angles(0, 1, 0), Vector3.new(r * 0.05, 50, r * 0.05), Vector3.new(r * 0.3, 50, r * 0.3), WHITE, NEON, 0.2, 0.12, 0.3, 0.35)
		strike(g, r, c, c2, 1.3)
		D.shock(g, r * 1.2, c)
		D.decal("Starburst", g, r * 1.2, c2, nil, 2)
		D.rocks(g, r * 0.4, Color3.fromRGB(80, 80, 90), 5)
		D.whiteout(g, 0.35)
	end)
end

------------------------------------------------------------------------
-- Arcano
------------------------------------------------------------------------
function R.FaiscasArcanas(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 8
	D.release(from, to, c, 3)
	local dir = (to - from)
	local right = if dir.Magnitude > 0.1 then dir.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
	if right.Magnitude < 0.1 then
		right = Vector3.xAxis
	end
	right = right.Unit
	for i = 1, 5 do
		task.delay((i - 1) * 0.05, function()
			local side = (i - 3) * 3.2
			D.projectile(s, from, to + Vector3.new(math.random() * 3 - 1.5, 0, math.random() * 3 - 1.5), {
				size = 0.45, orbits = 1, helix = false, tunnel = false, rings = false, arc = 4 + math.random() * 4, side = right * side,
				onArrive = function(p)
					D.flare(p, c, 4)
					D.ring(p, 5, c2, 0.18, 0)
					D.sparks(p, c, 8, 15, 0.35)
				end,
			})
		end)
	end
	task.delay(D.impactTime(s, from, to) + 0.25, function()
		D.decal("Starburst", to, r * 1.1, c, nil, 1.5)
		D.shake(to, 0.12)
	end)
end

function R.ApocalipseArcano(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 32
	local g = groundBelow(to)
	local delay = s.ImpactDelay or 0.9
	D.release(from, to, c2, 5)
	D.darken(g, delay + 0.2, Color3.fromRGB(220, 190, 255))
	-- chuva de riscos violeta no escuro (vídeo 4, começo)
	local streak = CFrame.new(g + Vector3.new(0, 70, 0))
	local sk = D.mesh("SkyStreaks", streak, Vector3.new(r * 1.4, 70, r * 1.4), c2, NEON, 0.2)
	if sk then
		MeshLibrary.SetVFXScale(sk, Vector3.new(r * 1.4, 70, r * 1.4))
		K.tween(sk, delay, { CFrame = MeshLibrary.VFXCFrame(sk, CFrame.new(g - Vector3.new(0, 10, 0))) }, Enum.EasingStyle.Linear)
		task.delay(delay * 0.8, function()
			K.tween(sk, 0.3, { Transparency = 1 })
		end)
		Debris:AddItem(sk, delay + 0.4)
	end
	local circle = D.mesh("RuneCircle", CFrame.new(g + Vector3.new(0, 0.3, 0)), r, c2, NEON, 0.1)
	D.pop(circle, CFrame.new(g + Vector3.new(0, 0.3, 0)), r * 0.2, r * 1.15, 0.4, delay + 0.6, 0.6, Enum.EasingStyle.Back)
	D.spin(circle, CFrame.new(g + Vector3.new(0, 0.3, 0)), Vector3.new(0, 30, 0))
	D.burstMesh("CutBurst", CFrame.new(g + Vector3.new(0, 6, 0)), r * 0.2, r * 0.9, WHITE, NEON, 0.1, delay * 0.4, 0.1, 0.3)
	task.delay(delay * 0.55, function()
		D.burstMesh("CutBurst", CFrame.new(g + Vector3.new(0, 8, 0)) * CFrame.Angles(1, 2, 0), r * 0.3, r * 1.2, c2, NEON, 0.2, 0.15, 0.1, 0.3)
	end)
	task.delay(delay - 0.15, function()
		-- pilar descendo do céu
		local base = CFrame.new(g)
		D.burstMesh("PillarStrands", base, Vector3.new(r * 0.05, 120, r * 0.05), Vector3.new(r * 0.55, 120, r * 0.55), c2, NEON, 0.05, 0.2, 0.5, 0.6)
		D.burstMesh("PillarStrands", base * CFrame.Angles(0, 1.3, 0), Vector3.new(r * 0.03, 120, r * 0.03), Vector3.new(r * 0.3, 120, r * 0.3), WHITE, NEON, 0.1, 0.18, 0.4, 0.5)
	end)
	task.delay(delay, function()
		D.whiteout(g, 0.8)
		D.flash(g + Vector3.new(0, 4, 0), c2, r * 1.2, 0.35)
		D.flare(g + Vector3.new(0, 8, 0), c2, r * 1.1, true)
		D.shock(g, r * 1.3, c2)
		D.ring(g, r * 1.5, WHITE, 0.4)
		D.decal("Cracks", g, r * 1.3, c2, nil, 3)
		D.decal("Starburst", g, r * 1.1, c2, nil, 2.2)
		D.burstMesh("TearDrop", CFrame.new(g), Vector3.new(r * 0.2, r * 0.3, r * 0.2), Vector3.new(r * 0.6, r * 0.9, r * 0.6), c2, NEON, 0.2, 0.3, 0.3, 0.5, Enum.EasingStyle.Back)
		D.rocks(g, r * 0.5, Color3.fromRGB(80, 70, 90), 10)
		D.smoke(g, c2:Lerp(Color3.fromRGB(70, 30, 80), 0.5), r * 1.2, 24, 3)
		D.embers(g, WHITE, 40, r * 1.2, 0.7, 2.2)
		D.shake(g, 0.6)
	end)
end

return R
