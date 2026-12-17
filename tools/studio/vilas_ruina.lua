-- vilas_ruina.lua — troca as casas antigas sem textura da Vila do Rio (VilaLeste_A) e da Vila das Pedras
-- (VilaLeste_B) pelas casas em ruína feitas no Blender (blender/ruina_pequena|media|grande.py).
-- Idempotente: roda no Studio (Edit) quantas vezes quiser; refaz workspace.VilasRuinaCasas.
-- Posições: reproduz build_props.village() (sementes 2 e 3), porta virada para o centro da vila.
local SS = game:GetService("ServerStorage")
local W = workspace

local function pasta(pai, nome)
	local f = pai:FindFirstChild(nome)
	if not f then f = Instance.new("Folder") f.Name = nome f.Parent = pai end
	return f
end
local VM = pasta(SS, "VilaModelos")
local BK = pasta(SS, "Backup_VilasRuina")

-- 1) modelos importados -> moldes em ServerStorage.VilaModelos
local SOLIDO = { Calcamento = true, Madeira = true, Pedra = true, Reboco = true, Tabuas = true, Telhado = true, Terra = true }
for _, n in { "RuinaPequena", "RuinaMedia", "RuinaGrande" } do
	local m = W:FindFirstChild(n)
	if m then
		local velho = VM:FindFirstChild(n)
		if velho then velho:Destroy() end
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local suf = p.Name:match("__(.+)$") or ""
				if suf:sub(1, 3) == "FX_" then
					p:Destroy() -- casa abandonada: sem fumaça e sem luz acesa
				else
					p.Anchored = true
					p.CanCollide = SOLIDO[suf] == true
					p.CanTouch = false
					p.CanQuery = SOLIDO[suf] == true
				end
			end
		end
		m.Parent = VM
	end
	assert(VM:FindFirstChild(n), "falta o molde " .. n)
end

-- 2) casas antigas e a colisão delas -> backup
local CASAS = {
	A = { poco = Vector2.new(473.3, 28.7), casas = {
		{ 472, -20, 37.5, 29.6 }, { 420, 60, 30.3, 23.4 }, { 528, 72, 29.0, 23.7 },
		{ 380, -40, 38.0, 27.1 }, { 560, -40, 32.5, 25.6 }, { 480, 140, 36.5, 24.9 } } },
	B = { poco = Vector2.new(774.0, 270.7), casas = {
		{ 752, 248, 28.9, 26.4 }, { 840, 320, 33.5, 22.5 }, { 672, 288, 29.1, 23.9 },
		{ 800, 168, 32.5, 26.4 }, { 700, 380, 28.8, 23.2 }, { 880, 220, 34.9, 27.4 } } },
}
local IC = W.IlhaCeleste
for _, p in IC.Ilha_Construcoes:GetChildren() do
	if p.Name:match("^VilaLeste_[AB]__") then p.Parent = BK end
end
local nCol = 0
for _, p in IC.Colisao:GetChildren() do
	if p:IsA("BasePart") and p.Name == "Estrutura" then
		local q = Vector2.new(p.Position.X, p.Position.Z)
		for _, v in CASAS do
			local perto = (q - v.poco).Magnitude < 12
			for _, c in v.casas do
				if (q - Vector2.new(c[1], c[2])).Magnitude < math.max(c[3], c[4]) * 0.5 + 6 then perto = true end
			end
			if perto then p.Parent = BK nCol += 1 break end
		end
	end
end

-- 3) casas novas
local alvo = W:FindFirstChild("VilasRuinaCasas")
if alvo then alvo:Destroy() end
alvo = Instance.new("Folder")
alvo.Name = "VilasRuinaCasas"
alvo.Parent = W

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { W.Terrain }
local function chao(x, z)
	local r = W:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y or nil
end

