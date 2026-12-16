--!strict
-- MoonSky — a lua do céu com as fases pintadas (WorldConfig.Moon): padrão, minguante, cheia (maior e
-- mais clara) e a Lua de Sangue. Usa a própria lua do Roblox (Sky.MoonTextureId/MoonAngularSize), então
-- fica atrás de tudo e nasce e se põe com o relógio do DayNightService. Só visual, local.
-- Chamado por AmbienceController a cada quadro.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local SkyTest = require(script.Parent.SkyTest)

local MoonSky = {}

local M = WorldConfig.Moon

local phase = ""
local sky: Sky? = nil

-- Qual lua mostrar esta noite
local function currentPhase(): string
	local forced = SkyTest.moonPhase() -- teste do menu de Configurações (só no Studio)
	if forced and M.Textures[forced] then
		return forced
	end
	if workspace:GetAttribute("BloodMoon") == true then
		return "Sangue"
	end
	local n = (workspace:GetAttribute("NightCount") :: number?) or 1
	return M.Cycle[(math.max(n, 1) - 1) % #M.Cycle + 1]
end

local function getSky(): Sky
	local s = Lighting:FindFirstChildOfClass("Sky")
	if not s then -- sem Sky o Roblox não deixa trocar a lua: um Sky local com o céu padrão
		local created = Instance.new("Sky")
		created.Name = "CeuLua"
		created.Parent = Lighting
		s = created
	end
	return s :: Sky
end

function MoonSky.update(_dt: number)
	local s = getSky()
	if s ~= sky then
		sky = s
		phase = ""
	end
	local p = currentPhase()
	if p ~= phase then
		phase = p
		s.MoonTextureId = M.Textures[p]
		s.MoonAngularSize = M.Size[p]
	end
end

return MoonSky