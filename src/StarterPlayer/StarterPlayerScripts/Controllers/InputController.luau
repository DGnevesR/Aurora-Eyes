--!strict
-- InputController — liga teclas e botões da tela às ações. Só pede; nunca decide resultado.
--   C ............ abrir/fechar Atributos
--   Clique ....... combo (segurar = carregar ataque pesado)
--   Botão dir. ... bloquear (soltar a tempo do golpe = aparar)
--   Q ............ esquivar      Shift ... correr      Ctrl ... soltar/travar o mouse
--   1–4 .......... magias de combate      5–6 ... magias de suporte      G ... Grimório
--   (com cajado, o clique vira o Disparo do Cajado)

local ContextActionService = game:GetService("ContextActionService")

local UI = script.Parent.Parent.UI
local HUD = require(UI.HUD)
local AttributesMenu = require(UI.AttributesMenu)
local Grimoire = require(UI.Grimoire)
local InscriptionMenu = require(UI.InscriptionMenu)
local LoreReader = require(UI.LoreReader)
local Hotbar = require(UI.Hotbar)
local CameraController = require(script.Parent.CameraController)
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
	return AttributesMenu.isOpen() or Grimoire.isOpen() or InscriptionMenu.isOpen() or LoreReader.isOpen()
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
	CameraController.addFreeCheck("Atributos", AttributesMenu.isOpen)
	CameraController.addFreeCheck("Grimorio", Grimoire.isOpen)
	CameraController.addFreeCheck("Mesa", InscriptionMenu.isOpen)
	CameraController.addFreeCheck("Tomo", LoreReader.isOpen)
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
	local keys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six }
	for i, key in keys do
		bind("Spell" .. i, true, function(down)
			if down then
				castSlot(if i <= 4 then "Combat" else "Support", if i <= 4 then i else i - 4)
			end
		end, key)
	end
	bind("Attack", false, attack, Enum.UserInputType.MouseButton1)
	bind("Block", false, block, Enum.UserInputType.MouseButton2)
	bind("Dodge", true, dodge, Enum.KeyCode.Q)
	bind("Sprint", false, sprint, Enum.KeyCode.LeftShift)
	bind("MouseLock", true, function(down)
		if down then
			CameraController.toggleUserLock()
		end
	end, Enum.KeyCode.LeftControl)
end

return InputController
