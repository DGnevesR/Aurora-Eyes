# Plano técnico — Fichário de Cartas (mecânica central)

Inspirado na mecânica de "fichário de cartas com escassez" de um anime. Copiamos só as **regras**.
Nomes de cartas, feitiços, lugares e arte são nossos, como já é regra do projeto: nada de
"Greed Island", "Accompany", "Steal" etc. no jogo.

Status: **PLANO — nada implementado ainda.** Muda o formato do save (v2 → v3), então precisa da
aprovação do dono antes de começar.

---

## 1. O que o projeto já tem (e como o Fichário se encaixa)

| Peça existente | Como é hoje | O que muda |
|---|---|---|
| `Services/Net` | Todo remote passa por ele: rate limit (`GameConfig.RateLimits`) + `Net.Validate` | Os remotes novos usam o mesmo caminho |
| `Services/DataService` + `ProfileStore` | Trava de sessão, `Migrations.run` antes do `Reconcile`, save v2 | Save v3 com `Binder`; usa também `ProfileStore:GetAsync` e `MessageAsync` |
| `Services/InventoryService` | `Inventory: ItemId → quantidade` (materiais, essências, fragmentos, runas) | Vira o **"lado materializado"** dos materiais. Nada mais entra direto nele |
| Fontes de item | `InventoryService.add` chamado por Chest, Gather, BloodMoon, Code, Rune, Dev | Todas passam a chamar `CardGrant.grant(...)`, a porta única |
| `Services/EquipmentService` | Equipa **qualquer** arma do `ItemConfig`, sem checar posse (pendência da "Fase 8") | Passa a exigir arma **materializada** (`OwnedItems`) |
| Mobs e chefes | Desligados (`EnemiesEnabled = false`; regra: não criar) | Drops de chefe ficam para depois. Fontes agora: baús, coleta, Lua de Sangue, bibliotecas, provas, códigos e loja |
| `GameConfig.Flags.PvP = false` | Jogadores não se ferem | Feitiços hostis (roubo e rastreio) têm flag e zonas seguras próprias (ver §6) |

Padrão do projeto que o plano segue:
- serviços vanilla com `Init`/`Start` carregados em ordem por `Main.server.luau`; sem Knit/Flamework;
- configs em `ReplicatedStorage/Configs`;
- matemática pura compartilhada em `Shared`;
- UI em `StarterPlayerScripts/UI` com `Theme`;
- no máximo ~400 linhas por módulo.

---

## 2. Regras do jogo, traduzidas

- **Fichário** (tecla **B**): duas seções.
  - **Slots Fixos `#000–#099`**: cada número aceita uma carta exata (catálogo em `CardConfig`).
    Completar os 100 é o objetivo de coleção.
  - **Slots Livres (45)**: duplicatas, cartas de feitiço e cartas temporárias. Cheio = não guarda
    mais nada sem descartar, vender ou usar.
- **Cardificação**: todo item ganho vira carta ao entrar no jogador.
  - Ao chegar, a carta vai para o seu Slot Fixo se ele estiver vazio; senão, para um Livre.
- **Materializar**: carta → item de verdade.
  - Vai para a mão: arma em `OwnedItems`, material em `Inventory`, consumível usado na hora.
  - **Não volta a ser carta.**
- **Cartas de feitiço**: uso único. São utilidade, espionagem, roubo, defesa e movimento.
- **Limite global**: cartas de rank alto têm um número máximo de cópias existindo no jogo inteiro.
  Esgotou → o drop dela é trocado por outra coisa até uma cópia ser destruída ou materializada.

---

## 3. Dados do jogador (save v3, ProfileStore)

```lua
Binder = {
    -- Slot fixo ocupado → carta. Chave = número do slot com 3 dígitos ("000".."099").
    -- Dicionário (não array) para não ter "buracos" (regra do ProfileStore).
    Fixed = {} :: { [string]: Card },
    -- Slots livres: array compacto (sem buracos), no máximo CardConfig.Binder.FreeSlots.
    Free = {} :: { Card },
    -- "Cartas no ar": chegaram com o fichário cheio. No máximo 5; expiram (ver §8, decisão 3).
    Overflow = {} :: { Card },
},
-- Carta = { Uid: string, Id: string, Count: number, Serial: number?, Src: string, At: number }
--   Uid     GUID gerado só no servidor (HttpService:GenerateGUID). Identifica a carta.
--   Count   pilha (1 para cartas únicas; materiais empilham até CardConfig.Cards[Id].Stack)
--   Serial  só em carta com limite global: número da cópia (1..Limite) no razão (§5)
--   Src     origem ("Bau:...", "Coleta", "Roubo:<UserId>", "Codigo:..."), para auditoria
--   At      os.time() de quando entrou

OwnedItems = {} :: { [string]: number },          -- itens materializados que não são material (armas)
SpellCardCooldowns = {} :: { [string]: number },  -- feitiço → os.time() em que libera (persistente)
Wards = {} :: { [string]: number },               -- proteção ativa → os.time() em que acaba
Encounters = {} :: { [string]: number },          -- UserId (texto) → último encontro (até 100, mais antigos saem)
CardLog = {} :: { string },                       -- últimas 30 movimentações (auditoria / suporte)
```

