-- DesignA — design novo das magias de Fogo, Natureza e Vento (2026-12-13, noite).
-- Cada receita recebe (spell, from, to) e desenha tudo: soltura na mão → viagem → impacto.
-- Referências: docs/REFERENCIA_JOGABILIDADE.md (vídeos 1, 3, 4 e 6).

local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local D = require(script.Parent.DesignCore)
local K = D.K
local MeshLibrary = K.MeshLibrary
local groundBelow, fxPart, tween = K.groundBelow, K.fxPart, K.tween
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local WHITE = D.WHITE

local R = {}

local function c2Of(s): Color3
	return s.Color2 or WHITE
end

------------------------------------------------------------------------
-- Fogo
------------------------------------------------------------------------
-- Explosão de fogo (coroa de chamas + onda + brasas + fumaça escura)
local function fireBlast(p: Vector3, r: number, c: Color3, c2: Color3, scale: number?)
	local k = scale or 1
	local g = groundBelow(p)
	D.flash(p, c, r * k)
	D.flare(p + Vector3.new(0, 1.5, 0), c2, r * 0.32 * k)
	D.burstMesh("FlameCrown", CFrame.new(g) * CFrame.Angles(0, math.random() * 6.28, 0), Vector3.new(r * 0.2, r * 0.15, r * 0.2) * k, Vector3.new(r * 0.75, r * 0.85, r * 0.75) * k, c, NEON, 0.1, 0.16, 0.25, 0.45, Enum.EasingStyle.Back)
	D.burstMesh("FlameCrown", CFrame.new(g) * CFrame.Angles(0, math.random() * 6.28, 0), Vector3.new(r * 0.15, r * 0.1, r * 0.15) * k, Vector3.new(r * 0.5, r * 0.55, r * 0.5) * k, c2, NEON, 0.35, 0.14, 0.15, 0.35, Enum.EasingStyle.Back)
	D.shock(p, r * k, c2)
	D.decal("Starburst", p, r * 1.1 * k, c, nil, 1.6)
	D.decal("Cracks", p, r * 0.9 * k, c:Lerp(D.BLACK, 0.3), nil, 2.2, 0.3)
	D.fire(g, c, r * k, math.floor(16 * k))
	D.embers(g, c2, math.floor(26 * k), r * 1.3 * k, 0.5)
	D.smoke(g, Color3.fromRGB(55, 38, 32), r * k, math.floor(10 * k), 2.2)
	D.shake(p, 0.25 * k)
end

function R.BolaDeFogoSimples(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	D.release(from, to, c, 3)
	D.projectile(s, from, to, {
		size = 0.9, head = "Flame", headScale = Vector3.new(1.6, 4.5, 1.6), headRot = CFrame.Angles(math.rad(90), 0, 0),
		headSpin = 400, headTr = 0.15, fire = true, orbits = 1,
		onArrive = function(p)
			fireBlast(p, s.Radius or 6, c, c2, 0.8)
		end,
	})
end

function R.SoproDoDragao(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 22
	local dir = (to - from)
	local len = dir.Magnitude
	dir = if len > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	local delay = s.ImpactDelay or 0.35
	D.release(from, to, c, 4)
	-- cone de velocidade abrindo na mão (malha aberta para +Z)
	local cone = CFrame.lookAt(from, from - dir)
	D.burstMesh("SpeedCone", cone, Vector3.new(2, 2, 4), Vector3.new(r * 0.5, r * 0.5, len * 0.9), c2, NEON, 0.2, delay, 0.1, 0.3)
	-- labaredas em fila até o alvo, cada uma deitada na direção do sopro
	local n = 9
	for i = 1, n do
		task.delay(delay * (i / n), function()
			local t = i / n
			local p = from:Lerp(to, t) + Vector3.new(0, -t * 2, 0)
			local w = 2 + r * 0.45 * t
			local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, math.random() * 6.28, 0)
			D.burstMesh("Flame", cf, Vector3.new(w * 0.4, w, w * 0.4), Vector3.new(w, w * 2.2, w), if i % 2 == 0 then c else c2, NEON, 0.2, 0.12, 0.1, 0.35)
			D.fire(p, c, w, 4, 0.6)
			if i >= 6 and i % 3 == 0 then
				D.ring(p, w * 1.4, c2, 0.2, 0, CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0))
			end
		end)
	end
	task.delay(delay, function()
		fireBlast(to, r, c, c2, 1)
		D.groove(from + dir * 4, to, c, 3, 2.5)
	end)
end

