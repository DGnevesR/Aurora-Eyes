-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Bolts": Fireball, IceSpear, Lightning, Meteor
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.Impact) -- garante a ordem de carga
local RunService, Debris, MeshLibrary, TEX_SPARKLE, TEX_FIRE, VT = K.RunService, K.Debris, K.MeshLibrary, K.TEX_SPARKLE, K.TEX_FIRE, K.VT
local fxPart, tween, mfx, mgrow, attachMesh, groundBelow = K.fxPart, K.tween, K.mfx, K.mgrow, K.attachMesh, K.groundBelow
local light, impact, travel, addTrail = K.light, K.impact, K.travel, K.addTrail

local function fireball(from: Vector3, to: Vector3, spell)
	local ball = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, Color = spell.Color, Position = from, Transparency = if VT then 0.35 else 0 })
	local inner = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, Color = spell.Color2 or Color3.fromRGB(255, 240, 180), Position = from })
	addTrail(ball, spell.Color, 1.4, 0.25)
	light(ball, spell.Color, 14, 3, 5)
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = TEX_FIRE
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), spell.Color)
	fire.LightEmission = 1
	fire.Size = if VT then NumberSequence.new(3.2, 0.8) else NumberSequence.new(1.6, 0)
	fire.Lifetime = if VT then NumberRange.new(0.3, 0.45) else NumberRange.new(0.2, 0.35)
	fire.Speed = NumberRange.new(1, 2)
	fire.Rotation = NumberRange.new(0, 360)
	fire.Rate = if VT then 60 else 80
	fire.RotSpeed = NumberRange.new(-180, 180)
	fire.Parent = ball
	-- Línguas de fogo (malha do Blender) atrás da bola, girando e tremulando
	for i = 1, 3 do
		local flame = mfx("Flame", CFrame.new(from), 1.5, if i == 1 then (spell.Color2 or spell.Color) else spell.Color, { Transparency = 0.1 + i * 0.12 })
		if flame then
			attachMesh(ball, flame, function(t)
				local wob = 1 + math.sin(t * 30 + i * 2) * 0.12
				local k = 1.25 - i * 0.18
				MeshLibrary.SetVFXScale(flame, Vector3.new(1.5 * k, 3.4 * wob * k, 1.5 * k))
				-- a bola viaja virada para o alvo (-Z): a chama aponta para +Z (para trás)
				return CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, t * 9 + i * 2.1, 0) * CFrame.new(0, -0.4, 0)
			end)
		end
	end
	travel(ball, from, to, spell.Speed, function()
		ball:Destroy()
		inner:Destroy()
		impact(to, spell.Radius, spell.Color, TEX_FIRE, 1.2, spell.Element)
	end, true)
	travel(inner, from, to, spell.Speed, function() end)
end

local function iceSpear(from: Vector3, to: Vector3, spell)
	local holy = spell.Element == "Holy"
	local spear = fxPart({ Size = if holy then Vector3.new(0.7, 0.7, 7) else Vector3.new(0.5, 0.5, 4.5), Color = spell.Color, Material = if holy then Enum.Material.Neon else Enum.Material.Glass, Transparency = 0.1, CFrame = CFrame.lookAt(from, to) })
	if holy then
		-- Lança divina: asas de luz nas laterais
		for _, sx in { -1, 1 } do
			local wing = fxPart({ Size = Vector3.new(3, 0.1, 1.6), Color = spell.Color2, Transparency = 0.3 })
			local follow = RunService.RenderStepped:Connect(function()
				if spear.Parent then
					wing.CFrame = spear.CFrame * CFrame.new(sx * 1.6, 0, 1.5) * CFrame.Angles(0, 0, math.rad(sx * 20))
				else
					wing:Destroy()
				end
			end)
			Debris:AddItem(wing, 3)
			task.delay(3, function()
				follow:Disconnect()
			end)
		end
	end
	local tip = fxPart({ Size = Vector3.new(0.3, 0.3, 1.2), Color = Color3.new(1, 1, 1), CFrame = spear.CFrame })
	-- Lança de cristal facetada (malha do Blender): a malha vai de 0 a -1 em Z (ponta na frente)
	local len = spear.Size.Z
	local spearMesh = mfx("IceSpear", spear.CFrame, Vector3.new(len * 0.9, len * 0.9, len * 1.15), spell.Color,
		{ Material = if holy then Enum.Material.Neon else Enum.Material.Glass, Transparency = 0.05 })
	if spearMesh then
		spear.Transparency = 1
		tip.Transparency = 1
		attachMesh(spear, spearMesh, function(t)
			return CFrame.new(0, 0, len * 0.55) * CFrame.Angles(0, 0, t * 10)
		end)
	end
	addTrail(spear, spell.Color, 0.8, 0.3)
	light(spear, spell.Color, 10, 2, 5)
	local follow
	follow = RunService.RenderStepped:Connect(function()
		if not spear.Parent then
			follow:Disconnect()
			tip:Destroy()
			return
		end
		tip.CFrame = spear.CFrame * CFrame.new(0, 0, -2.6)
	end)
	travel(spear, from, to, spell.Speed, function()
		spear:Destroy()
		impact(to, spell.Radius, spell.Color, TEX_SPARKLE, 1, spell.Element)
		-- Espinhos de gelo brotam do chão dentro da área
		local ground = groundBelow(to)
		for i = 1, 9 do
			local angle = (i / 9) * math.pi * 2 + math.random()
			local r = math.random() * spell.Radius * 0.85
			local base = ground + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			local height = math.random(3, 6)
			local baseCf = CFrame.new(base) * CFrame.Angles(math.rad(math.random(-20, 20)), angle, math.rad(math.random(-20, 20)))
			local crystal = mfx("Spike", baseCf, Vector3.new(3, 0.05, 3), spell.Color, { Material = Enum.Material.Glass, Transparency = 0.1 })
			if crystal then
				mgrow(crystal, 0.12, baseCf, Vector3.new(3, height, 3), nil, Enum.EasingStyle.Back)
				task.delay(0.6, function()
					mgrow(crystal, 0.3, baseCf, Vector3.new(1, height, 1), { Transparency = 1 })
				end)
				Debris:AddItem(crystal, 1)
				continue
			end
			local spike = fxPart({
				Size = Vector3.new(0.8, 0.1, 0.8),
				CFrame = baseCf,
				Color = spell.Color,
				Material = Enum.Material.Ice,
				Transparency = 0.15,
			})
			tween(spike, 0.12, { Size = Vector3.new(0.8, height, 0.8), CFrame = spike.CFrame * CFrame.new(0, height / 2, 0) }, Enum.EasingStyle.Back)
			task.delay(0.6, function()
				tween(spike, 0.3, { Transparency = 1, Size = Vector3.new(0.2, height, 0.2) })
			end)
			Debris:AddItem(spike, 1)
		end
	end, true)
