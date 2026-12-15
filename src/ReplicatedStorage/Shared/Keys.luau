--!strict
-- Keys — nomes compartilhados entre servidor e cliente: remotes, atributos replicados e tags.
-- Evita strings soltas espalhadas pelo código.

local Keys = {}

Keys.RemotesFolder = "Remotes"

-- Remotes (o servidor cria todos em ReplicatedStorage.Remotes)
Keys.Remotes = {
	-- cliente → servidor (RemoteFunction): { [atributo] = quantidade } → (ok, mensagem)
	RequestSpendPoints = { Name = "RequestSpendPoints", Kind = "RemoteFunction" },
	-- cliente → servidor: ação de combate (ação, ...args) — ver CombatService
	CombatAction = { Name = "CombatAction", Kind = "RemoteEvent" },
	-- servidor → todos: efeito/animação de combate (player, ação, ...args) — ver CharacterAnimator
	CombatFx = { Name = "CombatFx", Kind = "RemoteEvent" },
	-- cliente → servidor: +XP (só no Studio)
	DevGiveXP = { Name = "DevGiveXP", Kind = "RemoteEvent" },
	-- servidor → cliente: abrir o menu de atributos no Altar (altarName)
	AltarOpened = { Name = "AltarOpened", Kind = "RemoteEvent" },
	-- servidor → cliente: número de dano flutuante (posição, valor, tipo de dano, crítico, papel "dealt"/"taken", pesado)
	DamageNumber = { Name = "DamageNumber", Kind = "RemoteEvent" },
	-- cliente → servidor: lançar magia (tipo "Combat"/"Support"/"Staff", slot, ponto mirado)
	CastSpell = { Name = "CastSpell", Kind = "RemoteEvent" },
	-- servidor → todos: efeito de magia (conjurador, tipo, dados) — ver SpellController
	SpellFx = { Name = "SpellFx", Kind = "RemoteEvent" },
	-- cliente → servidor: colocar magia na hotbar (tipo "Combat"/"Support", slot, SpellId ou "")
	SetHotbar = { Name = "SetHotbar", Kind = "RemoteEvent" },
	-- Runas (Fase 4)
	-- cliente → servidor (RemoteFunction): fabricar a runa de uma magia na Mesa (SpellId) → (ok, msg)
	CraftRune = { Name = "CraftRune", Kind = "RemoteFunction" },
	-- cliente → servidor (RemoteFunction): inscrever no Grimório uma runa encontrada (SpellId) → (ok, msg)
	InscribeRune = { Name = "InscribeRune", Kind = "RemoteFunction" },
	-- servidor → cliente: abrir a Mesa de Inscrição
	OpenInscription = { Name = "OpenInscription", Kind = "RemoteEvent" },
	-- servidor → cliente: mostrar um Tomo de Lore (TomeId)
	ShowLore = { Name = "ShowLore", Kind = "RemoteEvent" },
	-- servidor → cliente: aviso curto na tela (texto, tipo)
	Notify = { Name = "Notify", Kind = "RemoteEvent" },
	-- cliente → servidor (RemoteFunction): resgatar um código do menu de Configurações → (ok, msg)
	RedeemCode = { Name = "RedeemCode", Kind = "RemoteFunction" },
	-- cliente → servidor (RemoteFunction): viajar para a praça de uma região (RegionId) → (ok, msg)
	RequestTravel = { Name = "RequestTravel", Kind = "RemoteFunction" },
	-- cliente → servidor: empunhar/guardar o item de um slot ("MainHand"/"OffHand")
	ToggleEquip = { Name = "ToggleEquip", Kind = "RemoteEvent" },
	-- cliente → servidor: trocar a tecla de uma ação da barra (ação, nome do KeyCode)
	SetKeybind = { Name = "SetKeybind", Kind = "RemoteEvent" },
	-- cliente → servidor: equipar um item do Arsenal (ItemId) ou tirar o de um slot ("", Slot)
	EquipItem = { Name = "EquipItem", Kind = "RemoteEvent" },
	-- cliente → servidor: controlar a hora do dia e a Lua de Sangue (só no Studio; ação, valor)
	DevSky = { Name = "DevSky", Kind = "RemoteEvent" },
}

