--!strict
-- VisualConfig — perfil visual "Aurora Encantada" (aprovado em 15/12/2026), feito para o ambiente do jogo:
-- mantém o clima de cada região (WorldConfig.Regions) mas com ar mais limpo, cores mais vivas,
-- sol quente e sombras frias (azul-esverdeadas, combinando com a aurora) e brilho suave na magia.
-- Só no cliente (Controllers/VisualProfile + AmbienceController); liga/desliga nas Configurações.

local VisualConfig = {}

VisualConfig.EnabledByDefault = true

-- Ajustes por cima do clima da região (aplicados no AmbienceController, antes da mistura suave)
VisualConfig.Region = {
	HazeMult = 0.55, -- menos véu branco: montanhas e horizonte com mais cor
	DensityMult = 0.85,
	SaturationAdd = 0.14, -- cores mais vivas (metade disso à noite)
	ContrastAdd = 0.06,
	TintWarm = Color3.fromRGB(255, 249, 242), -- tira o tom azulado do filtro da região...
	TintWarmAmount = 0.6, -- ...sem apagar a cor própria dela
	OutdoorShadow = Color3.fromRGB(118, 138, 158), -- sombra de fora puxada para azul-esverdeado
	OutdoorShadowAmount = 0.35,
}

-- Propriedades do Lighting (voltam ao original ao desligar)
VisualConfig.Lighting = {
	Brightness = 2.35,
	ExposureCompensation = 0.18,
	ShadowSoftness = 0.4, -- sombras mais macias (estilo desenho)
	ColorShift_Top = Color3.fromRGB(255, 236, 210), -- sol dourado
	ColorShift_Bottom = Color3.fromRGB(70, 92, 120), -- reflexo frio do chão
}

-- Tonemapper: "Default" deixa as cores mais vivas que o "Retro" atual
VisualConfig.Tonemapper = "Default"

VisualConfig.Bloom = { Intensity = 0.7, Size = 30, Threshold = 1.15 } -- runas, magias e neon brilham mais
VisualConfig.SunRays = { Intensity = 0.1, Spread = 0.6 }
VisualConfig.DepthOfField = { FarIntensity = 0.16, FocusDistance = 160, InFocusRadius = 150, NearIntensity = 0 }

return VisualConfig