end

local function lightning(from: Vector3, to: Vector3, spell)
	-- Raio em zigue-zague que pisca 3 vezes
	local function bolt()
		local segments = {}
		local points = 10
		local last = from
		for i = 1, points do
			local alpha = i / points
			local point = from:Lerp(to, alpha)
			if i < points then
				point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 4
			end
			local length = (point - last).Magnitude
			local seg = fxPart({
				Size = Vector3.new(0.25, 0.25, length),
				CFrame = CFrame.lookAt((last + point) / 2, point),
				Color = if i % 2 == 0 then spell.Color else Color3.new(1, 1, 1),
			})
			table.insert(segments, seg)
			last = point
		end
		return segments
	end
	for flash = 0, 2 do
		task.delay(flash * 0.08, function()
			local segs = bolt()
			for _, s in segs do
				tween(s, 0.12, { Transparency = 1, Size = s.Size * Vector3.new(3, 3, 1) })
				Debris:AddItem(s, 0.15)
			end
		end)
	end
	local flashPart = fxPart({ Size = Vector3.one, Transparency = 1, Position = from })
	light(flashPart, spell.Color, 20, 6, 0.3)
	Debris:AddItem(flashPart, 0.4)
	if not spell.NoImpact then
		task.delay(spell.ImpactDelay or 0, function()
			impact(to, spell.Radius, spell.Color, TEX_SPARKLE, 1.5, spell.Element)
		end)
	end
end

local function meteor(_from: Vector3, to: Vector3, spell)
	local ground = groundBelow(to)
	-- 03/12: sem disco de aviso no chão (parecia o círculo da mira ficando depois de lançar)

	local startPos = ground + Vector3.new(25, 90, 25)
	local rock = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 5, Color = Color3.fromRGB(60, 40, 70), Material = Enum.Material.Basalt, Position = startPos })
	local aura = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 7, Color = spell.Color, Transparency = 0.5, Position = startPos })
	addTrail(aura, spell.Color, 5, 0.5)
	light(aura, spell.Color, 30, 4, 5)
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = TEX_FIRE
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 220, 255), spell.Color)
	fire.LightEmission = 1
	fire.Size = NumberSequence.new(5, 0)
	fire.Lifetime = NumberRange.new(0.4, 0.7)
	fire.Rate = 60
	fire.Parent = aura
	-- Rocha esculpida (malha do Blender) girando, com cauda de fogo apontando para trás da queda
	local rockMesh = mfx("Meteor", CFrame.new(startPos), 2.6, Color3.fromRGB(70, 50, 75), { Material = Enum.Material.Basalt })
	local fall = (ground - startPos).Unit
	if rockMesh then
		rock.Transparency = 1
		attachMesh(rock, rockMesh, function(t)
			return CFrame.Angles(t * 4, t * 3, 0)
		end)
		for i = 1, 2 do
			local tail = mfx("Flame", CFrame.new(startPos), 3, if i == 1 then spell.Color else spell.Color2, { Transparency = 0.2 + i * 0.15 })
			if tail then
				attachMesh(rock, tail, function(t)
					local wob = 1 + math.sin(t * 25 + i) * 0.1
					MeshLibrary.SetVFXScale(tail, Vector3.new(4.5, 13 * wob, 4.5) * (1.15 - i * 0.2))
					return CFrame.lookAt(Vector3.zero, -fall) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, t * 6 * i, 0)
				end)
			end
		end
	end
	local speed = (ground - startPos).Magnitude / (spell.ImpactDelay or 0.8)
	travel(rock, startPos, ground, speed, function()
		rock:Destroy()
		aura:Destroy()
		impact(ground + Vector3.new(0, 2, 0), spell.Radius, spell.Color, TEX_FIRE, 3, spell.Element)
		-- Pedras voando
		for _ = 1, 10 do
			local chunk = fxPart({ Size = Vector3.one * math.random(1, 2), Color = Color3.fromRGB(70, 50, 80), Material = Enum.Material.Basalt, Position = ground + Vector3.new(0, 1, 0) })
			local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit * spell.Radius
			tween(chunk, 0.6, { Position = ground + dir + Vector3.new(0, math.random(4, 10), 0), Orientation = Vector3.new(math.random(0, 360), math.random(0, 360), 0) })
			task.delay(0.6, function()
				tween(chunk, 0.4, { Position = chunk.Position - Vector3.new(0, 8, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			Debris:AddItem(chunk, 1.1)
		end
	end)
	travel(aura, startPos, ground, speed, function() end)
end

-- Exporta para as próximas partes
K.fireball = fireball
K.iceSpear = iceSpear
K.lightning = lightning
K.meteor = meteor

return K
