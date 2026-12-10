-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Spikes": Spikes (espinhos/raízes/pilares do chão)
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Shapes) -- garante a ordem de carga
local Debris, TEX_SPARKLE, TEX_SMOKE, VT, fxPart, tween = K.Debris, K.TEX_SPARKLE, K.TEX_SMOKE, K.VT, K.fxPart, K.tween
local sparks, groundBelow, impact, elementTexture, emitter, animate = K.sparks, K.groundBelow, K.impact, K.elementTexture, K.emitter, K.animate
local iceShard, placeShard, shardParts, makeChain, placeChain, chainParts = K.iceShard, K.placeShard, K.shardParts, K.makeChain, K.placeChain, K.chainParts
local leafAt, popLeaf = K.leafAt, K.popLeaf

local function spikes(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	local delay = spell.ImpactDelay or 0.15
	local R = spell.Radius
	local isIce = spell.Element == "Ice"
	-- partículas da área: névoa gelada / terra levantando
	local area = fxPart({ Size = Vector3.new(R * 1.8, 0.5, R * 1.8), Transparency = 1, Position = ground + Vector3.new(0, 0.4, 0) })
	local puff = emitter(area, {
		Texture = TEX_SMOKE,
		Color = ColorSequence.new(if isIce then Color3.fromRGB(220, 240, 255) else Color3.fromRGB(120, 95, 65)),
		LightEmission = if isIce then 0.3 else 0,
		Size = NumberSequence.new(R * 0.12, R * 0.3),
		Transparency = NumberSequence.new(if isIce then 0.45 else 0.35, 1),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(2, 6),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(40, 40),
		RotSpeed = NumberRange.new(-60, 60),
		Acceleration = if isIce then Vector3.new(0, 1, 0) else Vector3.new(0, -6, 0),
	})
	local leafFx = if isIce
		then nil
		else emitter(area, {
			Texture = TEX_SPARKLE,
			Color = ColorSequence.new(spell.Color),
			Size = NumberSequence.new(0.6, 0.4),
			Lifetime = NumberRange.new(0.8, 1.2),
			Speed = NumberRange.new(4, 9),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(60, 60),
			RotSpeed = NumberRange.new(-200, 200),
			Rotation = NumberRange.new(0, 360),
			Acceleration = Vector3.new(0, -10, 0),
			Drag = 1,
		})
	if leafFx and VT then
		VT.Apply(leafFx, "Leaf")
	end
	Debris:AddItem(area, delay + 2)
	local bark = Color3.fromRGB(96, 66, 40):Lerp(spell.Color2, 0.35)
	local leafColor = spell.Color
	task.delay(delay, function()
		impact(ground + Vector3.new(0, 1, 0), R, spell.Color, elementTexture(spell), 1.4, spell.Element)
		for ring = 1, 3 do
			task.delay((ring - 1) * 0.07, function()
				puff:Emit(10)
				if leafFx then
					leafFx:Emit(6)
				end
				local n = 3 + ring * 2
				for i = 1, n do
					local angle = (i / n) * math.pi * 2 + ring * 0.7 + math.random() * 0.4
					local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
					local base = ground + dir * R * (ring / 3.3) * (0.85 + math.random() * 0.3)
					local height = math.random(6, 10) * (1.3 - ring * 0.13)
					local tiltAxis = Vector3.yAxis:Cross(dir)
					if isIce then
						-- cacho: cristal grande + 2–3 menores abertos para fora
						local cf = CFrame.new(base) * CFrame.fromAxisAngle(tiltAxis, math.rad(math.random(8, 22))) * CFrame.Angles(0, math.random() * 6.28, 0)
						local shards = {}
						local main = iceShard(if i % 2 == 0 then spell.Color else spell.Color2, spell.Color)
						table.insert(shards, { s = main, cf = cf, w = height * 0.26, d = height * 0.34, h = height })
						for k = 1, math.random(2, 3) do
							local a = k * 2.1 + math.random()
							local off = Vector3.new(math.cos(a), 0, math.sin(a))
							local axis = Vector3.yAxis:Cross(off)
							local scf = CFrame.new(base + off * height * 0.16) * CFrame.fromAxisAngle(axis, math.rad(math.random(25, 45))) * CFrame.Angles(0, math.random() * 6.28, 0)
							local sh = height * (0.4 + math.random() * 0.2)
							table.insert(shards, { s = iceShard(spell.Color:Lerp(spell.Color2, math.random()), nil), cf = scf, w = sh * 0.3, d = sh * 0.38, h = sh })
						end
						for idx, e in shards do
							animate(0.16 + idx * 0.03, 0.05, 1, function(k)
								placeShard(e.s, e.cf, e.w, e.d, e.h, k)
							end, Enum.EasingStyle.Back)
						end
						task.delay(0.95, function()
							-- estilhaça: fica transparente e encolhe um pouco
							for _, e in shards do
								animate(0.25, 1, 0.8, function(k)
									placeShard(e.s, e.cf, e.w, e.d, e.h, k)
								end)
								for _, p in shardParts(e.s) do
									tween(p, 0.25, { Transparency = 1 })
								end
							end
						end)
						for _, e in shards do
							for _, p in shardParts(e.s) do
								Debris:AddItem(p, 1.3)
							end
						end
					else
						-- raiz: sai de dentro da terra, arqueia para fora e curva a ponta, ondulando
						local under = base - Vector3.new(0, 1.2, 0)
						local w0 = math.clamp(height * 0.17, 0.9, 1.8)
						local side = Vector3.yAxis:Cross(dir).Unit
						local wob = math.random() * 6.28
						local root = makeChain(under, Vector3.yAxis + dir * 0.18, 6, height / 5.2, w0, 0.18, function(s, _d)
							return dir * (if s >= 4 then 0.14 else 0.02) + Vector3.yAxis * 0.05 + side * math.sin(wob + s * 1.3) * 0.16
						end, { Material = Enum.Material.Wood, Color = bark })
						-- montinho de terra na base
						local mound = fxPart({ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Ground, Color = Color3.fromRGB(88, 66, 44), Size = Vector3.new(0.6, 0.1, 0.1), CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)) })
						tween(mound, 0.18, { Size = Vector3.new(0.5, w0 * 2.1, w0 * 2.1) }, Enum.EasingStyle.Back)
						-- raízes rasteiras abrindo pelo chão
						local creepers = {}
						for k = 1, 2 do
							local a = angle + (k == 1 and 1 or -1) * (0.6 + math.random() * 0.5)
							local cd = Vector3.new(math.cos(a), 0, math.sin(a))
							table.insert(creepers, makeChain(base + Vector3.new(0, 0.15, 0), cd + Vector3.new(0, -0.05, 0), 3, height * 0.18, w0 * 0.5, 0.15, function()
								return Vector3.new((math.random() - 0.5) * 0.4, -0.02, (math.random() - 0.5) * 0.4)
							end, { Material = Enum.Material.Wood, Color = bark }))
						end
						-- galho lateral com folhas saindo do meio da raiz
						local twigBase = root.pts[4]
						local twig = makeChain(twigBase, side * (if i % 2 == 0 then 1 else -1) + Vector3.yAxis * 0.6, 2, height * 0.16, w0 * 0.35, 0.12, function()
							return Vector3.yAxis * 0.25
						end, { Material = Enum.Material.Wood, Color = bark })
						local leaves = {}
						local tipT = twig.pts[3]
						for k = 1, 3 do
							local a = k * 2.1 + math.random()
							local lf = leafAt(tipT, Vector3.new(math.cos(a), 0, math.sin(a)), 1.4, leafColor)
							table.insert(leaves, lf)
							popLeaf(lf, 1.4, 0.3 + k * 0.03)
						end
						local lf = leafAt(root.pts[6], dir, 1.2, leafColor)
						table.insert(leaves, lf)
						popLeaf(lf, 1.2, 0.3)
						animate(0.3, 0, 6, function(p)
							placeChain(root, p)
							for _, c in creepers do
								placeChain(c, p * 0.5)
							end
							placeChain(twig, math.max(p - 3.5, 0))
						end, Enum.EasingStyle.Quad)
						-- trepadeira verde subindo em espiral ao lado (uma raiz sim, outra não)
						local vine
						if i % 2 == 0 then
							local vb = base + side * 1.6 - Vector3.new(0, 0.6, 0)
							local vh = height * 0.8
							local ph = math.random() * 6.28
							vine = makeChain(vb, Vector3.yAxis, 5, vh / 5, 0.45, 0.14, function(s)
								return Vector3.new(math.cos(ph + s * 1.4), 0, math.sin(ph + s * 1.4)) * 0.35
							end, { Material = Enum.Material.SmoothPlastic, Color = leafColor:Lerp(Color3.new(0, 0.2, 0), 0.25) })
							for k = 2, 6 do
								local pt = vine.pts[k]
								local sd = Vector3.new(math.cos(ph + k * 2.4), 0, math.sin(ph + k * 2.4))
								local vl = leafAt(pt, sd, 1 + k * 0.12, leafColor)
								table.insert(leaves, vl)
								popLeaf(vl, 1 + k * 0.12, 0.1 + k * 0.07)
							end
							task.delay(0.06, function()
								animate(0.4, 0, 5, function(p)
									placeChain(vine, p)
								end, Enum.EasingStyle.Quad)
							end)
						end
						-- no fim volta tudo para dentro da terra
						task.delay(0.95, function()
							for _, l in leaves do
								tween(l, 0.2, { Transparency = 1 })
							end
							tween(mound, 0.35, { Size = Vector3.new(0.6, 0.1, 0.1), Transparency = 1 })
							animate(0.35, 6, 0, function(p)
								placeChain(root, p)
								for _, c in creepers do
									placeChain(c, p * 0.5)
								end
								placeChain(twig, math.max(p - 3.5, 0))
								if vine then
									placeChain(vine, p * 5 / 6)
								end
							end, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
						end)
						local all = chainParts(root)
						for _, c in creepers do
							for _, p in chainParts(c) do
								table.insert(all, p)
							end
						end
						for _, p in chainParts(twig) do
							table.insert(all, p)
						end
						if vine then
							for _, p in chainParts(vine) do
								table.insert(all, p)
							end
						end
						for _, l in leaves do
							table.insert(all, l)
						end
						table.insert(all, mound)
						for _, p in all do
							Debris:AddItem(p, 1.4)
						end
					end
				end
			end)
		end
		if isIce then
			task.delay(0.95, function()
				sparks(area, spell.Color2, 40, R * 1.5, 0.9) -- estilhaços de gelo
			end)
		end
	end)
end

-- Exporta para as próximas partes
K.spikes = spikes

return K
