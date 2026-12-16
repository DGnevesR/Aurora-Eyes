--[[
pontes_rampas.lua — as pontes de pedra (Ponte_02 e Ponte_04) terminavam ~16 studs acima do chão (vem assim
do Blender). Este script estende a PRÓPRIA ponte até o chão em cada ponta: rampa de pedra (corpo em cunha
com as paredes de pedra), piso de terra igual ao tabuleiro, parapeitos descendo e pilaretes no pé.
Também desfaz os aterros de Terrain que a versão anterior deste script fez (refaz o chão pela grade de
alturas). Rodar no Studio (Edit), depois tools/studio/terra_suave.lua, e salvar o place. Idempotente:
apaga e refaz workspace.IlhaCeleste.Ilha_Pontes.Cabeceiras.
]]

local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

local RAMPA = {
	pontes = { "Ponte_02", "Ponte_04" },
	inclinacao = 0.32, -- altura / comprimento (~18°)
	largura = 24, -- corpo da rampa (o tabuleiro tem 25)
	larguraPiso = 16, -- faixa de terra no meio
	parapeito = Vector2.new(1.6, 2.6), -- largura, altura
	enterra = 3, -- a base da rampa entra no chão
	recuo = 1.5, -- a rampa começa um pouco para dentro da ponta do tabuleiro (sem fresta)
}

local IC = require(SSS.WorldGen.IslandCollision) :: any
local H = require(SSS.WorldGen.IslandHeights) :: any
local C = (require(RS.Configs.WorldConfig) :: any).Island.Collision

local TP = RaycastParams.new()
TP.FilterType = Enum.RaycastFilterType.Include
TP.FilterDescendantsInstances = { workspace.Terrain }
TP.IgnoreWater = true
local function chao(x: number, z: number): number
	local r = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), TP)
	return r and r.Position.Y or 0
end

-- chão original (grade de alturas) numa caixa: apaga o que estiver acima e refaz a camada de cima
local MAT = { g = Enum.Material.Grass, l = Enum.Material.LeafyGrass, d = Enum.Material.Mud, r = Enum.Material.Rock, b = Enum.Material.Basalt, c = Enum.Material.Slate, t = Enum.Material.Ground, s = Enum.Material.Sand, p = Enum.Material.Cobblestone, o = Enum.Material.Pavement }
local function restauraChao(centro: Vector3, raio: number)
	local RES = 4
	local region = Region3.new(centro - Vector3.new(raio, 30, raio), centro + Vector3.new(raio, 40, raio)):ExpandToGrid(RES)
	local m, o = workspace.Terrain:ReadVoxels(region, RES)
	local b = region.CFrame.Position - region.Size / 2
	for ix = 1, m.Size.X do
		for iz = 1, m.Size.Z do
			local x, z = b.X + (ix - 0.5) * RES, b.Z + (iz - 0.5) * RES
			local h = IC.heightAt(x, z)
			if not h then
				continue
			end
			local s = h - C.SinkBelowMesh - C.VoxelBias
			local i = math.floor((x - H.X0) / H.Cell)
			local j = math.floor((-z - H.Y0) / H.Cell)
			local row = H.Mats[j + 1]
			local mat = MAT[row and string.sub(row, i + 1, i + 1) or "g"] or Enum.Material.Grass
			for iy = 1, m.Size.Y do
				local yb = b.Y + (iy - 1) * RES
				if m[ix][iy][iz] == Enum.Material.Water then
					continue
				end
				if yb >= s then
					m[ix][iy][iz] = Enum.Material.Air
					o[ix][iy][iz] = 0
				elseif yb + RES > s - C.GroundThickness then
					m[ix][iy][iz] = mat
					o[ix][iy][iz] = math.max(math.clamp((s - yb) / RES, 0, 1), 0.01)
				end
			end
		end
	end
	workspace.Terrain:WriteVoxels(region, RES, m, o)
end

