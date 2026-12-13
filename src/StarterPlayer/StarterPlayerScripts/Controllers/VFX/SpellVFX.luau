-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "SpellVFX": WandBolt, tabela de Visuais e a API pública (Launch, Support, WandSwing, DamageNumber)
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

local K = require(script.Parent.Kit)
require(script.Parent.BlackHole) -- garante a ordem de carga
local RunService, Debris, LocalPlayer, SoundFX, sfx, SpellVFX = K.RunService, K.Debris, K.LocalPlayer, K.SoundFX, K.sfx, K.SpellVFX
local TEX_SPARKLE, TEX_SMOKE, folder, rayParams, fxPart, tween = K.TEX_SPARKLE, K.TEX_SMOKE, K.folder, K.rayParams, K.fxPart, K.tween
local burst, sparks, groundBelow, light, Juice, impact = K.burst, K.sparks, K.groundBelow, K.light, K.Juice, K.impact
local travel, addTrail, fireball, iceSpear, lightning, meteor = K.travel, K.addTrail, K.fireball, K.iceSpear, K.lightning, K.meteor
local judgement, wave, barrage, spikes, vortex, rain = K.judgement, K.wave, K.barrage, K.spikes, K.vortex, K.rain
local nova, pillar, poison, voidOrb, chainLightning, phoenix = K.nova, K.pillar, K.poison, K.voidOrb, K.chainLightning, K.phoenix
local rift, breath, starfall, blackHole, apocalypse = K.rift, K.breath, K.starfall, K.blackHole, K.apocalypse
local SignatureFx = require(script.Parent.SignatureFx)
local ScreenFx = require(script.Parent.ScreenFx)
local SpellDesign = require(script.Parent.SpellDesign)
local VfxConfig = require(game:GetService("ReplicatedStorage").Configs.VfxConfig)

-- Disparo básico da varinha: orbe pequeno e rápido com rastro e um estalo pequeno no impacto
local function wandBolt(from: Vector3, to: Vector3, spell)
	local color = spell.Color
	local orb = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, Color = Color3.new(1, 1, 1), Position = from })
	local glow = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, Color = color, Transparency = 0.35, Position = from })
	addTrail(glow, color, 0.6, 0.18)
	light(glow, color, 8, 2, 2)
	travel(orb, from, to, spell.Speed or 170, function()
		orb:Destroy()
		glow:Destroy()
		if SoundFX then
			pcall(SoundFX.Play, "WandPop", { Position = to, Range = 90 })
		end
		local pop = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1, Color = color, Transparency = 0.2, Position = to })
		tween(pop, 0.18, { Size = Vector3.one * (spell.Radius or 3) * 1.4, Transparency = 1 })
		Debris:AddItem(pop, 0.2)
		local anchor = fxPart({ Size = Vector3.one, Transparency = 1, Position = to })
		sparks(anchor, color, 10, 18, 0.35)
		Debris:AddItem(anchor, 0.8)
	end)
	travel(glow, from, to, spell.Speed or 170, function() end)
end

local VISUALS = {
	WandBolt = wandBolt,
	Poison = poison,
	VoidOrb = voidOrb,
	ChainLightning = chainLightning,
	Phoenix = phoenix,
	Rift = rift,
	Breath = breath,
	Starfall = starfall,
	BlackHole = blackHole,
	Apocalypse = apocalypse,
	Fireball = fireball,
	IceSpear = iceSpear,
	Lightning = lightning,
	Meteor = meteor,
	Judgement = judgement,
	Wave = wave,
	Barrage = barrage,
	Spikes = spikes,
	Vortex = vortex,
	Rain = rain,
	Nova = nova,
	Pillar = pillar,
}

-- Dispara o efeito da magia saindo de `from` até `to`
function SpellVFX.Launch(spell, from: Vector3, to: Vector3)
	local fn = VISUALS[spell.Visual] or fireball
	rayParams.FilterDescendantsInstances = { folder }
	sfx("Cast", spell, from)
	-- 05/12: garante som de impacto mesmo nos efeitos especiais que não chamam impact()
	if spell.Visual ~= "WandBolt" then
		local dist = (to - from).Magnitude
		local travel = if spell.Speed then dist / spell.Speed else (spell.ImpactDelay or 0)
		local power = math.clamp(math.floor((spell.Radius or 8) / 8), 1, 4)
		sfx("ExpectImpact", to, (spell.CastTime or 0) + travel, spell.Element, power)
	end
	-- Magias lentas/fortes lançadas pelo PRÓPRIO jogador: pequeno chute de câmera no disparo
	do
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - from).Magnitude < 8 and (spell.CastTime or 0) >= 0.4 and SpellVFX.CameraShake then
			Juice.AddTrauma(0.12)
			Juice.FovPunch(-3) -- abre o FOV (sensação de força saindo)
		end
	end
	-- 13/12 (noite): design novo por magia (DesignA/B/C) substitui o efeito antigo e a assinatura
	local designed = SpellDesign.Has(spell)
	if designed then
		task.spawn(SpellDesign.Play, spell, from, to)
	else
		task.spawn(fn, from, to, spell)
	end
	-- 13/12: camada de assinatura (malhas novas do Blender) e impact frame nas magias grandes
	do
		local dist = (to - from).Magnitude
		local impactAt = if spell.Speed then dist / spell.Speed else (spell.ImpactDelay or 0) -- Launch já vem depois do CastTime
		if not designed then
			SignatureFx.Launch(spell, from, to, impactAt)
		end
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local IF = VfxConfig.ImpactFrame
		if root and (root.Position - from).Magnitude < 8 and (spell.Tier or 0) >= IF.MinTier then
			task.delay(impactAt, ScreenFx.ImpactFrame, spell.Color2 or spell.Color, spell.Color)
		end
	end
