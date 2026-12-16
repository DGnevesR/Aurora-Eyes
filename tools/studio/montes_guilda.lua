--[[
montes_guilda.lua — refaz a região dos Montes da Guilda (referência do usuário: montanha limpa, casa +
torre de vigia no topo esquerdo, mini lago cercado, cachoeira sob uma ponte de trem quebrada, rio com
pedras e uma ponte de madeira na trilha de baixo). Rodar na barra de comandos do Studio (modo Edit) e
salvar o place. É idempotente: apaga e refaz workspace.MontesGuilda.

Seções (cada uma numa função, para ajustar à parte):
  topo()          PostoMontanhaRocha (casa com alicerce + torre de vigia direto na rocha, blender/posto_montanha_rocha.py)
  ponteQuebrada() a Ponte_03 de pedra cortada no meio, trilhos por cima, trilhos tortos e entulho na quebra
  lago()          cerca de madeira em volta do mini lago (pula a saída da cachoeira)
  rio()           pedras na base da cachoeira e nas corredeiras, ponte de madeira e trilha com cerca e postes

A malha antiga do posto (casa, torre de palafitas, casinhas e paliçada da encosta) fica guardada em
ServerStorage.Backup_MontesGuilda; a ponte original inteira também (Ponte_03_*).
]]

local SS = game:GetService("ServerStorage")
local GeometryService = game:GetService("GeometryService")

local ROOT = workspace:FindFirstChild("MontesGuilda")
if ROOT then
	ROOT:Destroy()
end
ROOT = Instance.new("Folder")
ROOT.Name = "MontesGuilda"
ROOT.Parent = workspace

local BK = SS:FindFirstChild("Backup_MontesGuilda") or Instance.new("Folder")
BK.Name = "Backup_MontesGuilda"
BK.Parent = SS

local TP = RaycastParams.new()
TP.FilterType = Enum.RaycastFilterType.Include
TP.FilterDescendantsInstances = { workspace.Terrain }
TP.IgnoreWater = true
local WP = RaycastParams.new()
WP.FilterType = Enum.RaycastFilterType.Include
WP.FilterDescendantsInstances = { workspace.Terrain }
WP.IgnoreWater = false

local function chao(x: number, z: number): number
	local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1000, 0), TP)
	return r and r.Position.Y or 0
end
local function agua(x: number, z: number): boolean
	local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1000, 0), WP)
	return r ~= nil and r.Material == Enum.Material.Water
end

local WOOD = Color3.fromRGB(122, 84, 52)
local WOOD_DARK = Color3.fromRGB(92, 62, 40)
local ROOF_RED = Color3.fromRGB(170, 70, 52)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: string?): BasePart
	local p: BasePart
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	elseif shape == "CornerWedge" then
		p = Instance.new("CornerWedgePart")
	elseif shape == "Cyl" then
		local q = Instance.new("Part")
		q.Shape = Enum.PartType.Cylinder
		p = q
	else
		p = Instance.new("Part")
	end
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- viga entre dois pontos
local function viga(parent: Instance, name: string, a: Vector3, b: Vector3, w: number, color: Color3)
	local d = b - a
	return part(parent, name, Vector3.new(w, w, d.Magnitude), CFrame.lookAt((a + b) / 2, b), color, Enum.Material.Wood)
end

