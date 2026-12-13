--!strict
-- FloatingBook — o grimório aberto que flutua ao lado do ombro de cada jogador (estilo da referência).
-- Feito de peças (capa, miolo, gema e uma folha que vira). Balança devagar; ao lançar magia
-- (CharacterAnimator.cast → FloatingBook.flip) folheia rápido e brilha. Só visual, local, para todos.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FloatingBook = {}

local OFFSET = CFrame.new(2.3, 1.4, 0.4) -- ao lado do ombro direito, um pouco atrás
local TILT = CFrame.Angles(math.rad(55), math.rad(20), 0) -- páginas viradas para trás (para a câmera)
local COVER = Color3.fromRGB(70, 40, 30)
local PAGE = Color3.fromRGB(226, 206, 160)
local INK = Color3.fromRGB(90, 60, 40)
local PAGE_MAT = Enum.Material.SmoothPlastic -- Fabric escurecia demais as páginas
local GLOW = Color3.fromRGB(120, 190, 255)

type Book = {
	model: Model,
	parts: { [string]: BasePart },
	locals: { [string]: CFrame },
	light: PointLight,
	root: BasePart,
	flipUntil: number,
	phase: number,
}

local books: { [Model]: Book } = {}
local folder: Folder

local function part(name: string, size: Vector3, color: Color3, material: Enum.Material): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function build(character: Model): Book?
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Grimorio_" .. character.Name
	local parts: { [string]: BasePart } = {}
	local locals: { [string]: CFrame } = {}
	local open = math.rad(18) -- metade do ângulo de abertura (livro em V raso)
	local function add(name: string, p: BasePart, cf: CFrame)
		p.Parent = model
		parts[name] = p
		locals[name] = cf
	end
	-- lombada ao longo de Z; capa esquerda e direita girando em torno dela
	-- livro aberto em V: cada capa sobe para o seu lado (páginas no +Y, viradas para a câmera)
	add("CapaE", part("CapaE", Vector3.new(1.05, 0.07, 1.45), COVER, Enum.Material.Leather), CFrame.Angles(0, 0, -open) * CFrame.new(-0.52, 0, 0))
	add("CapaD", part("CapaD", Vector3.new(1.05, 0.07, 1.45), COVER, Enum.Material.Leather), CFrame.Angles(0, 0, open) * CFrame.new(0.52, 0, 0))
	add("MioloE", part("MioloE", Vector3.new(0.98, 0.12, 1.36), PAGE, PAGE_MAT), CFrame.Angles(0, 0, -open) * CFrame.new(-0.5, 0.09, 0))
	add("MioloD", part("MioloD", Vector3.new(0.98, 0.12, 1.36), PAGE, PAGE_MAT), CFrame.Angles(0, 0, open) * CFrame.new(0.5, 0.09, 0))
	-- linhas de "texto" em cada página (faixas finas de tinta)
	for i = 1, 5 do
		local z = -0.5 + (i - 1) * 0.22
		local w = if i == 5 then 0.45 else 0.72
		for side, sign in { E = -1, D = 1 } do
			local name = "Linha" .. side .. i
			add(name, part(name, Vector3.new(w, 0.01, 0.05), INK, Enum.Material.SmoothPlastic),
				CFrame.Angles(0, 0, sign * open) * CFrame.new(sign * 0.5, 0.155, z))
		end
	end
	add("Lombada", part("Lombada", Vector3.new(0.14, 0.12, 1.47), COVER:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.Leather), CFrame.new(0, -0.03, 0))
	-- gema brilhante presa no alto da lombada
	local gem = part("Gema", Vector3.new(0.24, 0.24, 0.24), GLOW, Enum.Material.Neon)
	add("Gema", gem, CFrame.new(0, 0.12, -0.78) * CFrame.Angles(math.rad(45), 0, math.rad(45)))
	-- folha que vira (pivô na lombada)
	add("Folha", part("Folha", Vector3.new(0.95, 0.02, 1.3), PAGE:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.SmoothPlastic), CFrame.new())
	local light = Instance.new("PointLight")
	light.Color = GLOW
	light.Range = 6
	light.Brightness = 0.4
	light.Parent = gem
	model.Parent = folder
	return { model = model, parts = parts, locals = locals, light = light, root = root, flipUntil = 0, phase = math.random() * 6 }
end

-- Folheia por alguns instantes e brilha (cor opcional do elemento)
function FloatingBook.flip(character: Model, seconds: number?, color: Color3?)
	local book = books[character]
	if not book then
		return
	end
	book.flipUntil = os.clock() + (seconds or 0.6)
	if color then
		book.parts.Gema.Color = color
		book.light.Color = color
	end
end

local function step(book: Book, now: number)
	local bob = math.sin(now * 1.6 + book.phase) * 0.18
	local sway = math.sin(now * 0.9 + book.phase) * 0.08
	local base = book.root.CFrame * OFFSET * CFrame.new(0, bob, 0) * TILT * CFrame.Angles(0, sway, sway * 0.5)
	local flipping = now < book.flipUntil
	for name, p in book.parts do
		if name == "Folha" then
			-- vira da direita para a esquerda girando na lombada; parada fica deitada à direita
			local a = if flipping then ((now * 3.2) % 1) else 0
			local angle = math.rad(18) + a * math.rad(144) -- de deitada à direita (18°) até à esquerda (162°)
			p.CFrame = base * CFrame.Angles(0, 0, angle) * CFrame.new(0.48, 0.17, 0)
			p.Transparency = if flipping then 0 else 1
		else
			p.CFrame = base * book.locals[name]
		end
	end
	local target = if flipping then 3 else 0.4
	book.light.Brightness += (target - book.light.Brightness) * 0.2
end

local function ensureFolder()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "_Grimorios"
		folder.Parent = workspace
	end
end

-- Teste/NPC: cria o livro para um modelo qualquer e posiciona uma vez (sem precisar do loop)
function FloatingBook.track(character: Model): Model?
	ensureFolder()
	local book = build(character)
	if book then
		books[character] = book
		step(book, os.clock())
		return book.model
	end
	return nil
end

function FloatingBook.Start()
	ensureFolder()
	local function watch(player: Player)
		local function onCharacter(character: Model)
			local old = books[character]
			if old then
				old.model:Destroy()
			end
			task.spawn(function()
				local ok, book = pcall(build, character)
				if not ok then
					warn("[Livro] build:", book)
				end
				if ok and book then
					books[character] = book
					character.Destroying:Connect(function()
						book.model:Destroy()
						books[character] = nil
					end)
				end
			end)
		end
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			onCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local c = p.Character
		if c and books[c] then
			books[c].model:Destroy()
			books[c] = nil
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for character, book in books do
			if not character.Parent or not book.root.Parent then
				book.model:Destroy()
				books[character] = nil
			else
				local ok, err = pcall(step, book, now)
				if not ok and not book.model:GetAttribute("Erro") then
					book.model:SetAttribute("Erro", true)
					warn("[Livro] step:", err)
				end
			end
		end
	end)
end

return FloatingBook
