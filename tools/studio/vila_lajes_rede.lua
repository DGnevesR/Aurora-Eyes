-- Rede de caminhos da vila em lajes de pedra (Edit, Studio). Idempotente (apaga CaminhoLajesVila e refaz).
-- 1) desenha as 9 ruas do layout_vila.json por inteiro (REDE, colada no topo pelo script de carga);
-- 2) para cada porta sem rua a menos de 7 studs, acha por A* (desviando das construções) o caminho até a rua mais próxima;
-- 3) pavimenta tudo: faixa de terra + lajes densas (Lajes.fbx) + pedrinhas + tufos de grama na borda.
local W = workspace
local SS = game:GetService("ServerStorage")
local tpl = SS.VilaModelos:FindFirstChild("Lajes2")
local grama = SS.FloraModelos.Arvores.Grama
local Cam = W.Caminhos
for _, n in { "CaminhoLajes", "CaminhoLajesVila" } do local o = W:FindFirstChild(n) if o then o:Destroy() end end
for _, c in Cam:GetChildren() do c:Destroy() end
local F = Instance.new("Folder") F.Name = "CaminhoLajesVila" F.Parent = W

local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = { W.Terrain }
local function ground(x, z) local r = W:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp) if r then return r.Position, r.Normal end end

-- desfaz a lama que uma versão anterior pintou
for x = -1480, -1000, 120 do for z = -420, 160, 120 do
  local rg = Region3.new(Vector3.new(x, -50, z), Vector3.new(x + 120, 120, z + 120)):ExpandToGrid(4)
  W.Terrain:ReplaceMaterial(rg, 4, Enum.Material.Mud, Enum.Material.Grass)
end end

local lajes, pedras = {}, {}
for _, p in tpl:GetChildren() do if p.Name:find("^Laje") then table.insert(lajes, p) elseif p.Name:find("^Pedrinha") then table.insert(pedras, p) end end
local R = Random.new(33)

--REDE--

-- construções reais (caixa orientada) ---------------------------------------------------------------
local OBS = {}
for _, n in { "Igreja", "Biblioteca", "Guilda", "Ferreiro", "CasaGrande", "CasaMedia", "CasaPequena", "CasaPequena2", "CasaPequena3", "Horta", "TorreDoMago", "Masmorra" } do
  local m = W:FindFirstChild(n)
  if m and m:IsA("Model") then local cf, sz = m:GetBoundingBox() OBS[n] = { cf = cf, sz = sz } end
end
local function dentro(n, x, z, margem)
  local o = OBS[n] local p = o.cf:PointToObjectSpace(Vector3.new(x, o.cf.Y, z))
  return math.abs(p.X) < o.sz.X / 2 + margem and math.abs(p.Z) < o.sz.Z / 2 + margem
end
local function emConstrucao(x, z, margem, ignora)
  for n in OBS do if n ~= ignora and dentro(n, x, z, margem) then return n end end
end

