--!strict
-- Minimap — minimapa redondo no canto de cima à direita: o mapa pintado da Ilha Celeste (render de cima
-- do Blender, Configs/UiAssets.Map) com o norte para cima, grade, marcadores dos lugares (altares,
-- santuários, bonecos, armas, mesas, baús — pelas tags do CollectionService), a seta do jogador girando
-- com a câmera e o aro de pedra/bronze com N, E, S, O. Embaixo, o nome da região. Só visual, local.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiAssets = require(ReplicatedStorage.Configs.UiAssets)
local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Skin = require(script.Parent.Skin)

local Minimap = {}

local SIZE = 236 -- lado do aro
local DISC = math.floor(SIZE * 0.77) -- miolo do aro (Bussola.png é vazada até 0,762 do raio)
local GRID = 8 -- divisões da grade tracejada sobre o mapa
local DASH, GAP = 5, 4 -- tracejado da grade, em pixels
local MARK = 22 -- lado dos marcadores
local MAP = UiAssets.Map

-- tag → ícone do atlas
local MARKERS = {
	[Keys.Tags.MeditationAltar] = "M_Altar",
	[Keys.Tags.ElementalShrine] = "M_Santuario",
	[Keys.Tags.TrainingDummy] = "M_Treino",
	[Keys.Tags.WeaponRack] = "M_Arma",
	[Keys.Tags.InscriptionTable] = "M_Missao",
	[Keys.Tags.LootChest] = "M_Bau",
}

type Marker = { gui: ImageLabel, pos: Vector3 }

