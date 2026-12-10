--!strict
-- TrialService — Provação do Elemento nos Santuários Elementais (seção 5.2).
-- Com a maestria cheia, o jogador ativa o santuário: aparecem cristais (só dele) em volta e ele
-- precisa acertar todos com magias DAQUELE elemento antes do tempo acabar. Venceu → sobe o rank.
-- (Prova de precisão contra alvos; enigma e corrida contra o tempo ficam para as regiões, Fase 5.)
--
-- Santuário = Model/BasePart com a tag "ElementalShrine" e atributo Element ("" = qualquer
-- elemento que esteja pronto). createShrine() monta um placeholder.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Net = require(ServerScriptService.Services.Net)
local SpellResolver = require(ServerScriptService.Services.SpellResolver)
local SpellService = require(ServerScriptService.Services.SpellService)

local A = Keys.Attr
local TRIAL = ElementConfig.Trial

type Trial = { element: string, crystals: { [BasePart]: boolean }, left: number, token: number }

local TrialService = {}

local active: { [Player]: Trial } = {}
local lastTry: { [Player]: number } = {}
local tokens = 0
local folder: Folder

local function notify(player: Player, text: string, kind: string)
	Net.fire(Keys.Remotes.Notify.Name, player, text, kind)
end

local function finish(player: Player, success: boolean)
	local trial = active[player]
	if not trial then
		return
	end
	active[player] = nil
	for crystal in trial.crystals do
		crystal:Destroy()
	end
	player:SetAttribute(A.TrialEndsAt, 0)
	player:SetAttribute(A.TrialLeft, 0)
	player:SetAttribute(A.TrialElement, "")
	if success then
		SpellService.rankUp(player, trial.element)
	end
end

local function shrinePosition(shrine: Instance): Vector3
	if shrine:IsA("Model") then
		return shrine:GetPivot().Position
	elseif shrine:IsA("BasePart") then
		return shrine.Position
	end
	return Vector3.zero
end

-- Qual elemento a Provação vai testar? (o do santuário, ou o primeiro com maestria cheia)
local function pickElement(player: Player, shrine: Instance): string?
	local fixed = shrine:GetAttribute("Element")
	if type(fixed) == "string" and fixed ~= "" then
		local ready, mastery, cap = SpellService.trialReady(player, fixed)
		if not ready then
			notify(player, if cap then `Maestria de {fixed}: {math.floor(mastery)}/{cap}` else `{fixed} já está no rank máximo.`, "bad")
			return nil
		end
		return fixed
	end
	for _, element in ElementConfig.Order do
		if SpellService.trialReady(player, element) then
			return element
		end
	end
	notify(player, "Nenhum elemento pronto: acerte magias para encher a maestria.", "bad")
	return nil
end

