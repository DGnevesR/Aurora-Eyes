# >>> RETOMAR AQUI (2026-12-13, depois de reiniciar)

## YGGDRASIL NOVA (2026-12-14) — FEITA, vista no Studio e no Play
- blender/yggdrasil_tex.py (texturas) + blender/yggdrasil2.py (modelo, colisão YggdrasilColliders.luau, prévia).
- No Studio: importar assets/flora/Yggdrasil.fbx e rodar WorldGen/YggdrasilPlace.all() (antiga → ServerStorage).
- Efeitos: Controllers/YggdrasilFX + WorldConfig.Yggdrasil.FX. Nota: Obsidian Sistemas/Yggdrasil.md.
- Pendente com o usuário: névoa da região forte; entrada da Fenda Profunda aparece entre as raízes.

## FLORA NOVA NA ILHA (2026-12-14) — FEITA, vista no Studio e no Play
- Arvores2.fbx e Pedras2.fbx importados (ServerStorage.Arvores2 / Pedras2). WorldGen/FloraPlace.luau.all() monta
  ServerStorage.FloraModelos (um Model por planta/pedra, pivô no chão, escala certa: o importador aumenta ~40× as árvores
  e 100× as pedras; WorldConfig.Flora.TreeMaxSide/RockHeight) e põe workspace.Flora (Arvores, Plantas, Pedras, Colisao).
- Pontos: blender/export_flora_points.py (mesmas regras de região/rio/estrada do build_props.vegetation, vila nova livre pelo
  assets/Vila/layout_vila.json) → WorldGen/FloraPoints.luau (629 árvores, 1832 arbustos/gramas, 181 pedras). Para mudar a
  distribuição: rodar o script (blender --background --factory-startup --python blender/export_flora_points.py) e FloraPlace.build().
- Colisão: cilindro invisível por tronco (WorldConfig.Flora.TrunkRadius); pedras = MeshPart com Hull (Arco/Balanco exata).
  IslandColliders.luau regenerado SEM a coleção Vegetacao (blender/export_colisao_sem_vegetacao.py).
- WorldConfig.Island.UseOldVegetation = false: Generate.island() não traz mais a malha antiga Ilha_Vegetacao.
- Folhas: SurfaceAppearance AlphaMode Transparency + DoubleSided (feito em FloraPlace.prepare).
- Falta: ajustar densidade/tamanho com o usuário olhando; testar colisão dos troncos e desempenho no mapa todo; Bonsai não é usado.
- Nota: o place deste PC não tem workspace.IlhaCeleste (malhas Ilha_*), só Terrain + vila + Flora.


## ESTADO PARA O OUTRO PC (2026-12-13, 23h45)
- ATENÇÃO: o place foi fechado sem salvar. O OlhosDeAurora.rbxlx do repo é o das 18:49 e NÃO tem o que foi importado
  à noite: ServerStorage.Arvores2, ServerStorage.Pedras2, ServerStorage.Luas, ServerStorage.Aurora_Ceu (talvez) e a
  vitrine workspace.FloraVitrine. Os ids das imagens continuam valendo (estão no Roblox), então AuroraSky e MoonSky
  funcionam só com o código. Para ter os modelos de novo: Import 3D de assets/flora/Arvores2.fbx e assets/flora/Pedras2.fbx
  (escala: árvores ScaleTo(51.36/maior lado), pedras ScaleTo(18.52/altura); Color branco; folhas com SurfaceAppearance
  AlphaMode Transparency), depois salvar em arquivo.
- Feito e no GitHub: aurora, 9 árvores + arbusto + grama, 12 pedras pintadas (Pedras2.fbx já com as raízes no lugar),
  4 luas + MoonSky. Falta: testar AuroraSky e MoonSky em Play, trocar a vegetação da ilha pelos modelos novos.

## FASES DA LUA (2026-12-13)
- `blender/moon_tex.py` pinta 4 luas (numpy): Padrão, Cheia (padrão mais clara + halo maior), Minguante (crescente com parede de pedra), Sangue. Saída `assets/moon/*.png`, `assets/meshes/Luas.fbx`, prévia `assets/previews/Luas.png`.
- Importadas no Studio (modelo `Luas` em ServerStorage); ids em `WorldConfig.Moon.Textures`.
- `Controllers/MoonSky.luau` (chamado pelo AmbienceController): BillboardGui na direção de `Lighting:GetMoonDirection()`, fase por `NightCount` (`WorldConfig.Moon.Cycle`), Lua de Sangue quando `BloodMoon`. Cria um Sky local e zera a lua padrão do Roblox.
- Visual conferido no Studio em modo de edição (script de teste). FALTA testar em Play com Rojo (o MoonSky ainda não foi sincronizado — Rojo estava desligado).
- Pedras2: a última exportação (raízes no lugar certo) NÃO foi importada; a vitrine `workspace.FloraVitrine` (y=900) ainda existe.

## FLORA NOVA COM TEXTURA PINTADA (2026-12-13) — fase 1 (estilo) pronta no Blender, ESPERANDO APROVAÇÃO
- Referência: vídeos NorrowStudios "Before vs After" (fazer o AFTER): copas de cartões de folhas serrilhadas
  (miolo escuro azulado, pontas claras), arbusto de samambaia verde vivo, pedras chanfradas com topo branco,
  laterais azul-lavanda, rachaduras azul-escuras, grama/musgo no topo.
- blender/flora_tex.py → assets/flora/tex/ (FolhasA/FolhasB atlas 2×2 com alfa, 4 cascas, prévia Flora_texturas.png).
- blender/flora2.py (modelos: Carvalho, Outono, Cerejeira, Pinheiro, Arbusto, Grama, Blocos, Colunas; pedras com
  textura única assada Pedra_<Modelo>.png) + flora2_preview.py → assets/previews/Flora2.png ([-- --fbx] exporta).