local function modelo(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or ROOT
	return m
end

local function clone(tplPath: { string }, scale: number, cf: CFrame, parent: Instance, name: string?): Model?
	local node: Instance? = SS
	for _, n in tplPath do
		node = node and node:FindFirstChild(n)
	end
	if not node then
		return nil
	end
	local m = (node :: Instance):Clone() :: Model
	if name then
		m.Name = name
	end
	m:ScaleTo(m:GetScale() * scale)
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

-- põe o pé do modelo no chão (y) em cf
local function assenta(m: Model, x: number, y: number, z: number, yaw: number)
	local cf, size = m:GetBoundingBox()
	local pivot = m:GetPivot()
	local baixo = cf.Position.Y - size.Y / 2
	local dy = pivot.Position.Y - baixo
	m:PivotTo(CFrame.new(x, y + dy, z) * CFrame.Angles(0, yaw, 0))
end

---------------------------------------------------------------------------
-- TOPO: casa + torre de vigia (lado esquerdo do pico, nada se estende para a direita)
---------------------------------------------------------------------------
local TOPO = {
	-- PostoMontanhaRocha (blender/posto_montanha_rocha.py): casa com alicerce de pedra + torre de vigia
	-- em sapatas, assentadas direto na rocha do pico (sem terraço e sem mexer no formato da montanha)
	modelo = "PostoMontanhaRocha",
	centro = Vector2.new(-690, -522), -- o pico mais plano fica em x -705..-675, z -555..-490
	piso = 388, -- y do piso da casa (o alicerce desce 12 studs × escala para dentro da rocha)
	escala = 1.55,
	yaw = math.rad(90), -- porta para o leste (lago/ponte), torre para o norte
	fundo = 12, -- quanto o alicerce desce abaixo do piso no Blender
}

local function topo()
	local grupo = modelo("Topo")
	local s = TOPO.escala
	local m = clone({ "VilaModelos", TOPO.modelo }, s, CFrame.new(), grupo, "PostoMontanha")
	if not m then
		error("ServerStorage.VilaModelos." .. TOPO.modelo .. " não encontrado")
	end
	assenta(m, TOPO.centro.X, TOPO.piso - TOPO.fundo * s, TOPO.centro.Y, TOPO.yaw)
	local base = CFrame.new(TOPO.centro.X, TOPO.piso, TOPO.centro.Y) * CFrame.Angles(0, TOPO.yaw, 0)
	-- telhado vermelho (a textura de telhas é tingida pelo SurfaceAppearance)
	local tel = m:FindFirstChild(TOPO.modelo .. "__Telhado") :: MeshPart?
	if tel and tel.TextureID ~= "" and not tel:FindFirstChildOfClass("SurfaceAppearance") then
		local sa = Instance.new("SurfaceAppearance")
		sa.ColorMap = tel.TextureID
		sa.Color = Color3.fromRGB(255, 120, 95)
		sa.Parent = tel
	end
	-- bandeira azul na cumeeira, na ponta leste da casa
	local mastro = (base * CFrame.new(0, 21.5 * s, 2 * s)).Position
	viga(grupo, "MastroBandeira", mastro, mastro + Vector3.new(0, 14, 0), 0.5, WOOD_DARK)
	part(grupo, "Bandeira", Vector3.new(0.2, 4.5, 7), CFrame.new(mastro + Vector3.new(0, 11.5, 0)) * CFrame.Angles(0, TOPO.yaw, 0) * CFrame.new(0, 0, 3.6), Color3.fromRGB(40, 70, 170), Enum.Material.Fabric)
end
---------------------------------------------------------------------------
-- PONTE DE TREM QUEBRADA: sai da encosta (oeste) e termina quebrada no meio do 3º arco
---------------------------------------------------------------------------
local PONTE = {
	inicio = Vector3.new(-545, 0, -490), -- ponta encostada na montanha (y é ignorado)
	fim = Vector3.new(-545 + 100 * math.cos(math.rad(15)), 0, -490 + 100 * math.sin(math.rad(15))), -- direção: um pouco para o sul, por cima da cachoeira até o rio
	deck = 116, -- y de baixo do tabuleiro
	largura = 20,
	arcos = { 12, 36, 60, 84, 108, 132, 156, 180 }, -- centro de cada arco (studs ao longo da ponte)
	raio = 9,
	mola = 96, -- y onde o arco começa a curvar
	quebra = 178, -- onde a ponte acaba: no meio do 8º arco, já por cima do rio
	pedra = Color3.fromRGB(150, 146, 138),
	pedraVelha = Color3.fromRGB(112, 122, 104),
}

-- caixa de colisão/peça velha da ponte original que fica dentro deste raio sai (vai para o backup)
local function tiraPonteVelha()
	local pasta = workspace.IlhaCeleste:FindFirstChild("Ilha_Pontes")
	for _, n in { "Ponte_03_Pedra__Pedra", "Ponte_03_Pedra__PedraVelha", "Ponte_03_Pedra__Terra", "Ponte_03_Pedra__Luz" } do
		local p = pasta and pasta:FindFirstChild(n)
		if p then
			p.Parent = BK
		end
	end
	local bkCol = BK:FindFirstChild("Colisao") or Instance.new("Folder")
	bkCol.Name = "Colisao"
	bkCol.Parent = BK
	local col = workspace.IlhaCeleste:FindFirstChild("Colisao")
	if not col then
		return
	end
	for _, p in col:GetDescendants() do
		if p:IsA("BasePart") then
			local x, y, z = p.Position.X, p.Position.Y, p.Position.Z
			local naPonte = x > -560 and x < -300 and z > -510 and z < -455 and y > 25
			local noTopo = x > -800 and x < -560 and z > -660 and z < -380 and y > 130 -- posto, paliçada, lanternas
			if naPonte or noTopo then
				p.Parent = bkCol
			end
		end
	end
end

local function ponteQuebrada()
	tiraPonteVelha()
	local m = modelo("PonteTremQuebrada")
	local dir = (PONTE.fim - PONTE.inicio).Unit
	local frame = CFrame.fromMatrix(PONTE.inicio, dir, Vector3.yAxis) -- X = ao longo da ponte, Z = lado
	local function W(s: number, y: number, z: number): CFrame
		return frame * CFrame.new(s, y, z)
	end
	local L = PONTE.quebra
	local half = PONTE.largura / 2
	-- chão mais baixo embaixo da ponte (para os pilares descerem até ele)
	local fundo = math.huge
	for s = -8, L + 12, 4 do
		local p = W(s, 0, 0).Position
		fundo = math.min(fundo, chao(p.X, p.Z))
	end
	local yb = fundo - 8
	-- parede inteira (pilares + tímpanos) e depois tira os arcos e a ponta quebrada
	local h = PONTE.deck - yb
	local parede = part(m, "Arcos", Vector3.new(L + 8, h, PONTE.largura), W((L - 8) / 2, yb + h / 2, 0), PONTE.pedra, Enum.Material.Cobblestone)
	local cortes = {}
	local function corte(size: Vector3, cf: CFrame, cil: boolean?)
		local c = Instance.new("Part")
		if cil then
			c.Shape = Enum.PartType.Cylinder
		end
		c.Anchored = true
		c.Size = size
		c.CFrame = cf
		table.insert(cortes, c)
	end
	for _, sx in PONTE.arcos do
		-- cilindro com eixo ao longo do Z da ponte (eixo do Cylinder é o X: gira 90° em Y)
		corte(Vector3.new(PONTE.largura + 6, PONTE.raio * 2, PONTE.raio * 2), W(sx, PONTE.mola, 0) * CFrame.Angles(0, math.rad(90), 0), true)
		corte(Vector3.new(PONTE.raio * 2, PONTE.mola - yb + 20, PONTE.largura + 6), W(sx, (PONTE.mola + yb - 20) / 2, 0))
	end
	-- ponta quebrada: dentes irregulares
	local rng = Random.new(31)
	corte(Vector3.new(30, h + 40, PONTE.largura + 10), W(L + 13, yb + h / 2, 0))
	for k = 1, 7 do
		local y = PONTE.deck - rng:NextNumber(1, 26)
		corte(Vector3.new(rng:NextNumber(5, 9), rng:NextNumber(6, 14), PONTE.largura + 10), W(L - rng:NextNumber(0, 5), y, 0) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.9, 0.9)))
	end
	local ok, res = pcall(function()
		return GeometryService:SubtractAsync(parede, cortes, {
			CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition,
			RenderFidelity = Enum.RenderFidelity.Precise,
			SplitApart = false,
		})
	end)
	for _, c in cortes do
		c:Destroy()
	end
	if ok and res and res[1] then
		local np = res[1] :: BasePart
		np.Name = "Arcos"
		np.Anchored = true
		np.Color = PONTE.pedra
		np.Material = Enum.Material.Cobblestone
		;(np :: any).UsePartColor = true
		np.Parent = m
		parede:Destroy()
	else
		warn("ponte: CSG falhou", res)
	end
	-- faixa de pedra mais velha na base dos pilares
	for i, s in { -4, 24, 48, 72, 96, 120, 144, 168 } do
		local p = W(s, 0, 0).Position
		local g = chao(p.X, p.Z)
		part(m, "BasePilar" .. i, Vector3.new(8, 10, PONTE.largura + 3), W(s, g + 1, 0), PONTE.pedraVelha, Enum.Material.Cobblestone)
	end
	-- tabuleiro, parapeitos e lastro
	local fimDeck = L - 3
	part(m, "Tabuleiro", Vector3.new(fimDeck + 8, 2.5, PONTE.largura + 1), W((fimDeck - 8) / 2, PONTE.deck + 1.25, 0), PONTE.pedra, Enum.Material.Cobblestone)
	for _, lado in { -1, 1 } do
		local fimP = fimDeck - (lado > 0 and 6 or 2)
		part(m, "Parapeito", Vector3.new(fimP + 8, 2.6, 1.4), W((fimP - 8) / 2, PONTE.deck + 3.8, lado * (half - 0.2)), PONTE.pedraVelha, Enum.Material.Cobblestone)
	end
	part(m, "Lastro", Vector3.new(fimDeck + 6, 0.6, 9), W((fimDeck - 8) / 2 + 1, PONTE.deck + 2.8, 0), Color3.fromRGB(110, 100, 90), Enum.Material.Pebble)
	-- dormentes e trilhos
	local yTopo = PONTE.deck + 3.1
	for s = -6, fimDeck - 1, 2.6 do
		part(m, "Dormente", Vector3.new(1.3, 0.6, 8.5), W(s, yTopo + 0.3, 0) * CFrame.Angles(0, rng:NextNumber(-0.03, 0.03), 0), WOOD_DARK, Enum.Material.Wood)
	end
	local FERRO = Color3.fromRGB(78, 72, 68)
	for i, lado in { -1, 1 } do
		local z = lado * 2.6
		local reto = fimDeck - 1
		part(m, "Trilho", Vector3.new(reto + 6, 0.7, 0.5), W((reto - 6) / 2, yTopo + 0.95, z), FERRO, Enum.Material.Metal)
		-- trilho torto pendurado na quebra
		local pos = W(reto, yTopo + 0.95, z)
		local ang = { -0.25, -0.55, -0.95, -1.3 }
		local yaw = (i == 1) and 0.18 or -0.12
		for k, a in ang do
			local seg = 4.2
			local cf = pos * CFrame.Angles(0, yaw * k, 0) * CFrame.Angles(0, 0, a)
			local mid = cf * CFrame.new(seg / 2, 0, 0)
			part(m, "TrilhoTorto", Vector3.new(seg, 0.7, 0.5), mid, FERRO, Enum.Material.Metal)
			pos = CFrame.new((cf * CFrame.new(seg, 0, 0)).Position) * frame.Rotation
		end
	end
	-- dormentes soltos pendurados
	for k = 1, 3 do
		part(m, "DormenteSolto", Vector3.new(1.3, 0.6, 8.5), W(fimDeck + 1.5 + k * 1.6, yTopo - k * 2.2, rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.4, 0.4), -0.6 - k * 0.25), WOOD_DARK, Enum.Material.Wood)
	end
	-- entulho embaixo da quebra
	local ent = modelo("Entulho", m)
	for k = 1, 16 do
		local s = L + rng:NextNumber(-6, 14)
		local z = rng:NextNumber(-half - 4, half + 4)
		local p = W(s, 0, z).Position
		local g = chao(p.X, p.Z)
		local sz = rng:NextNumber(2, 6)
		part(ent, "Bloco", Vector3.new(sz * rng:NextNumber(0.8, 1.6), sz * rng:NextNumber(0.6, 1), sz), CFrame.new(p.X, g + sz * 0.3, p.Z) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6.28), rng:NextNumber(-0.6, 0.6)), (k % 3 == 0) and PONTE.pedraVelha or PONTE.pedra, Enum.Material.Cobblestone)
	end
	for k = 1, 2 do
		local s = L + 6 + k * 3
		local p = W(s, 0, (k == 1) and -5 or 6).Position
		local g = chao(p.X, p.Z)
		part(ent, "TrilhoCaido", Vector3.new(14, 0.7, 0.5), CFrame.new(p.X, g + 0.8, p.Z) * CFrame.Angles(0.1, rng:NextNumber(0, 6.28), 0.25), FERRO, Enum.Material.Metal)
	end
