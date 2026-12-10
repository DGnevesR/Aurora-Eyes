--!strict
-- POIService — descobrir pontos de interesse: chegar a WorldConfig.POI.Radius de um marcador
-- com a tag "POI" (atributo POIName) dá XP uma vez por jogador (DiscoveredPOIs["POI:<nome>"]).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local StatsService = require(ServerScriptService.Services.StatsService)

local POIService = {}

local function check(player: Player, pois: { Instance })
	local data = DataService.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not data or not root then
		return
	end
	for _, poi in pois do
		local name = poi:GetAttribute("POIName")
		if poi:IsA("BasePart") and type(name) == "string" then
			local key = "POI:" .. name
			if not data.DiscoveredPOIs[key] and (poi.Position - root.Position).Magnitude <= WorldConfig.POI.Radius then
				data.DiscoveredPOIs[key] = true
				Net.fire(Keys.Remotes.Notify.Name, player, "Lugar descoberto: " .. name, "good")
				StatsService.addXP(player, WorldConfig.POI.XP, "Descoberta")
			end
		end
	end
end

function POIService.Start()
	task.spawn(function()
		while true do
			task.wait(WorldConfig.POI.CheckInterval)
			local pois = CollectionService:GetTagged(Keys.Tags.POI)
			for _, player in Players:GetPlayers() do
				check(player, pois)
			end
		end
	end)
end

return POIService
