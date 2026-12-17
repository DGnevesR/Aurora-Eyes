-- ruinas_spawn.lua — troca as Ruínas Ancestrais antigas (malhas da IlhaCeleste) pelo santuário de pedra
-- onde os jogadores nascem (blender/ruinas_spawn.py → assets/Vila/RuinasSpawn.fbx).
-- Rodar no Studio (Edit) com a colisão junto: o PowerShell manda
--   "local COLISAO = (function() <ruinas_spawn_colisao.lua> end)()" + este arquivo.
-- Idempotente. Molde: ServerStorage.VilaModelos.RuinasSpawn; o que sai vai para ServerStorage.Backup_RuinasSpawn.
-- Faz: assenta o santuário no centro antigo, colisão invisível (Parts), brilho do selo (SurfaceAppearance
-- emissiva + luz dourada + partículas subindo), move o SpawnLocation "Nascimento" para cima do selo,
-- tira árvores/plantas de cima, leva os pontos de altar/santuário para fora da plataforma.
local SS = game:GetService("ServerStorage")
local W = workspace
local CENTRO = Vector2.new(-380, 440)
local R_LIMPA = 84 -- raio que fica livre (plataforma 66 + entulho)

local function pasta(pai, nome)
	local f = pai:FindFirstChild(nome)
	if not f then f = Instance.new("Folder") f.Name = nome f.Parent = pai end
	return f
end
local VM = pasta(SS, "VilaModelos")
local BK = pasta(SS, "Backup_RuinasSpawn")

-- 1) molde
local imp = W:FindFirstChild("RuinasSpawn")
if imp and imp:IsA("Model") then
	local velho = VM:FindFirstChild("RuinasSpawn")
	if velho then velho:Destroy() end
	for _, p in imp:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			if p.Name:match("__FX_Spawn$") then p.Transparency = 1 end
		end
	end
	imp.Parent = VM
end
local molde = assert(VM:FindFirstChild("RuinasSpawn"), "importe assets/Vila/RuinasSpawn.fbx primeiro")

-- 2) ruínas antigas -> backup
for _, p in W.IlhaCeleste.Ilha_Ruinas:GetChildren() do
	if p.Name:match("^RuinasAncestrais__") then p.Parent = BK end
end
local nCol = 0
for _, q in W.IlhaCeleste.Colisao:GetChildren() do
	if q:IsA("BasePart") and (Vector2.new(q.Position.X, q.Position.Z) - CENTRO).Magnitude < 140 and q.Position.Y > -10 then
		q.Parent = BK
		nCol += 1
	end
end
local poiArco = W.Map:FindFirstChild("RuinasAncestrais") and W.Map.RuinasAncestrais:FindFirstChild("POIs")
if poiArco and poiArco:FindFirstChild("Arco Ancestral") then poiArco["Arco Ancestral"].Parent = BK end

-- flora de cima da plataforma (volta o que uma rodada anterior tirou, depois tira de novo)
local BKF = pasta(BK, "Flora")
for _, i in BKF:GetChildren() do
	local pai = W.Flora:FindFirstChild(i:GetAttribute("PastaFlora") or "")
	if pai then i.Parent = pai end
end
local nFlora = 0
for _, nome in { "Arvores", "Plantas", "Pedras", "Colisao" } do
	local pf = W.Flora:FindFirstChild(nome)
	if pf then
		for _, i in pf:GetChildren() do
			local ok, pos = pcall(function() return i:IsA("Model") and i:GetPivot().Position or i.Position end)
			if ok and (Vector2.new(pos.X, pos.Z) - CENTRO).Magnitude < R_LIMPA then
				i:SetAttribute("PastaFlora", nome)
				i.Parent = BKF
				nFlora += 1
			end
		end
	end
end

-- 3) assenta o santuário
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { W.Terrain }
local function chao(x, z)
	local r = W:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y or 0
end
local y0 = -math.huge
for _, rr in { 0, 20, 40, 58 } do
	for k = 0, 11 do
		local a = k * math.pi / 6
		y0 = math.max(y0, chao(CENTRO.X + math.cos(a) * rr, CENTRO.Y + math.sin(a) * rr))
	end
