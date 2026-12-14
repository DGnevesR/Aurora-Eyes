--!strict
-- CodeConfig — códigos digitados no menu de Configurações (aba lateral) e o voo que eles liberam.
-- O servidor (CodeService) confere tudo; o cliente só envia o texto.

local CodeConfig = {}

CodeConfig.MaxLength = 32 -- caracteres aceitos no campo de código

-- Códigos de desenvolvedor (DevOnly) só funcionam no Studio, para o dono do jogo
-- (game.CreatorId) ou para quem estiver nesta lista de UserIds.
CodeConfig.DevUserIds = {} :: { number }

export type Reward = {
	DevOnly: boolean,
	XP: number?, -- soma ao XP guardado
	Coroas: number?, -- soma às Coroas de Prata
	MaterialAmount: number?, -- quantidade de cada material (Pedra, Tinta, Runa de Sangue, Essências)
	FragmentAmount: number?, -- quantidade de Fragmento de cada magia
	UnlockAllSpells: boolean?, -- todas as magias + suporte, e todas as runas "vistas"
	MaxElements: boolean?, -- todos os elementos no rank máximo
	MaxAttributes: boolean?, -- todos os atributos no valor máximo
	Flight: boolean?, -- libera o voo (tecla F) até sair do jogo
	AllEquipment: boolean?, -- uma unidade de cada arma, escudo, armadura e acessório (Arsenal)
}

-- Chave = código em minúsculas
CodeConfig.Codes = {
	begod = {
		DevOnly = true,
		XP = 100000,
		Coroas = 100000,
		MaterialAmount = 999,
		FragmentAmount = 10,
		UnlockAllSpells = true,
		MaxElements = true,
		MaxAttributes = true,
		Flight = true,
		AllEquipment = true,
	},
} :: { [string]: Reward }

-- Voo (FlightController, no cliente)
CodeConfig.Flight = {
	ToggleKey = Enum.KeyCode.F,
	UpKey = Enum.KeyCode.Space,
	DownKey = Enum.KeyCode.X,
	BoostKey = Enum.KeyCode.LeftShift,
	Speed = 60, -- studs/s
	BoostSpeed = 140,
	Responsiveness = 25, -- quão rápido vira para onde a câmera olha
}

return CodeConfig
