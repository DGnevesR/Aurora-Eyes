--!strict
-- RuneService — desbloqueio de magias por Runas (seção 5.6).
--   • Fabricar na Mesa de Inscrição (tag "InscriptionTable"): receita do RuneConfig, só se o jogador
--     já viu a runa (achou um fragmento ou a runa) e está perto da mesa.
--   • Inscrever uma runa encontrada (item Runa_<SpellId>) direto no Grimório, em qualquer lugar.
-- "Runa vista" fica em DiscoveredPOIs["Runa:<SpellId>"] (sem mudar o esquema do save).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)
local DataService = require(ServerScriptService.Services.DataService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Net = require(ServerScriptService.Services.Net)
local PromptGuard = require(ServerScriptService.Services.PromptGuard)
local SpellService = require(ServerScriptService.Services.SpellService)
local StatsService = require(ServerScriptService.Services.StatsService)

local RuneService = {}

local SEEN = "Runa:"

local function notify(player: Player, text: string, kind: string)
	Net.fire(Keys.Remotes.Notify.Name, player, text, kind)
end

local function publishSeen(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local list = {}
	for key in data.DiscoveredPOIs do
		local id = string.match(key, "^" .. SEEN .. "(.+)$")
		if id then
			table.insert(list, id)
		end
	end
	table.sort(list)
	player:SetAttribute(Keys.Attr.RunesSeen, table.concat(list, ","))
end

local function isUnlocked(player: Player, spellId: string): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	local set = {}
	for _, id in data.UnlockedSpells do
		set[id] = true
	end
	return SpellMath.isUnlocked(spellId, set)
end

-- O jogador já conhece a magia (inicial ou inscrita)?
function RuneService.knows(player: Player, spellId: string): boolean
	return isUnlocked(player, spellId)
end

function RuneService.hasSeen(player: Player, spellId: string): boolean
	local data = DataService.get(player)
	return data ~= nil and data.DiscoveredPOIs[SEEN .. spellId] == true
end

function RuneService.markSeen(player: Player, spellId: string)
	local data = DataService.get(player)
	if data and not data.DiscoveredPOIs[SEEN .. spellId] then
		data.DiscoveredPOIs[SEEN .. spellId] = true
		publishSeen(player)
	end
end

function RuneService.giveFragment(player: Player, spellId: string, amount: number?)
	if not SpellMath.find(spellId) then
		return
	end
	InventoryService.add(player, "Fragmento_" .. spellId, amount or 1)
	RuneService.markSeen(player, spellId)
	notify(player, `+{amount or 1} {RuneConfig.itemName("Fragmento_" .. spellId)}`, "good")
end

function RuneService.giveRune(player: Player, spellId: string)
	if not SpellMath.find(spellId) then
		return
	end
	InventoryService.add(player, "Runa_" .. spellId, 1)
	RuneService.markSeen(player, spellId)
	notify(player, `Você encontrou a {RuneConfig.itemName("Runa_" .. spellId)}! Inscreva no Grimório (G).`, "good")
end

local function nearTable(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	for _, t in CollectionService:GetTagged(Keys.Tags.InscriptionTable) do
		local pos = if t:IsA("Model") then t:GetPivot().Position elseif t:IsA("BasePart") then t.Position else nil
		if pos and (pos - root.Position).Magnitude <= RuneConfig.TableRange then
			return true
		end
	end
	return false
end

local function craft(player: Player, spellId: any): (boolean, string?)
	if not Net.Validate.string(spellId, 40) then
		return false, "Pedido inválido."
	end
	local recipe = RuneConfig.recipe(spellId)
	local spell, support = SpellMath.find(spellId)
	local def: any = spell or support
	if def and isUnlocked(player, spellId) then
		return false, "Você já conhece essa magia."
	end
	if not def or not recipe then
		return false, "Essa runa não pode ser fabricada — procure em masmorras e bibliotecas."
	end
	if not nearTable(player) then
		return false, "Você precisa estar numa Mesa de Inscrição."
	end
	if isUnlocked(player, spellId) then
		return false, "Você já conhece essa magia."
	end
	if not RuneService.hasSeen(player, spellId) then
		return false, "Você ainda não viu essa runa (ache um fragmento dela)."
	end
	if InventoryService.count(player, "Runa_" .. spellId) > 0 then
		return false, "Você já tem essa runa — é só inscrever no Grimório."
	end
	if not InventoryService.remove(player, recipe) then
		return false, "Faltam materiais."
	end
	SpellService.unlock(player, spellId)
	StatsService.addXP(player, RuneConfig.XP.CraftPerTier[RuneConfig.tierOf(def)] or 0, "Runa fabricada")
	notify(player, `Runa inscrita: {def.Name}!`, "good")
	return true, nil
end

local function inscribe(player: Player, spellId: any): (boolean, string?)
	if not Net.Validate.string(spellId, 40) then
		return false, "Pedido inválido."
	end
	local spell, support = SpellMath.find(spellId)
	local def: any = spell or support
	if not def then
		return false, "Runa desconhecida."
	end
	if isUnlocked(player, spellId) then
		return false, "Você já conhece essa magia."
	end
	if not InventoryService.remove(player, { ["Runa_" .. spellId] = 1 }) then
		return false, "Você não tem essa runa."
	end
	SpellService.unlock(player, spellId)
	StatsService.addXP(player, RuneConfig.XP.Inscribe, "Runa inscrita")
	notify(player, `Runa inscrita: {def.Name}!`, "good")
	return true, nil
end

local function setupTable(t: Instance)
	local anchor: Instance? = if t:IsA("Model") then (t.PrimaryPart or t:FindFirstChildWhichIsA("BasePart")) else t
	if not anchor or anchor:FindFirstChildOfClass("ProximityPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Mesa de Inscrição"
	prompt.ActionText = "Fabricar runas"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = RuneConfig.TableRange - 2
	prompt.RequiresLineOfSight = false
	PromptGuard.connect(prompt, function(player)
		Net.fire(Keys.Remotes.OpenInscription.Name, player)
	end)
	prompt.Parent = anchor
end

-- Placeholder: mesa de madeira com pedra e tinteiro
function RuneService.createTable(cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "MesaDeInscricao"
	local top = Instance.new("Part")
	top.Name = "Tampo"
	top.Size = Vector3.new(6, 0.5, 3.5)
	top.CFrame = cframe * CFrame.new(0, 3, 0)
	top.Anchored = true
	top.Material = Enum.Material.Wood
	top.Color = Color3.fromRGB(105, 70, 45)
	top.Parent = model
	for _, x in { -2.5, 2.5 } do
		for _, z in { -1.3, 1.3 } do
			local leg = Instance.new("Part")
			leg.Size = Vector3.new(0.5, 2.75, 0.5)
			leg.CFrame = cframe * CFrame.new(x, 1.375, z)
			leg.Anchored = true
			leg.Material = Enum.Material.Wood
			leg.Color = Color3.fromRGB(80, 55, 35)
			leg.Parent = model
		end
	end
	local stone = Instance.new("Part")
	stone.Name = "PedraRunica"
	stone.Size = Vector3.new(1.6, 0.3, 2)
	stone.CFrame = cframe * CFrame.new(-0.8, 3.4, 0)
	stone.Anchored = true
	stone.Material = Enum.Material.Slate
	stone.Color = Color3.fromRGB(150, 150, 165)
	stone.Parent = model
	local ink = Instance.new("Part")
	ink.Name = "Tinteiro"
	ink.Shape = Enum.PartType.Cylinder
	ink.Size = Vector3.new(0.6, 0.5, 0.5)
	ink.CFrame = cframe * CFrame.new(1.6, 3.55, 0.5) * CFrame.Angles(0, 0, math.rad(90))
	ink.Anchored = true
	ink.Material = Enum.Material.Neon
	ink.Color = Color3.fromRGB(120, 80, 220)
	ink.Parent = model
	model.PrimaryPart = top
	CollectionService:AddTag(model, Keys.Tags.InscriptionTable)
	model.Parent = parent
	return model
end

function RuneService.Start()
	Net.handle(Keys.Remotes.CraftRune.Name, craft)
	Net.handle(Keys.Remotes.InscribeRune.Name, inscribe)
	for _, t in CollectionService:GetTagged(Keys.Tags.InscriptionTable) do
		setupTable(t)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.InscriptionTable):Connect(setupTable)
	DataService.onLoaded(function(player)
		publishSeen(player)
	end)
end

return RuneService