-- frente do molde = lado do lampião (Luz fica na parede da porta)
local function info(molde)
	local cf, sz = molde:GetBoundingBox()
	local terra, luz
	for _, p in molde:GetChildren() do
		if p.Name:match("__Terra$") then terra = p end
		if p.Name:match("__Luz$") then luz = p end
	end
	local topo = terra.Position.Y + terra.Size.Y / 2
	local l = cf:PointToObjectSpace(luz.Position)
	return { cf = cf, sz = sz, nivel = topo - cf.Position.Y, frenteZ = (l.Z >= 0) and 1 or -1 }
end


-- 4) distribuição alinhada: casas em fileiras dos dois lados de uma rua, de frente para ela, na escala
-- das casas da primeira vila (2). seguirEstrada: acompanha o centro da estrada de terra que já existe;
-- senão abre uma rua nova (pintada no terreno) de ruaDe até o fim das fileiras.
local ESCALA = 2
local GAP = 12 -- entre casas vizinhas
local RUA = 8 -- meia largura da rua
-- pares = casas frente a frente (lado 1, lado 2), na ordem ao longo da rua.
-- A: fileiras retas paralelas à estrada que já existe (sinuosa), com folga para ela caber no meio.
-- B: rua nova, reta, saindo da estrada principal para o sul.
local VILAS = {
	A = { centro = Vector2.new(518, 52), dir = Vector2.new(0.91, 0.41).Unit, rua = 20,
		pares = { { "RuinaGrande", "RuinaMedia" }, { "RuinaPequena", "RuinaPequena" }, { "RuinaMedia", "RuinaGrande" } } },
	B = { ruaDe = Vector2.new(790, 222), dir = Vector2.new(0, 1), inicio = 20, rua = 10, pintaRua = true,
		pares = { { "RuinaMedia", "RuinaGrande" }, { "RuinaGrande", "RuinaMedia" }, { "RuinaPequena", "RuinaPequena" } } },
}

-- flora que ficava em cima das casas: devolve o que um rodada anterior tirou, depois tira de novo
local BKF = pasta(BK, "Flora")
for _, i in BKF:GetChildren() do
	local pai = W.Flora:FindFirstChild(i:GetAttribute("PastaFlora") or "")
	if pai then i.Parent = pai end
end

local SOLO = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Mud] = true }
local function pintaCaminho(a, b, w)
	local RES = 4
	local lo = Vector2.new(math.min(a.X, b.X), math.min(a.Y, b.Y)) - Vector2.new(w, w)
	local hi = Vector2.new(math.max(a.X, b.X), math.max(a.Y, b.Y)) + Vector2.new(w, w)
	local ya, yb = chao(a.X, a.Y) or 0, chao(b.X, b.Y) or 0
	local region = Region3.new(Vector3.new(lo.X, math.min(ya, yb) - 16, lo.Y), Vector3.new(hi.X, math.max(ya, yb) + 8, hi.Y)):ExpandToGrid(RES)
	local mats, occ = W.Terrain:ReadVoxels(region, RES)
	local o = region.CFrame.Position - region.Size / 2
	local ab = b - a
	for ix = 1, mats.Size.X do
		for iz = 1, mats.Size.Z do
			local p = Vector2.new(o.X + (ix - 0.5) * RES, o.Z + (iz - 0.5) * RES)
			local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			local dist = (p - (a + ab * t)).Magnitude
			if dist <= w / 2 + math.noise(p.X / 9, p.Y / 9) * 2 then
				for iy = mats.Size.Y, 1, -1 do
					if mats[ix][iy][iz] ~= Enum.Material.Air then
						for k = iy, math.max(1, iy - 2), -1 do
							if SOLO[mats[ix][k][iz]] then mats[ix][k][iz] = Enum.Material.Ground end
						end
						break
					end
				end
			end
		end
	end
	W.Terrain:WriteVoxels(region, RES, mats, occ)
end

local rpM = RaycastParams.new()
rpM.FilterType = Enum.RaycastFilterType.Include
rpM.FilterDescendantsInstances = { W.Terrain }
local function ehTerra(x, z)
	local r = W:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rpM)
	return r and r.Material == Enum.Material.Ground
