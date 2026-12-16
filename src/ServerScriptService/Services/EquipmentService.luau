--!strict
-- EquipmentService — arma principal e mão secundária equipadas (Fase 2: só armas e grimório).
-- Salva o ItemId em data.Equipment[Slot] e prende o visual (ItemVisuals) na mão do personagem
-- com um RigidConstraint entre o Attachment "Grip" do modelo e o RightGrip/LeftGripAttachment.
-- Inventário de verdade (posse de itens, armaduras, ferreiro) entra na Fase 8.
-- Barra (14/12/2026): as teclas de Arma/Escudo pedem ToggleEquip → o item vai para as costas
-- (guardado: arma vira punhos, escudo não bloqueia) ou volta para a mão. Guardado não é salvo.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local CombatMath = require(ReplicatedStorage.Shared.CombatMath)
local ItemVisuals = require(ReplicatedStorage.Shared.ItemVisuals)
local Keys = require(ReplicatedStorage.Shared.Keys)
local RigUtil = require(ReplicatedStorage.Shared.RigUtil)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)

local EquipmentService = {}

local VISUAL_FOLDER = "EquippedItems"

local changedListeners: { (player: Player) -> () } = {}
-- slots guardados nas costas, por jogador (só na sessão)
local sheathed: { [Player]: { [string]: boolean } } = {}

function EquipmentService.onChanged(callback: (player: Player) -> ())
	table.insert(changedListeners, callback)
end

local SLOTS: { [string]: boolean } = {}
for _, slot in ItemConfig.SlotOrder do
	SLOTS[slot] = true
end

local function itemIn(player: Player, slot: string): string
	local data = DataService.get(player)
	local id = if data then data.Equipment[slot] else nil
	local def = if type(id) == "string" then ItemConfig.Items[id] else nil
	return if def and def.Slot == slot then id :: string else ""
end

-- Arsenal (armas e armaduras do jogador)
local function arsenalOf(player: Player): { [string]: number }?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	if type(data.Arsenal) ~= "table" then
		data.Arsenal = {}
	end
	return data.Arsenal
end

function EquipmentService.owns(player: Player, itemId: string): boolean
	local arsenal = arsenalOf(player)
	return arsenal ~= nil and (arsenal[itemId] or 0) > 0
end

-- Armadura total = soma de Defense das peças equipadas
local function defenseOf(player: Player): number
	local total = 0
	for _, slot in ItemConfig.SlotOrder do
		local id = itemIn(player, slot)
		local def = if id ~= "" then ItemConfig.Items[id] else nil
		total += if def and def.Defense then def.Defense else 0
	end
	return total
end

-- Multiplicador do dano físico recebido pela armadura
function EquipmentService.armorMult(player: Player): number
	return ItemConfig.ArmorK / (ItemConfig.ArmorK + defenseOf(player))
end

