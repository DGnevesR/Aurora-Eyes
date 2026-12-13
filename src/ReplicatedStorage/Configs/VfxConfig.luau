--!strict
-- VfxConfig — números de aparência dos efeitos novos (2026-12-13, vídeos de referência em
-- docs/REFERENCIA_JOGABILIDADE.md). Só visual: nada aqui muda dano ou alcance.

local VfxConfig = {}

-- Impact frame (vídeo 5): 2 quadros de traço preto e branco → estrela de 4 pontas colorida.
VfxConfig.ImpactFrame = {
	Enabled = true,
	MinTier = 4, -- magias do próprio jogador a partir deste Tier
	MonoTime = 0.05, -- cada quadro preto/branco (s)
	ColorTime = 0.28, -- fase colorida com a estrela (s)
	Lines = 36, -- riscos de velocidade
	MeleeOnCrit = true, -- golpe crítico ou pesado também dispara (versão curta)
	Cooldown = 0.6, -- intervalo mínimo entre dois impact frames (s)
}

-- Camadas de malha por cima de cada magia (SignatureFx)
VfxConfig.Signature = {
	Enabled = true,
	MaxDistance = 260, -- não desenha magias muito longe da câmera
	RockCount = 8, -- detritos de cratera (Vazio, Estelar, meteoros)
	DecalLife = 1.6, -- decalques no chão (estrela, rachaduras)
}

-- Design novo por magia (Controllers/VFX/SpellDesign + DesignA/B/C). false = volta ao efeito antigo
VfxConfig.Design = {
	Enabled = true,
}

-- Rastro das armas (MeleeFx): a largura vem do tamanho da lâmina; aqui só quanto tempo ele fica
VfxConfig.WeaponTrail = {
	Lifetime = 0.16,
}

return VfxConfig
