-- VFXKit — utilitários de "juice" para os efeitos das magias (somente cliente).
--   • SlowMo: congela/desacelera as partículas de um efeito (TimeScale) e solta com curva Quint.
--   • EmitAt: dispara partículas num instante exato da animação (keyframe).
--   • FlashLight: luz dinâmica que acende de uma vez e apaga em curva exponencial (com "hold").
--   • ProjectileLight: luz que acompanha o projétil, tremulando; limite global de luzes ativas.

local TweenService = game:GetService("TweenService")

local VFXKit = {}

local MAX_LIGHTS = 14 -- luzes dinâmicas de magia ao mesmo tempo (custo alto no Future)
local activeLights = 0

local function track(l: Light, life: number)
	activeLights += 1
	task.delay(life, function()
		activeLights -= 1
		if l.Parent then
			l:Destroy()
		end
	end)
end

-- Câmera lenta das partículas: TimeScale = scale por `hold` s, depois volta a 1 em `recover` s.
function VFXKit.SlowMo(container: Instance, scale: number, hold: number, recover: number)
	local emitters = {}
	for _, d in container:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.TimeScale = scale
			table.insert(emitters, d)
		end
	end
	if container:IsA("ParticleEmitter") then
		container.TimeScale = scale
		table.insert(emitters, container)
	end
	task.delay(hold, function()
		for _, e in emitters do
			if e.Parent then
				TweenService:Create(e, TweenInfo.new(recover, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { TimeScale = 1 }):Play()
			end
		end
	end)
end

-- Emite `count` partículas daqui a `delay` s (0 = agora). Ajusta LightEmission se pedido.
function VFXKit.EmitAt(emitter: ParticleEmitter, count: number, delay: number?, lightEmission: number?)
	local function go()
		if emitter.Parent then
			if lightEmission then
				emitter.LightEmission = lightEmission
			end
			emitter:Emit(count)
		end
	end
	if delay and delay > 0 then
		task.delay(delay, go)
	else
		go()
	end
end

-- Clarão de luz: acende em `brightness`, segura `hold` s e apaga em curva exponencial.
function VFXKit.FlashLight(parent: Instance, color: Color3, range: number, brightness: number, fade: number, hold: number?): PointLight?
	if activeLights >= MAX_LIGHTS then
		return nil
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(range, 60)
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	local h = hold or 0
	task.delay(h, function()
		if l.Parent then
			TweenService:Create(l, TweenInfo.new(fade, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Brightness = 0, Range = l.Range * 0.6 }):Play()
		end
	end)
	track(l, h + fade + 0.05)
	return l
end

-- Luz que viaja com o projétil e tremula (fogo/raio vivos). Some junto com a peça.
function VFXKit.ProjectileLight(part: BasePart, color: Color3, range: number, brightness: number): PointLight?
	if activeLights >= MAX_LIGHTS or part:FindFirstChildOfClass("PointLight") then
		return nil
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(range, 40)
	l.Brightness = 0
	l.Shadows = false
	l.Parent = part
	-- acende rápido ao sair da varinha
	TweenService:Create(l, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = brightness }):Play()
	activeLights += 1
	local seed = math.random() * 100
	task.spawn(function()
		while l.Parent and part.Parent do
			-- tremulação suave (ruído), não pisca aleatório
			l.Brightness = brightness * (0.8 + 0.35 * math.noise(seed, os.clock() * 9))
			task.wait(1 / 30)
		end
		activeLights -= 1
	end)
	return l
end

-- Curva para viagem de projétil: sai um pouco mais devagar e chega mais rápido (peso),
-- mantendo o MESMO tempo total (o servidor aplica o dano no tempo linear).
function VFXKit.TravelEase(alpha: number): number
	return alpha ^ 1.3
end

return VFXKit
