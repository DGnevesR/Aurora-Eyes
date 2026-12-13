--!strict
-- InputController — liga teclas e botões da tela às ações. Só pede; nunca decide resultado.
--   C ............ abrir/fechar Atributos
--   Clique ....... combo (segurar = carregar ataque pesado)
--   Botão dir. ... bloquear (soltar a tempo do golpe = aparar)
--   Q ............ esquivar      Shift ... correr      Ctrl ... soltar/travar o mouse
--   1–8 .......... magias de combate (as que carregam: segurar e soltar)   9, 0 ... suporte   G ... Grimório
--   P ............ Configurações (códigos)   F ... voar (depois do código begod)   M ... Viagem
--   (com cajado, o clique vira o Disparo do Cajado)

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)

local UI = script.Parent.Parent.UI
local HUD = require(UI.HUD)
local AttributesMenu = require(UI.AttributesMenu)
local Grimoire = require(UI.Grimoire)
local InscriptionMenu = require(UI.InscriptionMenu)
local LoreReader = require(UI.LoreReader)
local SettingsMenu = require(UI.SettingsMenu)
local TravelMenu = require(UI.TravelMenu)
local TravelConfig = require(ReplicatedStorage.Configs.TravelConfig)
local Hotbar = require(UI.Hotbar)
local CombatController = require(script.Parent.CombatController)
local SpellController = require(script.Parent.SpellController)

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
	return AttributesMenu.isOpen() or Grimoire.isOpen() or InscriptionMenu.isOpen() or LoreReader.isOpen() or SettingsMenu.isOpen() or TravelMenu.isOpen()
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
	if kind == "Combat" then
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
		AttributesMenu.toggle()
	end
end
local function toggleGrimoire(down: boolean)
	if down then
		AttributesMenu.close()
		Grimoire.toggle()
	end
end

function InputController.Start()
	Hotbar.OnSlot = castSlot

	HUD.Actions.ToggleAttributes = toggleAttributes
	HUD.Actions.ToggleGrimoire = toggleGrimoire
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
	local keys = {
		Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
		Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine, Enum.KeyCode.Zero,
	}
	local nCombat = GameConfig.Hotbar.Combat
	for i, key in keys do
		if i > nCombat + GameConfig.Hotbar.Support then
			break
		end
		bind("Spell" .. i, true, function(down)
			if i <= nCombat and SpellController.isCharged(i) then
				-- magia que carrega: apertar começa a carga, soltar lança
				if down and not menuOpen() then
					SpellController.chargeStart(i)
				elseif not down then
					SpellController.chargeRelease(i)
				end
			elseif down then
				castSlot(if i <= nCombat then "Combat" else "Support", if i <= nCombat then i else i - nCombat)
			end
		end, key)
	end
	bind("Attack", false, attack, Enum.UserInputType.MouseButton1)
	bind("Block", false, block, Enum.UserInputType.MouseButton2)
	bind("Dodge", true, dodge, Enum.KeyCode.Q)
	bind("Sprint", false, sprint, Enum.KeyCode.LeftShift)
end

return InputController
