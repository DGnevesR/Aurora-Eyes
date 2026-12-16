--!strict
-- ItemVisuals — monta o modelo visual de um item.
-- 1º procura um modelo pronto em ReplicatedStorage.Assets.Items[ItemId] (importado do Blender);
-- 2º se não existir, monta um placeholder com Parts.
-- Contrato do modelo: um Attachment "Grip" (onde a mão segura; o eixo +Y aponta para a ponta da
-- arma) e, em armas mágicas, um Attachment "Tip" (origem das magias). Trocar o modelo NÃO exige
-- mudar código.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetService = game:GetService("AssetService")
local ArmamentoConfig = require(ReplicatedStorage.Configs.ArmamentoConfig)
local ArmamentoData = require(script.Parent.ArmamentoData)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)

local ItemVisuals = {}

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local WOOD = Color3.fromRGB(95, 65, 40)
local GOLD = Color3.fromRGB(200, 165, 90)

-- Placeholders: tudo é montado a partir do cabo ("Handle") com a ponta em +Y
local BUILDERS: { [string]: (model: Model, handle: Part, color: Color3) -> () } = {
	ShortSword = function(model, handle, color)
		weld(handle, part(model, "Guarda", Vector3.new(1.2, 0.2, 0.3), handle.CFrame * CFrame.new(0, 0.55, 0), GOLD, Enum.Material.Metal))
		weld(handle, part(model, "Lamina", Vector3.new(0.3, 3, 0.1), handle.CFrame * CFrame.new(0, 2.15, 0), color, Enum.Material.Metal))
	end,
	Greatsword = function(model, handle, color)
		weld(handle, part(model, "Guarda", Vector3.new(1.8, 0.25, 0.35), handle.CFrame * CFrame.new(0, 0.9, 0), GOLD, Enum.Material.Metal))
		weld(handle, part(model, "Lamina", Vector3.new(0.5, 5, 0.12), handle.CFrame * CFrame.new(0, 3.5, 0), color, Enum.Material.Metal))
	end,
	Axe = function(model, handle, color)
		weld(handle, part(model, "Haste", Vector3.new(0.2, 2.6, 0.2), handle.CFrame * CFrame.new(0, 1.5, 0), WOOD, Enum.Material.Wood))
		weld(handle, part(model, "Lamina", Vector3.new(1.1, 0.9, 0.12), handle.CFrame * CFrame.new(0.55, 2.5, 0), color, Enum.Material.Metal))
	end,
	Daggers = function(model, handle, color)
		weld(handle, part(model, "Lamina", Vector3.new(0.22, 1.3, 0.08), handle.CFrame * CFrame.new(0, 1.1, 0), color, Enum.Material.Metal))
	end,
	Bow = function(model, handle, color)
		weld(handle, part(model, "BracoCima", Vector3.new(0.15, 1.8, 0.15), handle.CFrame * CFrame.new(0, 1.3, 0.25) * CFrame.Angles(math.rad(-15), 0, 0), color, Enum.Material.Wood))
		weld(handle, part(model, "BracoBaixo", Vector3.new(0.15, 1.8, 0.15), handle.CFrame * CFrame.new(0, -1.3, 0.25) * CFrame.Angles(math.rad(15), 0, 0), color, Enum.Material.Wood))
		weld(handle, part(model, "Corda", Vector3.new(0.03, 4.2, 0.03), handle.CFrame * CFrame.new(0, 0, 0.6), Color3.fromRGB(235, 230, 215), Enum.Material.Fabric))
	end,
	Staff = function(model, handle, color)
		weld(handle, part(model, "Haste", Vector3.new(0.22, 4.6, 0.22), handle.CFrame * CFrame.new(0, 1.3, 0), color, Enum.Material.Wood))
		local orb = part(model, "Cristal", Vector3.new(0.6, 0.6, 0.6), handle.CFrame * CFrame.new(0, 3.85, 0), Color3.fromRGB(110, 230, 200), Enum.Material.Neon)
		orb.Shape = Enum.PartType.Ball
		weld(handle, orb)
		local tip = Instance.new("Attachment")
		tip.Name = "Tip"
		tip.Parent = orb
	end,
}

