# Referência de jogabilidade (vídeos do usuário, 2026-12-12)

Os dois vídeos mostram **jogos de fã de Black Clover no Roblox** ("Grimoires"/CloverFall e "Clover Origins").
Regra: copiamos **mecânicas e estilo de interface**, nunca nomes, personagens, símbolos, magias com nome
do anime ou a arte desses jogos. Tudo fica com identidade própria do Olhos de Aurora.

## Vídeo 1 — https://vt.tiktok.com/ZSGrhfPBx/ (55 s, estilo "parecido com Deepwoken")
- **HUD topo-centro:** barra de VIDA verde (esquerda) e barra de MANA azul (direita), segmentadas, em
  molduras ornamentadas de metal; no meio um **emblema da afinidade mágica** (ex.: raio azul) entre as duas.
- **HUD base:** **barra de 10 golpes** com o NOME escrito em cada placa (ex.: arma, "Electro", "Blitzing
  Dragon", "Judgment Blast", "Zeus Bolt", "Senso Stab", "360 Coffin", "Vertical Blade", "Birdcage"),
  placas roxo-escuro ornamentadas; golpe em recarga fica apagado/cinza.
- **Grimório flutuando** ao lado do ombro do personagem, aberto, folheando; ele "lança" junto.
- Combate: arma (katana) com combo M1 + magias por tecla; magias grandes: explosão de raios azuis em
  volta do corpo, chuva de lanças de luz caindo do céu, cortes em arco brancos, explosão de fogo,
  investida com rastro. Câmera 3ª pessoa por cima do ombro. Ambiente com névoa sépia/dessaturada.

## Vídeo 2 — https://vt.tiktok.com/ZSGrh2aUp/ (62 s)
- **Bússola no topo** (faixa N · NE · E · SE · S · SW · W · NW) com marcador de missão e distância ("75m").
- **Barra de chefe** no topo: nome + barra vermelha grande + vida em número.
- **Nome e título sobre a cabeça** ("Iniciante" + nome do jogador) com mini barra de vida.
- **Barra de stamina azul curta** logo abaixo do personagem (centro-baixo).
- **Hotbar de 5 ícones** quadrados no centro-baixo (ícones das magias, com nome pequeno embaixo).
- Painel de status: SAÚDE / MANA / XP em barras coloridas com números grandes; nível alto (20K).
- **Menu de viagem** ("Travel Pier"): lista de destinos com mundo e nível mínimo, botão TRAVEL / CURRENT.
- Contador "8/8" e barra "velocidade sendo viajada" (carga de deslocamento/voo).
- Visual: asas, magias de gelo/água girando em anéis em volta do corpo, raios grandes, "grimório" ativado
  com efeito; cores saturadas.

## O que já temos (para aproveitar)
- R6 + CharacterAnimator (clipes do Blender) + rastros 2D (VFX/Smear); SpellController/SpellService,
  CombatController/CombatService, Grimório (G), Atributos (C), hotbar de 6 slots, voo (begod/F).

## Plano em fases (cada fase: mostrar 1–2 capturas no Studio e esperar aprovação)
1. **HUD novo**: barras de vida/mana ornamentadas no topo com emblema da afinidade no meio; stamina curta
   sob o personagem; hotbar de 10 placas com nome + recarga; bússola no topo com marcador e distância;
   nome + título sobre a cabeça. (UI só no cliente; números em Configs/UIConfig.)
2. **Grimório flutuante**: modelo de livro (Blender) preso ao ombro, folheia quando lança magia, brilha
   na cor da afinidade.
3. **Magias novas e jeito de usar**: teclas 1–0 lançam direto (mira pelo centro da tela); magias com
   carga (segurar), área em volta do corpo, chuva do céu, feixe, investida; combos que encadeiam.
   VFX grande (anéis girando, raios, lanças de luz). Servidor valida tudo (Services/Net).
4. **Combate corpo a corpo estilo "Deepwoken"**: M1 combo com arma, bloqueio/parry, esquiva com
   i-frames, stamina, hit-stop e câmera tremendo (boa parte já existe: ajustar sensação).
5. **Barra de chefe + menu de viagem + painel de status** (sem criar mobs/chefes: só o boneco de treino
   usa a barra de chefe por enquanto — regra do projeto).
6. Ambiente: névoa/filtro de cor por região mais forte (AmbienceController).

# Design das magias e armas — vídeos de VFX (2026-12-13)
Pedido: magias no nível de design dos vídeos 1–2 e dos 6 vídeos de VFX abaixo; armas e animações de combate
detalhadas, feitas com o Blender. Copiar só técnica e estilo, nunca personagens, nomes ou arte.

## Vídeo 3 — https://vt.tiktok.com/ZSGhPApQH/ (25,7 s, VFX de gelo/cristal azul, arena cinza)
- **Explosão de cristais no chão (0,5–1,3 s):** clarão branco-azulado + **arcos em crescente** girando em volta
  do corpo + **decalque de estrela de 6–8 pontas** plano no chão (azul translúcido, borda clara) + lascas
  finas saindo na horizontal; logo depois **cristais grandes facetados** brotam em leque (inclinados para fora),
  com fumaça fria azul baixa e faíscas/estrelinhas.
- **Projétil em espiral (1,9 s / 11,7 s):** bola azul que deixa **anéis concêntricos em túnel** atrás (vórtice).
- **Leque de cristais (8,6–10,9 s, 13,9–16,1 s):** fileira de cristais longos em semicírculo à frente,
  com arcos de corte brancos e flocos de neve em estrela.
- **Domo de gelo (16,4 s):** esfera translúcida com **anéis/meridianos brilhantes**, faíscas em gancho voando.
- **Anel no chão (18,1–20,5 s):** coroa de cristais pequenos + anel de luz deitado + ondas de choque.
- **Golpe de mão (21,5 s):** clarão branco forte na mão + crescentes de vento.
- Leitura: camadas = clarão (0,1 s) → malha sólida (cristais, anel, domo) → partículas finas → fumaça
  que fica. Malhas com Neon/ForceField + transparência, bordas mais claras que o centro.

## Vídeo 4 — https://vt.tiktok.com/ZSGhPxWtg/ (16,8 s, cinematic violeta "atômico", tela preta)
- Personagem encapuzado com **espada longa e fina** (lâmina reta preta, guarda pequena) erguida na vertical.
- **Chuva de riscos** azul-violeta caindo (linhas finas, verticais) no escuro.
- **Rajada de cortes**: dezenas de crescentes brancos/rosa finos em todas as direções (7,6 s).
- **Pilar de energia** violeta-rosa enorme descendo do céu, base com **anel de runas no chão**, fumaça rosa
  espessa espalhando, pedras subindo, depois **clarão branco** na tela inteira.
- Técnica: fundo escurecido (ColorCorrection) no início da ultimate, depois explosão de luz.

## Vídeo 5 — https://vt.tiktok.com/ZSGhPSPoG/ (7,8 s, golpe de katana com cutscene)
- **Katana**: lâmina longa levemente curva, preta com fio claro, tsuba pequena redonda, cabo trançado bege.
- Saque em close (0,2–0,9 s) → **investida** com rastro rosa/violeta + anel branco → vários cortes no ar,
  alvo lançado para cima, estrelinhas de 4 pontas.
- **Impact frame (5,2 s)**: 2–3 quadros com a tela em **traço de mangá preto e branco** (fundo branco,
  linhas pretas de velocidade, silhueta) → depois **estrela de 4 pontas gigante** branca no centro com raios de
  velocidade rosa/azul/violeta saturados (5,6–6,9 s); personagem ajoelhado embainhando; chão rachado violeta.

## Vídeo 6 — https://vt.tiktok.com/ZSGhP5qQk/ (16 s, fusão de duas esferas)
- Duas esferas (vermelha e azul) em volta das mãos; cada uma em camadas: **núcleo escuro**, **esfera de
  treliça** (wireframe), **anéis de órbita tipo giroscópio** (elipses finas em vários eixos), **riscos pretos de
  tinta** e pedras flutuando em volta.
- Fundem numa **esfera violeta** com raios em zigue-zague dentro e halo de anéis; é disparada rente ao chão
  deixando **sulco de luz** (linha violeta) e pedras voando.
- Explosão: esfera com **explosão em estrela** no centro → coluna de fumaça violeta, **chuva de destroços**
  (pedras com rastro branco caindo), **cratera** com anel de pedras levantadas e **rachaduras retas brilhando**
  saindo em raio.

## Vídeo 7 — https://vt.tiktok.com/ZSGhPTps1/ (20 s, armas feitas no Blender)
Quatro espadas ornamentadas, cada uma com partículas próprias presas (brilhos, corações, faíscas):
1. **Cimitarra de filigrana**: lâmina curva rosa-clara, recortes e volutas (espirais) na lâmina, pomo com
   asinhas brancas.
2. **Espada de chama branca**: lâmina reta fina rosa com ponta em **chama branca**, anéis no cabo, guarda em anel.
3. **Lâmina abissal**: lâmina curva azul-escura com **espinhas/costelas** na traseira (como espinha de dragão),
   guarda com barbatanas, partículas azuis brilhando, cabo azul com anel.
4. **Espadão lótus**: lâmina larga **translúcida rosa com veio de luz** no meio, guarda em **pétalas/asas
   de lótus**, gema central, cabo segmentado com contas, pomo com gema.
- Técnica: modelos de muitas peças, cores fortes + Neon nos detalhes, contorno (Highlight/SelectionBox) e
  emissores presos.

## Vídeo 8 — https://vt.tiktok.com/ZSGh5J53g/ (8,5 s, "gota" de energia azul)
- Flor de **fitas de luz** curvas se abrindo (0,3–1 s) → some → **ponto de luz com risco vertical**
  (lens flare) pairando → nasce uma **gota/bulbo de fitas torcidas** azul com **anel brilhante no centro**,
  fitas giratórias e pedras flutuando em volta → dissolve em **poeira de estrelas** subindo e deixa
  **rachadura em estrela no chão**.

## Vídeos 1 e 2 (já anotados acima)
- Katana + combo M1; raios azuis em volta do corpo, lanças de luz do céu, cortes brancos em arco;
  anéis de gelo/água girando em volta do corpo, asas, raios grandes.

## O que fazer (plano de design — 2026-12-13)
**Linguagem visual comum:** toda magia = antecipação (carga com partículas sugadas + anel) → clarão de 0,05–0,1 s
→ malha sólida que cresce rápido e some devagar (cristal, anel, crescente, esfera) → partículas finas →
fumaça/poeira que fica → decalque no chão (estrela/rachadura) que apaga em 1–2 s. Bordas mais claras que o
centro (Fresnel falso: duas cascas, a de fora maior e mais transparente).
**Malhas no Blender (assets/VFX/VfxMeshes.fbx):** Crescente (corte), Cristal (3 variações), Estrela4/Estrela8
(decalque), Anel (banda fina), Onda (cone raso de choque), Treliça (esfera wireframe), Órbita (elipse fina),
Lança de luz, Pilar (cilindro aberto com estrias), Fita torcida (gota), Rachadura radial, Pedra (detrito).
**Armas no Blender (assets/Armas/*.fbx):** as 6 atuais refeitas com detalhe + Katana + 4 ornamentadas
(nomes próprios). Grip/Tip conforme ItemVisuals.
**Golpes:** impact frame (tela em traço preto/branco 2 quadros → cor), investida-corte da katana com
saque/embainhar, rastro colorido da lâmina por arma.
