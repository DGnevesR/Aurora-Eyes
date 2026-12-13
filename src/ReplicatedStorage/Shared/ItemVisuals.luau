--!strict
-- ItemVisuals — monta o modelo visual de um item.
-- 1º procura um modelo pronto em ReplicatedStorage.Assets.Items[ItemId] (importado do Blender);
-- 2º se não existir, monta um placeholder com Parts.
-- Contrato do modelo: um Attachment "Grip" (onde a mão segura; o eixo +Y aponta para a ponta da
-- arma) e, em armas mágicas, um Attachment "Tip" (origem das magias). Trocar o modelo NÃO exige
-- mudar código.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

local function placeholder(itemId: string): Model
	local def = ItemConfig.Items[itemId]
	local model = Instance.new("Model")
	model.Name = itemId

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

-- Retorna um modelo novo (clone) do item, com Attachment "Grip"
function ItemVisuals.build(itemId: string): Model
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
