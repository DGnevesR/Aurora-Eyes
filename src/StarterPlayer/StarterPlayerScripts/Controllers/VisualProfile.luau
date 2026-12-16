--!strict
-- VisualProfile — liga/desliga o perfil visual "Aurora Encantada" (Configs/VisualConfig) neste cliente.
--   VisualProfile.adjust(state, night): o AmbienceController chama para ajustar o clima da região.
--   Lighting, Bloom, SunRays, Profundidade e tonemapper: troca e devolve os valores originais ao desligar.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VisualConfig = require(ReplicatedStorage.Configs.VisualConfig)

local VisualProfile = {}

VisualProfile.Changed = Instance.new("BindableEvent")

local enabled = false
local saved: { [Instance]: { [string]: any } } = {}

local function apply(target: Instance?, props: { [string]: any })
	if not target then
		return
	end
	local keep = saved[target] or {}
	saved[target] = keep
	for k, v in props do
		if keep[k] == nil then
			keep[k] = (target :: any)[k]
		end
		(target :: any)[k] = v
	end
end

local function restore()
	for target, props in saved do
		if target.Parent then
			for k, v in props do
				(target :: any)[k] = v
			end
		end
	end
	table.clear(saved)
end

-- Ajusta o alvo de clima da região (State do AmbienceController) quando o perfil está ligado
function VisualProfile.adjust(t: { [string]: any }, night: boolean)
	if not enabled then
		return
	end
	local r = VisualConfig.Region
	t.Haze = (t.Haze :: number) * r.HazeMult
	t.Density = (t.Density :: number) * r.DensityMult
	t.Saturation = math.clamp((t.Saturation :: number) + r.SaturationAdd * (if night then 0.5 else 1), -0.6, 0.4)
	t.Contrast = math.clamp((t.Contrast :: number) + r.ContrastAdd, 0, 0.3)
	t.Tint = (t.Tint :: Color3):Lerp(r.TintWarm, r.TintWarmAmount)
	if not night then
		t.OutdoorAmbient = (t.OutdoorAmbient :: Color3):Lerp(r.OutdoorShadow, r.OutdoorShadowAmount)
	end
end

function VisualProfile.isEnabled(): boolean
	return enabled
end

function VisualProfile.set(on: boolean)
	if on == enabled then
		return
	end
	enabled = on
	restore()
	if on then
		apply(Lighting, VisualConfig.Lighting)
		apply(Lighting:FindFirstChildOfClass("BloomEffect"), VisualConfig.Bloom)
		apply(Lighting:FindFirstChildOfClass("SunRaysEffect"), VisualConfig.SunRays)
		apply(Lighting:FindFirstChildOfClass("DepthOfFieldEffect"), VisualConfig.DepthOfField)
		local grading = Lighting:FindFirstChildOfClass("ColorGradingEffect")
		local preset = (Enum.TonemapperPreset :: any)[VisualConfig.Tonemapper]
		if grading and preset then
			apply(grading, { TonemapperPreset = preset })
		end
	end
	VisualProfile.Changed:Fire(on)
end

function VisualProfile.toggle()
	VisualProfile.set(not enabled)
end

function VisualProfile.Start()
	-- espera os efeitos da ilha (IslandLook, no servidor) chegarem antes de trocar os valores
	task.delay(2, function()
		VisualProfile.set(VisualConfig.EnabledByDefault)
	end)
end

return VisualProfile