function R.FenixArdente(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 22
	D.release(from, to, c, 4)
	local body = D.mesh("PhoenixBody", CFrame.lookAt(from, to), 13, c, NEON, 0.05)
	local wl = D.mesh("FireWing", CFrame.new(from), 11, c2, NEON, 0.1)
	local wr = D.mesh("FireWing", CFrame.new(from), 11, c2, NEON, 0.1)
	local feathers = 0
	D.projectile(s, from, to, {
		size = 1.1, fire = true, helix = true, tunnel = false, orbits = 0, rings = false,
		onStep = function(pos, dir, t)
			local look = CFrame.lookAt(pos, pos + dir)
			local flap = math.sin(t * 16) * 0.65
			if body then
				body.CFrame = MeshLibrary.VFXCFrame(body, look)
			end
			if wr then
				wr.CFrame = MeshLibrary.VFXCFrame(wr, look * CFrame.new(1, 1, 1) * CFrame.Angles(0, 0, flap))
			end
			if wl then
				wl.CFrame = MeshLibrary.VFXCFrame(wl, look * CFrame.new(-1, 1, 1) * CFrame.Angles(0, 0, -flap) * CFrame.Angles(0, 0, math.pi))
			end
			if t - feathers > 0.08 then
				feathers = t
				D.burstMesh("Feather", look * CFrame.new(math.random() * 4 - 2, math.random() * 2, 3) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), 1.2, 2.2, c2, NEON, 0.2, 0.2, 0.1, 0.4)
			end
		end,
		onArrive = function(p)
			for _, m in { body, wl, wr } do
				if m then
					m:Destroy()
				end
			end
			local g = groundBelow(p)
			-- asas abertas subindo do chão + coluna de fogo
			for sx = -1, 1, 2 do
				local cf = CFrame.new(g + Vector3.new(0, r * 0.2, 0)) * CFrame.Angles(0, if sx > 0 then 0 else math.pi, math.rad(25))
				D.burstMesh("Wing", cf, r * 0.2, r * 0.75, c, NEON, 0.15, 0.25, 0.35, 0.5, Enum.EasingStyle.Back)
			end
			D.burstMesh("PillarStrands", CFrame.new(g), Vector3.new(r * 0.1, r * 2.2, r * 0.1), Vector3.new(r * 0.35, r * 2.2, r * 0.35), c2, NEON, 0.1, 0.2, 0.3, 0.45)
			fireBlast(p, r, c, c2, 1.1)
			D.flare(g + Vector3.new(0, r * 0.6, 0), c2, r * 0.4, true)
			D.rocks(g, r * 0.5, Color3.fromRGB(70, 55, 50), 6)
		end,
	})
end

