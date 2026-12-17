-- biblioteca_ruina.lua — troca a ConstrucaoDestruida (muros de blocos ao lado da Vila das Pedras) pela
-- biblioteca quebrada (blender/biblioteca_ruina.py → assets/Vila/BibliotecaRuina.fbx), na mesma escala da
-- biblioteca da vila (ESCALA 2), com a frente virada para a vila (oeste).
-- Idempotente. Molde: ServerStorage.VilaModelos.BibliotecaRuina; o que sai vai para ServerStorage.Backup_BibliotecaRuina.
local SS = game:GetService("ServerStorage")
local W = workspace
local CENTRO = Vector2.new(1032, 200)
local FRENTE = Vector3.new(-1, 0, 0) -- para onde a fachada olha
local ESCALA = 2
local KIT = 1.35 -- biblioteca.SCALE (o kit já multiplicou a geometria)
local COLIDE = { Calcamento = true, Madeira = true, Pedra = true, Reboco = true, Tabuas = true, Telhado = true,
	Cantaria = true }

local function pasta(pai, nome)
	local f = pai:FindFirstChild(nome)
	if not f then f = Instance.new("Folder") f.Name = nome f.Parent = pai end
	return f
end
local VM = pasta(SS, "VilaModelos")
local BK = pasta(SS, "Backup_BibliotecaRuina")

-- 1) molde
local imp = W:FindFirstChild("BibliotecaRuina")
if imp and imp:IsA("Model") then
	local velho = VM:FindFirstChild("BibliotecaRuina")
	if velho then velho:Destroy() end
	for _, p in imp:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			local k = p.Name:match("__(.+)$") or ""
			if k:match("^FX_Fumaca") then
				p:Destroy() -- abandonada: sem fumaça
			elseif k:sub(1, 3) == "FX_" then
				p.Transparency = 1 p.CanCollide = false p.CanQuery = false p.CanTouch = false
			elseif COLIDE[k] then
				p.CanCollide = true
				pcall(function() p.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition end)
			else
				p.CanCollide = false p.CanTouch = false
			end
		end
	end
	imp.Parent = VM
end
local molde = assert(VM:FindFirstChild("BibliotecaRuina"), "importe assets/Vila/BibliotecaRuina.fbx primeiro")

-- 2) ruína antiga, colisão dela e flora do terreno -> backup
local nOld, nCol = 0, 0
for _, n in { "ConstrucaoDestruida__Pedra", "ConstrucaoDestruida__PedraVelha" } do
	local p = W.IlhaCeleste.Ilha_Ruinas:FindFirstChild(n)
	if p then p.Parent = BK nOld += 1 end
end
for _, q in W.IlhaCeleste.Colisao:GetChildren() do
	if q:IsA("BasePart") and math.abs(q.Position.X - CENTRO.X) < 95 and math.abs(q.Position.Z - CENTRO.Y) < 95 then
		q.Parent = BK
		nCol += 1
	end
end
local BKF = pasta(BK, "Flora")
for _, i in BKF:GetChildren() do
	local pai = W.Flora:FindFirstChild(i:GetAttribute("PastaFlora") or "")
	if pai then i.Parent = pai end
end

-- 3) assenta: gira a fachada para FRENTE, escala, apoia no chão
local destino = W:FindFirstChild("BibliotecaQuebrada")
if destino then destino:Destroy() end
local m = molde:Clone()
m.Name = "BibliotecaQuebrada"
m:ScaleTo(ESCALA)
local piv = m:GetPivot()
local est = m:FindFirstChild("BibliotecaRuina__Estandarte")
local d = est.Position - piv.Position
local atual = Vector3.new(d.X, 0, d.Z).Unit
local giro = math.atan2(atual.X, atual.Z) - math.atan2(FRENTE.X, FRENTE.Z)
m:PivotTo(CFrame.new(piv.Position) * CFrame.Angles(0, -giro, 0) * piv.Rotation)

do -- primeiro leva para o lugar (na horizontal), depois mede o chão embaixo
	local c0 = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(CENTRO.X - c0.X, 0, CENTRO.Y - c0.Z))
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { W.Terrain }
local cf, sz = m:GetBoundingBox()
local chao = -math.huge
for i = -4, 4 do
	for j = -4, 4 do
		local p = cf:PointToWorldSpace(Vector3.new(sz.X / 2 * i / 4.4, 0, sz.Z / 2 * j / 4.4))
		local r = W:Raycast(Vector3.new(p.X, 400, p.Z), Vector3.new(0, -800, 0), rp)
		if r then chao = math.max(chao, r.Position.Y) end
	end
end
-- topo da calçada = marcador de lampião mais alto − 7 (altura do lampião no Blender) × escala
local topoLuz = -math.huge
for _, p in m:GetChildren() do
	if p:IsA("BasePart") and p.Name:find("__FX_Luz") then topoLuz = math.max(topoLuz, p.Position.Y) end
end
local piso = topoLuz - 7.0 * KIT * ESCALA
local alvo = Vector3.new(CENTRO.X, chao + 0.6, CENTRO.Y)
local c2 = m:GetBoundingBox()
m:PivotTo(m:GetPivot() + Vector3.new(alvo.X - c2.X, alvo.Y - piso, alvo.Z - c2.Z))
m.Parent = W

-- flora em cima da calçada -> backup
local cf2, sz2 = m:GetBoundingBox()
local nFlora = 0
for _, nome in { "Arvores", "Plantas", "Pedras", "Colisao" } do
	local pf = W.Flora:FindFirstChild(nome)
	if pf then
		for _, i in pf:GetChildren() do
			local ok, pos = pcall(function() return i:IsA("Model") and i:GetPivot().Position or i.Position end)
			if ok then
				local l = cf2:PointToObjectSpace(pos)
				if math.abs(l.X) < sz2.X / 2 + 4 and math.abs(l.Z) < sz2.Z / 2 + 4 then
					i:SetAttribute("PastaFlora", nome)
					i.Parent = BKF
					nFlora += 1
				end
			end
		end
	end
end
print(string.format("biblioteca_ruina: chao %.1f, tamanho (%.0f, %.0f, %.0f), %d malhas antigas, %d colisoes, %d flora",
	chao, sz2.X, sz2.Y, sz2.Z, nOld, nCol, nFlora))