end

---------------------------------------------------------------------------
-- MINI LAGO: cerca de madeira em volta da margem (pula a saída da cachoeira e as encostas)
---------------------------------------------------------------------------
local LAGO = {
	busca = { x0 = -640, x1 = -420, z0 = -700, z1 = -500 }, -- onde procurar a água do lago
	nivel = 117, -- y da água
	afastamento = 4, -- studs além da margem
	passo = 11.5, -- comprimento de cada lance de cerca (o modelo Cerca tem 12)
}

local function poeCerca(parent: Instance, a: Vector3, b: Vector3): Model?
	local d = b - a
	local L = Vector3.new(d.X, 0, d.Z).Magnitude
	if L < 2 then
		return nil
	end
	local mid = (a + b) / 2
	local yaw = math.atan2(-d.Z, d.X)
	local c = clone({ "VilaModelos", "Cerca" }, L / 12, CFrame.new(), parent, "Cerca")
	if c then
		assenta(c, mid.X, math.min(a.Y, b.Y) - 0.4, mid.Z, yaw)
	end
	return c
end

local function lago()
	local g = modelo("MiniLago")
	-- centro da água
	local sx, sz, n = 0, 0, 0
	local B = LAGO.busca
	for x = B.x0, B.x1, 8 do
		for z = B.z0, B.z1, 8 do
			if agua(x, z) then
				sx += x
				sz += z
				n += 1
			end
		end
	end
	if n == 0 then
		error("lago não encontrado")
	end
	local c = Vector2.new(sx / n, sz / n)
	-- margem: anda do centro para fora até sair da água
	local pts: { Vector3? } = {}
	for k = 0, 89 do
		local a = k / 90 * math.pi * 2
		local dir = Vector2.new(math.cos(a), math.sin(a))
		local r = 4
		while r < 160 and agua(c.X + dir.X * r, c.Y + dir.Y * r) do
			r += 2
		end
		local p = c + dir * (r + LAGO.afastamento)
		local y = chao(p.X, p.Y)
		-- só na margem plana (nem encosta subindo, nem a queda da cachoeira)
		if r < 158 and math.abs(y - LAGO.nivel) < 5 then
			pts[k + 1] = Vector3.new(p.X, y, p.Y)
		else
			pts[k + 1] = nil
		end
	end
	-- junta os pontos seguidos em lances de ~passo studs
	local ultimo: Vector3? = nil
	local postes = 0
	for k = 1, 91 do
		local p = pts[(k - 1) % 90 + 1]
		if not p then
			ultimo = nil
		elseif not ultimo then
			ultimo = p
		elseif (p - ultimo).Magnitude >= LAGO.passo or k == 91 then
			if (p - ultimo).Magnitude < LAGO.passo * 1.8 then
				poeCerca(g, ultimo, p)
				postes += 1
			end
			ultimo = p
		end
	end
	g:SetAttribute("Lances", postes)
