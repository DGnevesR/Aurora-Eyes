--!strict
-- DayNightService — avança Lighting.ClockTime (um dia = WorldConfig.Day.LengthMinutes), conta as
-- noites e liga a Lua de Sangue a cada WorldConfig.BloodMoon.EveryNights noites.
-- Publica em workspace: Night (bool), NightCount (int), BloodMoon (bool) — o SpellMath já
-- aplica o bônus de dano lendo BloodMoon; o BloodMoonService cuida do resto.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)

local DayNightService = {}

local Day = WorldConfig.Day
local clock = Day.StartClock
local nightCount = 0
local forcedBlood: boolean? = nil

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

function DayNightService.Start()
	Lighting.ClockTime = clock
	publish(isNight(clock))
	local rate = 24 / (Day.LengthMinutes * 60)
	RunService.Heartbeat:Connect(function(dt)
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
