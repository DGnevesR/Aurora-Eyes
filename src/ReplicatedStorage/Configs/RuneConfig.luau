--!strict
-- RuneConfig — Runas (seção 5.6): materiais, receitas da Mesa de Inscrição, pontos de coleta,
-- baús de masmorra, bibliotecas com enigma e Tomos de Lore. Todos os números de Runas ficam aqui.
--
-- Itens no inventário (save Inventory: ItemId → quantidade):
--   PedraRunica, TintaArcana, Essencia_<Elemento>, Fragmento_<SpellId>, Runa_<SpellId>
-- "Runa vista" (pré-requisito para fabricar) fica em DiscoveredPOIs["Runa:<SpellId>"] = true.

local ElementConfig = require(script.Parent.ElementConfig)
local SpellConfig = require(script.Parent.SpellConfig)
local SupportConfig = require(script.Parent.SupportConfig)

local RuneConfig = {}

export type Material = { Id: string, Name: string, Color: Color3, Description: string }
export type Recipe = { [string]: number } -- ItemId → quantidade

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------------------
-- Materiais
---------------------------------------------------------------------------
RuneConfig.Materials = {} :: { [string]: Material }
RuneConfig.Materials.PedraRunica = { Id = "PedraRunica", Name = "Pedra Rúnica", Color = rgb(150, 150, 165), Description = "Pedra lisa, pronta para receber uma runa." }
RuneConfig.Materials.TintaArcana = { Id = "TintaArcana", Name = "Tinta Arcana", Color = rgb(120, 80, 220), Description = "Tinta feita das flores de tinta. Brilha no escuro." }
RuneConfig.Materials.RunaDeSangue = { Id = "RunaDeSangue", Name = "Runa de Sangue", Color = rgb(200, 30, 50), Description = "Só aparece em noite de Lua de Sangue. Rara e cobiçada." }
for _, element in ElementConfig.Order do
	local info = ElementConfig.Elements[element]
	RuneConfig.Materials["Essencia_" .. element] = {
		Id = "Essencia_" .. element,
		Name = "Essência de " .. info.DisplayName,
		Color = info.Color,
		Description = `Cristal com a energia pura do elemento {info.DisplayName}.`,
	}
end

-- Nome para mostrar de qualquer item do inventário
function RuneConfig.itemName(itemId: string): string
	local mat = RuneConfig.Materials[itemId]
	if mat then
		return mat.Name
	end
	local kind, spellId = string.match(itemId, "^(%a+)_(.+)$")
	local def: any = spellId and (SpellConfig.get(spellId) or SupportConfig.get(spellId))
	if def and kind == "Fragmento" then
		return "Fragmento: " .. def.Name
	elseif def and kind == "Runa" then
		return "Runa: " .. def.Name
	end
	return itemId
end

---------------------------------------------------------------------------
-- Receitas (Pedra Rúnica + Essência ×N + Tinta + às vezes Fragmento)
---------------------------------------------------------------------------
RuneConfig.EssencePerTier = { 2, 4, 7, 10, 14 }
RuneConfig.InkPerTier = { 1, 1, 2, 3, 4 }
RuneConfig.FragmentFromTier = 3 -- a partir deste tier a receita gasta 1 Fragmento daquela magia
RuneConfig.MaxCraftTier = 3 -- runas T4–T5 só em masmorras/bibliotecas das regiões avançadas
RuneConfig.TableRange = 12 -- studs até a Mesa de Inscrição

-- Tier equivalente de um suporte (pelo rank mínimo)
local function tierOf(def: any): number
	return def.Tier or def.MinRank
end
RuneConfig.tierOf = tierOf

-- Receita de uma magia (nil = não dá para fabricar)
function RuneConfig.recipe(spellId: string): Recipe?
	local def: any = SpellConfig.get(spellId) or SupportConfig.get(spellId)
	if not def or def.Starter then
		return nil
	end
	local tier = tierOf(def)
	if tier > RuneConfig.MaxCraftTier then
		return nil
	end
	local recipe: Recipe = {
		PedraRunica = 1,
		["Essencia_" .. def.Element] = RuneConfig.EssencePerTier[tier],
		TintaArcana = RuneConfig.InkPerTier[tier],
	}
	if tier >= RuneConfig.FragmentFromTier then
		recipe["Fragmento_" .. spellId] = 1
	end
	return recipe
end

---------------------------------------------------------------------------
-- XP (seção 5.4: fabricar runas, ler tomos, completar masmorras)
---------------------------------------------------------------------------
RuneConfig.XP = {
	CraftPerTier = { 40, 80, 150, 250, 400 },
	Inscribe = 30, -- inscrever runa encontrada
	ReadTome = 60, -- primeira leitura de cada Tomo de Lore
	Gather = 2,
}

