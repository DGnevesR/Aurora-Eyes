--!strict
-- ArmamentoConfig — os armamentos (16/12/2026): 8 conjuntos × 8 tipos + 2 katanas, modelos 3D feitos das
-- imagens do Gemini (dados dos modelos em Shared/ArmamentoData). Os itens saem daqui para ItemConfig.Items
-- com id "<Conjunto>_<Tipo>" (ex.: "Fogo_Espada"); as katanas são "Katana_A" e "Katana_B".

local ArmamentoConfig = {}

export type Conjunto = {
	Id: string,
	Nome: string,
	Raridade: string, -- chave de ItemConfig.Rarities
	DanoMult: number, -- multiplica o dano base do tipo
	Cor: Color3, -- cor do brilho (Neon, luz e partículas)
}

-- Ordem = do mais simples ao mais forte
ArmamentoConfig.Conjuntos = {
	{ Id = "Ossuario", Nome = "Ossuário", Raridade = "Comum", DanoMult = 1.0, Cor = Color3.fromRGB(90, 255, 150) },
	{ Id = "Natureza", Nome = "Natureza", Raridade = "Incomum", DanoMult = 1.1, Cor = Color3.fromRGB(120, 255, 90) },
	{ Id = "Geleira", Nome = "Geleira", Raridade = "Incomum", DanoMult = 1.2, Cor = Color3.fromRGB(110, 220, 255) },
	{ Id = "Carmesim", Nome = "Carmesim", Raridade = "Raro", DanoMult = 1.3, Cor = Color3.fromRGB(255, 40, 60) },
	{ Id = "Raio", Nome = "Raio", Raridade = "Raro", DanoMult = 1.4, Cor = Color3.fromRGB(90, 200, 255) },
	{ Id = "Penumbra", Nome = "Penumbra", Raridade = "Epico", DanoMult = 1.5, Cor = Color3.fromRGB(170, 90, 255) },
	{ Id = "Solar", Nome = "Solar", Raridade = "Epico", DanoMult = 1.6, Cor = Color3.fromRGB(255, 190, 70) },
	{ Id = "Fogo", Nome = "Fogo", Raridade = "Lendario", DanoMult = 1.8, Cor = Color3.fromRGB(255, 130, 30) },
} :: { Conjunto }

export type Tipo = {
	Nome: string,
	Slot: string, -- MainHand ou OffHand
	WeaponType: string?, -- chave de CombatConfig.WeaponTypes (só armas de mão principal)
	Dano: number?, -- dano base (antes do multiplicador do conjunto)
	MagicPower: number?, -- Cajado
	ManaCostReduction: number?, -- Grimório
	ShieldBlock: number?, -- Escudo
	ShieldStaminaMult: number?, -- Escudo
	GripFrac: number, -- onde a mão segura: 0 = ponta de trás da arma, 1 = a ponta
	VirarCostas: boolean?, -- escudo/grimório: a face pintada aponta para -Z (para fora do braço)
	Inclinar: number?, -- graus que a ponta é inclinada para a frente (0 = de pé)
	Girar: number?, -- graus de giro em volta do eixo da arma (90 = o fio da lâmina vira para a frente)
	Afastar: number?, -- studs que o cabo fica à frente da palma (para o cabo não entrar no braço)
	Escala: number?, -- aumenta o modelo (as armas saíram pequenas perto do boneco R6)
}

ArmamentoConfig.Tipos = {
	Espada = { Nome = "Espada", Slot = "MainHand", WeaponType = "ShortSword", Dano = 14, GripFrac = 0.2, Inclinar = 50, Afastar = 0.25, Girar = 90, Escala = 1.7 },
	EspadaLonga = { Nome = "Espada Longa", Slot = "MainHand", WeaponType = "Greatsword", Dano = 22, GripFrac = 0.18, Inclinar = 50, Afastar = 0.25, Girar = 90, Escala = 1.6 },
	Machado = { Nome = "Machado", Slot = "MainHand", WeaponType = "Axe", Dano = 18, GripFrac = 0.3, Inclinar = 50, Afastar = 0.25, Girar = 90, Escala = 1.6 },
	Adaga = { Nome = "Adaga", Slot = "MainHand", WeaponType = "Daggers", Dano = 9, GripFrac = 0.2, Inclinar = 50, Afastar = 0.25, Girar = 90, Escala = 1.9 },
	Arco = { Nome = "Arco", Slot = "MainHand", WeaponType = "Bow", Dano = 13, GripFrac = 0.5, Inclinar = 20, Afastar = 0.3, Girar = 90 },
	Cajado = { Nome = "Cajado", Slot = "MainHand", WeaponType = "Staff", Dano = 10, MagicPower = 0.1, GripFrac = 0.3, Inclinar = 25, Afastar = 0.3, Escala = 0.9 },
	Grimorio = { Nome = "Grimório", Slot = "OffHand", ManaCostReduction = 0.1, GripFrac = 0.5, Afastar = 0.9 },
	Escudo = { Nome = "Escudo", Slot = "OffHand", ShieldBlock = 0.9, ShieldStaminaMult = 0.6, GripFrac = 0.5, Afastar = 0.9 },
	-- katanas (só a vista de frente foi desenhada): espada curta com saque "Iai"
	Katana = { Nome = "Katana", Slot = "MainHand", WeaponType = "ShortSword", Dano = 17, GripFrac = 0.16, Inclinar = 50, Afastar = 0.25, Girar = 90, Escala = 1.6 },
} :: { [string]: Tipo }

ArmamentoConfig.Katanas = {
	Katana_A = { Nome = "Katana de Cabo Negro", Raridade = "Raro", Cor = Color3.fromRGB(200, 210, 235) },
	Katana_B = { Nome = "Katana de Cabo Claro", Raridade = "Raro", Cor = Color3.fromRGB(235, 225, 200) },
}
ArmamentoConfig.KatanaHeavyStyle = "Iai"

-- Brilho nas peças Neon
ArmamentoConfig.Brilho = {
	Transparencia = 0.15,
	LuzBrilho = 1.0,
	LuzAlcance = 6,
}

-- Suportes de teste (pátio de treino / sandbox): só o primeiro conjunto e as katanas; o resto vem pelo "begod"
ArmamentoConfig.SuporteIds = {
	"", "Ossuario_Espada", "Ossuario_EspadaLonga", "Ossuario_Machado", "Ossuario_Adaga", "Ossuario_Arco",
	"Ossuario_Cajado", "Ossuario_Grimorio", "Ossuario_Escudo", "Katana_A", "Katana_B",
} :: { string }

function ArmamentoConfig.conjunto(id: string): Conjunto?
	for _, c in ArmamentoConfig.Conjuntos do
		if c.Id == id then
			return c
		end
	end
	return nil
end

return ArmamentoConfig
