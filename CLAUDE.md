# Olhos de Aurora (nome provisório) — instruções para o Claude

Jogo Roblox (Luau): RPG de mundo aberto com magia. O usuário escreve em português — responda em português.
Prompt completo do projeto: `C:\Users\DaviGamarano\Documents\Mage Legends\Novo RPG\PROMPT_Novo_RPG.md`.

## Segundo cérebro (LEIA PRIMEIRO)
Cofre do Obsidian: `C:\Users\DaviGamarano\Documents\Obsidian Vault\Olhos de Aurora\`
1. Comece por `00 Índice.md` e `Backlog.md`.
2. Leia só a nota do assunto da tarefa (`Arquitetura.md`, `Sistemas/*`).
3. Ao terminar uma tarefa: atualize a nota do assunto, `Diário.md` e `Backlog.md` (curto).
NÃO mexa na pasta `Mage Legends` do cofre nem no projeto `Documents\Mage Legends\MageLegends` (só leitura, para copiar VFX).

## Regras do projeto
- Trabalhar em fases; ao fim de cada fase parar, mostrar (1–2 capturas do Studio) e esperar aprovação.
- Nada visual sem verificar no Studio.
- Pedir aprovação antes de: mudar o esquema do save, apagar sistemas, trocar a arquitetura.
- **Não criar mobs nem bosses** (só o boneco de treino). `GameConfig.Flags.EnemiesEnabled = false`.
- Todos os números de gameplay em `ReplicatedStorage/Configs/*`.
- Servidor decide tudo. Todo remote passa por `Services/Net` (rate limit em `GameConfig.RateLimits` + `Net.Validate`).
- Modelos de armas/armaduras: `ReplicatedStorage.Assets.Items[ItemId]` com `Grip`/`Tip`; placeholder se faltar.
- Módulos com responsabilidade única; passou de ~400 linhas, dividir.
- `/ship` e `/steward` só o usuário digita. Não fazer push sem pedido.

## Ferramentas
- Rojo 7.7.1: `rojo-serve.cmd` (porta 34872) ou `tools\rojo\rojo.exe build default.project.json -o build\OlhosDeAurora.rbxlx`.
- O mapa (Terrain, regiões) vive no `.rbxl`, não no Rojo.
- Studio MCP (`.mcp.json`): rodar código, Play, capturas. Verificar por código e tirar no máximo 1–2 fotos.
