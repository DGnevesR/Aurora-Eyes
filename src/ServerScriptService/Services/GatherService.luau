--!strict
-- GatherService — pontos de coleta (seção 5.6): cristais de Essência, veios de Pedra Rúnica e
-- flores de Tinta. Coletou → some por um tempo (Respawn) e volta. Cristais às vezes dão um
-- Fragmento de runa de magia fraca do elemento (assim o jogador "vê" a runa e pode fabricá-la).
--
-- Ponto = Model/BasePart com tag "GatherNode", atributo NodeType (RuneConfig.NodeTypes) e,
-- nos cristais, Element. createNode() monta um placeholder.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Net = require(ServerScriptService.Services.Net)
local RuneService = require(ServerScriptService.Services.RuneService)
local StatsService = require(ServerScriptService.Services.StatsService)

local GatherService = {}

local rng = Random.new()

local function parts(node: Instance): { BasePart }
	if node:IsA("BasePart") then
		return { node }
	end
	local list = {}
	for _, d in node:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local function setDepleted(node: Instance, depleted: boolean)
	for _, part in parts(node) do
		if depleted then
			part:SetAttribute("BaseTransparency", part:GetAttribute("BaseTransparency") or part.Transparency)
			part.Transparency = 0.85
		else
			part.Transparency = (part:GetAttribute("BaseTransparency") :: number?) or 0
		end
	end
	for _, d in node:GetDescendants() do
		if d:IsA("PointLight") then
			d.Enabled = not depleted
		end
	end
end

-- Fragmento aleatório de uma magia fraca do elemento que o jogador ainda não conhece (nil se não houver)
local function randomFragment(player: Player, element: string): string?
	local pool = {}
	for _, spell in SpellConfig.Spells do
		if spell.Element == element and not spell.Starter and spell.Tier <= RuneConfig.FragmentMaxTier and not RuneService.knows(player, spell.Id) then
			table.insert(pool, spell.Id)
		end
	end
	return if #pool > 0 then pool[rng:NextInteger(1, #pool)] else nil
end

local function gather(player: Player, node: Instance, prompt: ProximityPrompt)
	local kind = RuneConfig.NodeTypes[node:GetAttribute("NodeType") :: any]
	if not kind or not prompt.Enabled then
		return
	end
	local element = node:GetAttribute("Element")
	local itemId = kind.Item or (if type(element) == "string" and ElementConfig.Elements[element] then "Essencia_" .. element else nil)
	if not itemId then
		return
	end
	prompt.Enabled = false
	setDepleted(node, true)
	local amount = rng:NextInteger(kind.Amount[1], kind.Amount[2])
	InventoryService.add(player, itemId, amount)
	Net.fire(Keys.Remotes.Notify.Name, player, `+{amount} {RuneConfig.itemName(itemId)}`, "info")
	StatsService.addXP(player, RuneConfig.XP.Gather, "Coleta")
	if kind.FragmentChance and type(element) == "string" and rng:NextNumber() < kind.FragmentChance then
		local fragment = randomFragment(player, element)
		if fragment then
			RuneService.giveFragment(player, fragment, 1)
		end
	end
	task.delay(kind.Respawn, function()
		if node.Parent then
			setDepleted(node, false)
			prompt.Enabled = true
		end
	end)
end

local function setupNode(node: Instance)
	local kind = RuneConfig.NodeTypes[node:GetAttribute("NodeType") :: any]
	local anchor: Instance? = if node:IsA("Model") then (node.PrimaryPart or node:FindFirstChildWhichIsA("BasePart")) else node
	if not kind or not anchor or anchor:FindFirstChildOfClass("ProximityPrompt") then
		return
	end
	local element = node:GetAttribute("Element")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = if type(element) == "string" and ElementConfig.Elements[element]
		then `{kind.Name} ({ElementConfig.Elements[element].DisplayName})`
		else kind.Name
	prompt.ActionText = kind.Action
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = RuneConfig.GatherRange
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		gather(player, node, prompt)
	end)
	prompt.Parent = anchor
end

-- Placeholders: cristal (cor do elemento), veio (rocha com faixas) ou flor (caule + pétalas)
function GatherService.createNode(nodeType: string, cframe: CFrame, parent: Instance, element: string?): Model
	local model = Instance.new("Model")
	model.Name = nodeType .. (element or "")
	model:SetAttribute("NodeType", nodeType)
	if element then
		model:SetAttribute("Element", element)
	end
	local function part(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cframe * offset
		p.Anchored = true
		p.Color = color
		p.Material = material
		p.Parent = model
		return p
	end
	local main: Part
	if nodeType == "CristalDeEssencia" then
		local color = element and ElementConfig.Elements[element].Color or Color3.new(1, 1, 1)
		main = part("Cristal", Vector3.new(1.2, 3, 1.2), CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(8)), color, Enum.Material.Neon)
		part("Lasca", Vector3.new(0.7, 1.6, 0.7), CFrame.new(0.8, 0.8, 0.3) * CFrame.Angles(0, 0, math.rad(-25)), color, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 8
		light.Parent = main
	elseif nodeType == "VeioRunico" then
		main = part("Rocha", Vector3.new(3, 2.2, 2.6), CFrame.new(0, 1.1, 0), Color3.fromRGB(85, 82, 90), Enum.Material.Slate)
		part("Faixa", Vector3.new(3.05, 0.35, 2.65), CFrame.new(0, 1.3, 0), Color3.fromRGB(170, 170, 190), Enum.Material.Marble)
	else
		main = part("Caule", Vector3.new(0.25, 1.6, 0.25), CFrame.new(0, 0.8, 0), Color3.fromRGB(60, 120, 60), Enum.Material.Grass)
		part("Petalas", Vector3.new(1.1, 0.5, 1.1), CFrame.new(0, 1.7, 0), Color3.fromRGB(120, 80, 220), Enum.Material.Neon)
	end
	model.PrimaryPart = main
	CollectionService:AddTag(model, Keys.Tags.GatherNode)
	model.Parent = parent
	return model
end

function GatherService.Start()
	for _, node in CollectionService:GetTagged(Keys.Tags.GatherNode) do
		setupNode(node)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.GatherNode):Connect(setupNode)
end

return GatherService