- Árvores APROVADAS. Pedras do vídeo (azuis) REPROVADAS → refeitas pelo PRINT do usuário: blender/rocks_shapes.py
  (12 formas em blocos facetados) + blender/rocks2.py (pintura assada única por pedra, musgo oliva discreto, SEM grama,
  raízes grudadas na pedra por raycast) → assets/previews/Pedras2.png. Esperando aprovação desta versão.
- Falta após aprovação: as outras árvores (salgueiro, bétula, bonsai, ancestral, morta, cipreste) e as 12 pedras,
  exportar FBX, Import 3D no Studio, trocar a vegetação da ilha (build_props/rebuild_flora) e conferir no Studio.

## AURORA BOREAL NO CÉU (2026-12-13, noite, outro PC) — FEITA, vista no Studio (modo edição)
- Texturas: blender/aurora_tex.py (numpy, headless) → assets/aurora/AuroraCortina.png e AuroraVeu.png (brancas com alfa,
  GIRADAS 90°: o Beam põe a altura da imagem ao longo do comprimento) → assets/meshes/Aurora_Ceu.fbx → Import 3D;
  ids em WorldConfig.Aurora.Textures (modelo importado em ServerStorage.Aurora_Ceu). Prévia: assets/previews/Aurora_texturas.png.
- Código: Controllers/AuroraSky.luau (5 fitas de Beams curvos, cortina ciano/verde + véu lilás, dobras em S que mudam de
  forma, giram pelo céu, raios rolando, cor correndo pela paleta; vermelha na Lua de Sangue). AmbienceController só chama
  AuroraSky.update (as cortinas de Neon antigas saíram). Números em WorldConfig.Aurora.
- Falta: ver no Play com a noite de verdade (DayNight); salvar o place (Ctrl+S) para guardar ServerStorage.Aurora_Ceu.
- Studio MCP deste PC estava desligado (0 ferramentas); testes foram pela barra de comandos (computer-use).

## MAGIAS NO DESIGN DOS VÍDEOS (2026-12-13, tarde) — FEITO e testado no Play
- 24 magias têm receita própria (estilo dos vídeos 1–8 de docs/REFERENCIA_JOGABILIDADE.md): Controllers/VFX/DesignCore.luau (peças: flare, flash, ring, shock, bolt, groove, rocks, darken, whiteout, release), DesignProjectile.luau (projétil em camadas: núcleo, casca, halo, hélice, túnel de anéis, órbitas, rastro), DesignA (fogo/natureza/vento), DesignB (gelo/raio/arcano), DesignC (estelar/vazio/luz/caos), SpellDesign.luau (índice; Has/Play com pcall).
- SpellVFX.Launch usa SpellDesign quando a magia tem receita (desliga com VfxConfig.Design.Enabled = false); as de Form (ThunderCrown, ArcBeam, FlameDash, SpearRain) seguem no SpellForms. SignatureFx só roda nas sem receita.
- Malhas novas no Blender: blender/vfx_design.py (TunnelRings, Helix, CutBurst, Snowflake, ShardSpray, FlameCrown, ThornRing, SkyStreaks) → Aurora_VFX.fbx (216). No Studio: ServerStorage.MeshAssets.Aurora_VFX (antigo em MeshAssets_Antigos).
- Ajustes do teste: Neon satura/escurece a cor (laranja não vira amarelo); shock ≤ 26 e ring ≤ 34 studs; Vazio usa a cor clara no Neon e a escura na fumaça; Fênix maior, sem anéis no voo.
- Teste: no Play (Cliente) definir _G.T(id, dist) na barra de comandos (ver Diário do Obsidian) e chamar _G.T('BuracoNegro', 40).
- Falta: ajuste fino com o usuário olhando; magias de Form ainda no visual antigo.


