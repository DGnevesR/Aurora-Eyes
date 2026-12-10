--!strict
-- RuneSandbox — monta no sandbox (sem Workspace.Map) os lugares de teste da Fase 4:
-- Mesa de Inscrição, campo de coleta, uma masmorra e uma biblioteca (WorldGen/Structures).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local GatherService = require(ServerScriptService.Services.GatherService)
local RuneService = require(ServerScriptService.Services.RuneService)
local Structures = require(ServerScriptService.WorldGen.Structures)

local RuneSandbox = {}

type GroundFn = (x: number, z: number) -> number

-- Cristais dos 9 elementos em arco + veios e flores
local function buildGatherField(folder: Instance, ground: GroundFn)
	local field = Instance.new("Folder")
	field.Name = "CampoDeColeta"
	field.Parent = folder
	for i, element in ElementConfig.Order do
		local angle = math.rad(-60 + (i - 1) * 15)
		local x, z = -40 + math.cos(angle) * 14, 30 + math.sin(angle) * 14
		GatherService.createNode("CristalDeEssencia", CFrame.new(x, ground(x, z), z), field, element)
	end
	for i = 1, 3 do
		local x, z = -58 + i * 5, 18
		GatherService.createNode("VeioRunico", CFrame.new(x, ground(x, z), z) * CFrame.Angles(0, i, 0), field)
		local fx, fz = -58 + i * 5, 42
		GatherService.createNode("FlorDeTinta", CFrame.new(fx, ground(fx, fz), fz), field)
	end
end

function RuneSandbox.build(folder: Instance, ground: GroundFn)
	local tablePos = Vector3.new(-14, ground(-14, 12), 12)
	RuneService.createTable(CFrame.lookAt(tablePos, Vector3.new(0, tablePos.Y, 12)), folder)
	buildGatherField(folder, ground)
	-- masmorra e biblioteca com a entrada voltada para o centro do sandbox
	local dungeonPos = Vector3.new(70, ground(70, 50), 50)
	Structures.dungeon(folder, CFrame.lookAt(dungeonPos, dungeonPos + Vector3.zAxis), "EsgotosDoPorto", "Masmorra de Teste")
	local libraryPos = Vector3.new(-70, ground(-70, 56), 56)
	Structures.library(folder, CFrame.lookAt(libraryPos, libraryPos + Vector3.zAxis), "Sussurros")
end

return RuneSandbox