-- Atributos replicados no objeto Player (o servidor escreve; o cliente só lê)
Keys.Attr = {
	Loaded = "DataLoaded",
	XP = "XP",
	Level = "Level",
	ClassTitle = "ClassTitle",
	MultMagic = "MultMagic",
	MultPhysical = "MultPhysical",
	PArcano = "PArcano",
	Mana = "Mana",
	MaxMana = "MaxMana",
	Stamina = "Stamina",
	MaxStamina = "MaxStamina",
	Aurora = "Aurora",
	MaxAurora = "MaxAurora",
	InCombat = "InCombat",
	AtAltar = "AtAltar", -- nome do Altar onde o jogador está descansando ("" se nenhum)
	MainHand = "MainHand", -- ItemId da arma principal equipada ("" = punhos)
	OffHand = "OffHand", -- item segurado na mão esquerda ("" = nada ou guardado)
	EquippedMain = "EquippedMain", -- ItemId equipado na mão principal, mesmo guardado nas costas
	EquippedOff = "EquippedOff",
	Arsenal = "Arsenal", -- JSON { ItemId: quantidade } das armas e armaduras do jogador
	Equipment = "Equipment", -- JSON { Slot: ItemId } do que está equipado
	Defense = "Defense", -- Armadura total (soma das peças)
	Coroas = "Coroas", -- Coroas de Prata
	Keybinds = "Keybinds", -- "Weapon=One;Shield=Two;..." (KeybindConfig)
	Blocking = "Blocking",
	Sprinting = "Sprinting",
	StatPrefix = "Stat_", -- Stat_Vigor, Stat_Forca, ...
	-- Magia (Fase 3)
	Spells = "Spells", -- magias desbloqueadas, separadas por vírgula
	HotbarCombat = "HotbarCombat", -- GameConfig.Hotbar.Combat Ids separados por vírgula ("" = vazio)
	HotbarSupport = "HotbarSupport", -- Ids de suporte
	RankPrefix = "Rank_", -- Rank_Fogo = 1..5
	MasteryPrefix = "Mastery_", -- Mastery_Fogo = maestria atual
	TrialEndsAt = "TrialEndsAt", -- workspace:GetServerTimeNow() do fim da Provação (0 = nenhuma)
	TrialElement = "TrialElement",
	TrialLeft = "TrialLeft", -- cristais que faltam
	-- Runas (Fase 4)
	Inventory = "Inventory", -- JSON { ItemId: quantidade }
	RunesSeen = "RunesSeen", -- SpellIds cujas runas o jogador já viu (pode fabricar), por vírgula
	-- Códigos
	CanFly = "CanFly", -- true = pode voar (tecla F); vale até sair do jogo
}

-- Tags do CollectionService
Keys.Tags = {
	Damageable = "Damageable",
	TrainingDummy = "TrainingDummy",
	MeditationAltar = "MeditationAltar",
	EnemySpawn = "EnemySpawn",
	WeaponRack = "WeaponRack",
	ElementalShrine = "ElementalShrine", -- atributo Element ("" = qualquer elemento pronto)
	TrialTarget = "TrialTarget", -- cristal da Provação (atributo OwnerUserId, Element)
	GatherNode = "GatherNode", -- ponto de coleta (atributos NodeType, Element)
	InscriptionTable = "InscriptionTable", -- Mesa de Inscrição
	LootChest = "LootChest", -- baú (atributo ChestId)
	LibraryTorch = "LibraryTorch", -- tocha do enigma (atributos LibraryId, Element)
	RuneShelf = "RuneShelf", -- estante com a runa da biblioteca (atributo LibraryId)
	LoreTome = "LoreTome", -- Tomo de Lore (atributo TomeId)
	-- Mundo (Fase 5)
	POI = "POI", -- ponto de interesse (atributos POIName, Region)
	BloodRuneSpot = "BloodRuneSpot", -- onde nasce uma Runa de Sangue na Lua de Sangue (atributo Region)
	BloodRune = "BloodRune", -- a runa coletável (só existe durante a Lua de Sangue)
}

return Keys
