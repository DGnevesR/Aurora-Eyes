--!strict
-- ItemIcon — mostra o modelo 3D de um item (ItemVisuals) num ViewportFrame, enquadrado.
-- Usado pela barra (slots de Arma/Escudo) e pelo Inventário.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local ItemVisuals = require(ReplicatedStorage.Shared.ItemVisuals)

local ItemIcon = {}

task.spawn(ItemVisuals.preload) -- malhas dos armamentos em segundo plano (ícones do inventário)

function ItemIcon.view(parent: Instance, props: { [string]: any }?): ViewportFrame
	local v = Instance.new("ViewportFrame")
	v.Name = "Item"
	v.BackgroundTransparency = 1
	v.Size = UDim2.fromScale(1, 1)
	v.Ambient = Color3.fromRGB(170, 160, 150)
	v.LightColor = Color3.fromRGB(255, 240, 220)
	v.LightDirection = Vector3.new(-1, -1, -1)
	for k, value in props or {} do
		(v :: any)[k] = value
	end
	v.Parent = parent
	return v
end

-- Coloca o item (ou limpa, com "") de frente para a câmera, com folga de `zoom` (1 = justo)
function ItemIcon.show(view: ViewportFrame, itemId: string, zoom: number?)
	view:ClearAllChildren()
	if itemId == "" or not ItemConfig.Items[itemId] then
		return
	end
	local model = ItemVisuals.build(itemId)
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	model:PivotTo(CFrame.identity)
	model.Parent = view
	local box, size = model:GetBoundingBox()
	local radius = size.Magnitude / 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local dist = radius / math.tan(math.rad(camera.FieldOfView / 2)) * (zoom or 0.8)
	-- de frente (-Z do Grip): mostra a face larga da lâmina e a frente do escudo
	camera.CFrame = CFrame.lookAt(box.Position + Vector3.new(dist * 0.35, dist * 0.2, -dist * 0.9), box.Position)
	camera.Parent = view
	view.CurrentCamera = camera
end

return ItemIcon
