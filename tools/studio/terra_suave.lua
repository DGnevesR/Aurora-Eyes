--[[
terra_suave.lua — caminhos de terra sem os "degraus" quadrados. A malha Terreno_*__Terra vem de células
de 12 studs (escada nas diagonais). Aqui ela fica invisível (WorldConfig.Island.Materials.Terra) e a
terra é pintada no Terrain com a máscara suavizada: em vez de "a célula é terra?", interpola a máscara
entre os centros das células e corta em 0.5 — as escadas viram diagonais e curvas.
Rodar no Studio (Edit) e salvar o place. Depois rodar tools/studio/pontes_rampas.lua de novo (as rampas
têm a faixa de terra delas).
]]

local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local H = require(SSS.WorldGen.IslandHeights) :: any
local IC = require(SSS.WorldGen.IslandCollision) :: any
local W = require(RS.Configs.WorldConfig) :: any
local C = W.Island.Collision

local TERRA = {
	corte = 0.5, -- máscara interpolada acima disto vira terra
	profundidade = 8, -- studs abaixo da superfície que trocam de material
	solo = { -- materiais que podem virar terra / voltar a ser grama
		[Enum.Material.Grass] = true,
		[Enum.Material.LeafyGrass] = true,
		[Enum.Material.Ground] = true,
		[Enum.Material.Mud] = true,
	},
}

local RES = 4
local CHUNK = 32 -- colunas por lado em cada leitura/escrita
local cell = H.Cell

local function letra(i: number, j: number): string?
	local row = H.Mats[j + 1]
	if not row or i < 0 or i >= #row then
		return nil
	end
	return string.sub(row, i + 1, i + 1)
end

-- máscara de terra interpolada entre os centros das células
local function mascara(x: number, z: number): number
	local fi = (x - H.X0) / cell - 0.5
	local fj = (-z - H.Y0) / cell - 0.5
	local i, j = math.floor(fi), math.floor(fj)
	local u, v = fi - i, fj - j
	local function t(a: number, b: number): number
		return letra(a, b) == "t" and 1 or 0
	end
	return (t(i, j) * (1 - u) + t(i + 1, j) * u) * (1 - v) + (t(i, j + 1) * (1 - u) + t(i + 1, j + 1) * u) * v
end

-- grama de volta onde a célula era terra mas a máscara suave diz que não é
local function gramaVizinha(x: number, z: number): Enum.Material
	local i = math.floor((x - H.X0) / cell)
	local j = math.floor((-z - H.Y0) / cell)
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } } do
		local l = letra(i + d[1], j + d[2])
		if l == "l" then
			return Enum.Material.LeafyGrass
		elseif l == "d" then
			return Enum.Material.Mud
		elseif l == "g" then
			return Enum.Material.Grass
		end
	end
	return Enum.Material.Grass
end

local T = workspace.Terrain
local minX = math.floor(H.X0 / RES) * RES
local maxX = math.ceil((H.X0 + (H.NX - 1) * cell) / RES) * RES
local minZ = math.floor(-(H.Y0 + (H.NY - 1) * cell) / RES) * RES
local maxZ = math.ceil(-H.Y0 / RES) * RES
local terra, grama = 0, 0
for cx = minX, maxX - 1, CHUNK * RES do
	for cz = minZ, maxZ - 1, CHUNK * RES do
		-- só pedaços com alguma terra perto
		local alvo: { { number? } } = {}
		local lo, hi, tem = math.huge, -math.huge, false
		for ix = 1, CHUNK do
			alvo[ix] = {}
			for iz = 1, CHUNK do
				local x, z = cx + (ix - 0.5) * RES, cz + (iz - 0.5) * RES
				local m = mascara(x, z)
				local i = math.floor((x - H.X0) / cell)
				local j = math.floor((-z - H.Y0) / cell)
				if m > 0 or letra(i, j) == "t" then
					local h = IC.heightAt(x, z)
					if h then
						local s = h - C.SinkBelowMesh - C.VoxelBias
						alvo[ix][iz] = s
						lo = math.min(lo, s - TERRA.profundidade)
						hi = math.max(hi, s + RES)
						tem = true
					end
				end
			end
		end
		if not tem then
			continue
		end
		local region = Region3.new(Vector3.new(cx, math.floor(lo / RES) * RES, cz), Vector3.new(cx + CHUNK * RES, math.ceil(hi / RES) * RES + RES, cz + CHUNK * RES)):ExpandToGrid(RES)
		local mats, occ = T:ReadVoxels(region, RES)
		local size = mats.Size
		local y0 = region.CFrame.Position.Y - region.Size.Y / 2
		for ix = 1, math.min(size.X, CHUNK) do
			for iz = 1, math.min(size.Z, CHUNK) do
				local s = alvo[ix][iz]
				if not s then
					continue
				end
				local x, z = cx + (ix - 0.5) * RES, cz + (iz - 0.5) * RES
				local eTerra = mascara(x, z) >= TERRA.corte
				local novo = eTerra and Enum.Material.Ground or gramaVizinha(x, z)
				for iy = 1, size.Y do
					local yb = y0 + (iy - 1) * RES
					if yb + RES < s - TERRA.profundidade or yb > s + RES then
						continue
					end
					local atual = mats[ix][iy][iz]
					if TERRA.solo[atual] and atual ~= novo and (eTerra or atual == Enum.Material.Ground) then
						mats[ix][iy][iz] = novo
						if eTerra then
							terra += 1
						else
							grama += 1
						end
					end
				end
			end
		end
		T:WriteVoxels(region, RES, mats, occ)
	end
	task.wait()
end

-- malha quadriculada de terra some (a terra agora é a do Terrain)
local n = 0
for _, p in workspace.IlhaCeleste.Ilha_Terreno:GetChildren() do
	if p:IsA("BasePart") and p.Name:match("__Terra$") then
		p.Transparency = 1
		n += 1
	end
end
return `terra: {terra} voxels, grama de volta: {grama} voxels, malhas de terra escondidas: {n}`