local function spawnCrystals(player: Player, center: Vector3, element: string): { [BasePart]: boolean }
	local crystals = {}
	local color = ElementConfig.Elements[element].Color
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	for i = 1, TRIAL.Targets do
		local angle = (i / TRIAL.Targets) * math.pi * 2 + math.random() * 0.6
		local dist = TRIAL.MinDistance + math.random() * (TRIAL.MaxDistance - TRIAL.MinDistance)
		local flat = center + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		local ground = workspace:Raycast(flat + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
		local baseY = if ground then ground.Position.Y else center.Y
		local height = TRIAL.Height[1] + math.random() * (TRIAL.Height[2] - TRIAL.Height[1])
		local crystal = Instance.new("Part")
		crystal.Name = "CristalDaProvacao"
		crystal.Size = Vector3.new(1.6, 3, 1.6)
		crystal.CFrame = CFrame.new(flat.X, baseY + height, flat.Z) * CFrame.Angles(0, angle, math.rad(15))
		crystal.Anchored = true
		crystal.CanCollide = false
		crystal.CanTouch = false
		crystal.Material = Enum.Material.Neon
		crystal.Color = color
		crystal:SetAttribute("OwnerUserId", player.UserId)
		crystal:SetAttribute("Element", element)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 10
		light.Parent = crystal
		CollectionService:AddTag(crystal, Keys.Tags.TrialTarget)
		crystal.Parent = folder
		crystals[crystal] = true
	end
	return crystals
end

local function start(player: Player, shrine: Instance)
	if active[player] then
		return notify(player, "Você já está numa Provação.", "bad")
	end
	if os.clock() - (lastTry[player] or -math.huge) < TRIAL.Cooldown then
		return
	end
	local element = pickElement(player, shrine)
	if not element then
		return
	end
	lastTry[player] = os.clock()
	tokens += 1
	local token = tokens
	local trial: Trial = { element = element, crystals = spawnCrystals(player, shrinePosition(shrine), element), left = TRIAL.Targets, token = token }
	active[player] = trial
	player:SetAttribute(A.TrialElement, element)
	player:SetAttribute(A.TrialLeft, trial.left)
	player:SetAttribute(A.TrialEndsAt, workspace:GetServerTimeNow() + TRIAL.TimeLimit)
	notify(player, `Provação de {element}: acerte os {TRIAL.Targets} cristais com magias de {element}!`, "info")
	task.delay(TRIAL.TimeLimit, function()
		local current = active[player]
		if current and current.token == token then
			finish(player, false)
			notify(player, "O tempo acabou. A Provação falhou — tente de novo.", "bad")
		end
	end)
end

-- Chamado pelo SpellResolver quando uma magia acerta um cristal da Provação
local function onCrystalHit(player: Player, element: string, crystal: BasePart)
	local trial = active[player]
	if not trial or not trial.crystals[crystal] then
		return
	end
	if element ~= trial.element then
		return notify(player, `Só magias de {trial.element} contam nesta Provação.`, "bad")
	end
	trial.crystals[crystal] = nil
	crystal:Destroy()
	trial.left -= 1
	player:SetAttribute(A.TrialLeft, trial.left)
	if trial.left <= 0 then
		finish(player, true)
	end
end

local function setupShrine(shrine: Instance)
	local anchor: Instance? = if shrine:IsA("Model") then (shrine.PrimaryPart or shrine:FindFirstChildWhichIsA("BasePart")) else shrine
	if not anchor or anchor:FindFirstChildOfClass("ProximityPrompt") then
		return
	end
	local fixed = shrine:GetAttribute("Element")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = if type(fixed) == "string" and fixed ~= "" then `Santuário de {fixed}` else "Santuário Elemental"
	prompt.ActionText = "Provação"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = TRIAL.PromptRange
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		start(player, shrine)
	end)
	prompt.Parent = anchor
end

-- Placeholder: base de pedra + anel de 9 pedras com as cores dos elementos
function TrialService.createShrine(name: string, cframe: CFrame, parent: Instance, element: string?): Model
	local model = Instance.new("Model")
	model.Name = "Santuario_" .. (name:gsub("%W", ""))
	model:SetAttribute("Element", element or "")
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(1, 9, 9)
	base.CFrame = cframe * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90))
	base.Anchored = true
	base.Material = Enum.Material.Slate
	base.Color = Color3.fromRGB(60, 58, 72)
	base.Parent = model
	for i, el in ElementConfig.Order do
		local angle = (i / #ElementConfig.Order) * math.pi * 2
		local stone = Instance.new("Part")
		stone.Name = el
		stone.Size = Vector3.new(0.8, 2.2, 0.8)
		stone.CFrame = cframe * CFrame.new(math.cos(angle) * 3.4, 2, math.sin(angle) * 3.4)
		stone.Anchored = true
		stone.CanCollide = false
		stone.CanQuery = false -- decoração: magias atravessam (o jogador mira de dentro do anel)
		stone.Material = Enum.Material.Neon
		stone.Color = ElementConfig.Elements[el].Color
		stone.Parent = model
	end
	model.PrimaryPart = base
	CollectionService:AddTag(model, Keys.Tags.ElementalShrine)
	model.Parent = parent
	return model
end

function TrialService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Provacoes"
	folder.Parent = workspace
	SpellResolver.setTrialHook(onCrystalHit)

	for _, shrine in CollectionService:GetTagged(Keys.Tags.ElementalShrine) do
		setupShrine(shrine)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.ElementalShrine):Connect(setupShrine)

	local function onCharacter(player: Player)
		player.CharacterRemoving:Connect(function()
			finish(player, false)
		end)
	end
	for _, player in Players:GetPlayers() do
		onCharacter(player)
	end
	Players.PlayerAdded:Connect(onCharacter)
	Players.PlayerRemoving:Connect(function(player)
		finish(player, false)
		lastTry[player] = nil
	end)
end

return TrialService
