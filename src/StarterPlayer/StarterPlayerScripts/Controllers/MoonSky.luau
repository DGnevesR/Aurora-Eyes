--!strict
-- MoonSky — a lua do céu com as fases pintadas (WorldConfig.Moon): padrão, minguante, cheia (maior e
-- mais clara) e a Lua de Sangue. É um BillboardGui numa parte invisível que segue a câmera na direção
-- da lua do Roblox (Lighting:GetMoonDirection), então nasce e se põe com o relógio do DayNightService.
-- A lua padrão do Roblox (Sky.MoonAngularSize) fica escondida. Só visual, local.
-- Chamado por AmbienceController a cada quadro.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local SkyTest = require(script.Parent.SkyTest)

local MoonSky = {}

local M = WorldConfig.Moon

local anchor: Part? = nil
local gui: BillboardGui? = nil
local image: ImageLabel? = nil
local alpha = 0
local phase = ""

local function build(camera: Camera)
	local part = Instance.new("Part")
	part.Name = "Lua"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Parent = camera
	local bb = Instance.new("BillboardGui")
	bb.Name = "LuaGui"
	bb.Adornee = part
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.MaxDistance = math.huge
	bb.ResetOnSpawn = false
	bb.Parent = part
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = bb
	anchor, gui, image = part, bb, img
	phase = ""
end

-- Qual lua mostrar esta noite
local function currentPhase(): string
	local forced = SkyTest.moonPhase() -- teste do menu de Configurações (só no Studio)
	if forced and M.Textures[forced] then
		return forced
	end
	if workspace:GetAttribute("BloodMoon") == true then
		return "Sangue"
	end
	local n = (workspace:GetAttribute("NightCount") :: number?) or 1
	return M.Cycle[(math.max(n, 1) - 1) % #M.Cycle + 1]
end

local function hideRobloxMoon()
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then -- sem Sky o Roblox desenha a lua padrão: um Sky local com o céu padrão e sem a lua
		local created = Instance.new("Sky")
		created.Name = "CeuLua"
		created.Parent = Lighting
		sky = created
	end
	if sky and sky.MoonAngularSize ~= 0 then
		sky.MoonAngularSize = 0
	end
end

function MoonSky.update(dt: number)
	local camera = workspace.CurrentCamera
	hideRobloxMoon()
	local dir = Lighting:GetMoonDirection()
	local night = workspace:GetAttribute("Night") == true
	local target = if night and dir.Y > M.MinElevation then 1 else 0
	alpha += (target - alpha) * math.min(1, dt * M.FadeSpeed)
	if alpha < 0.002 and target == 0 then
		if gui then
			gui.Enabled = false
		end
		return
	end
	if not anchor or anchor.Parent ~= camera then
		if anchor then
			anchor:Destroy()
		end
		build(camera)
	end
	local part, bb, img = anchor :: Part, gui :: BillboardGui, image :: ImageLabel

	local p = currentPhase()
	if p ~= phase then
		phase = p
		img.Image = M.Textures[p]
		local size = 2 * M.Distance * math.tan(math.rad(M.Size[p]) / 2)
		bb.Size = UDim2.new(size, 0, size, 0)
		bb.Brightness = M.Brightness[p]
	end
	part.CFrame = CFrame.new(camera.CFrame.Position + dir * M.Distance)
	bb.Enabled = true
	img.ImageTransparency = 1 - alpha
end

return MoonSky
