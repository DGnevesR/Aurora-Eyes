-- Copiado do Mage Legends (SpellVFX.luau) e dividido em partes de até ~400 linhas.
-- Parte "Kit": serviços, utilitários de peças/partículas, tremor de câmera, partículas por elemento
-- As partes compartilham a tabela K (Kit). NÃO edite a cópia original no Mage Legends.

-- SpellVFX — Efeitos visuais das magias (somente cliente).
-- Cada magia tem: carga na ponta da varinha -> viagem/efeito até o alvo -> explosão do
-- TAMANHO REAL da área de dano (spell.Radius), com anel no chão, clarão e tremor de câmera.
--
-- Malhas do Blender (MeshLibrary.VFX): onda de choque, círculo de runas, estilhaços, chamas,
-- lança de gelo, meteoro, estrelas, asas, espada divina, tornado, fenda e disco de acreção.
-- Se não estiverem importadas, cada efeito usa a versão feita com peças simples.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
-- Malhas do Blender: carregadas com proteção — se der qualquer erro, o jogo segue com os efeitos
-- feitos por código (nunca deixa as magias, a varinha e a vassoura quebrar).
local okMesh, MeshLibrary = pcall(require, script.Parent.MeshLibrary)
if not okMesh then
	warn("[SpellVFX] MeshLibrary indisponível, usando efeitos sem malha: " .. tostring(MeshLibrary))
	MeshLibrary = nil :: any
end

-- Sons (protegido: sem som, as magias continuam funcionando)
local okSound, SoundFX = pcall(require, script.Parent.SoundBridge)
if not okSound then
	warn("[SpellVFX] SoundFX indisponível: " .. tostring(SoundFX))
	SoundFX = nil :: any
end
local function sfx(fn: string, ...)
	if SoundFX then
		pcall(SoundFX[fn], ...)
	end
end

-- Destroços com a cor do chão, pulso de pós-processamento e utilitários de juice
-- (protegidos: se algum falhar, as magias seguem sem esse extra)
local function optional(name: string): any
	local ok, mod = pcall(require, script.Parent:FindFirstChild(name) :: any)
	if not ok then
		warn("[SpellVFX] " .. name .. " indisponível: " .. tostring(mod))
		return nil
	end
	return mod
end
local ImpactDebris = optional("ImpactDebris")
local PostFX = optional("PostFX")
local VFXKit = optional("VFXKit")
local AnimeVFX = optional("AnimeVFX") -- camada anime 2D (desligável no próprio módulo)

local SpellVFX = {}
local K = {} -- tabela compartilhada entre as partes
SpellVFX.CameraShake = true -- pode ser desligado nas Configurações

local TEX_SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"
local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- Texturas próprias (faísca, fogo e fumaça ANIMADOS em flipbook, estilhaço de gelo, folha, raio...).
-- Protegido: sem o módulo, ficam as texturas padrão do Roblox.
local okVT, VT = pcall(require, script.Parent.VfxTextures)
if okVT then
	TEX_SPARKLE = VT.Ids.Spark
	TEX_FIRE = VT.Ids.FireFlip
	TEX_SMOKE = VT.Ids.SmokeFlip
	if ImpactDebris then
		ImpactDebris.SmokeTexture = VT.Ids.SmokeFlip
	end
else
	VT = nil :: any
end

local folder = Instance.new("Folder")
folder.Name = "SpellFX"
folder.Parent = workspace
if VT then
	VT.Watch(folder) -- todo emitter com flipbook criado nos efeitos já sai animado
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
local function fxPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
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

