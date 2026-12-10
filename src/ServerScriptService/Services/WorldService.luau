--!strict
-- WorldService — transforma os marcadores "WorldSpot" do mapa (gerados em modo Edit pelo
-- WorldGen) nos objetos de jogo reais, usando os construtores de cada serviço. Assim o place
-- guarda só geometria + marcadores, e o comportamento continua no código (Rojo).

local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")

local AltarService = require(ServerScriptService.Services.AltarService)
local ChestService = require(ServerScriptService.Services.ChestService)
local DummyService = require(ServerScriptService.Services.DummyService)
local EquipmentService = require(ServerScriptService.Services.EquipmentService)
local GatherService = require(ServerScriptService.Services.GatherService)
local LibraryService = require(ServerScriptService.Services.LibraryService)
local RuneService = require(ServerScriptService.Services.RuneService)
local TrialService = require(ServerScriptService.Services.TrialService)
local Structures = require(ServerScriptService.WorldGen.Structures)

local WorldService = {}

local function str(spot: Instance, name: string): string
	local v = spot:GetAttribute(name)
	return if type(v) == "string" then v else ""
end

local function opt(spot: Instance, name: string): string?
	local v = str(spot, name)
	return if v ~= "" then v else nil
end

local BUILDERS: { [string]: (spot: BasePart, parent: Instance) -> () } = {
	Chest = function(spot, parent)
		ChestService.createChest(str(spot, "ChestId"), spot.CFrame, parent)
	end,
	Torch = function(spot, parent)
		LibraryService.createTorch(str(spot, "LibraryId"), str(spot, "Element"), spot.CFrame, parent)
	end,
	Tome = function(spot, parent)
		LibraryService.createTome(str(spot, "TomeId"), spot.CFrame, parent)
	end,
	Shelf = function(spot, parent)
		LibraryService.createShelf(str(spot, "LibraryId"), spot.CFrame, parent)
	end,
	Altar = function(spot, parent)
		AltarService.createAltar(str(spot, "AltarName"), spot.CFrame, parent)
	end,
	Shrine = function(spot, parent)
		TrialService.createShrine(str(spot, "ShrineName"), spot.CFrame, parent, opt(spot, "Element"))
	end,
	Node = function(spot, parent)
		GatherService.createNode(str(spot, "NodeType"), spot.CFrame, parent, opt(spot, "Element"))
	end,
	Table = function(spot, parent)
		RuneService.createTable(spot.CFrame, parent)
	end,
	Dummy = function(spot, parent)
		DummyService.spawnDummy(spot.CFrame, parent)
	end,
	Rack = function(spot, parent)
		EquipmentService.createRack(str(spot, "ItemId"), spot.CFrame, parent)
	end,
}

local function build(spot: Instance)
	if not spot:IsA("BasePart") or spot:GetAttribute("Built") then
		return
	end
	local builder = BUILDERS[str(spot, "Kind")]
	local parent = spot.Parent
	if not builder or not parent then
		return
	end
	spot:SetAttribute("Built", true)
	local ok, err = pcall(builder, spot, parent)
	if not ok then
		warn(`[WorldService] falhou ao montar {spot:GetFullName()}: {err}`)
	end
end

function WorldService.Start()
	for _, spot in CollectionService:GetTagged(Structures.SpotTag) do
		task.spawn(build, spot)
	end
	CollectionService:GetInstanceAddedSignal(Structures.SpotTag):Connect(build)
end

return WorldService