end
local destino = W:FindFirstChild("SantuarioNascimento")
if destino then destino:Destroy() end
local m = molde:Clone()
m.Name = "SantuarioNascimento"
local marca = m:FindFirstChild("RuinasSpawn__FX_Spawn")
local origem = Vector3.new(CENTRO.X, y0, CENTRO.Y) -- z = 0 do Blender no centro
local alvoMarca = origem + Vector3.new(0, 6.5, 0)
m:PivotTo(m:GetPivot() + (alvoMarca - marca.Position))
-- o importador do Studio deixa o FBX virado 180° em relação ao Blender: desvira em torno do centro
-- (a colisão abaixo já está no referencial do Blender)
local eixo = CFrame.new(origem)
m:PivotTo(eixo * CFrame.Angles(0, math.pi, 0) * eixo:Inverse() * m:GetPivot())

-- colisão invisível
local col = Instance.new("Folder")
col.Name = "Colisao"
col.Parent = m
for _, c in COLISAO do
	local p = Instance.new("Part")
	p.Name = "Colisao"
	p.Anchored = true
	p.Transparency = 1
	p.CastShadow = false
	p.CanTouch = false
	local pos = origem + Vector3.new(c[2], c[3], c[4])
	if c[1] == "box" then
		p.Size = Vector3.new(c[5], c[6], c[7])
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, c[8], 0)
	else
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(c[6], c[5] * 2, c[5] * 2)
		p.CFrame = CFrame.new(pos + Vector3.new(0, c[6] / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
	p.Parent = col
end

-- brilho do selo: SurfaceAppearance emissiva (a própria imagem vira máscara), luz dourada e partículas
local selo = m:FindFirstChild("RuinasSpawn__Selo")
if selo then
	local sa = selo:FindFirstChildOfClass("SurfaceAppearance")
	if sa then
		pcall(function()
			sa.EmissiveMaskContent = sa.ColorMapContent
			sa.EmissiveStrength = 1.1
			sa.EmissiveTint = Color3.fromRGB(255, 205, 110)
		end)
	end
	local fx = Instance.new("Attachment")
	fx.Name = "BrilhoSelo"
	fx.Parent = selo
	fx.WorldPosition = alvoMarca + Vector3.new(0, -0.3, 0)
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 200, 110)
	luz.Range = 22
	luz.Brightness = 0.9
	luz.Shadows = false
	luz.Parent = fx
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Fagulhas"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 170, 70))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(2.5, 4)
	pe.Rate = 14
	pe.Speed = NumberRange.new(1.5, 3)
	pe.SpreadAngle = Vector2.new(10, 10)
	pe.Shape = Enum.ParticleEmitterShape.Disc
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, 0.6, 0)
	pe.Parent = fx
	-- o disco do emissor (Shape Disc) usa o tamanho da peça-mãe: um Part invisível do tamanho do selo
	local disco = Instance.new("Part")
	disco.Name = "EmissorSelo"
	disco.Anchored = true
	disco.CanCollide = false
	disco.CanQuery = false
	disco.CanTouch = false
	disco.Transparency = 1
	disco.Size = Vector3.new(28, 0.2, 28)
	disco.CFrame = CFrame.new(alvoMarca + Vector3.new(0, -0.3, 0))
	disco.Parent = m
	pe.Parent = disco
end
m.Parent = W

-- 4) SpawnLocation em cima do selo (invisível; o piso de colisão do altar segura o jogador)
local sp = W:FindFirstChildWhichIsA("SpawnLocation", true)
if sp then
	sp.Size = Vector3.new(14, 1, 14)
	sp.CFrame = CFrame.new(alvoMarca + Vector3.new(0, -0.95, 0))
	sp.Transparency = 1
	sp.CanCollide = false
	sp.CanQuery = false
	for _, d in sp:GetDescendants() do
		if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
	end
end

-- 5) altar e santuários do jogo: para fora da plataforma, no chão, no mesmo rumo
local nSpot = 0
local ruinas = W.Map:FindFirstChild("RuinasAncestrais")
if ruinas then
	for _, s in ruinas:GetChildren() do
		if s:IsA("BasePart") and s.Name:match("^Spot_") then
			local d = Vector2.new(s.Position.X, s.Position.Z) - CENTRO
			if d.Magnitude < R_LIMPA then
				local orig = s:GetAttribute("PosOriginal")
				if orig then d = Vector2.new(orig.X, orig.Z) - CENTRO else s:SetAttribute("PosOriginal", s.Position) end
				local q = CENTRO + d.Unit * 88
				s.Position = Vector3.new(q.X, chao(q.X, q.Y), q.Y)
				nSpot += 1
			end
		end
	end
end
print(string.format("ruinas_spawn: chao %.1f, %d colisoes, %d blocos antigos, %d flora, %d spots", y0, #COLISAO, nCol, nFlora, nSpot))