end
-- centro da estrada perto de p, procurando na perpendicular n
local function centroEstrada(p, n)
	local soma, cnt = 0, 0
	for t = -40, 40, 2 do
		local q = p + n * t
		if ehTerra(q.X, q.Y) then soma += t cnt += 1 end
	end
	return cnt > 0 and p + n * (soma / cnt) or p
end

local areas = {}
local n = 0
for nomeVila, v in VILAS do
	local u = v.dir
	local nrm = Vector2.new(-u.Y, u.X)
	local RUAv = v.rua or RUA
	-- largura de cada vaga = a maior casa do par
	local vagas, total = {}, 0
	for _, par in v.pares do
		local w = math.max(info(VM[par[1]]).sz.X, info(VM[par[2]]).sz.X) * ESCALA
		table.insert(vagas, w)
		total += w
	end
	total += GAP * (#vagas - 1)
	local origem = v.ruaDe or (v.centro - u * (total / 2))
	local s = v.ruaDe and v.inicio or 0
	for ip, par in v.pares do
		local sc = s + vagas[ip] / 2
		s += vagas[ip] + GAP
		local base = origem + u * sc
		for lado, tipo in par do
			local inf = info(VM[tipo])
			local larg, prof = inf.sz.X * ESCALA, inf.sz.Z * ESCALA
			local nn = nrm * ((lado == 1) and -1 or 1) -- da rua para a casa
			local c2 = base + nn * (RUAv + 4 + prof / 2)
			local m = VM[tipo]:Clone()
			m.Name = string.format("%s_%s_%d%d", tipo, nomeVila, ip, lado)
			m:ScaleTo(ESCALA * m:GetScale())
			local hs = {}
			for _, o in { { 0, 0 }, { 0.3, 0.3 }, { -0.3, 0.3 }, { 0.3, -0.3 }, { -0.3, -0.3 } } do
				local q = c2 + u * (o[1] * larg) + nn * (o[2] * prof)
				local h = chao(q.X, q.Y)
				if h then table.insert(hs, h) end
			end
			table.sort(hs)
			local y = (hs[#hs] or 0) + 0.9
			local f = -nn -- frente para a rua
			local yaw = math.atan2(f.X, f.Y)
			if inf.frenteZ < 0 then yaw += math.pi end
			local cfAtual = m:GetBoundingBox()
			local alvoCF = CFrame.new(c2.X, y - inf.nivel * ESCALA, c2.Y) * CFrame.Angles(0, yaw, 0) * (cfAtual - cfAtual.Position)
			m:PivotTo(alvoCF * cfAtual:ToObjectSpace(m:GetPivot()))
			m.Parent = alvo
			n += 1
			table.insert(areas, { c = c2, u = u, n = nn, a = larg / 2 + 6, b = prof / 2 + 6 })
			pintaCaminho(c2 - nn * (prof / 2 - 2), base, 7) -- trilha da frente até a rua
		end
	end
	if v.pintaRua then
		pintaCaminho(origem - u * 6, origem + u * (s + 6), RUAv * 2)
	end
end
-- tira árvores, plantas, pedras (e o tronco de colisão) que ficaram em cima das casas
local function dentro(p)
	local q = Vector2.new(p.X, p.Z)
	for _, a in areas do
		local d = q - a.c
		if math.abs(d:Dot(a.u)) < a.a and math.abs(d:Dot(a.n)) < a.b then return true end
	end
	return false
end
local nFlora = 0
for _, pastaNome in { "Arvores", "Plantas", "Pedras", "Colisao" } do
	local pf = W.Flora:FindFirstChild(pastaNome)
	if pf then
		for _, i in pf:GetChildren() do
			local ok, pos = pcall(function() return i:IsA("Model") and i:GetPivot().Position or i.Position end)
			if ok and dentro(pos) then
				i:SetAttribute("PastaFlora", pastaNome)
				i.Parent = BKF
				nFlora += 1
			end
		end
	end
end
print(string.format("vilas_ruina: %d casas, %d blocos de colisao antigos e %d itens de flora no backup", n, nCol, nFlora))