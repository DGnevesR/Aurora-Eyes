--!strict
-- SandboxService — área de teste das primeiras fases. Se o Workspace não tem a pasta "Map"
-- (o mundo de verdade chega na Fase 5), monta: chão (se faltar), ponto de nascimento,
-- um Altar de Meditação e dois bonecos de treino. Desligue com GameConfig.Flags.BuildSandboxIfNoMap.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local AltarService = require(ServerScriptService.Services.AltarService)
local TrialService = require(ServerScriptService.Services.TrialService)
local RuneSandbox = require(ServerScriptService.Services.RuneSandbox)
local DummyService = require(ServerScriptService.Services.DummyService)
local EquipmentService = require(ServerScriptService.Services.EquipmentService)

-- Ordem dos suportes de armas ("" = desequipar)
local RACK = { "", "EspadaCurta", "Espadao", "Machado", "Adagas", "Arco", "Cajado", "Grimorio", "EscudoMadeira", "KatanaDoOcaso", "AgulhaNoturna", "LuaDeFiligrana", "ChamaAlva", "EspinhaAbissal", "LotusCarmim" }

local SandboxService = {}

local function groundY(folder: Folder, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	return if hit then hit.Position.Y else 0
end

function SandboxService.Start()
	if not GameConfig.Flags.BuildSandboxIfNoMap or workspace:FindFirstChild("Map") then
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "Sandbox"
	folder.Parent = workspace

	-- Chão (só se não houver nada embaixo da origem)
	local probe = workspace:Raycast(Vector3.new(0, 200, 0), Vector3.new(0, -400, 0))
	if not probe then
		local floor = Instance.new("Part")
		floor.Name = "Chao"
		floor.Size = Vector3.new(400, 2, 400)
		floor.Position = Vector3.new(0, -1, 0)
		floor.Anchored = true
		floor.Material = Enum.Material.Grass
		floor.Color = Color3.fromRGB(70, 90, 70)
		floor.Parent = folder
	end

	if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Nascimento"
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.Position = Vector3.new(0, groundY(folder, 0, 0) + 0.5, 0)
		spawn.Anchored = true
		spawn.Material = Enum.Material.Slate
		spawn.Color = Color3.fromRGB(60, 58, 70)
		spawn.Duration = 0
		spawn.Parent = folder
	end

	local altarPos = Vector3.new(0, groundY(folder, 0, -22), -22)
	AltarService.createAltar("Altar de Teste", CFrame.lookAt(altarPos, Vector3.new(0, altarPos.Y, 0)), folder)

	for i, itemId in RACK do
		local z = -6 - (i - 1) * 4
		local pos = Vector3.new(22, groundY(folder, 22, z), z)
		EquipmentService.createRack(itemId, CFrame.lookAt(pos, Vector3.new(0, pos.Y, z)), folder)
	end

	-- Baú de teste: dá uma peça de cada armadura/acessório (para testar o Inventário)
	local chestPos = Vector3.new(22, groundY(folder, 22, 6), 6)
	EquipmentService.createArmorChest(CFrame.lookAt(chestPos, Vector3.new(0, chestPos.Y, 6)), folder)

	-- Santuário Elemental de teste (aceita qualquer elemento com maestria cheia)
	local shrinePos = Vector3.new(-24, groundY(folder, -24, -22), -22)
	TrialService.createShrine("Santuario de Teste", CFrame.lookAt(shrinePos, Vector3.new(0, shrinePos.Y, -22)), folder)

	-- Runas (Fase 4): Mesa de Inscrição, campo de coleta, masmorra e biblioteca
	RuneSandbox.build(folder, function(x, z)
		return groundY(folder, x, z)
	end)

	for _, x in { -10, 10 } do
		local pos = Vector3.new(x, groundY(folder, x, -40), -40)
		DummyService.spawnDummy(CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)), folder)
	end
end

return SandboxService
