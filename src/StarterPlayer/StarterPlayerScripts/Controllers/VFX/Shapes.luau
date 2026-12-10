-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Shapes": Barrage e utilitários de formas (estilhaços e correntes de gelo, folhas)
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Wind) -- garante a ordem de carga
local RunService, Debris, folder, fxPart, tween, impact = K.RunService, K.Debris, K.folder, K.fxPart, K.tween, K.impact
local addTrail, elementTexture, trailEmitter = K.addTrail, K.elementTexture, K.trailEmitter

-- Vários mísseis curvos que convergem no alvo (faíscas, corrente de trovões, fênix)
local function barrage(from: Vector3, to: Vector3, spell)
	local count = 5
	local speed = spell.Speed or 100
	for i = 1, count do
		task.delay((i - 1) * 0.07, function()
			local orb = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, Color = spell.Color, Position = from })
			addTrail(orb, spell.Color, 0.9, 0.3)
			trailEmitter(orb, spell, 1, 30)
			-- Curva de Bézier com um ponto de controle aleatório para o lado/cima
			local side = Vector3.new(math.random() - 0.5, math.random() * 0.6 + 0.2, math.random() - 0.5).Unit * ((to - from).Magnitude * 0.35)
			local control = (from + to) / 2 + side
			local duration = math.max((to - from).Magnitude / speed, 0.15)
			local start = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = math.clamp((os.clock() - start) / duration, 0, 1)
				local a = from:Lerp(control, t)
				local b = control:Lerp(to, t)
				orb.Position = a:Lerp(b, t)
				if t >= 1 then
					conn:Disconnect()
					orb:Destroy()
					if i == count then
						impact(to, spell.Radius, spell.Color, elementTexture(spell), 1.2, spell.Element)
					else
						local mini = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = spell.Color2, Position = to, Transparency = 0.2 })
						tween(mini, 0.25, { Size = Vector3.one * spell.Radius * 0.6, Transparency = 1 })
						Debris:AddItem(mini, 0.3)
					end
				end
			end)
		end)
	end
end

-- Espinhos que brotam do chão em 3 ondas (03/12 v2 — feitos SÓ com peças, não dependem das malhas):
--   Gelo (Prisão Glacial): CACHOS DE CRISTAL facetados (haste de vidro + ponta de duas cunhas + miolo
--     neon), um cristal grande e 2–3 menores inclinados para fora, névoa gelada; no fim estilhaçam.
--   Natureza (Espinhos de Raiz): RAÍZES de madeira (correntes de cilindros que afinam e curvam) saem de
--     dentro da terra levantando um montinho, com raízes rasteiras e um galho com folhas; entre elas
--     crescem TREPADEIRAS verdes com folhas. No fim tudo volta para dentro do chão.
local function fxShape(class: string, props: { [string]: any }): BasePart
	local p = Instance.new(class) :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = folder
	return p
end

