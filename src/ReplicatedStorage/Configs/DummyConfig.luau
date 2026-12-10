--!strict
-- DummyConfig — boneco de treino (parado, sem IA, sem ataque). Usa a interface Damageable.

local DummyConfig = {
	MaxHealth = 1000,
	Defense = 0,
	Resistances = {} :: { [string]: number },
	ResetDelay = 4, -- segundos sem levar dano para a vida voltar ao máximo
	DPSWindow = 5, -- segundos usados para calcular o DPS exibido
}

return DummyConfig
