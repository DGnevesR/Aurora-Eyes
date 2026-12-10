--!strict
-- AnimeVFX — camada de efeitos estilo anime 2D (flipbooks cel-shaded 4x4) por cima dos efeitos atuais.
--   AnimeVFX.Aura(character, color, duration, element)  aura enquanto o mago conjura
--   AnimeVFX.Impact(pos, radius, color, element)        estouro + onda de choque + fumaça no impacto
-- Desligar tudo: ENABLED = false abaixo (ou workspace:SetAttribute("AnimeVFX", false) no Play).
-- Texturas geradas por tools/anime_flipbooks.py e tools/blender_aura_corona.py (PNGs em assets/particles),
-- enviadas ao Roblox pelo Gerenciador de ativos (02/12).
local Debris = game:GetService("Debris")

local ENABLED = true
local TEX = {
	Flame = "rbxassetid://133030365353092",
	Burst = "rbxassetid://134862255938818",
	Ring = "rbxassetid://110275978155770",
	Spark = "rbxassetid://110875453626677",
	Smoke = "rbxassetid://112751847776148",
}
local ELECTRIC = { Lightning = true, Arcane = true, Star = true, Void = true }

local AnimeVFX = {}

local function on(): boolean
	return ENABLED and workspace:GetAttribute("AnimeVFX") ~= false
end

local function emitter(parent: Instance, tex: string, mode: Enum.ParticleFlipbookMode, color: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	e.FlipbookMode = mode
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.25 -- baixo para o contorno escuro do anime continuar visível
	e.LightInfluence = 0
	e.Brightness = 1.6
	e.Rate = 0
	e.Parent = parent
	return e
end

-- Aura de conjuração (03/12): só a "explosão" escura em volta do corpo saindo SEM PARAR do início ao fim
-- da magia, como se o mago exalasse energia. Saíram as labaredas nos pés, o anel no chão e as faíscas.
-- duration = nil: fica ligada até chamar a função devolvida (usada enquanto o jogador mira).
-- A função devolvida aceita um atraso em segundos: stop(2) desliga daqui a 2 s.
function AnimeVFX.Aura(character: Model?, color: Color3, duration: number?, _element: string?): ((number?) -> ())?
	if not on() or not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	-- 03/12 (3): fumaça escura em loop LENTO (a explosão em flipbook piscava); poucas camadas longas,
	-- girando devagar e subindo de leve -> animação contínua e fluida
	local aura = emitter(root, TEX.Smoke, Enum.ParticleFlipbookMode.Loop, color)
	aura.FlipbookFramerate = NumberRange.new(7, 9)
	aura.FlipbookStartRandom = true
	aura.Speed = NumberRange.new(0.3, 0.8)
	aura.EmissionDirection = Enum.NormalId.Top
	aura.Lifetime = NumberRange.new(1.3, 1.6)
	aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 6.5) })
	aura.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.25), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
	aura.Rotation = NumberRange.new(0, 360)
	aura.RotSpeed = NumberRange.new(-15, 15)
	aura.ZOffset = -1.5 -- fica atrás do corpo
	aura.LockedToPart = true
	aura.Rate = 5
	aura:Emit(3)
	local token = 0
	local function stop(after: number?)
		token += 1
		local my = token
		task.delay(math.max(after or 0, 0), function()
			if my ~= token or not aura.Parent then
				return
			end
			aura.Enabled = false
			Debris:AddItem(aura, 1.7)
		end)
	end
	if duration then
		stop(math.max(duration, 0.2))
	end
	return stop
end

-- Impacto: explosão anime + onda de choque no chão + fumaça (+ raios nos elementos elétricos)
function AnimeVFX.Impact(pos: Vector3, radius: number, color: Color3, element: string?)
	if not on() then
		return
	end
	local r = math.clamp(radius or 6, 3, 40)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(r * 0.6, 0.2, r * 0.6)
	holder.Position = pos
	holder.Parent = workspace

	local att = Instance.new("Attachment")
	att.Parent = holder

	local burst = emitter(att, TEX.Burst, Enum.ParticleFlipbookMode.OneShot, color)
	burst.Speed = NumberRange.new(0)
	burst.Lifetime = NumberRange.new(0.45, 0.55)
	burst.Size = NumberSequence.new(r * 1.5, r * 1.9)
	burst.Rotation = NumberRange.new(0, 360)
	burst:Emit(1)

	local ground = Instance.new("Attachment")
	ground.Position = Vector3.new(0, -0.8, 0)
	ground.Parent = holder
	local ring = emitter(ground, TEX.Ring, Enum.ParticleFlipbookMode.OneShot, color)
	ring.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ring.EmissionDirection = Enum.NormalId.Top
	ring.Speed = NumberRange.new(0.01)
	ring.Lifetime = NumberRange.new(0.45)
	ring.Size = NumberSequence.new(r * 1.2, r * 3)
	ring:Emit(1)

	local smoke = emitter(holder, TEX.Smoke, Enum.ParticleFlipbookMode.OneShot, color:Lerp(Color3.new(0.25, 0.25, 0.3), 0.55))
	smoke.LightEmission = 0
	smoke.Shape = Enum.ParticleEmitterShape.Box
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.SpreadAngle = Vector2.new(60, 60)
	smoke.Speed = NumberRange.new(r * 0.3, r * 0.7)
	smoke.Drag = 3
	smoke.Lifetime = NumberRange.new(0.8, 1.1)
	smoke.Size = NumberSequence.new(r * 0.6, r * 1.1)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke:Emit(math.clamp(math.floor(r / 2), 3, 8))

	if element and ELECTRIC[element] then
		local spark = emitter(att, TEX.Spark, Enum.ParticleFlipbookMode.Random, color)
		spark.FlipbookFramerate = NumberRange.new(20)
		spark.Speed = NumberRange.new(0)
		spark.Lifetime = NumberRange.new(0.15, 0.25)
		spark.Size = NumberSequence.new(r * 0.9, r * 1.2)
		spark.Rotation = NumberRange.new(0, 360)
		spark.LightEmission = 0.6
		spark:Emit(4)
	end
	Debris:AddItem(holder, 2)
end

return AnimeVFX