local function worldPos(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

function Minimap.Start()
	local player = Players.LocalPlayer
	local screen = Instance.new("ScreenGui")
	screen.Name = "Minimapa"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.Parent = player:WaitForChild("PlayerGui")

	local root = Instance.new("Frame")
	root.Name = "Minimapa"
	root.AnchorPoint = Vector2.new(1, 0)
	root.Position = UDim2.new(1, -10, 0, 4)
	root.Size = UDim2.fromOffset(SIZE, SIZE + 26)
	root.BackgroundTransparency = 1
	root.Parent = screen

	-- O próprio mapa é o disco: uma ImageLabel redonda (UICorner) que mostra só uma janela da
	-- imagem (ImageRectOffset/Size). Assim nada passa do círculo, sem depender de recorte de filhos.
	local sizeX, sizeZ = MAP.MaxX - MAP.MinX, MAP.MaxZ - MAP.MinZ
	local pxPerStudX, pxPerStudY = MAP.Pixels.X / sizeX, MAP.Pixels.Y / sizeZ
	local window = MAP.ZoomStuds * pxPerStudX -- lado da janela, em pixels da imagem
	local pps = DISC / MAP.ZoomStuds -- pixels de tela por stud
	local disc = Skin.image("Mapa", {
		Name = "Disco",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(SIZE / 2, SIZE / 2),
		Size = UDim2.fromOffset(DISC, DISC),
		ScaleType = Enum.ScaleType.Stretch,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(58, 92, 120), -- mar em volta da ilha
		BorderSizePixel = 0,
		ImageRectSize = Vector2.new(window, window),
	})
	disc.Parent = root
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = disc
	local map = disc

	-- sombra na borda de dentro
	local vignette = Instance.new("UIStroke")
	vignette.Thickness = 6
	vignette.Color = Color3.new(0, 0, 0)
	vignette.Transparency = 0.5
	vignette.Parent = disc

	-- grade tracejada (linhas horizontais e verticais), recortada no círculo do disco
	local grid = Instance.new("Folder")
	grid.Name = "Grade"
	grid.Parent = disc
	local r = DISC / 2
	for i = 1, GRID - 1 do
		local d = -r + DISC * i / GRID -- distância da linha ao centro
		local half = math.sqrt(math.max(r * r - d * d, 0)) - 3
		local y = -half
		while y < half do
			local len = math.min(DASH, half - y)
			for _, vertical in { false, true } do
				local dash = Instance.new("Frame")
				dash.BorderSizePixel = 0
				dash.BackgroundColor3 = Color3.fromRGB(236, 228, 200)
				dash.BackgroundTransparency = 0.5
				dash.ZIndex = 2
				if vertical then
					dash.Position = UDim2.fromOffset(r + d, r + y)
					dash.Size = UDim2.fromOffset(1, len)
				else
					dash.Position = UDim2.fromOffset(r + y, r + d)
					dash.Size = UDim2.fromOffset(len, 1)
				end
				dash.Parent = grid
			end
			y += DASH + GAP
		end
	end

	-- marcadores dos lugares
	local markers: { [Instance]: Marker } = {}
	local function addMarker(inst: Instance, icon: string)
		local pos = worldPos(inst)
		if not pos or markers[inst] then
			return
		end
		local gui = Skin.icon(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(MARK, MARK), ZIndex = 3 })
		gui.Parent = disc
		markers[inst] = { gui = gui, pos = pos }
	end
	for tag, icon in MARKERS do
		for _, inst in CollectionService:GetTagged(tag) do
			addMarker(inst, icon)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			addMarker(inst, icon)
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			local m = markers[inst]
			if m then
				m.gui:Destroy()
				markers[inst] = nil
			end
		end)
	end

	local arrow = Skin.icon("M_Jogador", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		ZIndex = 5,
	})
	arrow.Parent = disc

	Skin.image("Bussola", { Size = UDim2.fromOffset(SIZE, SIZE), ZIndex = 2 }).Parent = root
	local regionName = Skin.text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, SIZE - 2),
		Size = UDim2.fromOffset(SIZE, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Skin.Title,
		TextSize = 15,
		TextColor3 = Skin.Colors.Gold,
		ZIndex = 3,
	}, true)
	regionName.Parent = root

	local lastRegion = ""
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local camera = workspace.CurrentCamera
		if not rootPart or not camera then
			return
		end
		local p = rootPart.Position
		-- janela da imagem centrada no jogador; perto da borda da ilha ela para (clamp) e a seta anda
		local px, pz = (p.X - MAP.MinX) * pxPerStudX, (p.Z - MAP.MinZ) * pxPerStudY
		local wx = math.clamp(px - window / 2, 0, math.max(MAP.Pixels.X - window, 0))
		local wz = math.clamp(pz - window / 2, 0, math.max(MAP.Pixels.Y - window, 0))
		map.ImageRectOffset = Vector2.new(wx, wz)
		local toScreen = DISC / window -- pixels de tela por pixel da imagem
		local radius = DISC / 2 - MARK / 2
		local function place(gui: GuiObject, worldX: number, worldZ: number): boolean
			local sx = ((worldX - MAP.MinX) * pxPerStudX - wx) * toScreen
			local sz = ((worldZ - MAP.MinZ) * pxPerStudY - wz) * toScreen
			local dx, dz = sx - DISC / 2, sz - DISC / 2
			local inside = dx * dx + dz * dz <= radius * radius
			if not inside then
				local len = math.sqrt(dx * dx + dz * dz)
				sx, sz = DISC / 2 + dx / len * radius, DISC / 2 + dz / len * radius -- prende na borda
			end
			gui.Position = UDim2.fromOffset(sx, sz)
			return inside
		end
		-- seta: direção da câmera (norte = -Z = para cima)
		local look = camera.CFrame.LookVector
		arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))
		place(arrow, p.X, p.Z)
		for _, m in markers do
			m.gui.Visible = place(m.gui, m.pos.X, m.pos.Z)
		end
		local region = WorldConfig.regionAt(p.X, p.Z)
		if region.Name ~= lastRegion then
			lastRegion = region.Name
			regionName.Text = region.Name
		end
	end)
end

return Minimap
