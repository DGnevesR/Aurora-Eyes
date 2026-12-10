# Olhos de Aurora — contexto e prompt para continuar

Documento de passagem de bastão. Cole o **PROMPT** (no fim) no Claude Code, na pasta do projeto.

## Estado atual (2026-12-10)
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
