--!strict
-- MeshLibrary — liga as malhas feitas no Blender (blender/build_arsenal.py → assets/meshes/*.fbx) ao jogo.
-- Copiado (só leitura) do Mage Legends em 2026-12-13 e adaptado ao Olhos de Aurora.
--
-- COMO IMPORTAR (uma vez, no Roblox Studio):
--   1. Home > Import 3D > assets/meshes/Aurora_VFX.fbx e depois Aurora_Items.fbx.
--   2. Mova os dois modelos importados para ServerStorage > MeshAssets e salve o place.
--   Enquanto não estiverem importadas, magias e armas usam as versões feitas com peças.
--
-- Cada peça importada se chama "<Asset>__<Peça>" (ex.: "KatanaDoOcaso__Lamina"). Os cubinhos
-- "<Asset>__RootRef/UpRef/FwdRef" dizem onde fica a origem, o "para cima" e a "frente" do modelo
-- e a escala usada na importação — assim não importa a unidade nem a rotação do importador.
-- Cor e material de cada peça vêm de Shared/MeshRigData (gerado pelo Blender).
-- Categorias: "VFX" (malhas de efeito, tamanho unitário) e "Items" (armas, em studs, mão na origem).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local okData, RigData = pcall(require, script.Parent.MeshRigData)
if not okData then
	warn("[MeshLibrary] Não foi possível ler MeshRigData: " .. tostring(RigData))
	RigData = {}
end
RigData = RigData :: any

local MeshLibrary = {}

export type Entry = {
	Data: any, -- dados da peça (Name, Parent, Joint, Pivot, Color/Slot, Material...)
	Template: BasePart,
	CF: CFrame, -- posição/rotação da peça no espaço do modelo (unidades do Blender)
	Size: Vector3, -- tamanho da peça em unidades do modelo
}
export type Resolved = { Meta: any, Parts: { Entry }, ByName: { [string]: Entry } }

local FOLDER_NAME = "MeshAssets"

local index: { [string]: BasePart }? = nil
local cache: { [string]: Resolved | false } = {}

local function findFolder(): Instance?
	local f = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if f then
		return f
	end
	if RunService:IsServer() then
		local ok, ss = pcall(function()
			return game:GetService("ServerStorage")
		end)
		if ok and ss then
			return ss:FindFirstChild(FOLDER_NAME)
		end
	end
	return nil
end

local function getIndex(): { [string]: BasePart }?
	if index then
		return index
	end
	local folder = findFolder()
	if not folder then
		return nil
	end
	local idx: { [string]: BasePart } = {}
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and string.find(d.Name, "__", 1, true) then
			idx[d.Name] = d
		end
	end
	index = idx
	return idx
end

-- Servidor: copia ServerStorage.MeshAssets para ReplicatedStorage (os clientes precisam ver as
-- malhas dos pets e efeitos). Chamado uma vez pelo ServerMain.
-- Um modelo importado do Blender tem peças "<Asset>__RootRef"
local function isImportedAssetModel(inst: Instance): boolean
	if not (inst:IsA("Model") or inst:IsA("Folder")) then
		return false
	end
	if string.find(inst.Name, "Aurora_", 1, true) == 1 then
		return true
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, -9) == "__RootRef" then
			return true
		end
	end
	return false
end

-- Servidor: recolhe modelos importados que ficaram soltos no Workspace (o importador do Studio
-- coloca o modelo lá) e guarda em ServerStorage.MeshAssets — assim eles não aparecem no mapa.
local function collectStrayImports(ss: Instance)
	local folder = ss:FindFirstChild(FOLDER_NAME)
	for _, child in workspace:GetChildren() do
		if string.find(child.Name, "Aurora_", 1, true) == 1 and isImportedAssetModel(child) then
			if not folder then
				folder = Instance.new("Folder")
				folder.Name = FOLDER_NAME
				folder.Parent = ss
			end
			child.Parent = folder
			print("[MeshLibrary] Modelo importado '" .. child.Name .. "' estava no Workspace: guardado em ServerStorage.MeshAssets.")
		end
	end
end

function MeshLibrary.Publish()
	if not RunService:IsServer() or ReplicatedStorage:FindFirstChild(FOLDER_NAME) then
		return
	end
	local ss = game:GetService("ServerStorage")
	pcall(collectStrayImports, ss)
	local src = ss:FindFirstChild(FOLDER_NAME)
	if not src then
		warn("[MeshLibrary] ServerStorage.MeshAssets não encontrado — usando modelos feitos por código. "
			.. "Veja as instruções no topo de ReplicatedStorage.Shared.MeshLibrary.")
		return
	end
	local copy = src:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	copy.Parent = ReplicatedStorage
	index = nil
	table.clear(cache)
end

function MeshLibrary.Available(): boolean
	return getIndex() ~= nil
end

-- Monta a lista de peças de um asset ("Bosses"/"Pets"/"VFX", nome). nil se faltar alguma peça.
function MeshLibrary.Resolve(category: string, name: string): Resolved?
	local key = category .. "/" .. name
	local hit = cache[key]
	if hit ~= nil then
		return if hit then hit else nil
	end
	local catData = RigData[category]
	local data = catData and catData[name]
	local idx = getIndex()
	if not data or not idx then
		return nil -- não guarda no cache: a pasta pode chegar depois (replicação)
	end
	local root, up, fwd = idx[name .. "__RootRef"], idx[name .. "__UpRef"], idx[name .. "__FwdRef"]
	if not (root and up and fwd) then
		cache[key] = false
		return nil
	end
	local o = root.Position
	local yv = up.Position - o
	local zf = fwd.Position - o
	local k = zf.Magnitude / 2 -- studs por unidade do Blender
	if k < 1e-4 or yv.Magnitude < 1e-4 then
		cache[key] = false
		return nil
	end
	local Y = yv.Unit
	local Z = -zf.Unit
	local X = Y:Cross(Z)
	local basis = CFrame.fromMatrix(o, X, Y, Z)
	local parts: { Entry } = {}
	local byName: { [string]: Entry } = {}
	for _, pd in data.Parts do
		local mp = idx[name .. "__" .. pd.Name]
		if not mp then
			warn("[MeshLibrary] Peça faltando: " .. name .. "__" .. pd.Name .. " (reimporte o FBX de " .. category .. ")")
			cache[key] = false
			return nil
		end
		local rel = basis:ToObjectSpace(mp.CFrame)
		local entry: Entry = {
			Data = pd,
			Template = mp,
			CF = CFrame.new(rel.Position / k) * rel.Rotation,
			Size = mp.Size / k,
		}
		table.insert(parts, entry)
		byName[pd.Name] = entry
	end
	local resolved: Resolved = { Meta = data, Parts = parts, ByName = byName }
	cache[key] = resolved
	return resolved
end

local MATERIALS: { [string]: Enum.Material } = {}
for _, m in Enum.Material:GetEnumItems() do
	MATERIALS[m.Name] = m
end

function MeshLibrary.Material(name: string?): Enum.Material
	return (name and MATERIALS[name]) or Enum.Material.SmoothPlastic
end

local function shade(c: Color3, f: number): Color3
	if f < 0 then
		return c:Lerp(Color3.new(0, 0, 0), -f)
	elseif f > 0 then
		return c:Lerp(Color3.new(1, 1, 1), f)
	end
	return c
end

-- Cor de uma peça: fixa (Color) ou do pet (Slot 1/2/3 + Tint)
function MeshLibrary.ColorOf(pd: any, slots: { Color3 }?): Color3
	if pd.Slot then
		local base = (slots and slots[pd.Slot]) or Color3.new(1, 1, 1)
		return shade(base, pd.Tint or 0)
	elseif pd.Color then
		return Color3.fromRGB(pd.Color[1], pd.Color[2], pd.Color[3])
	end
	return Color3.new(1, 1, 1)
end

-- Tamanho de uma peça (em studs) para uma escala por eixo do MODELO, levando em conta a
-- rotação que o importador possa ter aplicado à peça.
function MeshLibrary.SizeFor(entry: Entry, scale: Vector3 | number): Vector3
	if typeof(scale) == "number" then
		return entry.Size * scale
	end
	local s = scale :: Vector3
	local r = entry.CF
	local rx, ry, rz = r.RightVector, r.UpVector, r.LookVector
	local fx = math.abs(rx.X) * s.X + math.abs(rx.Y) * s.Y + math.abs(rx.Z) * s.Z
	local fy = math.abs(ry.X) * s.X + math.abs(ry.Y) * s.Y + math.abs(ry.Z) * s.Z
	local fz = math.abs(rz.X) * s.X + math.abs(rz.Y) * s.Y + math.abs(rz.Z) * s.Z
	return entry.Size * Vector3.new(fx, fy, fz)
end

-- Cria uma cópia limpa da peça (sem textura do importador), já colorida e escalada.
function MeshLibrary.MakePart(entry: Entry, scale: number, slots: { Color3 }?): BasePart
	local p = entry.Template:Clone()
	for _, c in p:GetChildren() do
		c:Destroy() -- SurfaceAppearance/atributos do importador
	end
	if p:IsA("MeshPart") then
		pcall(function()
			(p :: any).TextureID = ""
		end)
	end
	local pd = entry.Data
	p.Name = pd.Name
	p.Size = entry.Size * scale
	p.Color = MeshLibrary.ColorOf(pd, slots)
	p.Material = MeshLibrary.Material(pd.Material)
	p.Transparency = pd.Alpha or 0
	p.CastShadow = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = true
	p.CFrame = CFrame.new(entry.CF.Position * scale) * entry.CF.Rotation
	return p
end

------------------------------------------------------------------------
-- Efeitos (VFX): malhas de tamanho unitário reutilizadas pelas magias e auras
------------------------------------------------------------------------
type VfxInfo = { Entry: Entry, Scale: Vector3 }
local vfxInfo: { [BasePart]: VfxInfo } = setmetatable({}, { __mode = "k" }) :: any

local function vec(scale: Vector3 | number): Vector3
	return if typeof(scale) == "number" then Vector3.one * scale else scale :: Vector3
end

local function placed(entry: Entry, cf: CFrame, s: Vector3): CFrame
	return cf * CFrame.new(entry.CF.Position * s) * entry.CF.Rotation
end

-- Nova peça de efeito (ou nil se as malhas não foram importadas). `cf` = onde fica a origem
-- do efeito; `scale` = tamanho em studs por unidade (número ou Vector3 por eixo do efeito).
function MeshLibrary.VFX(name: string, cf: CFrame, scale: Vector3 | number, color: Color3?, material: Enum.Material?): BasePart?
	local res = MeshLibrary.Resolve("VFX", name)
	local entry = res and res.Parts[1]
	if not entry then
		return nil
	end
	local p = entry.Template:Clone()
	for _, c in p:GetChildren() do
		c:Destroy()
	end
	if p:IsA("MeshPart") then
		pcall(function()
			(p :: any).TextureID = ""
		end)
	end
	local s = vec(scale)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = material or Enum.Material.Neon
	p.Color = color or MeshLibrary.ColorOf(entry.Data)
	p.Size = MeshLibrary.SizeFor(entry, s)
	p.CFrame = placed(entry, cf, s)
	vfxInfo[p] = { Entry = entry, Scale = s }
	return p
end

-- Tamanho (em studs) de uma peça de efeito para uma nova escala — use em tweens de Size.
function MeshLibrary.VFXSize(part: BasePart, scale: Vector3 | number): Vector3
	local info = vfxInfo[part]
	if not info then
		return vec(scale)
	end
	return MeshLibrary.SizeFor(info.Entry, vec(scale))
end

-- CFrame final de uma peça de efeito com origem em `cf` (e escala opcional — padrão: a atual).
function MeshLibrary.VFXCFrame(part: BasePart, cf: CFrame, scale: (Vector3 | number)?): CFrame
	local info = vfxInfo[part]
	if not info then
		return cf
	end
	return placed(info.Entry, cf, if scale then vec(scale) else info.Scale)
end

-- Escala atual guardada de uma peça de efeito
function MeshLibrary.VFXScale(part: BasePart): Vector3
	local info = vfxInfo[part]
	return if info then info.Scale else Vector3.one
end

-- Atualiza a escala guardada (chame junto com o tween de Size para o VFXCFrame continuar certo).
function MeshLibrary.SetVFXScale(part: BasePart, scale: Vector3 | number)
	local info = vfxInfo[part]
	if info then
		info.Scale = vec(scale)
	end
end

return MeshLibrary
