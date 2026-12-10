--!strict
-- AltarService — Altares de Meditação (o "bonfire" do jogo): restauram Vida/Mana/Stamina,
-- salvam o ponto de retorno e liberam o gasto de XP na tela de atributos.
-- Qualquer Model/BasePart com a tag "MeditationAltar" vira Altar; o nome exibido vem do
-- atributo "AltarName" (ou do Name). createAltar() monta um placeholder simples.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local StatsService = require(ServerScriptService.Services.StatsService)

local AltarService = {}

local altars: { [string]: BasePart } = {} -- nome → peça principal (onde fica o prompt)

local function altarName(inst: Instance): string
	local attr = inst:GetAttribute("AltarName")
	return if type(attr) == "string" and attr ~= "" then attr else inst.Name
end

local function rootPart(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function characterRoot(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function isNear(player: Player, part: BasePart): boolean
	local root = characterRoot(player)
	return root ~= nil and (root.Position - part.Position).Magnitude <= GameConfig.Altar.UseRange
end

-- O jogador está meditando num Altar e ainda perto dele?
function AltarService.isAtAltar(player: Player): boolean
	local name = player:GetAttribute(Keys.Attr.AtAltar)
	if type(name) ~= "string" or name == "" then
		return false
	end
	local part = altars[name]
	return part ~= nil and isNear(player, part)
end

local function meditate(player: Player, name: string, part: BasePart)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid or humanoid.Health <= 0 or not isNear(player, part) then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	data.LastAltar = name
	StatsService.restoreAll(player)
	player:SetAttribute(Keys.Attr.AtAltar, name)
	Net.fire(Keys.Remotes.AltarOpened.Name, player, name)
end

local function setup(inst: Instance)
	local part = rootPart(inst)
	if not part then
		warn(`[AltarService] {inst:GetFullName()} não tem peça para o prompt`)
		return
	end
	local name = altarName(inst)
	if altars[name] and altars[name] ~= part then
		warn(`[AltarService] nome de Altar repetido: {name}`)
	end
	altars[name] = part

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MeditarPrompt"
	prompt.ActionText = "Meditar"
	prompt.ObjectText = name
	prompt.KeyboardKeyCode = GameConfig.Altar.PromptKey
	prompt.MaxActivationDistance = GameConfig.Altar.UseRange
	prompt.HoldDuration = 0.4
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		meditate(player, name, part)
	end)

	inst.Destroying:Connect(function()
		if altars[name] == part then
			altars[name] = nil
		end
	end)
end

-- Cria um Altar placeholder (pedra + cristal de aurora) no CFrame dado
function AltarService.createAltar(name: string, cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Altar_" .. (name:gsub("%W", ""))
	model:SetAttribute("AltarName", name)

	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(6, 1.2, 6)
	base.CFrame = cframe * CFrame.new(0, 0.6, 0)
	base.Anchored = true
	base.Material = Enum.Material.Slate
	base.Color = Color3.fromRGB(70, 68, 80)
	base.Parent = model

	local pillar = Instance.new("Part")
	pillar.Name = "Pilar"
	pillar.Size = Vector3.new(1.6, 3.2, 1.6)
	pillar.CFrame = cframe * CFrame.new(0, 2.8, 0)
	pillar.Anchored = true
	pillar.Material = Enum.Material.Slate
	pillar.Color = Color3.fromRGB(90, 88, 100)
	pillar.Parent = model

	local crystal = Instance.new("Part")
	crystal.Name = "Cristal"
	crystal.Shape = Enum.PartType.Ball
	crystal.Size = Vector3.new(1.6, 1.6, 1.6)
	crystal.CFrame = cframe * CFrame.new(0, 5.2, 0)
	crystal.Anchored = true
	crystal.CanCollide = false
	crystal.Material = Enum.Material.Neon
	crystal.Color = Color3.fromRGB(110, 230, 200)
	crystal.Parent = model

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(120, 220, 255)
	light.Range = 14
	light.Brightness = 1.5
	light.Parent = crystal

	model.PrimaryPart = pillar
	CollectionService:AddTag(model, Keys.Tags.MeditationAltar)
	model.Parent = parent
	return model
end

-- Ao renascer, volta para o último Altar usado
local function onCharacterAdded(player: Player, character: Model)
	local data = DataService.get(player)
	if not data or data.LastAltar == "" then
		return
	end
	local part = altars[data.LastAltar]
	if not part then
		return
	end
	character:WaitForChild("HumanoidRootPart", 10)
	task.defer(function()
		if character.Parent then
			character:PivotTo(CFrame.new(part.Position + part.CFrame.LookVector * 5 + Vector3.new(0, 4, 0)))
		end
	end)
end

function AltarService.Start()
	for _, inst in CollectionService:GetTagged(Keys.Tags.MeditationAltar) do
		setup(inst)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.MeditationAltar):Connect(setup)

	StatsService.setSpendGate(function(player)
		return GameConfig.Flags.SpendXPAnywhere or AltarService.isAtAltar(player)
	end)

	DataService.onLoaded(function(player)
		player:SetAttribute(Keys.Attr.AtAltar, "")
		player.CharacterAdded:Connect(function(character)
			player:SetAttribute(Keys.Attr.AtAltar, "")
			onCharacterAdded(player, character)
		end)
	end)

	-- Sai do "modo Altar" quando o jogador se afasta
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local name = player:GetAttribute(Keys.Attr.AtAltar)
				if type(name) == "string" and name ~= "" and not AltarService.isAtAltar(player) then
					player:SetAttribute(Keys.Attr.AtAltar, "")
				end
			end
		end
	end)
end

return AltarService
