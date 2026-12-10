--!strict
-- BloodMoonService — o que acontece na Lua de Sangue (workspace.BloodMoon = true):
--   • Runas de Sangue nascem nos marcadores "BloodRuneSpot" (cada jogador coleta cada uma 1×/noite)
--   • os olhos de todos os jogadores brilham (vermelho)
-- O céu/névoa vermelhos e a aurora vermelha ficam no cliente (AmbienceController).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Net = require(ServerScriptService.Services.Net)
local PromptGuard = require(ServerScriptService.Services.PromptGuard)

local BloodMoonService = {}

local EYE_COLOR = Color3.fromRGB(255, 40, 60)
local runesFolder: Folder? = nil
local collected: { [Instance]: { [number]: boolean } } = {}

local function active(): boolean
	return workspace:GetAttribute("BloodMoon") == true
end

---------------------------------------------------------------------------
-- Olhos
---------------------------------------------------------------------------
local function setEyes(character: Model, on: boolean)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local existing = head:FindFirstChild("OlhosDeAurora")
	if not on then
		if existing then
			existing:Destroy()
		end
		return
	end
	if existing then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "OlhosDeAurora"
	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name = "Olho"
		eye.Size = Vector3.new(0.18, 0.1, 0.05)
		eye.Material = Enum.Material.Neon
		eye.Color = EYE_COLOR
		eye.CanCollide = false
		eye.CanQuery = false
		eye.CanTouch = false
		eye.Massless = true
		eye.CastShadow = false
		eye.CFrame = head.CFrame * CFrame.new(side * 0.17, 0.12, -head.Size.Z / 2 - 0.01)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = eye
		weld.Parent = eye
		eye.Parent = folder
	end
	local light = Instance.new("PointLight")
	light.Color = EYE_COLOR
	light.Range = 5
	light.Brightness = 1.5
	light.Parent = head
	light.Name = "BrilhoDosOlhos"
	folder.Destroying:Connect(function()
		light:Destroy()
	end)
	folder.Parent = head
end

local function refreshEyes()
	for _, player in Players:GetPlayers() do
		if player.Character then
			setEyes(player.Character, active())
		end
	end
end

---------------------------------------------------------------------------
-- Runas de Sangue
---------------------------------------------------------------------------
local function collect(player: Player, rune: BasePart)
	if not active() or not rune.Parent then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - rune.Position).Magnitude > 12 then
		return
	end
	local who = collected[rune]
	if not who or who[player.UserId] then
		Net.fire(Keys.Remotes.Notify.Name, player, "Você já pegou esta Runa de Sangue.", "info")
		return
	end
	who[player.UserId] = true
	InventoryService.add(player, "RunaDeSangue", WorldConfig.BloodMoon.RunesPerSpot)
	Net.fire(Keys.Remotes.Notify.Name, player, "+1 Runa de Sangue", "good")
end

local function spawnRunes()
	if runesFolder then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "RunasDeSangue"
	for _, spot in CollectionService:GetTagged(Keys.Tags.BloodRuneSpot) do
		if spot:IsA("BasePart") then
			local rune = Instance.new("Part")
			rune.Name = "RunaDeSangue"
			rune.Size = Vector3.new(0.8, 1.4, 0.3)
			rune.CFrame = spot.CFrame * CFrame.new(0, 2.5, 0)
			rune.Anchored = true
			rune.CanCollide = false
			rune.Material = Enum.Material.Neon
			rune.Color = EYE_COLOR
			local light = Instance.new("PointLight")
			light.Color = EYE_COLOR
			light.Range = 14
			light.Parent = rune
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Coletar"
			prompt.ObjectText = "Runa de Sangue"
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			PromptGuard.connect(prompt, function(player)
				collect(player, rune)
			end)
			prompt.Parent = rune
			collected[rune] = {}
			CollectionService:AddTag(rune, Keys.Tags.BloodRune)
			rune.Parent = folder
		end
	end
	folder.Parent = workspace
	runesFolder = folder
end

local function clearRunes()
	if runesFolder then
		runesFolder:Destroy()
		runesFolder = nil
	end
	table.clear(collected)
end

local function onChanged()
	if active() then
		spawnRunes()
	else
		clearRunes()
	end
	refreshEyes()
end

function BloodMoonService.Start()
	workspace:GetAttributeChangedSignal("BloodMoon"):Connect(onChanged)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 5)
			setEyes(character, active())
		end)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	onChanged()
end

return BloodMoonService