end

---------------------------------------------------------------------------
-- RIO: pedras na base da cachoeira e nas corredeiras, trilha de terra com cerca, postes e ponte de madeira
---------------------------------------------------------------------------
local RIO = {
	pedrasCentro = { Vector2.new(-405, -450), Vector2.new(-385, -425), Vector2.new(-362, -402), Vector2.new(-345, -380), Vector2.new(-336, -355) },
	ponte = { a = Vector3.new(-372, 0, -326), b = Vector3.new(-290, 0, -330) }, -- ponte de madeira (oeste → leste)
	trilha = { Vector2.new(-470, -300), Vector2.new(-420, -318), Vector2.new(-372, -326) }, -- chega na ponte pelo oeste
	trilhaLeste = { Vector2.new(-290, -330), Vector2.new(-250, -318), Vector2.new(-205, -300) },
	larguraTrilha = 9,
}

local function pedra(parent: Instance, kind: string, x: number, z: number, tam: number, rng: Random)
	local m = clone({ "FloraModelos", "Pedras", kind }, 1, CFrame.new(), parent, kind)
	if not m then
		return
	end
	local _, size = m:GetBoundingBox()
	local k = tam / math.max(size.X, size.Z, 0.1)
	m:ScaleTo(m:GetScale() * k)
	assenta(m, x, chao(x, z) - tam * 0.18, z, rng:NextNumber(0, math.pi * 2))