## VILA (2026-12-13): construções modeladas no Blender a partir dos prints do usuário
Lista: casa pequena (FEITA), casa média (FEITA), casa grande (FEITA), ferreiro (FEITO), igreja (FEITA), biblioteca (FEITA), guilda (FEITA), torre do mago (FEITA). VILA COMPLETA — falta decidir o lugar definitivo de todas (hoje em lugares provisórios perto da vila da Torre do Saber).
Pipeline: blender/vila_tex.py (texturas pintadas em numpy → assets/Vila/tex), vila_kit.py (Kit: UV em studs, 1 material = 1 MeshPart),
vila_parts.py (peças: Wall, timber_wall, roof, window, door, balcony, chimney, woodshed, props, ground), <modulo>.py com build(k) (ex.: casa_media.py), vila_texsheet.py (folha de conferência das texturas, 1024 px), vila_build.py -- <modulo> [--tex] → assets/previews/Vila_<modulo>.png (4 vistas) e assets/Vila/<Prefixo>.fbx.
Studio: Import 3D (Ancorado), colisão PreciseConvexDecomposition nas peças sólidas, FX_* invisíveis; Controllers/VillageFX.luau põe fumaça (FX_Fumaca) e luz (FX_Luz), números em Configs/VillageConfig.luau.
A base tem saia de 6 studs: encaixar o topo da terra ~1,5 acima do colisor do chão.
CasaMedia em workspace (-1191, 5.9, -378); Ferreiro em (-1147, 4.4, -406) (forja: __FX_Fogo = chamas + luz piscando, __Brasa = Neon; peças de ofício em blender/vila_oficio.py); CasaGrande em (-1211, 9.1, -278) (marcadores repetidos viram Fumaca2, Luz2... e o VillageFX aceita). CasaPequena está em workspace (perto da vila da Torre do Saber, lugar provisório); versões antigas em ServerStorage (CasaPequena_v1, CasaPequena_v2); a atual usa as texturas de 1024 px. Igreja em (-1195, 3.7, -434) (peças góticas em blender/vila_gotico.py; texturas Cantaria/Vitral/Rosacea/Relogio/Bronze em blender/vila_tex_igreja.py). Biblioteca em (-1215, 4.4, -520), SCALE 1.35 (74×54×51, maior que a CasaGrande 62×35×42; antiga em ServerStorage.Biblioteca_v1) (peças em blender/vila_saber.py: torre com cúpula de cobre, esfera armilar, estátuas, estandartes, postes; texturas Cobre/Estandarte em blender/vila_tex_biblioteca.py). Posicionar: exigir chão de Terrain e GetPartBoundsInBox vazio (há estruturas do Map, ex. Map.TorreBiblioteca.Masmorra_EsgotosDoPorto); pivô na altura MÁXIMA do terreno sob a planta. CasaGrande encosta em IlhaCeleste.Colisao.Tronco (ver no posicionamento final). Escala de construção: o módulo define SCALE e o Kit escala os pontos antes das UVs (texturas mantêm o tamanho; Telhado/Lenha escalam junto). Guilda em (-1295, 4.9, -534), SCALE 1.4 (69×44, 66 de altura com a bandeira; peças em blender/vila_guilda.py; texturas Brasao/Guilda em blender/vila_tex_guilda.py). timber_wall agora recua travessas e mãos-francesas (faces coplanares davam sombra preta / cintilação): reexportar as casas antigas pega a correção. TorreDoMago em (-1215, 8.1, -195) (86 de altura; peças em blender/vila_mago.py; runas "__Runa" = Neon azul pulsando e "__FX_Runa" = luz azul pulsando no VillageFX, números em VillageConfig.FX.Runa; escada em espiral com colisão). Posicionar com folga medida pela caixa (GetBoundingBox) das outras, não pelo pivô.
Falta: trocar as casas-caixa da vila (Ilha_Construcoes) pelas novas quando todas estiverem prontas.

## RETOMAR AQUI (2026-12-13, interface + minimapa + flora)
Feito:
- Imagens da UI no Blender: blender/ui_kit.py, ui_frames.py (molduras, faixa com dragões, runas, livro), ui_icons.py (9 medalhões, 33 ícones de magia, 9 marcadores), build_map.py (Mapa.png visto de cima), pack_ui.py (atlas Icones.png + Aurora_UI.fbx). Subidas no Roblox; ids em Configs/UiAssets.luau; casas do atlas em Shared/UiAtlas.luau (gerado).
- Código: UI/Skin.luau (novo), HUD (retrato + placa Nv + barras Vida/Mana), Grimoire + GrimoireRow (moldura, abas, pergaminho, cartões), Hotbar (Inventário de Magia), UI/Minimap.luau (novo; Main.client inicia Minimap no lugar de Compass — o arquivo Compass.luau ficou, sem uso).
- Testado em Play: HUD, hotbar e minimapa aparecem; corrigido: coração duplicado e minimapa vazando (ClipsDescendants).
- Flora: blender/flora.py (12 pedras + 9 árvores das referências), pbuild.py (PB separado), flora_preview.py (assets/previews/Flora_*.png), rebuild_flora.py. build_props.vegetation usa a flora por região. Materiais novos (Musgo, FolhaEscura, FlorRosa, FolhaSalgueiro, CascaClara, FolhaOuro, Cristal, CristalAmbar, Galho) em materials.py e WorldConfig.Island.Materials. Vegetação refeita (700 árvores, ~375 mil triângulos), IslandColliders.luau regenerado, Ilha_Vegetacao.fbx exportado, Pieces.Ilha_Vegetacao atualizado. Cópia da ilha antiga: D:/IlhaCeleste_antes_flora.blend.
Concluído em 13/12: Mapa novo importado (id 75967473250467), vegetação nova (12 pedras + 9 árvores, flora.py) importada e aplicada com Generate.island() (antiga em ServerStorage.Ilha_Vegetacao_antiga), grimório/HUD/minimapa verificados no Play. Minimapa agora é uma ImageLabel redonda com ImageRect (sem CanvasGroup). Grimório: ScreenGui com ZIndexBehavior Sibling. Câmera LIVRE: removido o travamento do mouse e o atalho Ctrl (CameraController só faz ombro + tremor). Gatilho TesteGrimorio removido do código.
Falta: salvar o place (Ctrl+S); Compass.luau sem uso (pode apagar); se a flora pesar no jogo, reduzir as 700 árvores em build_props.py.

Tarefa: **design das magias e armas no nível dos vídeos de VFX** (ver "Atualização 2026-12-13 (2)" no fim).
**Feito e testado no Studio (13/12, 01:40):** malhas importadas (ServerStorage.MeshAssets: Aurora_VFX 184,
Aurora_Items 120) e place salvo; as 12 armas montam pelo MeshLibrary; no Play: Prisão Glacial (leque de
cristais), Buraco Negro (impact frame + treliça/órbitas + rachaduras + pedras), Tempestade Elétrica (pilar),
Nova Estelar (gota de fitas), Lanças da Aurora, Coroa de Trovões (crescentes reduzidos depois do teste),
rastro da arma (corrigido: LightInfluence 0, antes saía escuro).
**Feito, NÃO testado no Play:** golpe pesado "HeavyIai" (saque de katana: agacha → corte → embainha) para
armas com `HeavyStyle = "Iai"` (Katana do Ocaso, Agulha Noturna) — clipe em blender/anim_r6.py; crescentes
reduzidos da Coroa; rastro claro.
**Falta:** testar com arma equipada de verdade (golpe pesado com a Katana do Ocaso, crítico → impact frame);
suportes das 6 armas novas no mundo (WorldSpot "Rack"); CharacterAnimator passou de 400 linhas (446) — dividir.
Testes no Play: a câmera agora é livre (mouse solto); cliques do computer-use funcionam.
Vídeos do TikTok: só abrir de novo quando o usuário pedir. Arquivos grandes vão para o disco D:.