- **Migração v2 → v3** (`Migrations[2]`): cria o `Binder` vazio.
  - O `Inventory` atual fica como está, como materiais já materializados.
  - A arma equipada hoje entra em `OwnedItems`, para ninguém perder o que já usa.
- **Feitiços ativos de curta duração** (escudo de 60 s, rastro de 30 s) ficam só na memória do
  servidor, não no save.
- **Contra duplicação (duping):**
  1. A **trava de sessão do ProfileStore** impede o mesmo perfil aberto em dois servidores.
  2. **Um único escritor**: só `BinderService` mexe em `data.Binder`. Todo o resto pede a ele.
  3. **Uid por carta**: mover, descartar, materializar e roubar sempre citam o `Uid`, nunca
     "o slot que o cliente disse".
  4. **Transferência entre dois jogadores** (roubo; troca no futuro) acontece numa única função,
     no mesmo servidor e no mesmo quadro: tira de A, põe em B, grava no `CardLog` dos dois e
     pede `profile:Save()` dos dois.
  5. O ProfileStore não salva dois perfis de forma atômica. Se o servidor cair entre os dois
     saves, pode nascer uma cópia. Para **cartas limitadas**, o razão global (§5) diz quem é o
     dono de cada `Serial`. Ao carregar o perfil, carta limitada com dono diferente no razão vai
     para quarentena e é removida. Para cartas comuns, o risco é aceito (não quebra a escassez).

---

## 4. Catálogo (`ReplicatedStorage/Configs/CardConfig.luau`)

```lua
CardConfig.Binder = { FixedCount = 100, FreeSlots = 45, OverflowMax = 5, OverflowMinutes = 10 }
CardConfig.Ranks = {  -- limite padrão de cópias no jogo inteiro (nil = sem limite)
    SS = { Limit = 3 }, S = { Limit = 10 }, A = { Limit = 30 }, B = {}, C = {}, D = {}, E = {},
}
CardConfig.Cards = {
    -- Kind: "Item" (vira ItemConfig), "Material" (vira Inventory), "Consumivel", "Feitico"
    EspadaCurta = { Number = 12, Rank = "D", Kind = "Item", ItemId = "EspadaCurta", Stack = 1 },
    RunaDeSangue = { Number = 71, Rank = "A", Kind = "Material", ItemId = "RunaDeSangue", Stack = 1 },
    Essencia_Fogo = { Number = nil, Rank = "E", Kind = "Material", ItemId = "Essencia_Fogo", Stack = 20 },
    -- ... (os 100 números são conteúdo: ver etapa 2)
}
```

- `Number = nil` → a carta **não tem** Slot Fixo e vive só nos Livres.
- Materiais comuns empilham, senão 45 slots enchem com 3 essências.
- Os 100 Slots Fixos são **conteúdo a desenhar**: hoje existem 7 armas, 3 materiais, 9 essências,
  runas e fragmentos de magias. Proposta: começar com ~30 números ocupados e o resto reservado.
- `Shared/CardMath.luau` (puro, usado no servidor e na UI): `placementFor`, `canAccept`,
  `freeCount`, `stackInto`. A UI prevê o resultado e o servidor decide igual.

---

## 5. Limite global de cópias

**Fonte da verdade: DataStore comum com `UpdateAsync`** (`CardLedger`, uma chave por carta
limitada). **MemoryStore só como cache** e **MessagingService para avisar** os outros servidores.

| Opção | Atômico entre servidores | Durável | Serve para |
|---|---|---|---|
| `DataStore:UpdateAsync` | sim, por chave (transação com nova tentativa) | sim | **dono de cada cópia** (verdade) |
| `MemoryStoreService` (HashMap/SortedMap) | sim (`UpdateAsync`) | **não**: expira (máx. 45 dias), sem garantia de persistência | cache rápido de "quantas existem" e trava curta |
| `OrderedDataStore` | só incremento | sim | ranking. Não guarda dono por cópia; não serve |