end

-- Efeitos das magias secundárias (cura, escudo, impulso, empurrão...)
function SpellVFX.Support(character: Model, spell)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local color = spell.Color
	local effect = spell.Effect
	local pos = root.Position

	-- Anel no chão + brilho (comum a todas)
	local ground = groundBelow(pos)
	local ring = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2, 2), CFrame = CFrame.new(ground + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.2 })
	tween(ring, 0.45, { Size = Vector3.new(0.2, if effect == "Push" then spell.Value * 2 else 12, if effect == "Push" then spell.Value * 2 else 12), Transparency = 1 })
	Debris:AddItem(ring, 0.5)

	local anchor = fxPart({ Size = Vector3.one, Transparency = 1, Position = pos })
	Debris:AddItem(anchor, 2)
	light(anchor, color, 16, 3, 0.8)
	if SoundFX then
		local name = if effect == "Heal" or effect == "Blessing" then "Heal"
			elseif effect == "Shield" then "Shield"
			elseif effect == "Push" then "BossSlam"
			elseif effect == "Blink" then "Teleport"
			else "Dash"
		pcall(SoundFX.Play, name, { Position = pos, Volume = if effect == "Push" then 0.6 else 1 })
	end

	if effect == "Heal" or effect == "Blessing" then
		-- Faíscas verdes/douradas subindo + cruz de luz
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX_SPARKLE
		e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		e.LightEmission = 1
		e.Size = NumberSequence.new(0.6, 0)
		e.Lifetime = NumberRange.new(0.8, 1.3)
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(25, 25)
		e.EmissionDirection = Enum.NormalId.Top
		e.Rate = 0
		e.Parent = anchor
		e:Emit(40)
		if effect == "Blessing" then
			local beam = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(60, 4, 4), CFrame = CFrame.new(pos + Vector3.new(0, 28, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.2 })
			tween(beam, 0.8, { Size = Vector3.new(60, 0.5, 0.5), Transparency = 1 })
			Debris:AddItem(beam, 0.85)
		end
	end
	if effect == "Shield" or effect == "Blessing" then
		-- Bolha protetora que acompanha o personagem
		local bubble = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 8, Color = color, Material = Enum.Material.ForceField, Transparency = 0.1, Position = pos })
		local duration = spell.Duration or 5
		local start = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if os.clock() - start > duration or not root.Parent then
				conn:Disconnect()
				bubble:Destroy()
				return
			end
			bubble.Position = root.Position
		end)
	end
	if effect == "Dash" or effect == "Flight" or effect == "Haste" then
		-- Rastro de vento atrás do personagem
		local streak = fxPart({ Size = Vector3.new(0.3, 3, 10), CFrame = root.CFrame * CFrame.new(0, 0, 5), Color = color, Transparency = 0.3 })
		tween(streak, 0.4, { Size = Vector3.new(0.1, 1, 18), Transparency = 1 })
		Debris:AddItem(streak, 0.45)
		burst(anchor, TEX_SMOKE, ColorSequence.new(Color3.new(1, 1, 1), color), 20, 2, 10, 0.6)
	end
	if effect == "Blink" then
		burst(anchor, TEX_SMOKE, ColorSequence.new(color, Color3.new(0, 0, 0)), 30, 3, 8, 0.7)
	end
	if effect == "Push" then
		local wave = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 4, Color = color, Transparency = 0.3, Position = pos })
		tween(wave, 0.35, { Size = Vector3.one * spell.Value * 2, Transparency = 1 })
		Debris:AddItem(wave, 0.4)
		SpellVFX.Shake(pos, 1, 0.25)
	end
end

-- Efeito ao balançar a varinha: anel de energia + faíscas na ponta
function SpellVFX.WandSwing(tip: BasePart)
	local color = tip.Color
	local ring = fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, 0.4, 0.4),
		CFrame = tip.CFrame * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Transparency = 0.1,
	})
	tween(ring, 0.25, { Size = Vector3.new(0.05, 2.6, 2.6), Transparency = 1 })
	Debris:AddItem(ring, 0.3)
	local anchor = fxPart({ Size = Vector3.one * 0.2, Transparency = 1, Position = tip.Position })
	burst(anchor, TEX_SPARKLE, ColorSequence.new(Color3.new(1, 1, 1), color), 14, 0.5, 9, 0.5)
	light(anchor, color, 8, 3, 0.25)
	Debris:AddItem(anchor, 0.8)
end

-- Número de dano flutuante
function SpellVFX.DamageNumber(position: Vector3, text: string, color: Color3, big: boolean?)
	local anchor = fxPart({ Size = Vector3.one, Transparency = 1, Position = position + Vector3.new(math.random(-3, 3), 3, math.random(-3, 3)) })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(if big then 200 else 140, if big then 56 else 40)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	gui.Size = UDim2.fromOffset(10, 10)
	tween(gui, 0.15, { Size = UDim2.fromOffset(if big then 200 else 140, if big then 56 else 40) }, Enum.EasingStyle.Back)
	tween(anchor, 1, { Position = anchor.Position + Vector3.new(0, 6, 0) })
	task.delay(0.5, function()
		tween(label, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	Debris:AddItem(anchor, 1.05)
end

return SpellVFX