end

-- pinta terra no Terrain ao longo de a→b (sem peças: borda suave, igual aos caminhos da ilha)
local SOLO = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Mud] = true }
local function pintaCaminho(a: Vector2, b: Vector2, w: number)
	local RES = 4
	local lo = Vector2.new(math.min(a.X, b.X), math.min(a.Y, b.Y)) - Vector2.new(w, w)
	local hi = Vector2.new(math.max(a.X, b.X), math.max(a.Y, b.Y)) + Vector2.new(w, w)
	local ya, yb = chao(a.X, a.Y), chao(b.X, b.Y)
	local region = Region3.new(Vector3.new(lo.X, math.min(ya, yb) - 16, lo.Y), Vector3.new(hi.X, math.max(ya, yb) + 8, hi.Y)):ExpandToGrid(RES)
	local mats, occ = workspace.Terrain:ReadVoxels(region, RES)
	local o = region.CFrame.Position - region.Size / 2
	local ab = b - a
	for ix = 1, mats.Size.X do
		for iz = 1, mats.Size.Z do
			local p = Vector2.new(o.X + (ix - 0.5) * RES, o.Z + (iz - 0.5) * RES)
			local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			local dist = (p - (a + ab * t)).Magnitude
			local borda = w / 2 + math.noise(p.X / 9, p.Y / 9) * 2 -- borda irregular
			if dist <= borda then
				for iy = mats.Size.Y, 1, -1 do -- só a camada de cima
					if mats[ix][iy][iz] ~= Enum.Material.Air then
						for k = iy, math.max(1, iy - 2), -1 do
							if SOLO[mats[ix][k][iz]] then
								mats[ix][k][iz] = Enum.Material.Ground
							end
						end
						break
					end
				end
			end
		end
	end
	workspace.Terrain:WriteVoxels(region, RES, mats, occ)
