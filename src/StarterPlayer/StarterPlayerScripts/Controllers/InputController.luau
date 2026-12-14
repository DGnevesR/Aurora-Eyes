--!strict
-- InputController — liga teclas e botões da tela às ações. Só pede; nunca decide resultado.
--   C ............ abrir/fechar Atributos
--   Clique ....... combo (segurar = carregar ataque pesado)
--   Botão dir. ... bloquear (soltar a tempo do golpe = aparar)
--   Q ............ esquivar      Shift ... correr      Ctrl ... soltar/travar o mouse
--   Barra (teclas escolhidas nas Configurações; padrão 1–5): Arma e Escudo (empunhar/guardar),
--   Magia 1 e 2 (as que carregam: segurar e soltar), Magia de suporte   G ... Grimório
--   P ............ Configurações (códigos)   F ... voar (depois do código begod)   M ... Viagem
--   (com cajado, o clique vira o Disparo do Cajado)

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KeybindConfig = require(ReplicatedStorage.Configs.KeybindConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local UI = script.Parent.Parent.UI
local HUD = require(UI.HUD)
local AttributesMenu = require(UI.AttributesMenu)
local Grimoire = require(UI.Grimoire)
local InventoryMenu = require(UI.InventoryMenu)
local InscriptionMenu = require(UI.InscriptionMenu)
local LoreReader = require(UI.LoreReader)
local SettingsMenu = require(UI.SettingsMenu)
local TravelMenu = require(UI.TravelMenu)
local TravelConfig = require(ReplicatedStorage.Configs.TravelConfig)
local Hotbar = require(UI.Hotbar)
local CombatController = require(script.Parent.CombatController)
local SpellController = require(script.Parent.SpellController)
local Keybinds = require(script.Parent.Keybinds)

local InputController = {}

local function bind(name: string, sink: boolean, handler: (down: boolean) -> (), ...: Enum.KeyCode | Enum.UserInputType)
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin then
			handler(true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			handler(false)
		end
		return if sink then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end, false, ...)
end

local function menuOpen(): boolean
	return AttributesMenu.isOpen() or Grimoire.isOpen() or InventoryMenu.isOpen() or InscriptionMenu.isOpen() or LoreReader.isOpen() or SettingsMenu.isOpen() or TravelMenu.isOpen()
end

-- Combate só com os menus fechados
local function combat(fn: (down: boolean) -> ()): (down: boolean) -> ()
	return function(down)
		if not down or not menuOpen() then
			fn(down)
		end
	end
end

local attack = combat(function(down)
	if SpellController.hasStaff() then
		if down then
			SpellController.staffBolt() -- cajado: o clique é o Disparo do Cajado
		end
		return
	end
	if down then
		CombatController.attackPressed()
	else
		CombatController.attackReleased()
	end
end)

local function castSlot(kind: string, slot: number)
	if menuOpen() then
		return
	end
	if kind == "Weapon" or kind == "Shield" then
		-- empunhar/guardar: o servidor troca e replica MainHand/OffHand
		Remotes.event(Keys.Remotes.ToggleEquip.Name):FireServer(if kind == "Weapon" then "MainHand" else "OffHand")
	elseif kind == "Combat" then
		SpellController.castCombat(slot)
	else
		SpellController.castSupport(slot)
	end
end
local block = combat(CombatController.setBlocking)
local dodge = combat(function(down)
	if down then
		CombatController.dodge()
	end
end)
local sprint = combat(CombatController.setSprinting)
local function toggleAttributes(down: boolean)
	if down then
		Grimoire.close()
		InventoryMenu.close()
		AttributesMenu.toggle()
	end
end
local function toggleGrimoire(down: boolean)
	if down then
		AttributesMenu.close()
		InventoryMenu.close()
		Grimoire.toggle()
	end
end

function InputController.Start()
	Hotbar.OnSlot = castSlot

	HUD.Actions.ToggleAttributes = toggleAttributes
	HUD.Actions.ToggleGrimoire = toggleGrimoire
	local function toggleInventory(down: boolean)
		if down then
			AttributesMenu.close()
			Grimoire.close()
			InventoryMenu.toggle()
		end
	end
	HUD.Actions.ToggleInventory = toggleInventory
	HUD.Actions.Attack = attack
	HUD.Actions.Block = block
	HUD.Actions.Dodge = dodge
	HUD.Actions.Sprint = function(down)
		if down then
			sprint(not CombatController.isSprinting()) -- no celular, "Correr" liga/desliga
		end
	end

	bind("ToggleAttributes", true, toggleAttributes, Enum.KeyCode.C)
	bind("ToggleGrimoire", true, toggleGrimoire, Enum.KeyCode.G)
	-- a câmera padrão do Roblox usa I (zoom): o Inventário entra com prioridade maior
	ContextActionService:BindActionAtPriority("ToggleInventory", function(_, state)
		if state == Enum.UserInputState.Begin then
			toggleInventory(true)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.I)
	bind("ToggleTravel", true, function(down)
		if down then
			AttributesMenu.close()
			Grimoire.close()
			TravelMenu.toggle()
		end
	end, TravelConfig.Key)
	bind("ToggleSettings", true, function(down)
		if down then
			SettingsMenu.toggle()
		end
	end, Enum.KeyCode.P)
	-- 5 slots da barra, nas teclas que o jogador escolheu (religa quando ele troca)
	local function slotHandler(action: string): (down: boolean) -> ()
		local spell = tonumber(string.match(action, "^Spell(%d)$") or "")
		if spell then
			local i = spell :: number
			return function(down)
				if SpellController.isCharged(i) then
					-- magia que carrega: apertar começa a carga, soltar lança
					if down and not menuOpen() then
						SpellController.chargeStart(i)
					elseif not down then
						SpellController.chargeRelease(i)
					end
				elseif down then
					castSlot("Combat", i)
				end
			end
		end
		local support = tonumber(string.match(action, "^Support(%d)$") or "")
		return function(down)
			if down then
				if support then
					castSlot("Support", support)
				else
					castSlot(action, 1) -- "Weapon" / "Shield"
				end
			end
		end
	end
	local function bindSlots()
		for _, action in KeybindConfig.Actions do
			ContextActionService:UnbindAction("Slot_" .. action)
			bind("Slot_" .. action, true, slotHandler(action), Keybinds.get(action))
		end
	end
	bindSlots()
	Keybinds.Changed:Connect(bindSlots)
	bind("Attack", false, attack, Enum.UserInputType.MouseButton1)
	bind("Block", false, block, Enum.UserInputType.MouseButton2)
	bind("Dodge", true, dodge, Enum.KeyCode.Q)
	bind("Sprint", false, sprint, Enum.KeyCode.LeftShift)
end

return InputController