-- Armaduras e acessórios provisórios (só para ícones e vitrine; no corpo entram com os modelos do Blender)
local ARMOR: { [string]: (model: Model, handle: Part, color: Color3, metal: boolean) -> () } = {
	Head = function(model, handle, color, metal)
		local dome = part(model, "Cupula", Vector3.new(1.5, 1.5, 1.5), handle.CFrame * CFrame.new(0, 0.25, 0), color, if metal then Enum.Material.Metal else Enum.Material.Leather)
		dome.Shape = Enum.PartType.Ball
		weld(handle, dome)
		weld(handle, part(model, "Aba", Vector3.new(1.55, 0.6, 1.55), handle.CFrame * CFrame.new(0, -0.15, 0), color, if metal then Enum.Material.Metal else Enum.Material.Leather))
		weld(handle, part(model, "Visor", Vector3.new(0.9, 0.12, 0.1), handle.CFrame * CFrame.new(0, 0.05, -0.78), Color3.fromRGB(20, 20, 24)))
	end,
	Chest = function(model, handle, color, metal)
		weld(handle, part(model, "Tronco", Vector3.new(1.8, 2, 0.9), handle.CFrame, color, if metal then Enum.Material.Metal else Enum.Material.Leather))
		for _, x in { -1.05, 1.05 } do
			local s = part(model, "Ombreira", Vector3.new(0.8, 0.8, 0.8), handle.CFrame * CFrame.new(x, 0.75, 0), color:Lerp(Color3.new(0, 0, 0), 0.15), Enum.Material.Metal)
			s.Shape = Enum.PartType.Ball
			weld(handle, s)
		end
		weld(handle, part(model, "Cinto", Vector3.new(1.85, 0.25, 0.95), handle.CFrame * CFrame.new(0, -0.7, 0), Color3.fromRGB(70, 46, 28), Enum.Material.Leather))
	end,
	Legs = function(model, handle, color, metal)
		for _, x in { -0.45, 0.45 } do
			weld(handle, part(model, "Perna", Vector3.new(0.75, 2, 0.8), handle.CFrame * CFrame.new(x, -0.4, 0), color, if metal then Enum.Material.Metal else Enum.Material.Leather))
		end
		weld(handle, part(model, "Quadril", Vector3.new(1.7, 0.5, 0.85), handle.CFrame * CFrame.new(0, 0.75, 0), color:Lerp(Color3.new(0, 0, 0), 0.1), Enum.Material.Leather))
	end,
	Feet = function(model, handle, color, metal)
		for _, x in { -0.5, 0.5 } do
			weld(handle, part(model, "Cano", Vector3.new(0.7, 1, 0.7), handle.CFrame * CFrame.new(x, 0.3, 0), color, if metal then Enum.Material.Metal else Enum.Material.Leather))
			weld(handle, part(model, "Pe", Vector3.new(0.7, 0.4, 1.2), handle.CFrame * CFrame.new(x, -0.3, -0.25), color:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Leather))
		end
	end,
	Hands = function(model, handle, color, metal)
		for _, x in { -0.55, 0.55 } do
			weld(handle, part(model, "Mao", Vector3.new(0.7, 0.9, 0.45), handle.CFrame * CFrame.new(x, 0, 0), color, if metal then Enum.Material.Metal else Enum.Material.Leather))
			weld(handle, part(model, "Punho", Vector3.new(0.8, 0.4, 0.55), handle.CFrame * CFrame.new(x, -0.6, 0), color:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Leather))
		end
	end,
	Cape = function(model, handle, color)
		weld(handle, part(model, "Capa", Vector3.new(1.8, 2.6, 0.15), handle.CFrame * CFrame.new(0, -0.2, 0.2) * CFrame.Angles(math.rad(-8), 0, 0), color, Enum.Material.Fabric))
		weld(handle, part(model, "Gola", Vector3.new(1.9, 0.3, 0.4), handle.CFrame * CFrame.new(0, 1.1, 0.15), color:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Fabric))
	end,
	Amulet = function(model, handle, color)
		local chain = part(model, "Corrente", Vector3.new(0.08, 1.6, 1.6), handle.CFrame * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal)
		chain.Shape = Enum.PartType.Cylinder
		chain.Transparency = 0.2
		weld(handle, chain)
		local gem = part(model, "Gema", Vector3.new(0.6, 0.6, 0.6), handle.CFrame * CFrame.new(0, -0.35, 0), color, Enum.Material.Neon)
		gem.Shape = Enum.PartType.Ball
		weld(handle, gem)
	end,
	Ring = function(model, handle, color)
		local band = part(model, "Aro", Vector3.new(0.3, 1.1, 1.1), handle.CFrame * CFrame.Angles(0, math.rad(90), 0), color, Enum.Material.Metal)
		band.Shape = Enum.PartType.Cylinder
		weld(handle, band)
		local gem = part(model, "Pedra", Vector3.new(0.45, 0.45, 0.45), handle.CFrame * CFrame.new(0, 0.6, 0), Color3.fromRGB(200, 60, 60), Enum.Material.Neon)
		gem.Shape = Enum.PartType.Ball
		weld(handle, gem)
	end,
}

