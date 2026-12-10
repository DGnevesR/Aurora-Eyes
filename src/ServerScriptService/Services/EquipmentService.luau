--!strict
-- EquipmentService — arma principal e mão secundária equipadas (Fase 2: só armas e grimório).
-- Salva o ItemId em data.Equipment[Slot] e prende o visual (ItemVisuals) na mão do personagem
-- com um RigidConstraint entre o Attachment "Grip" do modelo e o RightGrip/LeftGripAttachment.
-- Inventário de verdade (posse de itens, armaduras, ferreiro) entra na Fase 8.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local CombatMath = require(ReplicatedStorage.Shared.CombatMath)
local ItemVisuals = require(ReplicatedStorage.Shared.ItemVisuals)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)

local EquipmentService = {}

local VISUAL_FOLDER = "EquippedItems"

local changedListeners: { (player: Player) -> () } = {}

function EquipmentService.onChanged(callback: (player: Player) -> ())
	table.insert(changedListeners, callback)
end

local function itemIn(player: Player, slot: string): string
	local data = DataService.get(player)
	local id = if data then data.Equipment[slot] else nil
	return if type(id) == "string" and ItemConfig.Items[id] then id else ""
end

-- Arma principal resolvida (punhos se nada equipado)
function EquipmentService.getWeapon(player: Player): CombatMath.Weapon
	return CombatMath.weapon(itemIn(player, "MainHand"))
end

local function attach(character: Model, folder: Folder, itemId: string, handName: string)
	local hand = character:FindFirstChild(handName)
	local handGrip = hand and hand:FindFirstChild(if handName == "RightHand" then "RightGripAttachment" else "LeftGripAttachment")
	if not handGrip or not handGrip:IsA("Attachment") then
		return
	end
	local model = ItemVisuals.build(itemId)
	local grip = ItemVisuals.findGrip(model)
	if not grip then
		model:Destroy()
		return
	end
	local rigid = Instance.new("RigidConstraint")
	rigid.Attachment0 = handGrip
	rigid.Attachment1 = grip
	rigid.Parent = model
	model:PivotTo((handGrip :: Attachment).WorldCFrame)
	model.Name = itemId .. "_" .. handName
	model.Parent = folder
end

-- Recria os visuais equipados no personagem atual
local function refreshVisuals(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild(VISUAL_FOLDER)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = VISUAL_FOLDER
	folder.Parent = character

	local main = itemIn(player, "MainHand")
	if main ~= "" then
		local def = ItemConfig.Items[main]
		local typeDef = if def.WeaponType then CombatConfig.WeaponTypes[def.WeaponType] else nil
		local hand = if typeDef then typeDef.Hand else "Right"
		if hand == "Left" then
			attach(character, folder, main, "LeftHand")
		else
			attach(character, folder, main, "RightHand")
			if hand == "Both" then
				attach(character, folder, main, "LeftHand")
			end
		end
	end
	local off = itemIn(player, "OffHand")
	if off ~= "" and CombatMath.weapon(main).Type.Hand == "Right" then -- punhos também deixam a mão esquerda livre
		attach(character, folder, off, "LeftHand")
	end

	player:SetAttribute(Keys.Attr.MainHand, main)
	player:SetAttribute(Keys.Attr.OffHand, off)
end

-- Equipa (ou tira, com itemId = "") o item no slot dele
function EquipmentService.equip(player: Player, itemId: string, slot: string?): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if itemId == "" then
		if slot ~= "MainHand" and slot ~= "OffHand" then
			return false
		end
		data.Equipment[slot] = nil
	else
		local def = ItemConfig.Items[itemId]
		if not def then
			return false
		end
		data.Equipment[def.Slot] = itemId
	end
	refreshVisuals(player)
	for _, callback in changedListeners do
		task.spawn(callback, player)
	end
	local def = ItemConfig.Items[itemId]
	Net.fire(Keys.Remotes.Notify.Name, player, if def then `Equipado: {def.DisplayName}` else "Desequipado", "info")
	return true
end

-- Suporte de armas (teste até a Fase 8): Part com a tag "WeaponRack" e o atributo ItemId
-- ("" = desequipar a arma). Ganha um prompt "Equipar".
local function setupRack(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	local itemId = inst:GetAttribute("ItemId")
	if type(itemId) ~= "string" then
		return
	end
	local def = ItemConfig.Items[itemId]
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if itemId == "" then "Desequipar" else "Equipar"
	prompt.ObjectText = if def then def.DisplayName else "Mãos livres"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = inst
	prompt.Triggered:Connect(function(player)
		EquipmentService.equip(player, itemId, "MainHand")
	end)

	-- mostra o item em cima do suporte
	if def then
		local model = ItemVisuals.build(itemId)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		model:PivotTo(inst.CFrame * CFrame.new(0, inst.Size.Y / 2 + 1.6, 0) * CFrame.Angles(0, 0, math.rad(20)))
		model.Parent = inst
	end
end

-- Cria um suporte simples (usado pelo SandboxService)
function EquipmentService.createRack(itemId: string, cframe: CFrame, parent: Instance): Part
	local stand = Instance.new("Part")
	stand.Name = "Suporte_" .. (if itemId == "" then "Vazio" else itemId)
	stand.Size = Vector3.new(2, 1.2, 2)
	stand.CFrame = cframe * CFrame.new(0, 0.6, 0)
	stand.Anchored = true
	stand.Material = Enum.Material.Wood
	stand.Color = Color3.fromRGB(80, 58, 40)
	stand:SetAttribute("ItemId", itemId)
	CollectionService:AddTag(stand, Keys.Tags.WeaponRack)
	stand.Parent = parent
	return stand
end

function EquipmentService.Start()
	for _, inst in CollectionService:GetTagged(Keys.Tags.WeaponRack) do
		setupRack(inst)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.WeaponRack):Connect(setupRack)

	DataService.onLoaded(function(player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("RightHand", 10)
			character:WaitForChild("LeftHand", 10)
			refreshVisuals(player)
		end)
		if player.Character then
			refreshVisuals(player)
		end
	end)
end

return EquipmentService
