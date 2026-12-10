--!strict
-- LibraryService — bibliotecas antigas (seção 5.6): enigma das tochas, estante com a runa e
-- Tomos de Lore.
--   • Tochas (tag "LibraryTorch", atributos LibraryId e Element): acender na ordem de
--     RuneConfig.Libraries[id].Order. Errou → apagam todas. Acertou → a estante libera a runa.
--   • Estante (tag "RuneShelf", atributo LibraryId): entrega runa + Tomo uma vez por jogador.
--   • Tomo (tag "LoreTome", atributo TomeId): abre o texto; 1ª leitura dá XP.
-- Progresso salvo em DiscoveredPOIs: "Biblioteca:<id>" (resolvida), "Estante:<id>" (pegou), "Tomo:<id>".

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local PromptGuard = require(ServerScriptService.Services.PromptGuard)
local RuneService = require(ServerScriptService.Services.RuneService)
local StatsService = require(ServerScriptService.Services.StatsService)

local LibraryService = {}

-- jogador → biblioteca → quantas tochas certas em sequência
local progress: { [Player]: { [string]: number } } = {}

local function notify(player: Player, text: string, kind: string)
	Net.fire(Keys.Remotes.Notify.Name, player, text, kind)
end

local function anchorOf(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
	end
	return nil
end

local function setLit(torch: Instance, lit: boolean)
	for _, d in torch:GetDescendants() do
		if d:IsA("Fire") or d:IsA("PointLight") then
			d.Enabled = lit
		end
	end
end

local function torchesOf(libraryId: string): { Instance }
	local list = {}
	for _, torch in CollectionService:GetTagged(Keys.Tags.LibraryTorch) do
		if torch:GetAttribute("LibraryId") == libraryId then
			table.insert(list, torch)
		end
	end
	return list
end

local function resetTorches(libraryId: string, delay: number)
	task.delay(delay, function()
		for _, torch in torchesOf(libraryId) do
			setLit(torch, false)
		end
	end)
end

function LibraryService.readTome(player: Player, tomeId: string)
	local data = DataService.get(player)
	if not data or not RuneConfig.Tomes[tomeId] then
		return
	end
	Net.fire(Keys.Remotes.ShowLore.Name, player, tomeId)
	local key = "Tomo:" .. tomeId
	if not data.DiscoveredPOIs[key] then
		data.DiscoveredPOIs[key] = true
		StatsService.addXP(player, RuneConfig.XP.ReadTome, "Tomo de Lore")
	end
end

local function lightTorch(player: Player, torch: Instance)
	local libraryId = torch:GetAttribute("LibraryId")
	local element = torch:GetAttribute("Element")
	local library = if type(libraryId) == "string" then RuneConfig.Libraries[libraryId] else nil
	local data = DataService.get(player)
	if not library or not data or type(libraryId) ~= "string" then
		return
	end
	if data.DiscoveredPOIs["Biblioteca:" .. libraryId] then
		return notify(player, "Este enigma já foi resolvido.", "info")
	end
	local mine = progress[player] or {}
	progress[player] = mine
	local step = (mine[libraryId] or 0) + 1
	setLit(torch, true)
	if library.Order[step] ~= element then
		mine[libraryId] = 0
		notify(player, "As chamas tremem e se apagam... A ordem está errada.", "bad")
		resetTorches(libraryId, library.ResetDelay)
		return
	end
	mine[libraryId] = step
	if step >= #library.Order then
		mine[libraryId] = 0
		data.DiscoveredPOIs["Biblioteca:" .. libraryId] = true
		StatsService.addXP(player, library.XP, library.Name)
		notify(player, "Um estalo de pedra: a estante se abriu!", "good")
		resetTorches(libraryId, 6)
	end
end

local function takeShelf(player: Player, libraryId: string)
	local library = RuneConfig.Libraries[libraryId]
	local data = DataService.get(player)
	if not library or not data then
		return
	end
	if not data.DiscoveredPOIs["Biblioteca:" .. libraryId] then
		return notify(player, "A estante está selada. Talvez as tochas tenham algo a ver com isso.", "bad")
	end
	local key = "Estante:" .. libraryId
	if data.DiscoveredPOIs[key] then
		return notify(player, "A estante está vazia.", "info")
	end
	data.DiscoveredPOIs[key] = true
	RuneService.giveRune(player, library.Rune)
	LibraryService.readTome(player, library.Tome)
end

local function addPrompt(inst: Instance, objectText: string, action: string, onTrigger: (Player) -> ())
	local anchor = anchorOf(inst)
	if not anchor or anchor:FindFirstChildOfClass("ProximityPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = objectText
	prompt.ActionText = action
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	PromptGuard.connect(prompt, onTrigger)
	prompt.Parent = anchor
end

local function setupTorch(torch: Instance)
	local element = torch:GetAttribute("Element")
	local info = if type(element) == "string" then ElementConfig.Elements[element] else nil
	setLit(torch, false)
	addPrompt(torch, if info then `Tocha ({info.DisplayName})` else "Tocha", "Acender", function(player)
		lightTorch(player, torch)
	end)
end

local function setupShelf(shelf: Instance)
	local libraryId = shelf:GetAttribute("LibraryId")
	if type(libraryId) == "string" then
		addPrompt(shelf, "Estante selada", "Procurar", function(player)
			takeShelf(player, libraryId)
		end)
	end
end

local function setupTome(tome: Instance)
	local tomeId = tome:GetAttribute("TomeId")
	local info = if type(tomeId) == "string" then RuneConfig.Tomes[tomeId] else nil
	if info and type(tomeId) == "string" then
		addPrompt(tome, info.Title, "Ler", function(player)
			LibraryService.readTome(player, tomeId)
		end)
	end
end

---------------------------------------------------------------------------
-- Placeholders
---------------------------------------------------------------------------

function LibraryService.createTorch(libraryId: string, element: string, cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Tocha_" .. element
	model:SetAttribute("LibraryId", libraryId)
	model:SetAttribute("Element", element)
	local color = ElementConfig.Elements[element].Color
	local pole = Instance.new("Part")
	pole.Name = "Haste"
	pole.Size = Vector3.new(0.6, 4, 0.6)
	pole.CFrame = cframe * CFrame.new(0, 2, 0)
	pole.Anchored = true
	pole.Material = Enum.Material.Metal
	pole.Color = Color3.fromRGB(60, 55, 50)
	pole.Parent = model
	local bowl = Instance.new("Part")
	bowl.Name = "Braseiro"
	bowl.Size = Vector3.new(1.4, 0.5, 1.4)
	bowl.CFrame = cframe * CFrame.new(0, 4.2, 0)
	bowl.Anchored = true
	bowl.Material = Enum.Material.Neon
	bowl.Color = color -- a cor do braseiro é a pista do elemento
	bowl.Parent = model
	local fire = Instance.new("Fire")
	fire.Color = color
	fire.SecondaryColor = color:Lerp(Color3.new(1, 1, 1), 0.5)
	fire.Size = 3
	fire.Heat = 6
	fire.Parent = bowl
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 14
	light.Brightness = 2
	light.Parent = bowl
	model.PrimaryPart = pole
	CollectionService:AddTag(model, Keys.Tags.LibraryTorch)
	model.Parent = parent
	return model
end

function LibraryService.createShelf(libraryId: string, cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Estante_" .. libraryId
	model:SetAttribute("LibraryId", libraryId)
	local frame = Instance.new("Part")
	frame.Name = "Moldura"
	frame.Size = Vector3.new(8, 9, 1.6)
	frame.CFrame = cframe * CFrame.new(0, 4.5, 0)
	frame.Anchored = true
	frame.Material = Enum.Material.Wood
	frame.Color = Color3.fromRGB(70, 45, 30)
	frame.Parent = model
	for i = 1, 3 do
		local books = Instance.new("Part")
		books.Name = "Livros" .. i
		books.Size = Vector3.new(7, 1.6, 1.2)
		books.CFrame = cframe * CFrame.new(0, 1.5 + (i - 1) * 2.8, -0.3)
		books.Anchored = true
		books.Material = Enum.Material.Fabric
		books.Color = Color3.fromHSV(0.05 + i * 0.12, 0.45, 0.45)
		books.Parent = model
	end
	model.PrimaryPart = frame
	CollectionService:AddTag(model, Keys.Tags.RuneShelf)
	model.Parent = parent
	return model
end

function LibraryService.createTome(tomeId: string, cframe: CFrame, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Tomo_" .. tomeId
	model:SetAttribute("TomeId", tomeId)
	local stand = Instance.new("Part")
	stand.Name = "Atril"
	stand.Size = Vector3.new(1.2, 3, 1.2)
	stand.CFrame = cframe * CFrame.new(0, 1.5, 0)
	stand.Anchored = true
	stand.Material = Enum.Material.Wood
	stand.Color = Color3.fromRGB(80, 55, 35)
	stand.Parent = model
	local book = Instance.new("Part")
	book.Name = "Livro"
	book.Size = Vector3.new(1.8, 0.3, 1.3)
	book.CFrame = cframe * CFrame.new(0, 3.2, 0) * CFrame.Angles(math.rad(-20), 0, 0)
	book.Anchored = true
	book.Material = Enum.Material.Fabric
	book.Color = Color3.fromRGB(120, 40, 40)
	book.Parent = model
	model.PrimaryPart = stand
	CollectionService:AddTag(model, Keys.Tags.LoreTome)
	model.Parent = parent
	return model
end

function LibraryService.Start()
	local function watch(tag: string, setup: (Instance) -> ())
		for _, inst in CollectionService:GetTagged(tag) do
			setup(inst)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(setup)
	end
	watch(Keys.Tags.LibraryTorch, setupTorch)
	watch(Keys.Tags.RuneShelf, setupShelf)
	watch(Keys.Tags.LoreTome, setupTome)
	Players.PlayerRemoving:Connect(function(player)
		progress[player] = nil
	end)
end

return LibraryService