-- bloco de colisão mais comprido perto da ponte = o tabuleiro (dá eixo, comprimento e altura)
local function tabuleiro(nome: string): (BasePart?, { [string]: BasePart })
	local ilha = workspace.IlhaCeleste
	local pecas: { [string]: BasePart } = {}
	local ref: BasePart? = nil
	for _, p in ilha.Ilha_Pontes:GetChildren() do
		if p:IsA("BasePart") and p.Name:sub(1, #nome) == nome then
			ref = p
			pecas[p.Name:match("__(.+)$") or p.Name] = p
		end
	end
	if not ref then
		return nil, pecas
	end
	local best: BasePart? = nil
	for _, q in ilha.Colisao:GetChildren() do
		if q:IsA("BasePart") and (q.Position - (ref :: BasePart).Position).Magnitude < 90 and q.Size.X > 35 then
			if not best or q.Size.X > best.Size.X then
				best = q
			end
		end
	end
	return best, pecas
end

local function veste(p: BasePart, ref: BasePart?)
	if ref then
		p.Material = ref.Material
		p.Color = ref.Color
		p.MaterialVariant = ref.MaterialVariant
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
end

local pasta = workspace.IlhaCeleste.Ilha_Pontes:FindFirstChild("Cabeceiras")
if pasta then
	pasta:Destroy()
end
pasta = Instance.new("Folder")
pasta.Name = "Cabeceiras"
pasta.Parent = workspace.IlhaCeleste.Ilha_Pontes

local out = {}
for _, nome in RAMPA.pontes do
	local t, pecas = tabuleiro(nome)
	if not t then
		table.insert(out, nome .. ": sem tabuleiro")
		continue
	end
	local topo = t.Position.Y + t.Size.Y / 2
	local eixo = Vector3.new(t.CFrame.RightVector.X, 0, t.CFrame.RightVector.Z).Unit
	for _, lado in { 1, -1 } do
		local u = eixo * lado -- para fora da ponte
		local ponta = t.Position + u * (t.Size.X / 2 - RAMPA.recuo)
		ponta = Vector3.new(ponta.X, topo, ponta.Z)
		restauraChao(ponta + u * 35, 50)
		local g = chao(ponta.X + u.X * 50, ponta.Z + u.Z * 50)
		local h = topo - g
		if h < 2 then
			continue
		end
		local m = Instance.new("Model")
		m.Name = nome .. (lado > 0 and "_RampaA" or "_RampaB")
		-- corpo em cunha (paredes de pedra), da ponta do tabuleiro até a base enterrada
		local base = g - RAMPA.enterra
		local hh = topo - base
		local Lw = hh / RAMPA.inclinacao
		local meio = Vector3.new(ponta.X, base + hh / 2, ponta.Z) + u * (Lw / 2)
		local corpo = Instance.new("WedgePart")
		corpo.Name = "Corpo"
		corpo.Size = Vector3.new(RAMPA.largura, hh, Lw)
		corpo.CFrame = CFrame.lookAt(meio, meio + u) -- a cunha sobe para +Z (para a ponte)
		veste(corpo, pecas.Pedra)
		corpo.Parent = m
		-- rampa: do topo da ponta até onde a superfície encontra o chão
		local pe = ponta + u * (h / RAMPA.inclinacao) - Vector3.new(0, h, 0)
		local L = (pe - ponta).Magnitude
		local rampa = CFrame.lookAt((ponta + pe) / 2, pe) -- -Z desce a rampa
		local piso = Instance.new("Part")
		piso.Name = "Piso"
		piso.Size = Vector3.new(RAMPA.larguraPiso, 0.4, L)
		piso.CFrame = rampa * CFrame.new(0, 0.15, 0)
		veste(piso, pecas.Terra)
		piso.CanCollide = false
		piso.Parent = m
		for _, s in { -1, 1 } do
			local off = s * (RAMPA.largura / 2 - RAMPA.parapeito.X / 2)
			local par = Instance.new("Part")
			par.Name = "Parapeito"
			par.Size = Vector3.new(RAMPA.parapeito.X, RAMPA.parapeito.Y, L)
			par.CFrame = rampa * CFrame.new(off, RAMPA.parapeito.Y / 2, 0)
			veste(par, pecas.PedraVelha)
			par.Parent = m
			-- pilarete no pé da rampa
			local pp = (CFrame.lookAt(pe, pe + u) * CFrame.new(off, 0, 0)).Position
			local pil = Instance.new("Part")
			pil.Name = "Pilarete"
			pil.Size = Vector3.new(2.6, 4.2, 2.6)
			pil.CFrame = CFrame.lookAt(pp + Vector3.new(0, 1.6, 0), pp + Vector3.new(0, 1.6, 0) + u)
			veste(pil, pecas.PedraVelha)
			pil.Parent = m
			local tampa = Instance.new("Part")
			tampa.Name = "Tampa"
			tampa.Size = Vector3.new(3.2, 0.6, 3.2)
			tampa.CFrame = pil.CFrame * CFrame.new(0, 2.4, 0)
			veste(tampa, pecas.Pedra)
			tampa.Parent = m
		end
		m.Parent = pasta
		table.insert(out, string.format("%s lado %d: rampa de pedra %.0f studs, desce %.1f", nome, lado, L, h))
	end
end
return table.concat(out, "\n")