local function tween(inst: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function burst(parent: Instance, texture: string, color: ColorSequence, count: number, size: number, speed: number, life: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = color
	e.LightEmission = 1
	e.Size = NumberSequence.new(size, 0)
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Rate = 0
	e.Parent = parent
	e:Emit(count)
	return e
end

-- Malha de efeito do Blender já colocada na pasta de efeitos (ou nil se não importada)
local function mfx(name: string, cf: CFrame, scale: Vector3 | number, color: Color3, props: { [string]: any }?): BasePart?
	if not MeshLibrary then
		return nil
	end
	local ok, made = pcall(MeshLibrary.VFX, name, cf, scale, color, props and props.Material)
	local p = if ok then made else nil
	if not p then
		return nil
	end
	if props then
		for k, v in props do
			if k ~= "Material" then
				(p :: any)[k] = v
			end
		end
	end
	p.Parent = folder
	return p
end

-- Tween de escala (e posição de origem) de uma malha de efeito
local function mgrow(p: BasePart, time: number, cf: CFrame, scale: Vector3 | number, extra: { [string]: any }?, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local goal = extra or {}
	goal.Size = MeshLibrary.VFXSize(p, scale)
	goal.CFrame = MeshLibrary.VFXCFrame(p, cf, scale)
	MeshLibrary.SetVFXScale(p, scale)
	return tween(p, time, goal, style, dir)
end

-- Faz uma malha seguir uma peça "carregadora" (projétil) até ela sumir.
-- offset(t) devolve o CFrame relativo ao carregador; pode chamar SetVFXScale para pulsar.
local function attachMesh(carrier: BasePart, mesh: BasePart, offset: (t: number) -> CFrame)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not carrier.Parent or not mesh.Parent then
			conn:Disconnect()
			mesh:Destroy()
			return
		end
		local rel = offset(os.clock() - start)
		mesh.Size = MeshLibrary.VFXSize(mesh, MeshLibrary.VFXScale(mesh))
		mesh.CFrame = MeshLibrary.VFXCFrame(mesh, carrier.CFrame * rel)
	end)
end

-- Faíscas rápidas e esticadas (com arrasto) — dão "peso" às explosões
local function sparks(parent: Instance, color: Color3, count: number, speed: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARKLE
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Squash = NumberSequence.new(-1.5)
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime = NumberRange.new(0.35, 0.7)
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.Drag = 5
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -speed * 0.6, 0)
	e.Rate = 0
	e.Parent = parent
	e:Emit(count)
	return e
end

local function groundBelow(pos: Vector3): Vector3
	local result = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0), rayParams)
	return if result then result.Position else pos
end

local function light(parent: Instance, color: Color3, range: number, brightness: number, fade: number)
	if VFXKit then
		-- clarão que segura um instante e apaga em curva exponencial (limite global de luzes);
		-- em peças que viajam a luz acompanha o projétil e tremula
		if parent:IsA("BasePart") and fade >= 2 then
			return VFXKit.ProjectileLight(parent, color, range, brightness)
		end
		return VFXKit.FlashLight(parent, color, range, brightness, fade, math.min(fade * 0.15, 0.08))
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
	tween(l, fade, { Brightness = 0 })
	return l
end

-- Tremor de câmera proporcional à distância do impacto
local Juice = require(script.Parent.Juice)


-- Tremor de câmera: soma trauma proporcional à força e à distância do evento (ver Juice)
function SpellVFX.Shake(origin: Vector3, intensity: number, _duration: number?)
	Juice.Enabled = SpellVFX.CameraShake
	if PostFX then
		PostFX.Enabled = SpellVFX.CameraShake
	end
	if not SpellVFX.CameraShake then
		return
	end
	local camera = workspace.CurrentCamera
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local listener = if root then (root :: BasePart).Position elseif camera then camera.CFrame.Position else nil
	if not listener then
		return
	end
	local dist = (listener - origin).Magnitude
	-- queda suave (quadrática) com a distância; magias maiores alcançam mais longe
	local reach = 110 + intensity * 25
	local falloff = math.clamp(1 - dist / reach, 0, 1)
	falloff *= falloff
	Juice.AddTrauma(math.clamp(intensity * 0.17, 0.05, 0.85) * falloff)
	if intensity >= 2.5 and falloff > 0.3 then
		Juice.FovPunch((1.2 + intensity * 0.6) * falloff) -- impacto enorme perto: soco de zoom
	end
	-- clarão de tela (bloom + correção de cor) só nas explosões grandes e visíveis
	if PostFX and intensity >= 1.5 then
		local onScreen = true
		if camera then
			local _, visible = camera:WorldToViewportPoint(origin)
			onScreen = visible
		end
		local reachFx = 160 + intensity * 40
		local k = math.clamp(1 - dist / reachFx, 0, 1)
		PostFX.Pulse(math.clamp((intensity - 1) * 0.28, 0, 0.9) * k * (if onScreen then 1 else 0.35), K.lastImpactColor)
	end
end

