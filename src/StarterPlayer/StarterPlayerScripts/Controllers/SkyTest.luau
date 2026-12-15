--!strict
-- SkyTest (cliente) — estado dos testes do céu feitos no menu de Configurações (só no Studio):
-- fase da lua forçada e modo da aurora. A hora e a Lua de Sangue são do servidor (DayNightService,
-- remote DevSky); aqui ficam só as partes visuais, que MoonSky e AuroraSky leem.

local SkyTest = {}

export type AuroraMode = "auto" | "on" | "off"

local moonPhase: string? = nil -- nil = a fase do ciclo (WorldConfig.Moon.Cycle)
local auroraMode: AuroraMode = "auto"

function SkyTest.moonPhase(): string?
	return moonPhase
end

function SkyTest.setMoonPhase(phase: string?)
	moonPhase = phase
end

function SkyTest.auroraMode(): AuroraMode
	return auroraMode
end

function SkyTest.setAuroraMode(mode: AuroraMode)
	auroraMode = mode
end

return SkyTest
