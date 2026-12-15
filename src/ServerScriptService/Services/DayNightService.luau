--!strict
-- DayNightService — avança Lighting.ClockTime (um dia = WorldConfig.Day.LengthMinutes), conta as
-- noites e liga a Lua de Sangue a cada WorldConfig.BloodMoon.EveryNights noites.
-- Publica em workspace: Night (bool), NightCount (int), BloodMoon (bool) — o SpellMath já
-- aplica o bônus de dano lendo BloodMoon; o BloodMoonService cuida do resto.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ServerScriptService = game:GetService("ServerScriptService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Net = require(ServerScriptService.Services.Net)

local DayNightService = {}

local Day = WorldConfig.Day
local clock = Day.StartClock
local nightCount = 0
local forcedBlood: boolean? = nil
local frozen = false -- teste (Studio): relógio parado

local function isNight(t: number): boolean
	return t >= Day.NightStart or t < Day.NightEnd
end

local function publish(night: boolean)
	workspace:SetAttribute("Night", night)
	workspace:SetAttribute("NightCount", nightCount)
	local blood = night and nightCount > 0 and nightCount % WorldConfig.BloodMoon.EveryNights == 0
	if forcedBlood ~= nil then
		blood = forcedBlood
	end
	if workspace:GetAttribute("BloodMoon") ~= blood then
		workspace:SetAttribute("BloodMoon", blood)
	end
end

-- Para testes (DevService): pula para uma hora; blood = true/false força a Lua de Sangue
function DayNightService.setClock(hour: number, blood: boolean?)
	clock = hour % 24
	forcedBlood = blood
	Lighting.ClockTime = clock
	publish(isNight(clock))
end

-- Painel "Céu (teste)" das Configurações (cliente → servidor, SÓ NO STUDIO):
--   ("Hour", 0–24)   pula para a hora (mantém a Lua de Sangue forçada, se houver)
--   ("Step", ±horas) anda ou volta o relógio
--   ("Freeze", bool) para/solta o relógio
--   ("Blood", true | false | "auto") força a Lua de Sangue ligada, desligada ou volta ao ciclo
local function onDevSky(_player: Player, action: any, value: any)
	if action == "Hour" and Net.Validate.number(value) then
		clock = (value :: number) % 24
	elseif action == "Step" and Net.Validate.number(value) and math.abs(value :: number) <= 24 then
		clock = (clock + (value :: number)) % 24
	elseif action == "Freeze" and type(value) == "boolean" then
		frozen = value
		return
	elseif action == "Blood" then
		if value == true or value == false then
			forcedBlood = value :: boolean
		elseif value == "auto" then
			forcedBlood = nil
		else
			return
		end
	else
		return
	end
	Lighting.ClockTime = clock
	publish(isNight(clock))
end

function DayNightService.Start()
	Lighting.ClockTime = clock
	publish(isNight(clock))
	if RunService:IsStudio() then
		Net.on(Keys.Remotes.DevSky.Name, onDevSky)
	end
	local rate = 24 / (Day.LengthMinutes * 60)
	RunService.Heartbeat:Connect(function(dt)
		if frozen then
			return
		end
		local wasNight = isNight(clock)
		clock = (clock + dt * rate) % 24
		Lighting.ClockTime = clock
		local night = isNight(clock)
		if night ~= wasNight then
			if night then
				nightCount += 1
			else
				forcedBlood = nil
			end
			publish(night)
		end
	end)
end

return DayNightService