﻿# Olhos de Aurora — contexto e prompt para continuar

Documento de passagem de bastão. Cole o **PROMPT** (no fim) no Claude Code, na pasta do projeto.

## PENDENTE (pedido de 2026-12-12, retomar quando o limite de 5h voltar)
O usuário pediu: assistir a 2 vídeos do TikTok e refazer no jogo a jogabilidade completa no estilo deles
(interface, design, magias e o jeito de usar, combate — "toda a jogabilidade").
- Vídeo 1: https://vt.tiktok.com/ZSGrhfPBx/ → id 7694134281936899359 (@yellowfello)
- Vídeo 2: https://vt.tiktok.com/ZSGrh2aUp/
- ✅ JÁ ASSISTIDOS (pelo Chrome do usuário; o navegador embutido levou 429 do TikTok). Tudo anotado em
  **`docs/REFERENCIA_JOGABILIDADE.md`** (HUD, magias, combate, plano em 6 fases).
- ✅ **Fase 1 (HUD) feita e vista no Studio — aguardando aprovação do usuário:** `UI/HUD` (barras
  ornamentadas Vida verde/Mana azul no topo + emblema losango com a cor do elemento da 1ª magia +
  linha Nv/título/XP + Aurora fina; stamina curta sob o personagem), `UI/Hotbar` (placas roxas com nome,
  placa da arma primeiro), `UI/Compass` (bússola no topo), `UI/Nameplates` (título + nome + vida sobre a
  cabeça). Os 10 slots com nome virão na Fase 3, quando houver mais magias. ✅ APROVADA pelo usuário.
- ✅ **Fase 2 (grimório flutuante) FEITA e vista no Studio (2026-12-12 15:3x):**
  `Controllers/VFX/FloatingBook.luau` — livro de peças aberto em V ao lado do ombro (capas de couro,
  páginas creme com 5 linhas de "texto", lombada, gema Neon com luz), balança; ao lançar folheia e a
  gema/luz pegam a cor da magia (`CharacterAnimator.cast(char, castTime, color)`; suporte também).
  `FloatingBook.track(model)` serve para testar num boneco no modo edição.
- ✅ **Fase 3 (magias novas + jeito de usar) FEITA e testada no Studio (15:45):**
  - `SpellConfig`: campos `Form` ("Self" | "Beam" | "Dash") e `Charge = {Max, MinMult, MaxMult}`;
    `ChargeWalkMult`, `ChargeTimeout`, `DashSlack`. 4 magias novas (Starter, MinRank 1):
    Coroa de Trovões (Raio, raios em volta do corpo), Lanças da Aurora (Sagrado, chuva de lanças,
    carrega), Feixe Arcano (Arcano, feixe em linha, carrega), Investida Flamejante (Fogo, avanço).
  - Servidor: `Services/SpellAim.luau` (NOVO: origem, ponto de impacto, pontas por forma);
    `SpellService` mede a carga ("ChargeStart" → "Combat"; o cliente não diz quanto carregou), anda
    devagar carregando, manda `Cast(id, de, até, mult)`; `SpellResolver.impact(..., opts {Mult, LineFrom})`
    acerta em faixa reta (feixe/investida) e a coroa acompanha o corpo. `SpellMath.chargeMult`.
  - Cliente: `VFX/SpellForms.luau` (NOVO: aura de carga com órbitas de runas, ThunderCrown, ArcBeam,
    FlameDash + dashMove, SpearRain); `SpellController` (isCharged/chargeStart/chargeRelease, auras por
    personagem); `InputController` (teclas 1–4: magia que carrega lança ao SOLTAR).
  - `DataTemplate` (só valor padrão, não o formato): hotbar inicial = Feixe, Coroa, Lanças, Investida.
  - Verificado: as 4 saem sem erro, gastam mana, entram em recarga; feixe carregado tirou 81 de um boneco.
  - Combos que encadeiam magias: não feito.
- ✅ **Hotbar de 10 placas (teclas 1–0)** — o usuário liberou mudar o save sem perguntar.
  `GameConfig.Data.SchemaVersion = 2`, `GameConfig.Hotbar = {Combat = 8, Support = 2}`;
  `Data/Migrations` passo [1] completa `Hotbar.Combat` até 8 com "". `SpellState`, `GrimoireRow`
  (tecla 10 = "0"), `UI/Hotbar` (placas de 84px, UIScale para caber na tela) e `InputController`
  usam os números do GameConfig. Testado: migração `MIGR true 2 8`, tecla 5 lança a Bola de Fogo.
- ✅ **Fase 4 (corpo a corpo)**: `Controllers/VFX/MeleeFx.luau` (NOVO: faíscas + clarão + corte +
  anel e soco de FOV no golpe forte, aparar, rastro de imagens na esquiva, avanço do golpe);
  `CombatConfig.Feedback` (LungeSpeed, HeavyLungeSpeed, AfterimageCount, HitSparkColor, ParryColor).
  Testado: M1 acerta com faíscas, esquiva mostra o rastro e gasta stamina.