end

local function trilha(parent: Instance, pts: { Vector2 }, w: number, rng: Random)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local L = (b - a).Magnitude
		pintaCaminho(a, b, w)
		-- cerca de um lado e postes de lanterna do outro
		local d = (b - a).Unit
		local nrm = Vector2.new(-d.Y, d.X)
		local lado = (i % 2 == 0) and 1 or -1
		local fa = a + nrm * (w / 2 + 2) * lado
		local fb = b + nrm * (w / 2 + 2) * lado
		local nseg = math.max(1, math.floor(L / 11.5))
		for s = 0, nseg - 1 do
			local p0, p1 = fa:Lerp(fb, s / nseg), fa:Lerp(fb, (s + 1) / nseg)
			poeCerca(parent, Vector3.new(p0.X, chao(p0.X, p0.Y), p0.Y), Vector3.new(p1.X, chao(p1.X, p1.Y), p1.Y))
		end
		local lp = (a + b) / 2 - nrm * (w / 2 + 2.5) * lado
		local poste = clone({ "VilaModelos", "PosteTocha" }, 1.25, CFrame.new(), parent, "Poste")
		if poste then
			assenta(poste, lp.X, chao(lp.X, lp.Y) - 0.3, lp.Y, math.atan2(-d.Y, d.X))
		end
	end
end

