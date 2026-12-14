--!strict
-- KeybindConfig — teclas dos 5 slots da barra (arma, escudo, 2 magias de combate, 1 de suporte).
-- O jogador troca no menu de Configurações; o servidor valida (KeybindService) e salva em
-- data.Settings.Keybinds (ação → nome do Enum.KeyCode).

local KeybindConfig = {}

-- Ordem dos slots na barra (e no menu)
KeybindConfig.Actions = { "Weapon", "Shield", "Spell1", "Spell2", "Support1" }

KeybindConfig.Labels = {
	Weapon = "Arma",
	Shield = "Escudo",
	Spell1 = "Magia 1",
	Spell2 = "Magia 2",
	Support1 = "Magia de suporte",
}

KeybindConfig.Defaults = {
	Weapon = "One",
	Shield = "Two",
	Spell1 = "Three",
	Spell2 = "Four",
	Support1 = "Five",
}

-- Teclas que o jogador pode escolher (as de movimento e as dos menus ficam de fora; I = Inventário)
KeybindConfig.Allowed = {} :: { [string]: boolean }
for _, name in {
	"One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero",
	"R", "T", "Y", "U", "O", "H", "J", "K", "L", "Z", "X", "V", "B", "N",
	"F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8",
} do
	KeybindConfig.Allowed[name] = true
end

return KeybindConfig
