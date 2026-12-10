--!strict
-- SupportConfig — magias de suporte (seção 5.4, slots 5 e 6 da hotbar). Vêm do Mage Legends.
-- Efeitos:
--   Heal     → cura Value% da vida máxima (Fé aumenta a cura: +FaithHealScaling por ponto)
--   Dash     → impulso para frente (Value = velocidade em studs/s por DashTime)
--   Push     → empurra quem está perto (Value = força; raio em PushRadius)
--   Shield   → reduz o dano recebido em Value% por Duration
--   Blink    → teleporte curto para frente (Value = distância; para antes de paredes)
--   Haste    → +Value% de velocidade por Duration
--   Blessing → cura Value% e escudo de BlessingShield% por Duration

export type Support = {
	Id: string,
	Name: string,
	Effect: string,
	Value: number,
	Duration: number?,
	Cooldown: number,
	Mana: number,
	Element: string,
	MinRank: number,
	Color: Color3,
	Description: string,
	Starter: boolean?,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local SupportConfig = {}

SupportConfig.DashTime = 0.3 -- segundos de impulso do Dash
SupportConfig.PushRadius = 14
SupportConfig.BlessingShield = 70
SupportConfig.FaithHealScaling = 0.02 -- +2% de cura por ponto de Fé acima de 5

SupportConfig.Spells = {
	{ Id = "CuraMenor", Name = "Cura Menor", Effect = "Heal", Value = 25, Cooldown = 12, Mana = 15, Element = "Sagrado", MinRank = 1, Color = rgb(120, 255, 150), Description = "Recupera 25% da vida.", Starter = true },
	{ Id = "ImpulsoArcano", Name = "Impulso Arcano", Effect = "Dash", Value = 45, Cooldown = 4, Mana = 8, Element = "Arcano", MinRank = 1, Color = rgb(150, 200, 255), Description = "Um impulso rápido para frente." },
	{ Id = "RajadaRepulsora", Name = "Rajada Repulsora", Effect = "Push", Value = 20, Cooldown = 8, Mana = 15, Element = "Vento", MinRank = 1, Color = rgb(200, 255, 230), Description = "Empurra para longe quem está perto." },
	{ Id = "EscudoArcano", Name = "Escudo Arcano", Effect = "Shield", Value = 50, Duration = 6, Cooldown = 18, Mana = 25, Element = "Arcano", MinRank = 2, Color = rgb(255, 240, 120), Description = "Reduz o dano recebido em 50% por 6 s." },
	{ Id = "CuraMaior", Name = "Cura Maior", Effect = "Heal", Value = 50, Cooldown = 15, Mana = 30, Element = "Sagrado", MinRank = 3, Color = rgb(80, 255, 140), Description = "Recupera 50% da vida." },
	{ Id = "PassoSombrio", Name = "Passo Sombrio", Effect = "Blink", Value = 40, Cooldown = 6, Mana = 20, Element = "Vazio", MinRank = 3, Color = rgb(150, 60, 255), Description = "Teleporta 40 studs para frente." },
	{ Id = "PressaDoVento", Name = "Pressa do Vento", Effect = "Haste", Value = 60, Duration = 8, Cooldown = 16, Mana = 20, Element = "Vento", MinRank = 3, Color = rgb(220, 255, 255), Description = "+60% de velocidade por 8 s." },
	{ Id = "BencaoDivina", Name = "Bênção Divina", Effect = "Blessing", Value = 100, Duration = 5, Cooldown = 40, Mana = 60, Element = "Sagrado", MinRank = 5, Color = rgb(255, 230, 140), Description = "Cura 100% e escudo de 70% por 5 s." },
} :: { Support }

local byId: { [string]: Support } = {}
for _, s in SupportConfig.Spells do
	assert(not byId[s.Id], "SupportConfig: Id repetido " .. s.Id)
	byId[s.Id] = s
end

function SupportConfig.get(id: string): Support?
	return byId[id]
end

return SupportConfig
