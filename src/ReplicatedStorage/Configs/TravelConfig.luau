--!strict
-- TravelConfig — menu de viagem (tecla M, Fase 5 da jogabilidade): ir para a praça (Hub) de uma
-- região da Ilha Celeste. O servidor confere nível, combate e recarga; as regiões vêm do WorldConfig.

local TravelConfig = {}

TravelConfig.Key = Enum.KeyCode.M
TravelConfig.Cooldown = 20 -- segundos entre viagens
TravelConfig.ChannelTime = 2.5 -- concentrando antes de partir (cancela se tomar dano ou entrar em combate)
TravelConfig.DropHeight = 4 -- aparece um pouco acima do chão

-- Nível mínimo por região (Id do WorldConfig.Regions). Regiões fora da lista não aparecem.
TravelConfig.MinLevel = {
	TorreBiblioteca = 1,
	RuinasAncestrais = 3,
	VilasRuina = 5,
	PostoGuilda = 8,
	Yggdrasil = 10,
	MontanhaCachoeira = 12,
}

return TravelConfig