-- anima um número de `from` até `to` chamando set(valor) a cada quadro
local function animate(time: number, from: number, to: number, set: (number) -> (), style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local v = Instance.new("NumberValue")
	v.Value = from
	set(from)
	v.Changed:Connect(set)
	local t = tween(v, time, { Value = to }, style, dir)
	t.Completed:Connect(function()
		v:Destroy()
	end)
end

-- cristal de gelo: haste + ponta em lâmina (duas cunhas) + miolo neon opaco (o vidro esconde o que é transparente)
local function iceShard(color: Color3, coreColor: Color3?)
	local glass = { Material = Enum.Material.Glass, Color = color, Transparency = 0.2, Reflectance = 0.2 }
	local s = {
		shaft = fxShape("Part", glass),
		tipA = fxShape("WedgePart", glass),
		tipB = fxShape("WedgePart", glass),
		core = if coreColor then fxPart({ Color = coreColor }) else nil,
	}
	return s
end

local function placeShard(s, cf: CFrame, w: number, d: number, h: number, k: number)
	local hh = math.max(h * k, 0.05)
	local ww, dd = w * (0.35 + 0.65 * k), d * (0.35 + 0.65 * k)
	local shaftH, tipH = hh * 0.68, hh * 0.32
	s.shaft.Size = Vector3.new(ww, shaftH, dd)
	s.shaft.CFrame = cf * CFrame.new(0, shaftH / 2, 0)
	s.tipA.Size = Vector3.new(ww, tipH, dd / 2)
	s.tipA.CFrame = cf * CFrame.new(0, shaftH + tipH / 2, -dd / 4)
	s.tipB.Size = Vector3.new(ww, tipH, dd / 2)
	s.tipB.CFrame = cf * CFrame.new(0, shaftH + tipH / 2, dd / 4) * CFrame.Angles(0, math.pi, 0)
	if s.core then
		s.core.Size = Vector3.new(ww * 0.3, shaftH * 0.85, dd * 0.3)
		s.core.CFrame = cf * CFrame.new(0, shaftH * 0.5, 0)
	end
end

local function shardParts(s): { BasePart }
	return { s.shaft, s.tipA, s.tipB, s.core }
end

-- corrente de cilindros (raiz, galho, trepadeira): pontos calculados antes, cresce da base para a ponta
local function makeChain(base: Vector3, dir: Vector3, n: number, segLen: number, w0: number, w1: number, bend: (number, Vector3) -> Vector3, props: { [string]: any })
	local pts = { base }
	local d = dir.Unit
	for i = 1, n do
		d = (d + bend(i, d)).Unit
		table.insert(pts, pts[i] + d * segLen)
	end
	local c = { pts = pts, segs = {}, joints = {}, widths = {}, n = n }
	for i = 1, n do
		local w = w0 + (w1 - w0) * ((i - 1) / math.max(n - 1, 1))
		c.widths[i] = w
		local seg = fxPart(table.clone(props))
		seg.Shape = Enum.PartType.Cylinder
		seg.Transparency = 1
		c.segs[i] = seg
		if i < n then
			local j = fxPart(table.clone(props))
			j.Shape = Enum.PartType.Ball
			j.Size = Vector3.one * w
			j.Position = pts[i + 1]
			j.Transparency = 1
			c.joints[i] = j
		end
	end
	return c
end

-- prog vai de 0 (nada) a n (inteira)
local function placeChain(c, prog: number)
	for i, seg in c.segs do
		local f = math.clamp(prog - (i - 1), 0, 1)
		local a = c.pts[i]
		local b = a:Lerp(c.pts[i + 1], f)
		local len = (b - a).Magnitude
		if f <= 0 or len < 0.02 then
			seg.Transparency = 1
		else
			seg.Transparency = 0
			local w = c.widths[i]
			seg.Size = Vector3.new(len + w * 0.3, w, w)
			seg.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
		end
		local j = c.joints[i]
		if j then
			j.Transparency = if f >= 1 then 0 else 1
		end
	end
end

local function chainParts(c): { BasePart }
	local list = {}
	for _, s in c.segs do
		table.insert(list, s)
	end
	for _, j in c.joints do
		table.insert(list, j)
	end
	return list
end

-- folha: elipsoide achatada (SpecialMesh esfera) presa num ponto, apontando para `side`
local function leafAt(pos: Vector3, side: Vector3, len: number, color: Color3): BasePart
	local leaf = fxPart({ Material = Enum.Material.SmoothPlastic, Color = color, Size = Vector3.new(len * 0.55, 0.12, len), Transparency = 1 })
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = leaf
	local flat = Vector3.new(side.X, 0, side.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.xAxis
	end
	local cf = CFrame.lookAt(pos, pos + flat) * CFrame.Angles(math.rad(25), 0, math.rad(math.random(-20, 20)))
	leaf.CFrame = cf * CFrame.new(0, 0, -len / 2)
	leaf:SetAttribute("BaseCFrame", cf)
	return leaf
end

local function popLeaf(leaf: BasePart, len: number, delayTime: number)
	local cf: CFrame = leaf:GetAttribute("BaseCFrame")
	task.delay(delayTime, function()
		if not leaf.Parent then
			return
		end
		leaf.Transparency = 0
		animate(0.18, 0.1, 1, function(k)
			leaf.Size = Vector3.new(len * 0.55 * k, 0.12, len * k)
			leaf.CFrame = cf * CFrame.new(0, 0, -len * k / 2)
		end, Enum.EasingStyle.Back)
	end)
end

-- Exporta para as próximas partes
K.barrage = barrage
K.fxShape = fxShape
K.animate = animate
K.iceShard = iceShard
K.placeShard = placeShard
K.shardParts = shardParts
K.makeChain = makeChain
K.placeChain = placeChain
K.chainParts = chainParts
K.leafAt = leafAt
K.popLeaf = popLeaf

return K
