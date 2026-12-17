-- pontes_pedra.lua — troca as duas pontes de pedra antigas (Ponte_02 e Ponte_04 da IlhaCeleste, com as
-- rampas de Parts das cabeceiras) pela ponte medieval de três arcos feita no Blender (blender/ponte_pedra.py).
-- Idempotente: roda no Studio (Edit). O molde fica em ServerStorage.VilaModelos.PontePedra; as pontes novas
-- em workspace.PontesPedra; o que saiu vai para ServerStorage.Backup_PontesPedra.
-- A colisão é feita com Parts invisíveis seguindo o perfil do piso (mesmos números de ponte_pedra.py).
local SS = game:GetService("ServerStorage")
local W = workspace

local function pasta(pai, nome)
	local f = pai:FindFirstChild(nome)
	if not f then f = Instance.new("Folder") f.Name = nome f.Parent = pai end
	return f
end
local VM = pasta(SS, "VilaModelos")
local BK = pasta(SS, "Backup_PontesPedra")

-- perfil do piso (igual a ponte_pedra.deck)
local L2, ABUT, TOPO, FUNDO = 116, 54, 19, -10
local CURB_Y, CURB_W = 9.6, 1.6
local function deck(x)
	local a = math.abs(x)
	if a <= ABUT then return TOPO + 1 * (1 - (a / ABUT) ^ 2) end
	local t = math.max(0, (L2 - a) / (L2 - ABUT))
	return 0.6 + (TOPO - 0.6) * (0.6 * t + 0.4 * (3 * t * t - 2 * t ^ 3))
end

-- 1) molde
local novo = W:FindFirstChild("PontePedra")
if novo and novo:IsA("Model") then
	local velho = VM:FindFirstChild("PontePedra")
	if velho then velho:Destroy() end
	for _, p in novo:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	novo.Parent = VM
end
local molde = VM:FindFirstChild("PontePedra")
assert(molde, "importe assets/Vila/PontePedra.fbx primeiro")

-- 2) pontes antigas -> backup (só na primeira vez; depois as posições vêm do backup)
local IP = W.IlhaCeleste.Ilha_Pontes
local function ponta(cab)
	local s, n = Vector2.zero, 0
	for _, p in cab:GetChildren() do
		if p.Name == "Pilarete" then s += Vector2.new(p.Position.X, p.Position.Z) n += 1 end
	end
	return s / n
end
local alvos = {}
for _, id in { "02", "04" } do
	local bk = pasta(BK, "Ponte_" .. id)
	local ra = IP.Cabeceiras:FindFirstChild("Ponte_" .. id .. "_RampaA") or bk:FindFirstChild("Ponte_" .. id .. "_RampaA")
	local rb = IP.Cabeceiras:FindFirstChild("Ponte_" .. id .. "_RampaB") or bk:FindFirstChild("Ponte_" .. id .. "_RampaB")
	local A, B = ponta(ra), ponta(rb)
	local u = (B - A).Unit
	local meio = (A + B) / 2
	ra.Parent = bk
	rb.Parent = bk
	for _, p in IP:GetChildren() do
		if p.Name:match("^Ponte_" .. id .. "_Pedra__") then p.Parent = bk end
	end
	-- colisão antiga em cima do vão da ponte
	local n = Vector2.new(-u.Y, u.X)
	for _, q in W.IlhaCeleste.Colisao:GetChildren() do
		if q:IsA("BasePart") then
			local d = Vector2.new(q.Position.X, q.Position.Z) - meio
			if math.abs(d:Dot(u)) < 112 and math.abs(d:Dot(n)) < 22 and q.Position.Y > -6 then
				q.Parent = bk
			end
		end
	end
	table.insert(alvos, { id = id, A = A, B = B, u = u, meio = meio })
end

-- 3) pontes novas
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { W.Terrain }
local function chao(p)
	local r = W:Raycast(Vector3.new(p.X, 600, p.Y), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y or 0
end

local destino = W:FindFirstChild("PontesPedra")
if destino then destino:Destroy() end
destino = Instance.new("Folder")
destino.Name = "PontesPedra"
destino.Parent = W

local function bloco(pai, cf, size)
	local p = Instance.new("Part")
	p.Name = "Colisao"
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CastShadow = false
	p.CanTouch = false
	p.Parent = pai
end

for _, a in alvos do
	local m = molde:Clone()
	m.Name = "PontePedra_" .. a.id
	local y0 = (chao(a.A) + chao(a.B)) / 2
	-- molde: X = comprimento; base do modelo = FUNDO
	local cfM, szM = m:GetBoundingBox()
	local origemY = cfM.Position.Y - szM.Y / 2 - FUNDO -- nível z = 0 do Blender
	local rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(a.u.X, 0, a.u.Y), Vector3.yAxis)
	local base = CFrame.new(a.meio.X, y0, a.meio.Y) * rot -- z = 0 do Blender no meio da ponte
	local rel = CFrame.new(cfM.Position.X, origemY, cfM.Position.Z):ToObjectSpace(m:GetPivot())
	m:PivotTo(base * rel)
	-- colisão: placas do piso e paredes da mureta seguindo o perfil
	local col = Instance.new("Folder")
	col.Name = "Colisao"
	col.Parent = m
	local xs = {}
	for x = -L2, L2, 4 do table.insert(xs, x) end
	for i = 1, #xs - 1 do
		local xa, xb = xs[i], xs[i + 1]
		local pa = Vector3.new(xa, deck(xa), 0)
		local pb = Vector3.new(xb, deck(xb), 0)
		local mid = (pa + pb) / 2
		local d = pb - pa
		local L = d.Magnitude + 0.3
		local inc = CFrame.lookAt(Vector3.zero, d) * CFrame.Angles(0, math.pi / 2, 0) -- X local ao longo da rampa
		bloco(col, base * CFrame.new(mid) * inc * CFrame.new(0, -1, 0), Vector3.new(L, 2, 2 * CURB_Y + CURB_W))
		for _, s in { -1, 1 } do
			bloco(col, base * CFrame.new(mid + Vector3.new(0, 0, s * CURB_Y)) * inc * CFrame.new(0, 2.6, 0),
				Vector3.new(L, 5.2, CURB_W))
		end
	end
	m.Parent = destino
end
print("pontes_pedra: " .. #alvos .. " pontes trocadas")