Formato da chave `Card:<Id>` no `CardLedger`:

```lua
{ Limit = 10, Serials = { ["1"] = { Owner = 123456, Uid = "...", At = 1765000000, State = "Held" }, ... } }
-- State: "Pending" (reservada, ainda não entrou no perfil) | "Held" (no fichário de Owner)
```

Fluxo de um drop limitado (`CardLedgerService.reserve(player, cardId)`):

1. Olha o cache (MemoryStore `CardCounts`). Se diz "esgotado" há menos de 30 s, nega sem tocar
   no DataStore.
2. `UpdateAsync` na chave: escolhe o primeiro `Serial` livre e grava `Pending` com o `Owner`.
   - Se não tem livre, tenta liberar um `Pending` com mais de 10 min (servidor caiu no meio).
3. Põe a carta no Binder com aquele `Serial`. Depois, outro `UpdateAsync` muda para `Held`.
   - Se o servidor cair entre os dois passos, sobra um `Pending` que a regra do item 2 libera.
     **O erro é sempre para menos cópias, nunca para mais.**
4. Atualiza o cache e publica `CardLedger:<Id>` no MessagingService, para o "3/10 existem" da UI.

Para liberar uma cópia (materializar, descartar, carta no ar que expirou, quarentena),
`UpdateAsync` apaga o `Serial`.

Roubo de carta limitada: `UpdateAsync` troca o `Owner` do `Serial` **antes** de concluir a
transferência no Binder. Se o razão falhar, o roubo não acontece.

**Conferência periódica:** se uma carta ficar "esgotada" muito tempo, o servidor lê com
`ProfileStore:GetAsync` (só leitura) os perfis dos donos e libera os `Serial` que não estão mais
lá (rollback, quarentena).

**Limites do Roblox:** escrever na mesma chave do DataStore tem intervalo mínimo de alguns
segundos. Cartas SS/S/A caem raramente, então cabe. As tentativas ficam numa fila com espera
crescente. Se o DataStore estiver fora, a carta limitada **não cai** (falha segura) e o jogo
avisa "a sorte não sorriu".

---

## 6. Cartas de feitiço (nomes nossos, provisórios)

| Carta | Efeito | Alvo | Bloqueada por Guarda? |
|---|---|---|---|
| **Elo** | Teleporta até um jogador já encontrado (`Encounters`) e online no servidor | jogador | não |
| **Mão Leve** | Rouba 1 carta aleatória dos Slots **Livres** do alvo (nunca dos Fixos) | jogador a ≤ 20 studs | sim |
| **Rastro** | Mostra por 60 s a região e a direção do alvo na bússola | jogador encontrado | sim |
| **Atração** | Puxa você até o jogador mais próximo dentro de 150 studs | automático | não |
| **Espiar** | Mostra o fichário do alvo (só leitura) por 15 s | jogador a ≤ 30 studs | sim |
| **Selo de Guarda** | Bloqueia o próximo feitiço hostil, ou todos por 10 min (rank decide) | você | — |
| **Retorno** | Volta à praça de uma região já visitada | você | não |

- Execução: `CastSpellCard(uid, targetUserId?)` → `SpellCardService`.
  - Confere: a carta é sua e é feitiço; recarga em `SpellCardCooldowns`; fora de combate quando
    a carta exigir; alvo válido (encontrado, distância, online, fora de zona segura); `Wards` do
    alvo.
  - Só então **consome a carta**, aplica o efeito e avisa os dois lados.
- **Encontro** (`EncounterService`): dois jogadores a ≤ 40 studs por 3 s registram um ao outro.
- **Zonas seguras**: praças das regiões e Altares, onde roubo e espiar não funcionam. Flag nova
  `GameConfig.Flags.HostileCards`, separada do `PvP` (que é dano).
- Os efeitos ficam em `SpellCardEffects.luau`, um por função, para o `SpellCardService` não
  passar de 400 linhas.

---

## 7. Onde fica cada arquivo

**ReplicatedStorage**
- `Configs/CardConfig.luau`: catálogo, ranks, limites, tamanho do fichário, feitiços (números,
  alcance, recarga).
- `Shared/CardMath.luau`: regras de slot, puras.
- `Shared/Keys.luau`: remotes `BinderAction` (RF), `CastSpellCard` (RF), `BinderSync` (RE,
  servidor → cliente), `CardLedgerInfo` (RF, "x/y existem"); atributo `Wards`.
- `Configs/GameConfig.luau`: `SchemaVersion = 3`, `RateLimits` dos remotes novos,
  `Flags.HostileCards`.

