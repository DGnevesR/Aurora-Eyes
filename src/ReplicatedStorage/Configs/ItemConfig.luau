--!strict
-- ItemConfig — definição dos itens (stats). Armas e escudos vêm de ArmamentoConfig (modelos do Gemini);
-- as armaduras ficam aqui. O VISUAL fica em Shared/ItemVisuals (modelos em Shared/ArmamentoData; senão, placeholder).
-- Inventário, armaduras, ferreiro e raridades completos entram na Fase 8.

local ArmamentoConfig = require(script.Parent.ArmamentoConfig)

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
	Slot: string, -- um de ItemConfig.SlotOrder
	WeaponType: string?, -- chave de CombatConfig.WeaponTypes (só armas)
	BaseDamage: number?,
	Rarity: string,
	MagicPower: number?, -- Cajado: bônus de poder mágico (usado na Fase 3)
	ManaCostReduction: number?, -- Grimório: −custo de mana (Fase 3)
	PlaceholderColor: Color3,
	HeavyStyle: string?, -- clipe próprio do golpe pesado ("Iai" → HeavyIai, saque de katana)
	ShieldBlock: number?, -- Escudo (mão esquerda): parte do dano cortada ao bloquear (troca a de CombatConfig.Block)
	ShieldStaminaMult: number?, -- Escudo: multiplica o gasto de stamina do bloqueio
	Defense: number?, -- Armadura: soma no total do jogador (reduz dano físico)
}

ItemConfig.Items = {
	-- Armaduras provisórias (14/12/2026): 3 conjuntos (Couro, Malha, Placas) + capa, amuleto e anel.
	-- Defense soma "Armadura": dano físico × 100 / (100 + Armadura). Modelos de verdade virão do Blender.
	ElmoCouro = { DisplayName = "Elmo de Couro", Slot = "Head", Rarity = "Comum", Defense = 4, PlaceholderColor = Color3.fromRGB(120, 82, 50) },
	PeitoralCouro = { DisplayName = "Peitoral de Couro", Slot = "Chest", Rarity = "Comum", Defense = 8, PlaceholderColor = Color3.fromRGB(120, 82, 50) },
	CalcasCouro = { DisplayName = "Calças de Couro", Slot = "Legs", Rarity = "Comum", Defense = 6, PlaceholderColor = Color3.fromRGB(110, 76, 46) },
	BotasCouro = { DisplayName = "Botas de Couro", Slot = "Feet", Rarity = "Comum", Defense = 3, PlaceholderColor = Color3.fromRGB(96, 64, 38) },
	LuvasCouro = { DisplayName = "Luvas de Couro", Slot = "Hands", Rarity = "Comum", Defense = 2, PlaceholderColor = Color3.fromRGB(110, 76, 46) },
	ElmoMalha = { DisplayName = "Elmo de Malha", Slot = "Head", Rarity = "Incomum", Defense = 7, PlaceholderColor = Color3.fromRGB(150, 156, 162) },
	PeitoralMalha = { DisplayName = "Cota de Malha", Slot = "Chest", Rarity = "Incomum", Defense = 14, PlaceholderColor = Color3.fromRGB(150, 156, 162) },
	CalcasMalha = { DisplayName = "Calças de Malha", Slot = "Legs", Rarity = "Incomum", Defense = 10, PlaceholderColor = Color3.fromRGB(140, 146, 152) },
	BotasMalha = { DisplayName = "Botas de Malha", Slot = "Feet", Rarity = "Incomum", Defense = 5, PlaceholderColor = Color3.fromRGB(130, 136, 142) },
	LuvasMalha = { DisplayName = "Luvas de Malha", Slot = "Hands", Rarity = "Incomum", Defense = 4, PlaceholderColor = Color3.fromRGB(140, 146, 152) },
	ElmoPlacas = { DisplayName = "Elmo de Placas", Slot = "Head", Rarity = "Raro", Defense = 11, PlaceholderColor = Color3.fromRGB(196, 200, 208) },
	PeitoralPlacas = { DisplayName = "Peitoral de Placas", Slot = "Chest", Rarity = "Raro", Defense = 22, PlaceholderColor = Color3.fromRGB(196, 200, 208) },
	CalcasPlacas = { DisplayName = "Grevas de Placas", Slot = "Legs", Rarity = "Raro", Defense = 16, PlaceholderColor = Color3.fromRGB(186, 190, 198) },
	BotasPlacas = { DisplayName = "Botas de Placas", Slot = "Feet", Rarity = "Raro", Defense = 8, PlaceholderColor = Color3.fromRGB(176, 180, 188) },
	LuvasPlacas = { DisplayName = "Manoplas de Placas", Slot = "Hands", Rarity = "Raro", Defense = 6, PlaceholderColor = Color3.fromRGB(186, 190, 198) },
	CapaViajante = { DisplayName = "Capa de Viajante", Slot = "Cape", Rarity = "Comum", Defense = 2, PlaceholderColor = Color3.fromRGB(46, 52, 44) },
	CapaRunica = { DisplayName = "Capa Rúnica", Slot = "Cape", Rarity = "Epico", Defense = 6, PlaceholderColor = Color3.fromRGB(70, 40, 110) },
	AmuletoLua = { DisplayName = "Amuleto da Lua", Slot = "Amulet", Rarity = "Incomum", Defense = 3, PlaceholderColor = Color3.fromRGB(150, 200, 255) },
	AnelFerro = { DisplayName = "Anel de Ferro", Slot = "Ring", Rarity = "Comum", Defense = 1, PlaceholderColor = Color3.fromRGB(150, 150, 150) },
} :: { [string]: ItemDef }