---------------------------------------------------------------------------
-- Pontos de coleta (tag "GatherNode", atributo NodeType; Element para cristais)
---------------------------------------------------------------------------
export type NodeType = {
	Name: string,
	Action: string,
	Item: string?, -- nil = Essência do atributo Element
	Amount: { number }, -- {mín, máx}
	Respawn: number, -- segundos até brotar de novo
	FragmentChance: number?, -- chance de vir um Fragmento de uma magia T1–T2 do elemento
}
RuneConfig.NodeTypes = {
	CristalDeEssencia = { Name = "Cristal de Essência", Action = "Coletar", Amount = { 1, 2 }, Respawn = 40, FragmentChance = 0.12 },
	VeioRunico = { Name = "Veio Rúnico", Action = "Minerar", Item = "PedraRunica", Amount = { 1, 1 }, Respawn = 60 },
	FlorDeTinta = { Name = "Flor de Tinta", Action = "Colher", Item = "TintaArcana", Amount = { 1, 2 }, Respawn = 45 },
} :: { [string]: NodeType }
RuneConfig.FragmentMaxTier = 2 -- fragmentos da coleta só de magias até este tier
RuneConfig.GatherRange = 10

---------------------------------------------------------------------------
-- Baús de masmorra (tag "LootChest", atributo ChestId) — abre uma vez por jogador.
-- Runas T4–T5 só aparecem aqui e nas bibliotecas das regiões avançadas.
---------------------------------------------------------------------------
export type Chest = { Name: string, Rune: string?, Fragments: { string }?, Items: { [string]: number }?, XP: number }
RuneConfig.Chests = {
	CriptaLumiar = { -- Vale de Lúmen
		Name = "Baú da Cripta Lumiar",
		Rune = "EspinhosDeRaiz",
		Fragments = { "FaiscasArcanas", "RaioArcano" },
		Items = { PedraRunica = 2, TintaArcana = 1, Essencia_Natureza = 3 },
		XP = 100,
	},
	EsgotosDoPorto = { -- Porto Lanterna (também no sandbox)
		Name = "Baú dos Esgotos do Porto",
		Rune = "LancaDeGelo",
		Fragments = { "FaiscasArcanas", "SoproDoDragao" },
		Items = { PedraRunica = 2, TintaArcana = 2, Essencia_Gelo = 3 },
		XP = 150,
	},
	CoracaoDoVulcao = { -- Planícies de Cinza
		Name = "Baú do Coração do Vulcão",
		Rune = "FenixArdente",
		Fragments = { "SoproDoDragao", "ChuvaDeEstrelas" },
		Items = { Essencia_Fogo = 6, PedraRunica = 2 },
		XP = 250,
	},
	GrutaDoTrovao = { -- Costa das Tempestades
		Name = "Baú da Gruta do Trovão",
		Rune = "TempestadeEletrica",
		Fragments = { "FuracaoEsmeralda" },
		Items = { Essencia_Raio = 6, TintaArcana = 3 },
		XP = 300,
	},
	CatacumbasDeVelMorra = { -- Vel'Morra
		Name = "Baú das Catacumbas",
		Rune = "EsferaDoVazio",
		Fragments = { "RupturaDimensional", "LancaDivina", "PrisaoGlacial" },
		Items = { Essencia_Arcano = 5, PedraRunica = 3 },
		XP = 250,
	},
	FendaProfunda = { -- Fenda do Vazio
		Name = "Baú da Fenda Profunda",
		Rune = "BuracoNegro",
		Fragments = { "RupturaDimensional" },
		Items = { Essencia_Vazio = 8 },
		XP = 500,
	},
	CofreDoRei = { -- Cidadela de Vesper (Ato 5)
		Name = "Cofre do Rei",
		Rune = "JulgamentoDoCaos",
		Fragments = {},
		Items = { PedraRunica = 5, TintaArcana = 5 },
		XP = 1000,
	},
} :: { [string]: Chest }