local function ponteMadeira(parent: Instance, a: Vector3, b: Vector3)
	local m = modelo("PonteMadeira", parent)
	local ya, yb = chao(a.X, a.Z), chao(b.X, b.Z)
	local A = Vector3.new(a.X, ya + 0.6, a.Z)
	local Bp = Vector3.new(b.X, yb + 0.6, b.Z)
	local d = Bp - A
	local L = Vector3.new(d.X, 0, d.Z).Magnitude
	local frame = CFrame.lookAt(A, A + Vector3.new(d.X, 0, d.Z)) -- -Z ao longo da ponte
	local arco = 5 -- sobe no meio
	local n = math.floor(L / 1.6)
	local yaw = 0
	for i = 0, n do
		local t = i / n
		local y = A.Y + (Bp.Y - A.Y) * t + math.sin(t * math.pi) * arco
		local p = frame * CFrame.new(0, 0, -L * t)
		local pos = Vector3.new(p.Position.X, y, p.Position.Z)
		local inclin = math.cos(t * math.pi) * arco * math.pi / L
		part(m, "Tabua", Vector3.new(9, 0.5, 1.5), CFrame.new(pos) * frame.Rotation * CFrame.Angles(inclin, 0, 0) * CFrame.Angles(0, 0, (i % 3 - 1) * 0.02), (i % 4 == 0) and WOOD_DARK or WOOD, Enum.Material.WoodPlanks)
		yaw += 0
	end
	-- vigas de baixo, corrimão e pilares na água
	for _, lado in { -1, 1 } do
		local ult: Vector3? = nil
		for k = 0, 6 do
			local t = k / 6
			local y = A.Y + (Bp.Y - A.Y) * t + math.sin(t * math.pi) * arco
			local p = (frame * CFrame.new(lado * 4.6, 0, -L * t)).Position
			local base = Vector3.new(p.X, y, p.Z)
			viga(m, "Pilarete", base - Vector3.new(0, 0.4, 0), base + Vector3.new(0, 4, 0), 0.7, WOOD_DARK)
			if k > 0 and k < 6 then
				viga(m, "Pilar", base - Vector3.new(0, 0.5, 0), Vector3.new(base.X, chao(base.X, base.Z) - 3, base.Z), 1.2, WOOD_DARK)
			end
			if ult then
				viga(m, "Corrimao", (ult :: Vector3) + Vector3.new(0, 3.6, 0), base + Vector3.new(0, 3.6, 0), 0.5, WOOD)
				viga(m, "Viga", (ult :: Vector3) - Vector3.new(0, 0.6, 0), base - Vector3.new(0, 0.6, 0), 0.9, WOOD_DARK)
			end
			ult = base
		end
	end
	return m
end

local function rio()
	local g = modelo("Rio")
	local rng = Random.new(808)
	local pedras = modelo("PedrasDoRio", g)
	for i, c in RIO.pedrasCentro do
		local qt = (i == 1) and 16 or 9
		for k = 1, qt do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(4, (i == 1) and 26 or 18)
			local x, z = c.X + math.cos(a) * r, c.Y + math.sin(a) * r
			pedra(pedras, "Rochedo", x, z, rng:NextNumber(7, (i == 1) and 18 or 13), rng)
		end
	end
	ponteMadeira(g, RIO.ponte.a, RIO.ponte.b)
	local tr = modelo("Trilha", g)
	trilha(tr, RIO.trilha, RIO.larguraTrilha, rng)
	trilha(tr, RIO.trilhaLeste, RIO.larguraTrilha, rng)
end

---------------------------------------------------------------------------
-- execução
---------------------------------------------------------------------------
local SECOES = { "topo", "ponteQuebrada", "rio" } -- "lago" (cerca em volta do mini lago) desligado a pedido
local log = {}
for _, nome in SECOES do
	local f = ({ topo = topo, ponteQuebrada = ponteQuebrada, lago = lago, rio = rio })[nome]
	if f then
		local ok, err = pcall(f)
		table.insert(log, nome .. ": " .. (ok and "ok" or tostring(err)))
	end
end
return table.concat(log, " | ")