function R.ChuvaDeFogoCelestial(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 26
	local g = groundBelow(to)
	local sky = g + Vector3.new(0, 55, 0)
	local delay = s.ImpactDelay or 0.7
	local hits, gap = s.Hits or 3, s.HitInterval or 0.35
	local life = delay + hits * gap + 0.6
	D.release(from, sky, c, 4)
	D.darken(g, life * 0.8, Color3.fromRGB(255, 200, 170))
	local circle = D.mesh("RuneCircle", CFrame.new(sky), r * 1.1, c, NEON, 0.15)
	D.pop(circle, CFrame.new(sky), r * 0.3, r * 1.2, 0.3, life - 0.6, 0.5, Enum.EasingStyle.Back)
	D.spin(circle, CFrame.new(sky), Vector3.new(0, 45, 0))
	local inner = D.mesh("RuneCircle", CFrame.new(sky - Vector3.new(0, 1, 0)), r * 0.6, c2, NEON, 0.3)
	D.pop(inner, CFrame.new(sky - Vector3.new(0, 1, 0)), r * 0.2, r * 0.7, 0.3, life - 0.6, 0.5)
	D.spin(inner, CFrame.new(sky - Vector3.new(0, 1, 0)), Vector3.new(0, -80, 0))
	D.smoke(sky, Color3.fromRGB(60, 35, 30), r * 1.4, 14, life)
	local fall = 0.4
	for h = 0, hits - 1 do
		for m = 1, 5 do
			task.delay(math.max(0, delay + h * gap - fall) + m * 0.03, function()
				local a = math.random() * math.pi * 2
				local land = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * math.sqrt(math.random()) * 0.85
				local start = sky + Vector3.new(math.random() * 10 - 5, 0, math.random() * 10 - 5)
				local rock = D.mesh("Meteor", CFrame.new(start), 1.6, Color3.fromRGB(70, 45, 40), Enum.Material.Slate, 0)
				D.projectile({ Speed = (land - start).Magnitude / fall, Color = c, Color2 = c2 }, start, land, {
					size = 1.2, fire = true, helix = false, tunnel = true, rings = false,
					onStep = function(pos, dir, t)
						if rock then
							rock.CFrame = MeshLibrary.VFXCFrame(rock, CFrame.new(pos) * CFrame.Angles(t * 9, t * 7, 0))
						end
					end,
					onArrive = function(p)
						if rock then
							rock:Destroy()
						end
						fireBlast(p, r * 0.45, c, c2, 0.55)
					end,
				})
			end)
		end
	end
	task.delay(delay + hits * gap, function()
		D.decal("Cracks", g, r * 1.2, c, nil, 2.5)
		D.shock(g, r * 1.2, c2)
	end)
end

------------------------------------------------------------------------
-- Natureza
------------------------------------------------------------------------
function R.EspinhosDeRaiz(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 10
	local delay = s.ImpactDelay or 0.15
	local g = groundBelow(to)
	D.release(from, to, c, 2.5)
	-- espinhos pequenos brotando no caminho até o alvo
	local gf = groundBelow(from)
	local n = 7
	for i = 1, n do
		task.delay(delay * i / n, function()
			local p = gf:Lerp(g, i / n)
			local cf = CFrame.new(p) * CFrame.Angles(math.random() * 0.4 - 0.2, math.random() * 6.28, math.random() * 0.4 - 0.2)
			D.burstMesh("RootSpike", cf, Vector3.new(0.6, 0.5, 0.6), Vector3.new(1.4, 2.5 + i * 0.4, 1.4), c2, Enum.Material.Wood, 0, 0.12, 0.5, 0.4, Enum.EasingStyle.Back)
		end)
	end
	D.groove(from, to, c, 1.2, 1.2)
	task.delay(delay, function()
		D.burstMesh("ThornRing", CFrame.new(g) * CFrame.Angles(0, math.random() * 6.28, 0), Vector3.new(r * 0.2, r * 0.2, r * 0.2), Vector3.new(r * 0.8, r * 0.8, r * 0.8), c2, Enum.Material.Wood, 0, 0.18, 0.9, 0.5, Enum.EasingStyle.Back)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local p = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.45
			local cf = CFrame.new(p) * CFrame.Angles(math.cos(a) * 0.35, a, math.sin(a) * 0.35)
			D.burstMesh("RootSpike", cf, Vector3.new(1, 1, 1), Vector3.new(2.5, r * 0.75, 2.5), c2, Enum.Material.Wood, 0, 0.15, 0.9, 0.5, Enum.EasingStyle.Back)
		end
		D.burstMesh("RootSpike", CFrame.new(g), Vector3.new(1.5, 1, 1.5), Vector3.new(3.5, r * 1.1, 3.5), c2, Enum.Material.Wood, 0, 0.14, 1, 0.5, Enum.EasingStyle.Back)
		D.flash(g + Vector3.new(0, 1, 0), c, r * 0.8)
		D.decal("Cracks", g, r * 1.1, c, nil, 2.2)
		D.shock(g, r, c)
		D.embers(g, c, 24, r, 0.6, 1.8)
		D.smoke(g, Color3.fromRGB(110, 90, 60), r, 10, 1.6)
		D.rocks(g, r * 0.5, Color3.fromRGB(95, 80, 60), 5)
		D.shake(g, 0.2)
	end)
end

function R.EsferaVenenosa(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 11
	D.release(from, to, c, 3)
	local lastDrip = 0
	D.projectile(s, from, to, {
		size = 1.2, lattice = true, orbits = 2, wobble = 0.35,
		onStep = function(pos, _dir, t)
			if t - lastDrip > 0.07 then
				lastDrip = t
				local d = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Position = pos, Color = c, Material = GLASS, Transparency = 0.2 })
				tween(d, 0.5, { Position = pos - Vector3.new(0, 4, 0), Size = Vector3.one * 0.1, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(d, 0.55)
			end
		end,
		onArrive = function(p)
			local g = groundBelow(p)
			-- domo de bolha + meridianos (vídeo 3, domo) que estouram em nuvem tóxica
			local dome = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = g, Color = c, Material = GLASS, Transparency = 0.45 })
			tween(dome, 0.3, { Size = Vector3.one * r * 1.8 }, Enum.EasingStyle.Back)
			task.delay(0.55, function()
				tween(dome, 0.25, { Size = Vector3.one * r * 2.1, Transparency = 1 })
			end)
			Debris:AddItem(dome, 0.85)
			D.burstMesh("Meridians", CFrame.new(g), r * 0.2, r * 0.9, c2, NEON, 0.2, 0.3, 0.25, 0.3, Enum.EasingStyle.Back)
			D.flash(g + Vector3.new(0, 1, 0), c, r * 0.7)
			D.decal("Starburst", g, r * 1.1, c, nil, 3)
			D.smoke(g, c:Lerp(Color3.fromRGB(40, 60, 20), 0.5), r * 1.1, 22, 3.5)
			D.embers(g, c2, 30, r * 0.6, 0.6, 2.5)
			D.shake(g, 0.15)
		end,
	})
end

------------------------------------------------------------------------
-- Vento
------------------------------------------------------------------------
local function windCuts(p: Vector3, dir: Vector3, r: number, c: Color3)
	local yaw = math.atan2(-dir.X, -dir.Z)
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			local cf = CFrame.new(p + Vector3.new(0, 1.2 + i * 0.5, 0)) * CFrame.Angles(0, yaw + (i - 1) * 0.6, math.rad((i - 1) * 16))
			D.burstMesh(if i == 1 then "CrescentDouble" else "Crescent", cf, r * 0.5, r * (1 + i * 0.15), WHITE, NEON, 0.05, 0.1, 0.03, 0.2)
			D.burstMesh("Crescent", cf * CFrame.new(0, -0.1, 0.15), r * 0.55, r * (1.05 + i * 0.15), c, NEON, 0.35, 0.12, 0.02, 0.25)
		end)
	end
	D.burstMesh("CutBurst", CFrame.new(p + Vector3.new(0, 2, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), r * 0.3, r * 1.1, WHITE, NEON, 0.1, 0.12, 0.05, 0.25)
end

function R.RajadaDeVento(s, from, to)
	local c = s.Color
	local r = s.Radius or 8
	D.release(from, to, c, 2.5)
	local lastDust = 0
	D.projectile(s, from, to, {
		size = 0.5, head = "CrescentDouble", headScale = r * 0.9, headColor = WHITE, helix = false, tunnel = false,
		sparkle = false, rings = true,
		onStep = function(pos, dir, t)
			if t - lastDust > 0.06 then
				lastDust = t
				D.smoke(groundBelow(pos), Color3.fromRGB(225, 235, 235), 3, 2, 0.8)
				local cf = CFrame.lookAt(pos, pos + dir) * CFrame.new(0, -0.6, 1.5)
				D.burstMesh("WindArc", cf, r * 0.3, r * 0.7, c, NEON, 0.3, 0.1, 0, 0.2)
			end
		end,
		onArrive = function(p, dir)
			windCuts(p, dir, r, c)
			D.ring(p, r * 1.3, c, 0.25)
			D.smoke(groundBelow(p), Color3.fromRGB(230, 240, 240), r, 10, 1.2)
			D.shake(p, 0.12)
		end,
	})
end

function R.FuracaoEsmeralda(s, from, to)
	local c, c2 = s.Color, c2Of(s)
	local r = s.Radius or 13
	local delay = s.ImpactDelay or 0.3
	local hits, gap = s.Hits or 3, s.HitInterval or 0.3
	local life = delay + hits * gap + 0.3
	local g = groundBelow(to)
	D.release(from, to, c, 3)
	local base = CFrame.new(g)
	local outer = D.mesh("Tornado", base, Vector3.new(r * 0.3, r * 3, r * 0.3), c, NEON, 0.62)
	D.pop(outer, base, Vector3.new(r * 0.2, r * 0.5, r * 0.2), Vector3.new(r * 0.75, r * 3.2, r * 0.75), delay, life - delay, 0.4, Enum.EasingStyle.Back)
	D.spin(outer, base, Vector3.new(0, 420, 0))
	local inner = D.mesh("Twister", base, Vector3.new(r * 0.2, r * 2.5, r * 0.2), c2, NEON, 0.1)
	D.pop(inner, base, Vector3.new(r * 0.1, r * 0.4, r * 0.1), Vector3.new(r * 0.6, r * 2.8, r * 0.6), delay, life - delay, 0.35)
	D.spin(inner, base, Vector3.new(0, -600, 0))
	D.smoke(g, Color3.fromRGB(200, 230, 210), r, 14, life)
	for h = 0, hits - 1 do
		task.delay(delay + h * gap, function()
			D.ring(g, r * 1.4, c2, 0.25, 0.5)
			D.embers(g, c, 14, r * 1.6, 0.5, 1)
			local cf = CFrame.new(g + Vector3.new(0, r * (0.6 + h * 0.5), 0)) * CFrame.Angles(0, h * 2.1, 0)
			D.burstMesh("WindArc", cf, r * 0.4, r * 1.1, WHITE, NEON, 0.1, 0.12, 0.05, 0.2)
			D.shake(g, 0.1)
		end)
	end
	task.delay(life - 0.2, function()
		windCuts(g, Vector3.new(0, 0, -1), r, c)
	end)
end

return R