---------------------------------------------------------------------------
-- Bibliotecas antigas (enigma das tochas): acender as tochas na ordem certa.
-- Tochas: tag "LibraryTorch" (atributos LibraryId, Element). Estante: tag "RuneShelf" (LibraryId).
-- Hint = tomo da entrada com a pista da ordem; Tome = Tomo de Lore entregue com a runa.
---------------------------------------------------------------------------
export type Library = { Name: string, Order: { string }, Rune: string, Hint: string, Tome: string, XP: number, ResetDelay: number }
RuneConfig.Libraries = {
	Sussurros = { -- Bosque dos Sussurros (também no sandbox)
		Name = "Biblioteca dos Sussurros",
		Order = { "Fogo", "Gelo", "Raio", "Vento" },
		Rune = "RajadaDeVento",
		Hint = "DiarioDoBibliotecario",
		Tome = "NomeVerdadeiro",
		XP = 120,
		ResetDelay = 1.2, -- erro: as tochas apagam depois disto
	},
	Mosteiro = { -- Picos de Geada
		Name = "Biblioteca do Mosteiro de Gelo",
		Order = { "Gelo", "Vento", "Sagrado", "Arcano" },
		Rune = "PrisaoGlacial",
		Hint = "OracaoDoMonge",
		Tome = "OsLumiar",
		XP = 250,
		ResetDelay = 1.2,
	},
	Observatorio = { -- Deserto Estelar
		Name = "Arquivo do Observatório",
		Order = { "Estelar", "Arcano", "Raio", "Vazio" },
		Rune = "NovaEstelar",
		Hint = "CartaDoAstronomo",
		Tome = "QuedaDasEstrelas",
		XP = 350,
		ResetDelay = 1.2,
	},
	Catedral = { -- Catedral Afundada
		Name = "Biblioteca da Catedral",
		Order = { "Sagrado", "Gelo", "Natureza", "Fogo" },
		Rune = "BencaoDivina",
		Hint = "SalmoAfogado",
		Tome = "OColecionador",
		XP = 450,
		ResetDelay = 1.2,
	},
} :: { [string]: Library }

---------------------------------------------------------------------------
-- Tomos de Lore (tag "LoreTome", atributo TomeId) — texto original do jogo
---------------------------------------------------------------------------
export type Tome = { Title: string, Text: string }
RuneConfig.Tomes = {
	-- Pistas (na entrada de cada biblioteca)
	DiarioDoBibliotecario = {
		Title = "Diário do Último Bibliotecário",
		Text = "Tranquei a estante como o mestre ensinou: primeiro a chama que acorda, depois o frio que a "
			.. "segura, então o trovão que a parte, e por fim o vento que leva o que sobrou. Quem souber a "
			.. "ordem é digno da runa. Quem não souber, que volte a estudar.",
	},
	OracaoDoMonge = {
		Title = "Oração do Monge da Geada",
		Text = "Primeiro o frio que guarda a montanha. Depois o sopro que desce dos picos. A luz das "
			.. "nossas preces vem em terceiro, e por último o mistério que nenhum de nós soube explicar.",
	},
	CartaDoAstronomo = {
		Title = "Carta do Astrônomo",
		Text = "Anotei a sequência daquelas noites: primeiro caíram as estrelas, depois o céu se rasgou em "
			.. "cores que não têm nome, então veio o trovão, e por fim o escuro que engoliu tudo. "
			.. "Repita a sequência e o arquivo se abrirá.",
	},
	SalmoAfogado = {
		Title = "Salmo Afogado",
		Text = "A luz desceu primeiro. A água a cobriu e gelou. As raízes cresceram sobre o gelo. "
			.. "E o fogo, um dia, há de voltar.",
	},
	-- Lore (entregue com a runa)
	NomeVerdadeiro = {
		Title = "Sobre o Nome Verdadeiro",
		Text = "Toda chama tem um nome, e quem o escreve em pedra pode chamá-la de volta. Por isso as runas "
			.. "não são feitiços: são endereços. O mago não cria o fogo — apenas sabe onde ele mora. "
			.. "Quando a Coroa proibiu as bibliotecas, não queimou livros. Apagou endereços.",
	},
	OsLumiar = {
		Title = "Os Lumiar",
		Text = "Diziam que os Lumiar viam a aurora mesmo de olhos fechados. Não eram reis nem sacerdotes: "
			.. "eram guardiões. Quando a luz do céu ficava vermelha, desciam das montanhas e acendiam "
			.. "os altares. Ninguém sabe quem apagou o último.",
	},
	QuedaDasEstrelas = {
		Title = "A Queda das Estrelas",
		Text = "As estrelas cadentes do deserto não são pedras: são runas que o céu esqueceu. "
			.. "O observatório foi construído para catá-las antes que tocassem a areia. "
			.. "Quando o rei soube disso, mandou fechar as portas — e guardou as chaves para si.",
	},
	OColecionador = {
		Title = "O Colecionador",
		Text = "Malakar não destrói o que teme. Ele guarda. Cada runa confiscada, cada Lumiar desaparecido, "
			.. "cada olho que brilhava em noite de sangue — tudo está catalogado na torre mais alta de Vesper. "
			.. "Um colecionador nunca joga nada fora.",
	},
} :: { [string]: Tome }

return RuneConfig