------------------------------------------------------------------------
-- Partículas características de cada elemento na explosão
------------------------------------------------------------------------
local function elementBurst(parent: Instance, element: string?, color: Color3, radius: number, intensity: number)
	if not VT then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	e.LightEmission = 1
	e.Rate = 0
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Rotation = NumberRange.new(0, 360)
	local n = math.clamp(math.floor(10 + radius * 0.8 * intensity), 8, 60)
	if element == "Ice" then
		VT.Apply(e, "IceShard")
		e.Size = NumberSequence.new(math.clamp(radius * 0.13, 0.6, 3.5), 0.2)
		e.Speed = NumberRange.new(radius * 1.4, radius * 3)
		e.Acceleration = Vector3.new(0, -radius * 4, 0)
		e.RotSpeed = NumberRange.new(-300, 300)
		e.LightEmission = 0.6
	elseif element == "Nature" then
		VT.Apply(e, "Leaf")
		e.Color = ColorSequence.new(color, color:Lerp(Color3.fromRGB(70, 50, 20), 0.5))
		e.Size = NumberSequence.new(math.clamp(radius * 0.12, 0.5, 3), 0.3)
		e.Speed = NumberRange.new(radius * 1, radius * 2.2)
		e.Drag = 2
		e.Acceleration = Vector3.new(0, -radius * 0.8, 0)
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Lifetime = NumberRange.new(1, 1.6)
		e.LightEmission = 0.15
	elseif element == "Lightning" then
		VT.Apply(e, "ArcFlip")
		e.Size = NumberSequence.new(math.clamp(radius * 0.55, 2, 10))
		e.Speed = NumberRange.new(radius * 0.3, radius * 0.8)
		e.Lifetime = NumberRange.new(0.2, 0.4)
		n = math.clamp(math.floor(4 + intensity * 3), 4, 14)
	elseif element == "Void" then
		VT.Apply(e, "VoidWisp")
		e.Color = ColorSequence.new(color, Color3.new(0, 0, 0))
		e.Size = NumberSequence.new(math.clamp(radius * 0.5, 2, 9), 0)
		e.Speed = NumberRange.new(-radius * 2.2, -radius * 1.2) -- implosão: suga para o centro
		e.RotSpeed = NumberRange.new(-180, 180)
		e.LightEmission = 0.1
	elseif element == "Star" or element == "Holy" then
		VT.Apply(e, if element == "Holy" then "HolyRays" else "Star")
		e.Size = NumberSequence.new(math.clamp(radius * 0.14, 0.6, 3.5), 0)
		e.Speed = NumberRange.new(radius * 1.5, radius * 3)
		e.Drag = 3
		e.RotSpeed = NumberRange.new(-250, 250)
	elseif element == "Fire" then
		VT.Apply(e, "FireFlip")
		e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 180)), ColorSequenceKeypoint.new(0.4, color),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 20, 10)) })
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(radius * 0.35, 1.5, 7)), NumberSequenceKeypoint.new(1, 0) })
		e.Speed = NumberRange.new(radius * 0.4, radius * 1.1)
		e.Acceleration = Vector3.new(0, radius * 1.2, 0)
		e.Lifetime = NumberRange.new(0.5, 0.9)
	elseif element == "Wind" then
		VT.Apply(e, "SwirlFlip")
		e.Size = NumberSequence.new(math.clamp(radius * 0.4, 2, 8), math.clamp(radius * 0.8, 3, 14))
		e.Speed = NumberRange.new(radius * 0.5, radius * 1.2)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Transparency = NumberSequence.new(0.3, 1)
		n = math.clamp(math.floor(4 + intensity * 2), 4, 12)
	else
		VT.Apply(e, "Rune")
		e.Size = NumberSequence.new(math.clamp(radius * 0.12, 0.6, 3), 0)
		e.Speed = NumberRange.new(radius * 1.2, radius * 2.5)
		e.Drag = 3
		e.RotSpeed = NumberRange.new(-200, 200)
	end
	e.Parent = parent
	e:Emit(n)
end

-- Exporta para as próximas partes
K.Players = Players
K.RunService = RunService
K.TweenService = TweenService
K.Debris = Debris
K.LocalPlayer = LocalPlayer
K.okMesh = okMesh
K.MeshLibrary = MeshLibrary
K.okSound = okSound
K.SoundFX = SoundFX
K.sfx = sfx
K.optional = optional
K.ImpactDebris = ImpactDebris
K.PostFX = PostFX
K.VFXKit = VFXKit
K.AnimeVFX = AnimeVFX
K.SpellVFX = SpellVFX
K.TEX_SPARKLE = TEX_SPARKLE
K.TEX_FIRE = TEX_FIRE
K.TEX_SMOKE = TEX_SMOKE
K.okVT = okVT
K.VT = VT
K.folder = folder
K.rayParams = rayParams
K.fxPart = fxPart
K.tween = tween
K.burst = burst
K.mfx = mfx
K.mgrow = mgrow
K.attachMesh = attachMesh
K.sparks = sparks
K.groundBelow = groundBelow
K.light = light
K.Juice = Juice
K.elementBurst = elementBurst

return K