- ✅ **Fase 5 (barra de chefe + viagem)**:
  - `UI/BossBar.luau` (NOVO): barra vermelha grande no topo com nome e vida em número, faixa amarela
    do dano recente. Mostra o modelo mais perto (70 studs) com atributo `BossName` que já apanhou ou
    quando o jogador está em combate. `DummyService` põe `BossName = "Boneco de Treino"` (não criei
    mobs nem chefes).
  - Viagem (tecla M): `Configs/TravelConfig.luau` (NOVO: recarga 20 s, 2,5 s concentrando, nível
    mínimo por região), `Services/TravelService.luau` (NOVO: confere nível, combate, recarga e se já
    está viajando; cancela se tomar dano; leva à praça (Hub) da região com raio até o chão, pulando
    árvores), remote `RequestTravel` (RemoteFunction, rate limit 2/2s), `UI/TravelMenu.luau` (NOVO:
    lista com "Atual" / "Nv. X" / "Viajar" e barra "Viajando...").
  - Testado: menu abre; viagem às Ruínas funcionou (pedido repetido → "Já está viajando.", região
    de nível alto → "Precisa do nível 12.").
  - Painel de status: o HUD já mostra Vida/Mana com número e Nv/título/XP; o menu Atributos (C) tem o
    resto. Não fiz painel separado.
- ✅ **Fase 6 (clima por região)**: `WorldConfig.Ambience.Strength = 1.7` e `MaxDensity = 0.5`; o
  `AmbienceController` reforça cor, saturação, contraste e névoa de cada região. `UI/RegionBanner.luau`
  (NOVO): nome grande da região + "Terras de <elemento>" com linhas douradas ao entrar (antes era só
  um aviso pequeno). Testado na viagem às Ruínas.
- ⚠️ Teste no Studio: no Play o mouse fica preso, então cliques do computer-use não funcionam (nem
  em menus). Para testar o servidor sem clicar: código temporário que lê um atributo do workspace
  posto no modo edição (lembrar de apagar o atributo antes de salvar).
- ⏭️ Próximo: ajustar tudo com o usuário vendo; combos de magias; talvez um painel de status próprio.

## Atualização 2026-12-13 — Colisão da ilha refeita (jogador flutuava / caía do mapa)
- Causa: as malhas do Blender vieram em blocos enormes (chão em pedaços de 432×432 studs; árvores,
  pedras e casas juntas em blocos de até 700×700). A colisão "PreciseConvexDecomposition" do Roblox
  vira poucos cascos convexos: tampava vales (flutuar) e deixava buracos (cair).
- Agora as malhas da ilha são SÓ VISUAIS (CanCollide/CanQuery falsos, menos a água). A colisão é:
  - chão: Terrain 0,35 stud abaixo da malha, da grade de alturas exata do Blender
    (`WorldGen/IslandHeights.luau`, gerado). Medido: erro médio 0,11 stud.
  - objetos: `workspace.IlhaCeleste.Colisao` com 2.650 formas invisíveis (caixa/cunha/cilindro) —
    troncos ("Tronco"), pedras ("Pedra"), paredes, telhados, pontes, postes ("Estrutura").
    Folhas, juncos, raízes e janelas não colidem. Dados em `WorldGen/IslandColliders.luau` (gerado).
  - `blender/export_collision.py` gera os dois arquivos (Blender em segundo plano, sem abrir):
    `blender --background blender/IlhaCeleste.blend --python blender/export_collision.py`
  - `WorldGen/IslandCollision.build()` aplica tudo no Studio (água → chão → formas → malhas →
    `snapMap`, que desceu 131 objetos do `Map` que estavam flutuando). Depois salvar o place.
  - Config em `WorldConfig.Island.Collision` (SinkBelowMesh, GroundThickness, VoxelBias = 2: o
    Roblox desenha o Terrain ~2 studs acima da ocupação escrita, medido).
- `Services/FallGuardService.luau` (NOVO): quem cair abaixo de y = -120 volta ao último chão firme
  (`WorldConfig.Island.FallRescue`). Testado: jogado a y = -300, voltou com a vida cheia.
- ⚠️ Barra de comandos do Studio guarda módulos já carregados (require em cache): para rodar uma
  versão nova, clonar o módulo (e o WorldConfig), requerer o clone e devolver o original.
- Como estudar: tocar o vídeo, capturar quadros com requestVideoFrameCallback + canvas numa folha de
  quadros (como foi feito com o vídeo das animações R6) e anotar: HUD (barras, hotbar, mapa), como se
  escolhe/lança magia (mira, carga, combos de teclas), câmera, movimento (dash, pulo, voo), combate
  corpo a corpo, efeitos.
- Regra: copiar MECÂNICAS e o estilo de interface, não nome, personagens, arte ou marca de outro jogo.
- Depois: escrever o plano em fases (cada fase: mostrar 1–2 capturas e esperar aprovação), começando
  pela fase de maior impacto (provavelmente magias + HUD).

## Atualização 2026-12-12 — Texturas, rios de água de verdade e luz
- `WorldGen/IslandLook` (rodar pela barra de comandos e salvar): `materials()` aplica materiais PBR (Grass, LeafyGrass nas copas, Rock/Basalt, Cobblestone, WoodPlanks, Plaster, telhas...) por sufixo de nome; `water()` enche os rios de **Terrain Water** (nadar, ondas, reflexo) a partir de `WorldGen/RiverWater` (gerado por `blender/export_water.py`) e põe névoa nas espumas; `lighting()` ajusta brilho, sombras, Bloom, SunRays e profundidade. Valores em `WorldConfig.Island.Materials/Water/Lighting`.
- Hitbox exata: `IslandLook.collision()` liga a colisão de árvores, pedras e vegetação e põe `PreciseConvexDecomposition` em toda MeshPart que colide (383 peças). Sem colisão só água, juncos e raízes (`NoCollidePrefixes`). O gerador procura o chão atravessando árvores/pedras (`GroundIgnorePrefixes`).
- A malha de água (`__Agua`) ficou invisível; a água visível é Terrain. `Lighting.Technology` não é mais editável nesta versão do Studio.
- Próximo passo possível: texturas próprias (MaterialVariant com imagens enviadas ao Roblox) para grama/pedra ficarem ainda mais detalhadas.

