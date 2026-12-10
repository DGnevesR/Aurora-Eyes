--!strict
-- ItemConfig — definição dos itens (stats). O VISUAL fica em Shared/ItemVisuals: ele usa
-- ReplicatedStorage.Assets.Items[Id] (modelo do Blender) se existir; senão, o placeholder.
-- Inventário, armaduras, ferreiro e raridades completos entram na Fase 8.

local ItemConfig = {}

ItemConfig.Rarities = {
	Comum = Color3.fromRGB(220, 220, 220),
	Incomum = Color3.fromRGB(100, 220, 110),
	Raro = Color3.fromRGB(80, 150, 255),
	Epico = Color3.fromRGB(190, 100, 255),
	Lendario = Color3.fromRGB(255, 170, 40),
}

export type ItemDef = {
	DisplayName: string,
	Slot: "MainHand" | "OffHand",
	WeaponType: string?, -- chave de CombatConfig.WeaponTypes (só armas)
	BaseDamage: number?,
	Rarity: string,
	MagicPower: number?, -- Cajado: bônus de poder mágico (usado na Fase 3)
	ManaCostReduction: number?, -- Grimório: −custo de mana (Fase 3)
	PlaceholderColor: Color3,
}

ItemConfig.Items = {
	EspadaCurta = { DisplayName = "Espada Curta", Slot = "MainHand", WeaponType = "ShortSword", BaseDamage = 14, Rarity = "Comum", PlaceholderColor = Color3.fromRGB(190, 195, 205) },
	Espadao = { DisplayName = "Espadão", Slot = "MainHand", WeaponType = "Greatsword", BaseDamage = 22, Rarity = "Comum", PlaceholderColor = Color3.fromRGB(160, 165, 175) },
	Machado = { DisplayName = "Machado", Slot = "MainHand", WeaponType = "Axe", BaseDamage = 18, Rarity = "Comum", PlaceholderColor = Color3.fromRGB(150, 150, 150) },
	Adagas = { DisplayName = "Adagas", Slot = "MainHand", WeaponType = "Daggers", BaseDamage = 9, Rarity = "Comum", PlaceholderColor = Color3.fromRGB(210, 210, 220) },
	Arco = { DisplayName = "Arco", Slot = "MainHand", WeaponType = "Bow", BaseDamage = 13, Rarity = "Comum", PlaceholderColor = Color3.fromRGB(130, 90, 55) },
	Cajado = { DisplayName = "Cajado", Slot = "MainHand", WeaponType = "Staff", BaseDamage = 10, Rarity = "Comum", MagicPower = 0.1, PlaceholderColor = Color3.fromRGB(110, 80, 50) },
	Grimorio = { DisplayName = "Grimório", Slot = "OffHand", Rarity = "Comum", ManaCostReduction = 0.1, PlaceholderColor = Color3.fromRGB(90, 40, 60) },
} :: { [string]: ItemDef }

-- Dano base sem arma (punhos)
ItemConfig.UnarmedDamage = 10

return ItemConfig