-- Armamentos (16/12/2026): 8 conjuntos x 8 tipos + 2 katanas, gerados de ArmamentoConfig.
-- As armas antigas (EspadaCurta, Espadao, Machado, Adagas, Arco, Cajado, Grimorio, EscudoMadeira, Katanas e afins) foram removidas.
for _, conj in ArmamentoConfig.Conjuntos do
	for tipoId, tipo in ArmamentoConfig.Tipos do
		if tipoId == "Katana" then
			continue
		end
		ItemConfig.Items[`{conj.Id}_{tipoId}`] = {
			DisplayName = `{tipo.Nome} {conj.Nome}`,
			Slot = tipo.Slot,
			WeaponType = tipo.WeaponType,
			BaseDamage = if tipo.Dano then math.round(tipo.Dano * conj.DanoMult) else nil,
			Rarity = conj.Raridade,
			MagicPower = tipo.MagicPower,
			ManaCostReduction = tipo.ManaCostReduction,
			ShieldBlock = tipo.ShieldBlock,
			ShieldStaminaMult = tipo.ShieldStaminaMult,
			PlaceholderColor = conj.Cor,
		}
	end
end
for id, k in ArmamentoConfig.Katanas do
	local tipo = ArmamentoConfig.Tipos.Katana
	ItemConfig.Items[id] = {
		DisplayName = k.Nome,
		Slot = tipo.Slot,
		WeaponType = tipo.WeaponType,
		BaseDamage = tipo.Dano,
		Rarity = k.Raridade,
		HeavyStyle = ArmamentoConfig.KatanaHeavyStyle,
		PlaceholderColor = k.Cor,
	}
end
-- true se o item (id) é um cajado (WeaponType Staff): o clique vira o Disparo do Cajado
function ItemConfig.isStaff(itemId: any): boolean
	local def = if type(itemId) == "string" then ItemConfig.Items[itemId] else nil
	return def ~= nil and def.WeaponType == "Staff"
end

-- Slots de equipamento (ordem da tela de Inventário) e nomes na tela
ItemConfig.SlotOrder = { "Head", "Chest", "Legs", "Feet", "Cape", "MainHand", "OffHand", "Amulet", "Ring", "Hands" }
ItemConfig.SlotLabels = {
	Head = "Elmo",
	Chest = "Peitoral",
	Legs = "Calças",
	Feet = "Botas",
	Cape = "Capa",
	MainHand = "Mão principal",
	OffHand = "Mão secundária",
	Amulet = "Amuleto",
	Ring = "Anel",
	Hands = "Luvas",
}
ItemConfig.ArmorK = 100 -- dano físico × ArmorK / (ArmorK + Armadura)

-- Dano base sem arma (punhos)
ItemConfig.UnarmedDamage = 10

return ItemConfig