## Atualização 2026-12-12 — Personagem R6 + animações do Blender + rastros 2D
- **R6 forçado** por código (`GameConfig.Character.ForceR6`): `Services/CharacterService` cria `StarterPlayer.StarterCharacter` R6 e veste o avatar do jogador (`ApplyDescription`). Funciona sem publicar (as configurações de avatar do Studio só abrem em jogo publicado).
- **Animações feitas no Blender**: `blender/anim_r6.py` (cena "AnimR6", armadura R6Anim) gera 26 clipes → `Controllers/Anim/R6Clips.luau` (gerado, não editar à mão). Prévia: `blender/preview_anim.png`. Para mudar uma pose: editar o script e rodar no Blender pelo MCP.
- **`Controllers/CharacterAnimator`** reescrito para R6: locomoção (parado/andar/correr misturados pela velocidade, pulo, queda, voo, aterrissagem) + camada de ação (socos sem arma, cortes com arma, carga, bloqueio, esquiva, magia), encaixando o impacto do clipe nos tempos da arma. API igual à antiga + `track(model)`.
- **`Controllers/VFX/Smear`**: rastros 2D brancos estilo anime (arcos de corte, riscos de soco, lascas do chão, linhas de esquiva), disparados pelos Fx dos clipes.
- `StarterCharacterScripts/Animate` é um script vazio (desliga o Animate padrão).
- Pendente: `RigUtil` cobre mãos R6/R15; armas usam `RightGripAttachment` (o R6 tem); refinar poses que ficarem estranhas após jogar.

## Atualização 2026-12-12 — Ilha Celeste (mapa novo, feito no Blender)
- O mapa virou uma **ilha suspensa** com 7 regiões (Torre do Saber, Ruínas Ancestrais, Vilas do Rio, Montes da Guilda, Monte da Cachoeira, Yggdrasil, Planície Central reservada). `WorldConfig.Regions` já está no formato novo (campos `Hub`, `ExtraElements`, `Reserved`, `StartRegion/StartPoint`, `Island`).
- Geometria: `blender/` (Python rodado no Blender pelo addon MCP na porta 9876). `island_core.py` (contorno, regiões, estradas, alturas), `rivers.py` (rede de rios em árvore com meandros e nível em degraus), `build_terrain.py`, `build_props.py` (pontes nascem onde a estrada cruza o rio), `export_island.py` → `assets/IlhaCeleste/Ilha_*.fbx`. O `.blend` fica fora do git.
- Para rodar um script no Blender sem o MCP carregado: mandar `{"type":"execute_code","params":{"code":"exec(open(r'...').read())"}}` por TCP para 127.0.0.1:9876.
- No Studio (falta fazer e testar): importar os 8 FBX (Import 3D) → `Generate.clearOldTerrain()` → `Generate.island()` (alinha escala/posição por `WorldConfig.Island.Pieces`, colisão, água, mar de nuvens) → `Generate.content()` → salvar o place. **Se mexer na ilha no Blender, atualizar `Island.Pieces`** (medidas de cada coleção).
- **Testado no Studio (12/12):** os 9 FBX foram importados e montados, o place foi salvo, e begod e voo funcionam. O FBX não leva cor: a exportação separa cada objeto por material (`<obj>__<Material>`) e `Island.Materials` aplica cor e material. O Import 3D gira 180° (`Island.ImportYaw`).
- Para rodar `Generate` pela barra de comandos depois de mudar o código, o `require` devolve a versão antiga em cache. Use clones: troque `WorldConfig` por um `:Clone()` e dê `require` num clone do `Generate` colocado dentro de `WorldGen` (ver histórico).
- Novo: menu lateral de Configurações (tecla **P**, solta o mouse) com códigos (`CodeConfig`, `CodeService`, `UI/SettingsMenu`, `Controllers/FlightController`). Código `begod` (só Studio/dono): tudo no máximo + voo (F).
- Rojo 7.7.1 em `tools/rojo/`. O MCP do Studio só funciona com a opção de servidor MCP ligada no Studio.

## Estado anterior (2026-12-10)
Jogo Roblox (Luau, `--!strict`, Rojo 7.7.1): RPG de mundo aberto com magia. Branch de trabalho: `davi_dev`.

| Fase | Assunto | Estado |
|---|---|---|
| 1 | Base: dados, stats, remotes (`Net`) | feita, aprovada |
| 2 | Combate físico, dano, boneco de treino | feita, aprovada |
| 3 | Magia: 24 magias + suporte, Grimório, Provações | feita |
| 4 | Runas: mochila, coleta, Mesa, baús, bibliotecas | feita |
| 5 | Mundo: 11 regiões, dia/noite, Lua de Sangue, POIs | feita, mapa gerado e salvo |
| 6–9 | Economia/NPCs/missões, … (ver `PROMPT_Novo_RPG.md`) | **a fazer** |

A Fase 5 **não passou por code review formal** (ficou pendente por limite de uso). Vale rodar `/code-review` nela antes da Fase 6.

