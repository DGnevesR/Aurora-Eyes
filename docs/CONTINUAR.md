# Continuar no outro computador (14/12/2026)

Guia para o Claude retomar o trabalho do **Olhos de Aurora** (repo `Aurora-Eyes`, branch `davi_dev`).
Leia também o `CLAUDE.md` da raiz (regras do projeto). Responda ao usuário em português.

> O cofre do Obsidian (`Documents\Obsidian Vault\Olhos de Aurora\`) fica **só no outro computador**.
> Se ele não existir nesta máquina, use este arquivo como resumo do que foi feito.

## Como rodar
1. `git pull` na branch `davi_dev`.
2. Rojo 7.7.1 (o binário não vai no git: baixe em https://github.com/rojo-rbx/rojo/releases e ponha em `tools/rojo/rojo.exe`).
   `tools\rojo\rojo.exe serve default.project.json` (porta 34872) e conecte o plugin do Rojo no Studio.
3. Abra `OlhosDeAurora.rbxlx` no Studio (o mapa fica no place; os scripts vêm do Rojo).
4. Imagens da UI: `blender/build_ui.py` com Blender 4.5 LTS em modo `--background` (o PC antigo tem GPU Intel HD 4600, o Blender 5.x não abre a interface lá).

## O que foi feito nesta sessão (tudo testado no Play)
- **HUD novo** (`UI/HudStatus.luau`): retrato em losango, barras de HP verde e MP azul em seta, plaquinha "Nv.". Aprovado.
- **Minimapa**: moldura nova de pedra e bronze (`Bussola`, render em `blender/ui_frames.py` → `bussola_fiel`) e grade tracejada (`UI/Minimap.luau`). **Falta o usuário aprovar.**
- **Barra de 5 slots** (`UI/Hotbar.luau`): Arma, Escudo, Magia 1, Magia 2, Magia de suporte.
  - Arma/Escudo: tecla empunha ou guarda nas costas (remote `ToggleEquip`).
  - Teclas trocáveis no menu ⚙ (`KeybindConfig`, `KeybindService`, `Controllers/Keybinds`), salvas em `Settings.Keybinds`.
- **Escudo de Madeira** (`EscudoMadeira`): bloqueio corta 90% e gasta 0,6× de stamina.
- **Inventário** (tecla **I**, `UI/InventoryMenu.luau`, ícones 3D em `UI/ItemIcon.luau`):
  - Equipamento com 10 slots em volta do boneco, quadro de Atributos, Arsenal e Itens Gerais.
  - Campo novo no save: **`Arsenal`** { ItemId: quantidade } (aprovado pelo usuário).
  - Remote `EquipItem`: só equipa o que o jogador tem.
  - **Armaduras provisórias**: Couro, Malha e Placas (elmo, peitoral, calças, botas, luvas) + 2 capas, amuleto e anel.
  - `Defense` no ItemConfig: dano físico × 100 / (100 + Armadura).
  - Baú de teste "Pegar armaduras": o `WorldService` cria o baú sozinho ao lado da fileira de suportes de armas (ou usa um marcador `Kind = ArmorChest`, se o mapa tiver).
    **Não testado**: o Studio caiu antes. Confira no Play se o baú aparece e se o console não mostra erro.
  - O place NÃO foi salvo no fim da sessão; o `OlhosDeAurora.rbxlx` do git é o da manhã de 14/12 (os scripts vêm do Rojo, então não faz diferença).
  - A tecla I usa prioridade alta porque a câmera do Roblox usa I para zoom.
- **Código `begod`** (menu ⚙, só no Studio): agora dá também todos os equipamentos (`AllEquipment`).

## Próximos passos (Backlog)
- [ ] Usuário aprovar no jogo: minimapa novo e tela de Inventário.
- [ ] **Armaduras no corpo**: hoje só aparecem como ícone. Precisam de modelos (Blender) e de solda no personagem.
- [ ] **Conjuntos de equipamentos**: o usuário está gerando no Gemini 6 conjuntos completos (16 peças cada: 6 armas, escudo, grimório, elmo, peitoral, calças, botas, luvas, capa, amuleto, anel).
  - Conjuntos: Ossuário (caveira e esqueleto negros, o favorito), Carmesim, Penumbra, Solar, Geleira, Sagrado.
  - Quando ele mandar as imagens: modelar no Blender, exportar e colocar em `ReplicatedStorage.Assets.Items[ItemId]` (o `ItemVisuals` usa o modelo pronto se existir).
  - Ideia de raridades: Geleira = Incomum, Penumbra = Raro, Carmesim/Sagrado = Épico, Solar = Lendário.
  - Cuidado com plágio: nada de copiar armas famosas.
- [ ] Onde o jogador ganha escudo e armaduras no jogo (hoje: suportes, baú de teste, begod).
- [ ] Ícone de verdade das Coroas de Prata; ferreiro (Fase 8).
- [ ] Modelo real do escudo e animação de sacar/guardar arma.

## Regras que o usuário já deu
- Nada visual sem ver no Studio; trabalhar por fases.
- Pedir aprovação antes de mudar o esquema do save, apagar sistemas ou trocar a arquitetura.
- Não criar mobs/bosses. Números de jogo ficam nos Configs. O servidor decide tudo (remotes pelo `Services/Net`).
- Push só quando o usuário pedir.