-- curvas ------------------------------------------------------------------------------------------
local function cr(ps)
  local out = {}
  for i = 1, #ps - 1 do
    local p0, p1, p2, p3 = ps[math.max(1, i - 1)], ps[i], ps[i + 1], ps[math.min(#ps, i + 2)]
    local n = math.max(2, math.floor((p2 - p1).Magnitude / 2))
    for j = 0, n - 1 do local u = j / n out[#out + 1] = 0.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * (u * u) + (3 * p1 - p0 - 3 * p2 + p3) * (u * u * u)) end
  end
  out[#out + 1] = ps[#ps]
  return out
end
local function resample(path, step)
  local out, run, nextAt = { path[1] }, 0, step
  for i = 2, #path do
    local seg = (path[i] - path[i - 1]).Magnitude
    while run + seg >= nextAt do out[#out + 1] = path[i - 1]:Lerp(path[i], (nextAt - run) / seg) nextAt += step end
    run += seg
  end
  out[#out + 1] = path[#path]
  return out
end
local function curva(pts, step)
  local v = {} for _, p in pts do v[#v + 1] = Vector3.new(p[1], 0, p[2]) end
  return resample(cr(v), step)
end

-- a rede existente, em amostras -------------------------------------------------------------------
local log = {}
local ruas = {} -- { w, amostras }
local amostras = {}
-- grama clara (LeafyGrass) em volta das ruas vira Grass comum: sem halo
local function limpaHalo(w, a)
  for i = 1, #a, 4 do
    local p, h = a[i], w / 2 + 12
    local rg = Region3.new(Vector3.new(p.X - h, -50, p.Z - h), Vector3.new(p.X + h, 120, p.Z + h)):ExpandToGrid(4)
    W.Terrain:ReplaceMaterial(rg, 4, Enum.Material.LeafyGrass, Enum.Material.Grass)
  end
end
local pisoDe
-- a rua acaba no primeiro ponto em que encosta (a ~4 studs) no piso de uma construção: não corre rente à borda dela
local function cortaNoPiso(a)
  for i = math.max(3, #a - 14), #a do -- só o trecho final (~34 studs)
    for ang = 0, 315, 45 do
      local x, z = a[i].X + math.cos(math.rad(ang)) * 4.5, a[i].Z + math.sin(math.rad(ang)) * 4.5
      if pisoDe(x, z) then
        local out = {} for k = 1, i do out[k] = a[k] end
        return out
      end
    end
  end
  return a
end
local function registra(w, pts, corta)
  local a = curva(pts, 2.4)
  if corta then a = cortaNoPiso(a) end
  ruas[#ruas + 1] = { w = w, a = a }
  limpaHalo(w, a)
  for _, p in a do amostras[#amostras + 1] = p end
end
-- cada rua termina na construção: se o fim está longe da caixa real da construção mais próxima, prolonga até o "avental" dela
local function distCaixa(n, x, z)
  local o = OBS[n] local p = o.cf:PointToObjectSpace(Vector3.new(x, o.cf.Y, z))
  return math.sqrt(math.max(math.abs(p.X) - o.sz.X / 2, 0) ^ 2 + math.max(math.abs(p.Z) - o.sz.Z / 2, 0) ^ 2)
end
local rpB = RaycastParams.new() rpB.FilterType = Enum.RaycastFilterType.Include
local filtroB = {} for n in OBS do filtroB[#filtroB + 1] = W[n] end
rpB.FilterDescendantsInstances = filtroB
-- piso da própria construção (varanda/avental/degraus) à altura do chão em (x,z)? devolve o ponto de contato
pisoDe = function(x, z)
  local g = ground(x, z) if not g then return nil end
  local r = W:Raycast(Vector3.new(x, g.Y + 2.5, z), Vector3.new(0, -6, 0), rpB)
  if r and r.Position.Y > g.Y - 1.5 then return r end
end
local function estende(pts, nome)
  local n = #pts
  local last, prev = pts[n], pts[n - 1]
  local t = Vector3.new(last[1] - prev[1], 0, last[2] - prev[2]).Unit
  if pisoDe(last[1], last[2]) then table.insert(log, nome .. ": ja chega no piso da construcao") return end
  -- procura o piso mais PERTO num leque de ±70° em volta da direção da rua (a rua entra de frente no avental, nunca de raspão)
  local melhor, md = nil, 1e9
  for ang = -70, 70, 10 do
    local c, s = math.cos(math.rad(ang)), math.sin(math.rad(ang))
    local d = Vector3.new(t.X * c - t.Z * s, 0, t.X * s + t.Z * c)
    for passo = 1, 70 do
      if passo >= md then break end
      if pisoDe(last[1] + d.X * passo, last[2] + d.Z * passo) then
        local custo = passo + math.abs(ang) * 0.15
        if custo < md then md, melhor = custo, { d = d, passo = passo } end
        break
      end
    end
  end
  if melhor then
    local fim = math.max(melhor.passo - 1, 1)
    pts[n + 1] = { last[1] + t.X * math.min(fim, 6) * 0.5, last[2] + t.Z * math.min(fim, 6) * 0.5 }
    pts[n + 2] = { last[1] + melhor.d.X * fim, last[2] + melhor.d.Z * fim }
    table.insert(log, string.format("%s: prolongada %d studs ate o piso da construcao", nome, fim))
    return
  end  table.insert(log, nome .. ": nao achou piso em 70 studs na direcao do fim")
end
-- a rua 7 do layout (11 de largura, rumo a (-1092,-170)) não leva a nenhuma construção: fica de fora
for i, r in REDE do if i ~= 7 then estende(r.pts, "rua" .. i) registra(r.w, r.pts, true) end end
local function maisPerto(x, z)
  local bd, bp = 1e9, nil
  for _, p in amostras do local d = math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2) if d < bd then bd, bp = d, p end end
  return bd, bp
end

-- A* numa grade de 4 studs ---------------------------------------------------------------------------
local X0, Z0, CS, NX, NZ = -1460, -420, 4, 120, 150
local function cel(x, z) return math.floor((x - X0) / CS), math.floor((z - Z0) / CS) end
local function centro(i, j) return Vector3.new(X0 + (i + 0.5) * CS, 0, Z0 + (j + 0.5) * CS) end
local function aEstrela(sx, sz, ignora)
  local alvo = {}
  for _, p in amostras do local i, j = cel(p.X, p.Z) alvo[i * 1000 + j] = true end
  local si, sj = cel(sx, sz)
  local dist, prev, heap = { [si * 1000 + sj] = 0 }, {}, { { 0, si, sj } }
  local function push(it)
    heap[#heap + 1] = it local k = #heap
    while k > 1 and heap[k][1] < heap[k // 2][1] do heap[k], heap[k // 2] = heap[k // 2], heap[k] k = k // 2 end
  end
  local function pop()
    local top = heap[1] local last = table.remove(heap)
    if #heap > 0 then
      heap[1] = last local k = 1
      while true do
        local l, r, m = k * 2, k * 2 + 1, k
        if l <= #heap and heap[l][1] < heap[m][1] then m = l end
        if r <= #heap and heap[r][1] < heap[m][1] then m = r end
        if m == k then break end
        heap[k], heap[m] = heap[m], heap[k] k = m
      end
    end
    return top
  end
  local n = 0
  while #heap > 0 and n < 40000 do
    n += 1
    local it = pop() local c, i, j = it[1], it[2], it[3]
    local key = i * 1000 + j
    if c > (dist[key] or 1e9) then continue end
    if alvo[key] and (i ~= si or j ~= sj) and c > 4 then
      local path = {}
      local k = key
      while k do local ci, cj = k // 1000, k % 1000 path[#path + 1] = centro(ci, cj) k = prev[k] end
      return path
    end
    for di = -1, 1 do for dj = -1, 1 do
      if di ~= 0 or dj ~= 0 then
        local ni, nj = i + di, j + dj
        if ni >= 0 and nj >= 0 and ni < NX and nj < NZ then
          local c2 = centro(ni, nj)
          local livre = not emConstrucao(c2.X, c2.Z, 6, ignora)
          local gp = livre and ground(c2.X, c2.Z)
          if gp then
            local pen = 0
            if gp.Y < 1 then pen = 20 end
            local nc = c + ((di ~= 0 and dj ~= 0) and 1.41 or 1) + pen
            local nk = ni * 1000 + nj
            if nc < (dist[nk] or 1e9) then dist[nk] = nc prev[nk] = key push({ nc, ni, nj }) end
          end
        end
      end
    end end
  end
end

-- portas ------------------------------------------------------------------------------------------------
local PORTAS = {} -- só as casinhas precisam de ramal: a frente delas (-Z local, virada para a praça) fica a ~3 studs da cerca
for _, n in { "CasaPequena", "CasaPequena2", "CasaPequena3" } do
  local o = OBS[n]
  local d = o.cf:PointToWorldSpace(Vector3.new(-4, 0, -o.sz.Z / 2 - 4))
  PORTAS[n] = { d.X, d.Z }
end
for nome, p in PORTAS do
  local d, alvo = maisPerto(p[1], p[2])
  if d > 7 then
    local rota = aEstrela(p[1], p[2], nome)
    if rota and #rota > 2 then
      local _, fim = maisPerto(rota[1].X, rota[1].Z)
      local pts = { { p[1], p[2] } }
      for k = #rota - 1, 2, -1 do if k % 2 == 0 then end end
      local seq = {} for k = #rota, 1, -1 do seq[#seq + 1] = rota[k] end -- da porta (fim da lista = início) até a rua
      local lista = { { p[1], p[2] } }
      for k = 1, #seq, 2 do lista[#lista + 1] = { seq[k].X, seq[k].Z } end
      lista[#lista + 1] = { fim.X, fim.Z }
      registra(9, lista)
      table.insert(log, string.format("%s: porta a %.0f studs da rua -> ligada (%d pontos)", nome, d, #lista))
    else
      table.insert(log, nome .. ": sem rota")
    end
  else
    table.insert(log, string.format("%s: ja na rua (%.0f)", nome, d))
  end
end

-- pavimentação -----------------------------------------------------------------------------------------
local S = 3.1
local nL, nP, nG, nB = 0, 0, 0, 0
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function place(tp, x, z, yaw, sc, sink)
  local pos, nrm = ground(x, z) if not pos then return end
  local p = tp:Clone()
  p.Size = tp.Size * Vector3.new(sc, sc * 0.8, sc)
  p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
  p.Color = Color3.fromRGB(R:NextInteger(205, 240), R:NextInteger(200, 235), R:NextInteger(192, 228))
  local up = (nrm * 0.85 + Vector3.yAxis * 0.15).Unit
  local r0 = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
  local right = (r0 - up * r0:Dot(up)).Unit
  p.CFrame = CFrame.fromMatrix(pos + up * (p.Size.Y / 2 - sink), right, up, right:Cross(up))
  p.Parent = F
  return p
end
local function tufo(x, z)
  local pos = ground(x, z) if not pos then return end
  local g = grama:Clone()
  for _, d in g:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false end end
  g:ScaleTo(g:GetScale() * R:NextNumber(0.28, 0.5))
  g:PivotTo(CFrame.new(pos) * CFrame.Angles(0, R:NextNumber(0, 6.28), 0))
  local b, s = g:GetBoundingBox()
  g:PivotTo(g:GetPivot() + Vector3.new(0, pos.Y - 0.1 - (b.Y - s.Y / 2), 0))
  g.Parent = F
  nG += 1
end
local function bloqueado(x, z) return pisoDe(x, z) ~= nil end -- só o piso real da construção (varanda/avental) bloqueia: a caixa dela é grande demais

for _, r in ruas do
  local a, w = r.a, r.w
  local cols = math.max(3, math.floor(w / 2.0 + 0.5))
  local cw = w / cols
  for i = 1, #a do
    local c = a[i]
    local t = flat(a[math.min(#a, i + 1)] - a[math.max(1, i - 1)])
    if t.Magnitude < 0.01 then continue end
    t = t.Unit
    local nrm = Vector3.new(-t.Z, 0, t.X)
    local base = math.atan2(-t.Z, t.X)
    for j = 1, cols do
      local borda = (j == 1 or j == cols)
      local off = (j - (cols + 1) / 2) * cw + R:NextNumber(-0.25, 0.25)
      local p = c + nrm * off + t * R:NextNumber(-0.3, 0.3)
      if not bloqueado(p.X, p.Z) then
        if not (borda and R:NextNumber() < 0.1) then
          local tp = lajes[R:NextInteger(1, #lajes)]
          local sc = S * R:NextNumber(borda and 0.7 or 0.9, borda and 0.95 or 1.1)
          local yaw = base + R:NextNumber(-0.4, 0.4) + (R:NextNumber() < 0.15 and math.pi / 2 or 0)
          if place(tp, p.X, p.Z, yaw, sc, R:NextNumber(0.05, 0.14)) then nL += 1 end
        end
        if R:NextNumber() < 0.35 then
          local q = p + nrm * R:NextNumber(-1.6, 1.6) + t * R:NextNumber(-1.6, 1.6)
          if place(pedras[R:NextInteger(1, #pedras)], q.X, q.Z, R:NextNumber(0, 6.28), S * R:NextNumber(0.8, 1.1), 0.05) then nP += 1 end
        end
        if borda and R:NextNumber() < 0.12 then
          local side = (j == 1) and -1 or 1
          tufo(p.X + nrm.X * side * (cw / 2 + R:NextNumber(0.3, 1.4)), p.Z + nrm.Z * side * (cw / 2 + R:NextNumber(0.3, 1.4)))
        end
      end
    end
  end
end
table.insert(log, string.format("ruas=%d bases=%d lajes=%d pedrinhas=%d tufos=%d", #ruas, nB, nL, nP, nG))
return table.concat(log, "\n")