local function placeholder(itemId: string): Model
	local def = ItemConfig.Items[itemId]
	local model = Instance.new("Model")
	model.Name = itemId

	if def and def.ShieldBlock then
		-- Escudo: disco de madeira com aro e umbo de metal. A mão segura atrás; o disco fica de frente
		-- (no R6 parado o Grip tem +Y para cima e -Z para a frente: a face do disco aponta para -Z)
		local handle = part(model, "Handle", Vector3.new(0.3, 0.3, 0.3), CFrame.identity, WOOD, Enum.Material.Wood)
		handle.Transparency = 1
		local face = CFrame.new(0, 0.45, -0.35) * CFrame.Angles(0, math.rad(90), 0)
		local disc = part(model, "Disco", Vector3.new(0.18, 2.4, 2.4), face, def.PlaceholderColor, Enum.Material.Wood)
		disc.Shape = Enum.PartType.Cylinder
		weld(handle, disc)
		local rim = part(model, "Aro", Vector3.new(0.14, 2.56, 2.56), face * CFrame.new(-0.03, 0, 0), Color3.fromRGB(120, 118, 112), Enum.Material.Metal)
		rim.Shape = Enum.PartType.Cylinder
		weld(handle, rim)
		local boss = part(model, "Umbo", Vector3.new(0.6, 0.6, 0.6), face * CFrame.new(0.12, 0, 0), GOLD, Enum.Material.Metal)
		boss.Shape = Enum.PartType.Ball
		weld(handle, boss)
		local grip = Instance.new("Attachment")
		grip.Name = "Grip"
		grip.Parent = handle
		model.PrimaryPart = handle
		return model
	end

	local armor = if def then ARMOR[def.Slot] else nil
	if def and armor then
		local handle = part(model, "Handle", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, def.PlaceholderColor)
		handle.Transparency = 1
		local grip = Instance.new("Attachment")
		grip.Name = "Grip"
		grip.Parent = handle
		model.PrimaryPart = handle
		armor(model, handle, def.PlaceholderColor, def.Rarity ~= "Comum")
		return model
	end

	if def and def.Slot == "OffHand" then
		-- Grimório: um livro
		local handle = part(model, "Handle", Vector3.new(0.9, 1.1, 0.3), CFrame.identity, def.PlaceholderColor, Enum.Material.Fabric)
		weld(handle, part(model, "Paginas", Vector3.new(0.8, 1.0, 0.32), CFrame.new(0.05, 0, 0), Color3.fromRGB(235, 225, 200)))
		local grip = Instance.new("Attachment")
		grip.Name = "Grip"
		grip.Parent = handle
		model.PrimaryPart = handle
		return model
	end

	local handle = part(model, "Handle", Vector3.new(0.22, 1, 0.22), CFrame.identity, WOOD, Enum.Material.Wood)
	local grip = Instance.new("Attachment")
	grip.Name = "Grip"
	grip.Parent = handle
	model.PrimaryPart = handle

	local builder = if def and def.WeaponType then BUILDERS[def.WeaponType] else nil
	if builder and def then
		builder(model, handle, def.PlaceholderColor)
	end
	return model
