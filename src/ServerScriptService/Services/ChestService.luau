--!strict
-- ChestService — baús de masmorra (tag "LootChest", atributo ChestId → RuneConfig.Chests).
-- Cada jogador abre cada baú uma vez (DiscoveredPOIs["Bau:<ChestId>"]): runa garantida,
-- fragmentos, materiais e XP.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Net = require(ServerScriptService.Services.Net)
local PromptGuard = require(ServerScriptService.Services.PromptGuard)
local RuneService = require(ServerScriptService.Services.RuneService)
local StatsService = require(ServerScriptService.Services.StatsService)

local ChestService = {}

local function open(player: Player, chestId: string)
	local chest = RuneConfig.Chests[chestId]
	local data = DataService.get(player)
	if not chest or not data then
		return
	end
	local key = "Bau:" .. chestId
	if data.DiscoveredPOIs[key] then
		Net.fire(Keys.Remotes.Notify.Name, player, "Você já abriu este baú.", "bad")
		return
	end
	data.DiscoveredPOIs[key] = true
	if chest.Rune then
		RuneService.giveRune(player, chest.Rune)
	end
	for _, spellId in chest.Fragments or {} do
		RuneService.giveFragment(player, spellId, 1)
	end
	for itemId, amount in chest.Items or {} do
		InventoryService.add(player, itemId, amount)
		Net.fire(Keys.Remotes.Notify.Name, player, `+{amount} {RuneConfig.itemName(itemId)}`, "info")
	end
	StatsService.addXP(player, chest.XP, chest.Name)
end

local function setupChest(chest: Instance)
	local chestId = chest:GetAttribute("ChestId")
	local anchor: Instance? = if chest:IsA("Model") then (chest.PrimaryPart or chest:FindFirstChildWhichIsA("BasePart")) else chest
	if type(chestId) ~= "string" or not anchor or anchor:FindFirstChildOfClass("ProximityPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Baú antigo"
	prompt.ActionText = "Abrir"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false -- a tampa tapava a visão do próprio prompt
	PromptGuard.connect(prompt, function(player)
		open(player, chestId)
	end)
	prompt.Parent = anchor
end

-- Placeholder: caixa de madeira com tampa e fecho dourado
function ChestService.createChest(chestId: string, cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Bau_" .. chestId
	model:SetAttribute("ChestId", chestId)
	local base = Instance.new("Part")
	base.Name = "Caixa"
	base.Size = Vector3.new(4, 2.2, 2.6)
	base.CFrame = cframe * CFrame.new(0, 1.1, 0)
	base.Anchored = true
	base.Material = Enum.Material.Wood
	base.Color = Color3.fromRGB(95, 60, 35)
	base.Parent = model
	local lid = Instance.new("Part")
	lid.Name = "Tampa"
	lid.Size = Vector3.new(4.1, 0.6, 2.7)
	lid.CFrame = cframe * CFrame.new(0, 2.5, 0)
	lid.Anchored = true
	lid.Material = Enum.Material.Wood
	lid.Color = Color3.fromRGB(110, 70, 40)
	lid.Parent = model
	local lock = Instance.new("Part")
	lock.Name = "Fecho"
	lock.Size = Vector3.new(0.6, 0.7, 0.2)
	lock.CFrame = cframe * CFrame.new(0, 2.1, -1.4)
	lock.Anchored = true
	lock.Material = Enum.Material.Metal
	lock.Color = Color3.fromRGB(212, 175, 95)
	lock.Parent = model
	model.PrimaryPart = base
	CollectionService:AddTag(model, Keys.Tags.LootChest)
	model.Parent = parent
	return model
end

function ChestService.Start()
	for _, chest in CollectionService:GetTagged(Keys.Tags.LootChest) do
		setupChest(chest)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.LootChest):Connect(setupChest)
end

return ChestService