-- Replica Arsenal, Equipment (slot → item), Armadura e Coroas para a tela de Inventário
local function publishInventory(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local equipped = {}
	for _, slot in ItemConfig.SlotOrder do
		local id = itemIn(player, slot)
		if id ~= "" then
			equipped[slot] = id
		end
	end
	player:SetAttribute(Keys.Attr.Arsenal, HttpService:JSONEncode(arsenalOf(player) or {}))
	player:SetAttribute(Keys.Attr.Equipment, HttpService:JSONEncode(equipped))
	player:SetAttribute(Keys.Attr.Defense, defenseOf(player))
	player:SetAttribute(Keys.Attr.Coroas, data.Coroas)
end

-- Dá um item de equipamento ao jogador (suportes, baús, ferreiro, códigos)
function EquipmentService.give(player: Player, itemId: string, amount: number?): boolean
	local arsenal = arsenalOf(player)
	if not arsenal or not ItemConfig.Items[itemId] then
		return false
	end
	arsenal[itemId] = (arsenal[itemId] or 0) + math.max(1, math.floor(amount or 1))
	publishInventory(player)
	return true
end

local function isSheathed(player: Player, slot: string): boolean
	local s = sheathed[player]
	return s ~= nil and s[slot] == true
end

-- Item na mão ("" se nada equipado ou guardado nas costas)
local function heldIn(player: Player, slot: string): string
	return if isSheathed(player, slot) then "" else itemIn(player, slot)
end

-- Arma principal resolvida (punhos se nada equipado ou guardada)
function EquipmentService.getWeapon(player: Player): CombatMath.Weapon
	return CombatMath.weapon(heldIn(player, "MainHand"))
end

-- Escudo na mão esquerda (nil se não tem, se está guardado ou se a arma ocupa as duas mãos)
function EquipmentService.getShield(player: Player): ItemConfig.ItemDef?
	local off = heldIn(player, "OffHand")
	local def = if off ~= "" then ItemConfig.Items[off] else nil
	if not def or not def.ShieldBlock then
		return nil
	end
	return if CombatMath.weapon(heldIn(player, "MainHand")).Type.Hand == "Right" then def else nil
end

local function attach(character: Model, folder: Folder, itemId: string, handName: string)
	local handGrip = RigUtil.gripAttachment(character, if handName == "RightHand" then "Right" else "Left") -- R6 ou R15
	if not handGrip then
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

-- Item guardado: preso nas costas (arma na diagonal, escudo deitado nas costas)
local function attachBack(character: Model, folder: Folder, itemId: string, slot: string)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local model = ItemVisuals.build(itemId)
	local handle = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not handle then
		model:Destroy()
		return
	end
	local offset = if slot == "OffHand"
		then CFrame.new(0, -0.3, 0.2) * CFrame.Angles(0, math.rad(180), 0)
		else CFrame.new(0.35, -0.6, 0.62) * CFrame.Angles(0, 0, math.rad(35))
	model:PivotTo(torso.CFrame * offset)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = handle
	weld.Parent = model
	model.Name = itemId .. "_Costas"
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

	local main = heldIn(player, "MainHand")
	local mainEquipped = itemIn(player, "MainHand")
	if main == "" and mainEquipped ~= "" then
		attachBack(character, folder, mainEquipped, "MainHand")
	end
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
	local off = heldIn(player, "OffHand")
	local offEquipped = itemIn(player, "OffHand")
	local leftFree = CombatMath.weapon(main).Type.Hand == "Right" -- punhos também deixam a mão esquerda livre
	if off ~= "" and leftFree then
		attach(character, folder, off, "LeftHand")
	elseif offEquipped ~= "" then
		attachBack(character, folder, offEquipped, "OffHand") -- guardado, ou a arma ocupa as duas mãos
		if not leftFree then
			off = ""
		end
	end

	player:SetAttribute(Keys.Attr.MainHand, main)
	player:SetAttribute(Keys.Attr.OffHand, off)
	player:SetAttribute(Keys.Attr.EquippedMain, mainEquipped)
	player:SetAttribute(Keys.Attr.EquippedOff, offEquipped)
	publishInventory(player)
end

-- Equipa (ou tira, com itemId = "") o item no slot dele. Só equipa o que o jogador tem no Arsenal.
function EquipmentService.equip(player: Player, itemId: string, slot: string?): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if itemId == "" then
		if type(slot) ~= "string" or not SLOTS[slot] then
			return false
		end
		data.Equipment[slot] = nil
	else
		local def = ItemConfig.Items[itemId]
		if not def or not SLOTS[def.Slot] or not EquipmentService.owns(player, itemId) then
			return false
		end
		data.Equipment[def.Slot] = itemId
		if sheathed[player] then
			sheathed[player][def.Slot] = nil -- item novo já vem na mão
		end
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
		-- suporte de teste: dá a arma (se ainda não tem) e equipa
		if itemId ~= "" and not EquipmentService.owns(player, itemId) then
			EquipmentService.give(player, itemId)
		end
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

-- Baú de teste: dá uma peça de cada armadura/acessório que o jogador ainda não tem
function EquipmentService.createArmorChest(cframe: CFrame, parent: Instance): Part
	local chest = Instance.new("Part")
	chest.Name = "BauArmaduras"
	chest.Size = Vector3.new(3, 2, 2)
	chest.Anchored = true
	chest.Material = Enum.Material.WoodPlanks
	chest.Color = Color3.fromRGB(110, 70, 40)
	chest.CFrame = cframe * CFrame.new(0, 1, 0)
	chest.Parent = parent
	local lid = Instance.new("Part")
	lid.Name = "Tampa"
	lid.Size = Vector3.new(3.1, 0.5, 2.1)
	lid.Anchored = true
	lid.Material = Enum.Material.Metal
	lid.Color = Color3.fromRGB(90, 84, 70)
	lid.CFrame = chest.CFrame * CFrame.new(0, 1.2, 0)
	lid.Parent = chest
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pegar armaduras"
	prompt.ObjectText = "Baú de teste"
	prompt.HoldDuration = 0.3
	prompt.RequiresLineOfSight = false
	prompt.Parent = chest
	prompt.Triggered:Connect(function(player)
		for itemId, def in ItemConfig.Items do
			if def.Defense and not EquipmentService.owns(player, itemId) then
				EquipmentService.give(player, itemId)
			end
		end
	end)
	return chest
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

-- Tecla da barra: guarda nas costas ou volta a empunhar o item do slot
function EquipmentService.toggle(player: Player, slot: string): boolean
	if slot ~= "MainHand" and slot ~= "OffHand" then
		return false
	end
	if itemIn(player, slot) == "" then
		Net.fire(Keys.Remotes.Notify.Name, player, if slot == "MainHand" then "Nenhuma arma equipada." else "Nenhum escudo equipado.", "warn")
		return false
	end
	local s = sheathed[player] or {}
	sheathed[player] = s
	s[slot] = not s[slot] or nil
	refreshVisuals(player)
	for _, callback in changedListeners do
		task.spawn(callback, player)
	end
	return true
end

function EquipmentService.Start()
	task.spawn(ItemVisuals.preload) -- carrega as malhas dos armamentos em paralelo
	Net.on(Keys.Remotes.EquipItem.Name, function(player, itemId, slot)
		if not Net.Validate.string(itemId, 40) then
			return
		end
		if itemId == "" then
			if Net.Validate.string(slot, 20) then
				EquipmentService.equip(player, "", slot)
			end
		elseif EquipmentService.owns(player, itemId) then
			EquipmentService.equip(player, itemId)
		end
	end)
	Net.on(Keys.Remotes.ToggleEquip.Name, function(player, slot)
		if type(slot) == "string" then
			EquipmentService.toggle(player, slot)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		sheathed[player] = nil
	end)
	for _, inst in CollectionService:GetTagged(Keys.Tags.WeaponRack) do
		setupRack(inst)
	end
	CollectionService:GetInstanceAddedSignal(Keys.Tags.WeaponRack):Connect(setupRack)

	DataService.onLoaded(function(player, data)
		-- saves antigos: o que já estava equipado passa a ser do jogador
		local arsenal = arsenalOf(player) :: { [string]: number }
		for _, id in data.Equipment do
			if type(id) == "string" and ItemConfig.Items[id] and not arsenal[id] then
				arsenal[id] = 1
			end
		end
		publishInventory(player)
		player.CharacterAdded:Connect(function(character)
			RigUtil.waitHand(character, "Right", 10)
			RigUtil.waitHand(character, "Left", 10)
			refreshVisuals(player)
		end)
		if player.Character then
			refreshVisuals(player)
		end
	end)
end

return EquipmentService