end

-- Brilho preso à arma (vídeo 7: cada arma solta partículas próprias) nas peças Neon
local function addGlow(part: BasePart, color: Color3)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Brilho"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Rate = 6
	e.Speed = NumberRange.new(0.3, 0.8)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Parent = part
end

-- Arma feita no Blender (MeshLibrary, categoria "Items"): peças coloridas soldadas a um cabo
-- invisível na origem (onde a mão segura), com Grip (+Y para a ponta) e Tip opcional.
local function fromMeshes(itemId: string): Model?
	local ok, MeshLibrary = pcall(require, script.Parent.MeshLibrary)
	if not ok then
		return nil
	end
	local res = MeshLibrary.Resolve("Items", itemId)
	if not res then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = itemId
	local handle = part(model, "Handle", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, Color3.new(1, 1, 1))
	handle.Transparency = 1
	local grip = Instance.new("Attachment")
	grip.Name = "Grip"
	grip.Parent = handle
	model.PrimaryPart = handle
	local meta = res.Meta
	local glow = if meta.Glow then Color3.fromRGB(meta.Glow[1], meta.Glow[2], meta.Glow[3]) else nil
	local glowCount = 0
	for _, entry in res.Parts do
		local p = MeshLibrary.MakePart(entry, 1)
		p.Anchored = false
		p.Parent = model
		weld(handle, p)
		if glow and p.Material == Enum.Material.Neon and glowCount < 2 then
			addGlow(p, glow)
			glowCount += 1
		end
	end
	if meta.Tip then
		local tip = Instance.new("Attachment")
		tip.Name = "Tip"
		tip.Position = Vector3.new(meta.Tip[1], meta.Tip[2], meta.Tip[3])
		tip.Parent = handle
	end
	if meta.Trail then
		model:SetAttribute("TrailA", Color3.fromRGB(meta.Trail[1][1], meta.Trail[1][2], meta.Trail[1][3]))
		model:SetAttribute("TrailB", Color3.fromRGB(meta.Trail[2][1], meta.Trail[2][2], meta.Trail[2][3]))
	end
	return model
end

-- Armamento Gemini (Shared/ArmamentoData): corpo 3D com textura + casca de brilho (Neon), luz e partículas.
-- A malha só pode ser criada por AssetService:CreateMeshPartAsync (yield na 1ª vez; depois vem do cache).
local templates: { [string]: Model } = {}
local building: { [string]: { thread } } = {}

local function meshPart(id: string, size: Vector3, name: string): MeshPart?
	local ok, mp = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri(id))
	end)
	if not ok or not mp then
		warn("[ItemVisuals] malha " .. id .. " não carregou: " .. tostring(mp))
		return nil
	end
	local part = mp :: MeshPart
	part.Name = name
	part.Size = size
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return part
end

