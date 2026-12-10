-- (Copiado do Mage Legends; aqui o FOV volta sozinho ao normal depois do FovPunch.)
-- Juice — "sensação" dos golpes (somente cliente), no padrão da skill game-feel:
--   • Tremor de câmera por TRAUMA: cada evento soma trauma (0..1); o tremor é trauma² (golpes
--     leves quase não mexem, fortes chacoalham) com ruído suave (math.noise) e decai sozinho.
--     Vários eventos se somam num único tremor (antes cada um criava o seu e ficava caótico).
--   • HitStop(model, s): congela a pose do boss por um instante (BossAnimator respeita).
--   • FovPunch(graus): "soco" de zoom; o BroomController devolve o FOV ao normal suavemente.
-- Níveis (tiers): pequeno ~0.1-0.2 de trauma, médio ~0.3-0.5 (+ pausa 0.05 s), grande ~0.7-1 (+ pausa 0.1 s).

local RunService = game:GetService("RunService")

local Juice = {}
Juice.Enabled = true -- desligado pela opção "Tremor de câmera" nas Configurações

local trauma = 0
local DECAY = 1.5 -- trauma perdido por segundo
local MAX_ANGLE = math.rad(2.4)
local MAX_ROLL = math.rad(1.6)
local MAX_OFFSET = 0.55
local seed = math.random() * 100
local BASE_FOV = 70 -- FOV padrão do jogo; o soco de zoom volta para cá
local FOV_RETURN = 6 -- velocidade da volta

function Juice.AddTrauma(amount: number)
	if not Juice.Enabled or amount <= 0 then
		return
	end
	trauma = math.min(1, trauma + amount)
end

function Juice.Trauma(): number
	return trauma
end

function Juice.HitStop(model: Model?, duration: number)
	if model then
		model:SetAttribute("HitStopUntil", os.clock() + duration)
	end
end

function Juice.FovPunch(degrees: number)
	local camera = workspace.CurrentCamera
	if camera and Juice.Enabled then
		camera.FieldOfView = math.clamp(camera.FieldOfView - degrees, 40, 110)
	end
end

RunService:BindToRenderStep("MLJuiceShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if camera and math.abs(camera.FieldOfView - BASE_FOV) > 0.05 then
		camera.FieldOfView += (BASE_FOV - camera.FieldOfView) * math.min(1, dt * FOV_RETURN)
	end
	if trauma <= 0 then
		return
	end
	if camera then
		local s = trauma * trauma
		local t = os.clock() * 22
		local pitch = MAX_ANGLE * s * math.noise(seed, t)
		local yaw = MAX_ANGLE * s * math.noise(seed + 1, t)
		local roll = MAX_ROLL * s * math.noise(seed + 2, t)
		local off = Vector3.new(math.noise(seed + 3, t), math.noise(seed + 4, t), 0) * MAX_OFFSET * s
		camera.CFrame *= CFrame.new(off) * CFrame.Angles(pitch, yaw, roll)
	end
	trauma = math.max(0, trauma - DECAY * dt)
end)

return Juice
