-- PostFX — pulsos de pós-processamento nas explosões (somente cliente).
-- Usa um ColorCorrection PRÓPRIO ("SpellPulse", soma com o da ilha, que é do AmbienceController)
-- e empurra o Bloom existente acima do valor base, voltando sozinho (decaimento exponencial).
-- Vários impactos se somam num único nível (0..1), como o trauma do Juice.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local PostFX = {}
PostFX.Enabled = true -- desligado junto com "Tremor de câmera" (efeitos de tela piscando)

local level = 0 -- 0..1
local tint = Color3.new(1, 1, 1)
local DECAY = 5.5 -- por segundo (exponencial): o clarão some em ~0,4 s

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "SpellPulse"
cc.Parent = Lighting

local bloomBase: { Intensity: number, Size: number, Threshold: number }? = nil

local function getBloom(): BloomEffect?
	return Lighting:FindFirstChildOfClass("BloomEffect")
end

-- strength 0..1 (já com a queda pela distância aplicada por quem chama); color = cor da magia
function PostFX.Pulse(strength: number, color: Color3?)
	if not PostFX.Enabled or strength <= 0.02 then
		return
	end
	if color then
		-- tinge mais quando o pulso novo é mais forte que o atual
		local w = math.clamp(strength / math.max(level + strength, 0.01), 0, 1)
		tint = tint:Lerp(color, w)
	end
	level = math.min(1, level + strength)
end

RunService:BindToRenderStep("MLPostFX", Enum.RenderPriority.Last.Value, function(dt)
	local bloom = getBloom()
	if level <= 0.001 then
		if bloomBase and bloom then
			bloom.Intensity = bloomBase.Intensity
			bloom.Size = bloomBase.Size
			bloom.Threshold = bloomBase.Threshold
		end
		bloomBase = nil
		if cc.Brightness ~= 0 or cc.Contrast ~= 0 then
			cc.Brightness = 0
			cc.Contrast = 0
			cc.Saturation = 0
			cc.TintColor = Color3.new(1, 1, 1)
		end
		level = 0
		return
	end
	if bloom and not bloomBase then
		bloomBase = { Intensity = bloom.Intensity, Size = bloom.Size, Threshold = bloom.Threshold }
	end
	local k = level * level * (3 - 2 * level) -- smoothstep: ataque forte, cauda suave
	cc.Brightness = 0.22 * k
	cc.Contrast = 0.18 * k
	cc.Saturation = 0.15 * k
	cc.TintColor = Color3.new(1, 1, 1):Lerp(tint:Lerp(Color3.new(1, 1, 1), 0.55), k)
	if bloom and bloomBase then
		bloom.Intensity = bloomBase.Intensity + 1.4 * k
		bloom.Size = bloomBase.Size + 18 * k
		bloom.Threshold = math.max(0.6, bloomBase.Threshold - 0.45 * k)
	end
	level *= math.exp(-DECAY * dt)
end)

return PostFX