local function buildArmamento(itemId: string): Model?
	local data = ArmamentoData[itemId]
	if not data then
		return nil
	end
	local tipo = ArmamentoConfig.Tipos[data.Tipo]
	local k = tipo.Escala or 1
	local tamanho = data.Tamanho * k
	local L = tamanho.Y
	local model = Instance.new("Model")
	model.Name = itemId
	local handle = part(model, "Handle", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, Color3.new(1, 1, 1))
	handle.Transparency = 1
	local grip = Instance.new("Attachment")
	grip.Name = "Grip"
	-- Empunhadura: o cabo fica na palma (Grip), a arma inclinada um pouco para a frente para não atravessar o braço
	grip.CFrame = CFrame.new(0, 0, tipo.Afastar or 0) * CFrame.Angles(math.rad(tipo.Inclinar or 0), 0, 0)
	grip.Parent = handle
	model.PrimaryPart = handle
	-- a mão fica a GripFrac do comprimento, contando da ponta de trás; Ponta = -1 inverte a malha
	local flip = if data.Ponta < 0 then CFrame.Angles(0, 0, math.pi) else CFrame.identity
	flip = flip * CFrame.Angles(0, math.rad(tipo.Girar or 0), 0)
	if tipo.VirarCostas then
		flip = flip * CFrame.Angles(0, math.pi, 0)
	end
	local center = CFrame.new(0, L / 2 - tipo.GripFrac * L, 0) * flip
	local corpo = meshPart(data.Malha, tamanho, "Corpo")
	if not corpo then
		model:Destroy()
		return nil
	end
	corpo.TextureID = data.Textura
	corpo.CFrame = center
	corpo.Parent = model
	weld(handle, corpo)
	if data.Brilho then
		local conj = ArmamentoConfig.conjunto(data.Conj)
		local cor = if conj then conj.Cor else Color3.new(1, 1, 1)
		local b = meshPart(data.Brilho.Malha, data.Brilho.Tamanho * k, "Brilho")
		if b then
			b.Material = Enum.Material.Neon
			b.Color = cor
			b.Transparency = ArmamentoConfig.Brilho.Transparencia
			b.CFrame = center * CFrame.new(data.Brilho.Offset * k)
			b.Parent = model
			weld(handle, b)
			local luz = Instance.new("PointLight")
			luz.Name = "LuzBrilho"
			luz.Color = cor
			luz.Brightness = ArmamentoConfig.Brilho.LuzBrilho
			luz.Range = ArmamentoConfig.Brilho.LuzAlcance
			luz.Shadows = false
			luz.Parent = b
			addGlow(b, cor)
		end
	end
	if tipo.WeaponType == "Staff" then
		local tip = Instance.new("Attachment")
		tip.Name = "Tip"
		tip.Position = Vector3.new(0, L - tipo.GripFrac * L, 0)
		tip.Parent = handle
	end
	local conjunto = ArmamentoConfig.conjunto(data.Conj)
	local trail = if conjunto then conjunto.Cor else (ArmamentoConfig.Katanas[itemId] :: any).Cor
	model:SetAttribute("TrailA", trail)
	model:SetAttribute("TrailB", trail:Lerp(Color3.new(1, 1, 1), 0.5))
	return model
end

-- Modelo-base do item (cache). Pode yieldar na primeira vez.
local function armamentoTemplate(itemId: string): Model?
	local cached = templates[itemId]
	if cached then
		return cached
	end
	local waiting = building[itemId]
	if waiting then
		table.insert(waiting, coroutine.running())
		coroutine.yield()
		return templates[itemId]
	end
	building[itemId] = {}
	local model = buildArmamento(itemId)
	if model then
		templates[itemId] = model
	end
	local threads = building[itemId]
	building[itemId] = nil
	for _, th in threads do
		task.spawn(th)
	end
	return model
end

-- Carrega todos os armamentos em paralelo (chamar uma vez ao iniciar; evita travar na 1ª equipada)
function ItemVisuals.preload()
	for itemId in ArmamentoData do
		task.spawn(armamentoTemplate, itemId)
	end
end
-- Retorna um modelo novo (clone) do item, com Attachment "Grip"
function ItemVisuals.build(itemId: string): Model
	if ArmamentoData[itemId] then
		local template = armamentoTemplate(itemId)
		if template then
			return template:Clone()
		end
	end
	local meshModel = fromMeshes(itemId)
	if meshModel then
		return meshModel
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local items = assets and assets:FindFirstChild("Items")
	local ready = items and items:FindFirstChild(itemId)
	if ready and ready:IsA("Model") and ready:FindFirstChild("Grip", true) then
		local clone = ready:Clone()
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.Massless = true
				d.Anchored = false
			end
		end
		return clone
	end
	return placeholder(itemId)
end

function ItemVisuals.findGrip(model: Model): Attachment?
	local grip = model:FindFirstChild("Grip", true)
	return if grip and grip:IsA("Attachment") then grip else nil
end

return ItemVisuals