**ServerScriptService**
- `Data/DataTemplate.luau` e `Data/Migrations.luau`: save v3 (§3).
- `Services/Cards/BinderService.luau`: único escritor do Binder. Faz `add`, `remove`, `move`,
  `transfer`; replica por `BinderSync` (foto inteira ao carregar, depois só as mudanças).
- `Services/Cards/CardGrant.luau`: porta única de entrada, `grant(player, itemId, n, src)` →
  carta. Substitui as chamadas diretas de `InventoryService.add` nas fontes.
- `Services/Cards/MaterializeService.luau`: carta → item, sem volta (Inventory, OwnedItems ou
  uso imediato).
- `Services/Cards/CardLedgerService.luau`: limite global (§5).
- `Services/Cards/SpellCardService.luau` e `SpellCardEffects.luau`: feitiços (§6).
- `Services/Cards/EncounterService.luau`: quem encontrou quem.
- `Services/EquipmentService.luau`: passa a exigir `OwnedItems`.

**StarterPlayerScripts**
- `Controllers/BinderState.luau`: cópia local do fichário (recebe `BinderSync`).
- `UI/Binder.luau`: o livro. Páginas de 20 Slots Fixos (5 páginas), página dos Livres, cartas no
  ar.
- `UI/CardView.luau`: desenho de uma carta (moldura por rank, número, nome, pilha).
- `UI/CardActions.luau`: detalhe da carta com Materializar (confirmação dupla), Descartar e Usar.
- `UI/SpellTarget.luau`: escolher o alvo de um feitiço.
- `Controllers/InputController.luau`: tecla **B**.
- Visual: o grimório flutuante (FloatingBook) abre quando o fichário abre.

---

## 8. Decisões que são do dono (com a minha recomendação)

1. **Materiais em massa** (essências, tinta, pedra rúnica) viram carta? → **Sim, empilhando até
   20 por slot**, sem Slot Fixo (só os raros têm número). Sem pilha, 45 slots acabam em minutos
   de coleta.
2. **Feitiços hostis** (roubo, espiar, rastreio) valem onde? → **Em todo o mapa, menos praças e
   Altares**, com a flag `HostileCards` ligada só quando você aprovar.
3. **Fichário cheio:** → **a carta fica "no ar" por 10 min** (até 5 cartas). Se não abrir espaço,
   ela se desfaz, e a cópia limitada volta ao jogo. Alternativa: ela cai no chão e qualquer um
   pega (mais tenso, mais código).
4. **Limite global vale para o jogo inteiro** (todos os servidores) → **sim, pelo §5**. "Por
   servidor" é mais simples, mas some a escassez real.
5. **Morte:** perder cartas ao morrer? → **Não por enquanto** (não há mobs). Dá para ligar depois
   ("perde 1 carta Livre aleatória ao morrer para jogador").

---

## 9. Etapas (cada uma termina testada no Studio, com 1–2 capturas)

1. **Núcleo do Fichário**
   - Save v3 + migração.
   - `CardConfig` (catálogo inicial de ~30 cartas), `CardMath`, `BinderService`, `BinderSync`.
   - Comando de teste (DevService) para dar cartas.
   - Teste: dar 50 cartas, ver Fixos e Livres, encher, descartar; sair e entrar (save).
2. **Cardificação e materialização**
   - `CardGrant` em todas as fontes (baú, coleta, Lua de Sangue, códigos, runas).
   - `MaterializeService`; `EquipmentService` exigindo posse; "cartas no ar".
   - Teste: abrir baú → carta; materializar arma → equipa; materializar essência → Mesa de
     Inscrição aceita.
3. **UI do livro**
   - `Binder`, `CardView`, `CardActions`, tecla B, grimório abrindo.
   - Teste visual no Studio.
4. **Cartas de feitiço**
   - `EncounterService`, `SpellCardService`, `SpellCardEffects`, `SpellTarget`, `Wards`, zonas
     seguras.
   - Teste com 2 jogadores no Studio (Teste → Servidor + 2 jogadores).
5. **Limite global**
   - `CardLedgerService` (DataStore + MemoryStore + MessagingService), quarentena ao carregar,
     conferência periódica.
   - Teste: no Studio com "Enable Studio Access to API Services", limite 2, forçar 3 drops →
     o 3º é negado; materializar 1 → volta a cair.
   - Também falha segura com DataStore fora.

As etapas 1 e 2 já protegem contra duplicação comum: Uid, escritor único e transferência num
quadro só. A etapa 5 fecha a escassez e a quarentena de cópias limitadas.