## Onde está tudo
- Prompt completo do projeto: `C:\Users\DaviGamarano\Documents\Mage Legends\Novo RPG\PROMPT_Novo_RPG.md` (e `Ideias_Mobs_e_Bosses.md`). Esses arquivos estão fora do repositório.
- Segundo cérebro (Obsidian): `C:\Users\DaviGamarano\Documents\Obsidian Vault\Olhos de Aurora\` — comece por `00 Índice.md` e `Backlog.md`; depois só a nota do assunto (`Arquitetura.md`, `Sistemas/*`, incluindo `Sistemas/Mundo.md`). Não está no repositório.
- `CLAUDE.md` (na raiz) tem as regras do projeto. Leia primeiro.

## Regras que valem sempre
- Responder em português. Trabalhar em fases; verificar tudo visual no Studio.
- **Não criar mobs nem bosses** (só o boneco de treino). `GameConfig.Flags.EnemiesEnabled = false`.
- Todos os números de gameplay em `ReplicatedStorage/Configs/*`. Servidor decide tudo; todo remote passa por `Services/Net` (rate limit em `GameConfig.RateLimits` + `Net.Validate`).
- Pedir aprovação antes de mudar o esquema do save (`Data/DataTemplate.luau`), apagar sistemas ou trocar a arquitetura.
- Módulos com uma responsabilidade; passou de ~400 linhas, dividir.
- Não mexer em `Documents\Mage Legends\MageLegends` (só leitura). `/ship` e `/steward` só o usuário digita; sem push sem pedido.
- Modo automático autorizado: ao terminar uma fase (testada, revisada, cofre atualizado, 1–2 capturas), seguir para a próxima.

## Como trabalhar
- Rojo: `rojo-serve.cmd` (porta 34872). O binário fica em `tools\rojo\` (ignorado pelo git; baixe a versão 7.7.1 se faltar). No Studio, abrir **`OlhosDeAurora.rbxlx`** (raiz do repositório) e conectar o plugin do Rojo.
- O mapa (Terrain e a pasta `workspace.Map`) vive no `.rbxlx`, não no Rojo. Para regenerar: no Studio, modo Edit, via MCP, `require(ServerScriptService.WorldGen.TerrainGen).generate(...)` em partes e depois `Generate.content()`; salvar o place.
- Studio MCP (`.mcp.json`): `execute_luau`, `start_stop_play`, `screen_capture`. Dicas:
  - `require` no `execute_luau` cria cópia separada do módulo; teste por remotes, atributos e `ServerStorage.DevHooks` (bindables: `DamagePlayer`, `Equip`, `UnlockAllSpells`, `SetElement`, `Refill`, `GiveItem`, `SetClock`).
  - Mudança em código de servidor exige reiniciar o Play.
  - Para ver o ProximityPrompt, aponte `workspace.CurrentCamera.CFrame` para o objeto; segurar E além do `HoldDuration` dispara duas vezes (use `PromptGuard`).
  - Para screenshots, ponha a câmera em Scriptable logo antes.

## Arquitetura (resumo)
- Servidor: `Main.server.luau` carrega os serviços na lista `ORDER` (Init e Start). Serviços em `ServerScriptService/Services/` (Net, DataService, StatsService, DamageService, Combat/Spell/Trial/Rune/Gather/Chest/Library/Inventory, WorldService, DayNight, BloodMoon, POI…).
- Mundo: `ServerScriptService/WorldGen/*` gera o mapa em modo Edit. Objetos de jogo são marcadores `WorldSpot`, e o `WorldService` os transforma no objeto real quando o jogo começa.
- Cliente: `StarterPlayerScripts/Main.client.luau` (lista `ORDER`), `Controllers/*` e `UI/*`.
- Configs: `ReplicatedStorage/Configs/` (WorldConfig, RuneConfig, SpellConfig, ElementConfig, ItemConfig…).
- Save: ProfileStore. Esquema em `Data/DataTemplate.luau` (já tem Quests, Gems, Oaths, LastAltar, StoryAct, EndingChoice, Settings, Coroas, Equipment).

## Backlog curto
- Rodar code review da Fase 5.
- Fase 6 em diante (ver prompt do projeto).
- Mundo: modelos reais no lugar do greybox; abrir a barreira da Cidadela no Ato 5 (Fase 8); aurora com Beams/textura.
- Provação: variantes de enigma; visual das tochas por jogador; stub da MeshLibrary de VFX; ajuste da pose de conjuração.

---

## PROMPT (copie daqui)

```
Estou continuando o jogo Roblox "Olhos de Aurora" (Luau). Antes de qualquer coisa:
1. Leia CONTINUAR_AQUI.md e CLAUDE.md na raiz do projeto.
2. Leia o prompt completo em C:\Users\DaviGamarano\Documents\Mage Legends\Novo RPG\PROMPT_Novo_RPG.md (e Ideias_Mobs_e_Bosses.md) e o cofre do Obsidian (00 Índice.md, Backlog.md e Sistemas/Mundo.md).
3. Estamos na branch davi_dev. As Fases 1 a 5 estão feitas; a Fase 5 ainda não teve code review.

Tarefa: rode /code-review na Fase 5 (WorldGen, WorldService, DayNightService, BloodMoonService, POIService, AmbienceController, WorldConfig) e corrija o que achar. Depois siga para a Fase 6 em modo automático, conforme o prompt do projeto: ao terminar cada fase, testar no Studio, revisar o código, atualizar o cofre (nota do assunto, Diário e Backlog) e mandar 1–2 capturas, sem esperar aprovação.

Regras: responda em português; não crie mobs nem bosses; números de gameplay em Configs; servidor decide tudo e todo remote passa por Net; peça aprovação antes de mudar o esquema do save, apagar sistemas ou trocar a arquitetura; não faça push sem eu pedir.
```

## Atualização 2026-12-13 (2) — Design das magias e armas (vídeos de VFX)
Pedido: magias e armas no nível dos vídeos (8 vídeos anotados em `docs/REFERENCIA_JOGABILIDADE.md`,
seção "Design das magias e armas"), feitas no Blender, e animações de combate inspiradas neles.
**Feito (código, NÃO verificado no Studio ainda):**
- Blender (headless): `blender/aurakit.py` (kit copiado do Mage Legends), `vfx_base.py` (28 malhas que as
  magias antigas já pediam), `vfx_new.py` (18 malhas novas: Crescent, CrystalFan, CrystalCrown, Star4,
  Starburst, Cracks, Lattice, Meridians, Orbit, InkStreaks, LightSpear, PillarStrands, TearDrop,
  PetalBloom, Rock, SpeedCone...), `weapons.py` (as 6 armas refeitas + Katana do Ocaso, Agulha Noturna,
  Lua de Filigrana, Chama Alva, Espinha Abissal, Lótus Carmim), `build_arsenal.py`.
  Gerar: `blender.exe --background --factory-startup --python blender/build_arsenal.py [-- --preview]`
  → `assets/meshes/Aurora_VFX.fbx`, `Aurora_Items.fbx`, `src/ReplicatedStorage/Shared/MeshRigData.luau`.
- Jogo: `Shared/MeshLibrary` (RootRef/UpRef/FwdRef, igual ao Mage Legends; Publish no Main.server),
  `Controllers/VFX/MeshLibrary` virou ponte (as magias antigas passam a usar as malhas),
  `ItemVisuals` monta as armas do Blender (Grip na mão, Tip, brilho, cores do rastro),
  `VFX/SignatureFx` (camadas por magia: gelo, vazio, pilar, estelar, raio, vento), `VFX/ScreenFx`
  (impact frame mangá preto/branco → estrela colorida, Tier ≥ 4 e crítico corpo a corpo),
  `SpellForms` (lanças de luz de malha, crescentes na Coroa, clarões no Feixe, cone na Investida),
  `MeleeFx` (rastro colorido por arma + crescente no golpe forte), `Configs/VfxConfig`,
  6 itens novos no `ItemConfig` + suportes no Sandbox.
**Falta:** (1) importar no Studio: Import 3D `assets/meshes/Aurora_VFX.fbx` e `Aurora_Items.fbx` →
mover para `ServerStorage.MeshAssets` → salvar; (2) testar magias/armas no Play e tirar capturas;
(3) prévias no Blender (`--preview`); (4) suportes das armas novas no mundo (WorldSpot "Rack");
(5) animações novas (saque/embainhar da katana, golpe pesado em crescente).
**Atenção:** a memória comprometida do PC ficou presa no limite (≈29,5/29,8 GB, só ~11 GB em
processos) depois das abas de vídeo do TikTok — o Blender morreu com MemoryError. Reiniciar o PC resolve.

## Vila posicionada (13/12)
- Vila em anel em volta da praça (-1195, -140), entre a Torre do Saber e o nascimento: Biblioteca (-1284,-213), Igreja (-1202,-232), Guilda (-1128,-170), CasaGrande (-1198,-45), CasaMedia (-1278,-62), Ferreiro (-1118,-72), TorreDoMago (-1308,-135), CasaPequena (-1240,5). Todas viradas para a praça.
- Casas antigas sem textura + biblioteca antiga (malha Torre_Biblioteca_VilaEsquerda) e seus 65 colisores → ServerStorage.VilaAntiga. A Torre do Saber foi separada (blender/separa_torre_saber.py) e reimportada sozinha.
- Árvores dentro das construções (+10) e num raio de 70 da praça apagadas no IlhaCeleste.blend (blender/limpa_vegetacao_vila.py; cópia antes em IlhaCeleste_antes_vila.blend); colisores Tronco → ServerStorage.VilaAntiga.ColisaoVegetacao.
- ATENÇÃO importar FBX da ilha: o importador muda escala/giro. Corrigir como Generate.island (giro 180°, ScaleTo pela caixa de blender/mede_fbx.py, PivotTo pelo centro).
- Falta: VilaLeste_A/B e PostoGuilda (outras vilas antigas sem textura) não foram mexidas; caminhos da estrada até a praça.

- TorreDoMago agora SUBSTITUI a Torre do Saber: pivô (-1360, 38.3, -360), ScaleTo x3.41 (292 de altura). Torre do Saber antiga em ServerStorage.VilaAntiga. Luzes das runas (LightRange 9) não escalam com o modelo.

- Construções (exceto TorreDoMago) agora em ESCALA 2x via ScaleTo, reposicionadas: Biblioteca (-1278,-214), Guilda (-1144,-334), Igreja (-1227,-258), CasaGrande (-1200,-20), CasaMedia (-1334,-76), Ferreiro (-1045,-26), CasaPequena (-1324,34). Árvores limpas por blender/limpa_vegetacao_vila.py (ZONES).

## 2026-12-13 — vila pelo plano de distribuição
- Script do layout: tools/studio/vila_layout.lua (achatar numa linha e rodar na barra de comandos). Dados: assets/Vila/layout_vila.json (usado por blender/limpa_vegetacao_vila.py).
- Novos modelos Blender: praca, horta, poste_tocha, cerca, muro_pedra, carroca (vila_adornos.py, vila_tex_praca.py). Modelos-base dos adornos em ServerStorage.VilaModelos.
- Masmorra_EsgotosDoPorto movida para (-1051,-346). CasaPequena2/3 = cópias da CasaPequena.
