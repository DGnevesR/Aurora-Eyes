-- vila_conexoes.lua — (16/12/2026) liga as estradas que ficavam soltas (praça→CasaGrande, rua do sul, elos entre as casas pequenas)
-- e cerca o terreno das 3 casas pequenas com o modelo Cerca (ServerStorage.VilaModelos). Roda no Studio (Edit) via MCP ou barra de comandos.
-- Pode rodar de novo: apaga o que ele mesmo criou (atributo Extra) antes de refazer.
local W = workspace
local SS = game:GetService("ServerStorage")
local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = { W.Terrain }
local function gyAny(x, z) local r = W:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp) return r and r.Position.Y or 0 end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local B = { Igreja = {-42,46,-56,44}, Biblioteca = {-80,68,-56,48}, Guilda = {-72,68,-50,40}, Ferreiro = {-34,32,-30,40}, CasaGrande = {-60,64,-38,38}, CasaMedia = {-48,44,-34,30}, CasaPequena = {-32,32,-34,24}, CasaPequena2 = {-32,32,-34,24}, CasaPequena3 = {-32,32,-34,24}, Horta = {-35,35,-42,32}, Praca = {-35,35,-35,35} }
local function who(x, z, shrink)
  for n, b in B do
    local cf = W[n]:GetPivot()
    local l = CFrame.new(cf.X, 0, cf.Z) * (cf - cf.Position)
    local p = l:PointToObjectSpace(Vector3.new(x, 0, z))
    local s = shrink or 0
    if p.X > b[1] + s and p.X < b[2] - s and p.Z > b[3] + s and p.Z < b[4] - s then return n end
  end
  return nil
end
local Cam = W.Caminhos
for _, c in Cam:GetChildren() do if c:GetAttribute("Extra") then c:Destroy() end end
local Ad = W.VilaAdornos
for _, c in Ad:GetChildren() do if c:GetAttribute("Extra") then c:Destroy() end end
local tex local cp = W.Praca:FindFirstChild("Praca__Calcamento")
if cp then local sa = cp:FindFirstChildOfClass("SurfaceAppearance") tex = (cp.TextureID ~= "" and cp.TextureID) or (sa and sa.ColorMap) end
local function seg(a, b, w)
  local dir = flat(b - a) if dir.Magnitude < 0.1 then return end dir = dir.Unit local sd = Vector3.new(-dir.Z, 0, dir.X)
  local function h(p) local y = -1e9 for _, k in { -0.5, 0, 0.5 } do y = math.max(y, gyAny(p.X + sd.X * w * k, p.Z + sd.Z * w * k)) end return y end
  local A = Vector3.new(a.X, h(a) + 0.2, a.Z) local Bp = Vector3.new(b.X, h(b) + 0.2, b.Z)
  local pt = Instance.new("Part") pt.Name = "Calcamento" pt:SetAttribute("Extra", true)
  pt.Anchored = true pt.CanCollide = false pt.CanQuery = false pt.CanTouch = false pt.CastShadow = false
  pt.Material = Enum.Material.Cobblestone pt.Color = Color3.fromRGB(146, 142, 134)
  pt.Size = Vector3.new(w, 1, (Bp - A).Magnitude + 1.4) pt.CFrame = CFrame.lookAt((A + Bp) / 2, Bp) * CFrame.new(0, -0.5, 0) pt.Parent = Cam
  if tex then pt.Material = Enum.Material.SmoothPlastic local t = Instance.new("Texture") t.Texture = tex t.Face = Enum.NormalId.Top t.StudsPerTileU = 14 t.StudsPerTileV = 14 t.Color3 = Color3.fromRGB(196, 192, 184) t.Parent = pt end
  local mm = (A + Bp) / 2
  local rg = Region3.new(Vector3.new(mm.X - w * 0.6, mm.Y - 6, mm.Z - w * 0.6), Vector3.new(mm.X + w * 0.6, mm.Y + 4, mm.Z + w * 0.6)):ExpandToGrid(4)
  for _, gm in { Enum.Material.Grass, Enum.Material.LeafyGrass } do W.Terrain:ReplaceMaterial(rg, 4, gm, Enum.Material.Ground) end
end
local function cr(ps)
  local out = {}
  for i = 1, #ps - 1 do
    local p0 = ps[math.max(1, i - 1)] local p1 = ps[i] local p2 = ps[i + 1] local p3 = ps[math.min(#ps, i + 2)]
    local n = math.max(2, math.floor((p2 - p1).Magnitude / 3))
    for j = 0, n - 1 do local u = j / n out[#out + 1] = 0.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * (u * u) + (3 * p1 - p0 - 3 * p2 + p3) * (u * u * u)) end
  end
  out[#out + 1] = ps[#ps]
  return out
end
local log = {}
local function road(nome, w, pts, ignoreSolid)
  local v = {} for _, p in pts do table.insert(v, Vector3.new(p[1], 0, p[2])) end
  local path = cr(v)
  local blocked = {}
  for _, p in path do local n = who(p.X, p.Z, 4) if n and not ignoreSolid then table.insert(blocked, string.format("(%.0f,%.0f)%s", p.X, p.Z, n)) end end
  if #blocked > 0 then table.insert(log, nome .. " BLOQUEADA: " .. table.concat(blocked, " ", 1, math.min(#blocked, 4))) return end
  for i = 1, #path - 1 do seg(path[i], path[i + 1], w) end
  table.insert(log, nome .. " ok " .. #path)
end
road("K1 praca->CasaGrande", 9, { {-1292,-103}, {-1318,-112}, {-1342,-102}, {-1352,-82}, {-1355,-63} })
road("K2 CasaMedia->rua sul", 10, { {-1270,-73}, {-1243,-64}, {-1241,-20}, {-1241,40}, {-1253,80} })
road("K3 rua oeste->rua sul", 10, { {-1340,-3}, {-1290,-2}, {-1243,-6} })
road("K4a elo CP1-CP2", 11, { {-1292,61}, {-1276,71} }, true)
road("K4b elo CP2", 11, { {-1262,77}, {-1253,80} }, true)
-- cercados das casas pequenas
local T = SS.VilaModelos.Cerca
local bc, bs = T:GetBoundingBox()
local L = math.max(bs.X, bs.Z)
table.insert(log, string.format("Cerca bbox %.1f x %.1f x %.1f L=%.1f", bs.X, bs.Y, bs.Z, L))
local col = { Pedra=1, Cantaria=1, Madeira=1, Tabuas=1, Telhado=1, Terra=1, Calcamento=1, Reboco=1, Celeiro=1 }
local function put(cf)
  local c = T:Clone()
  for _, p in c:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true local k = p.Name:match("__(.+)$") or "" if k:sub(1, 3) == "FX_" then p.Transparency = 1 p.CanCollide = false p.CanQuery = false p.CanTouch = false elseif col[k] then p.CanCollide = true else p.CanCollide = false end end end
  c:PivotTo(cf)
  local b2, s2 = c:GetBoundingBox()
  c:PivotTo(cf + Vector3.new(0, gyAny(cf.X, cf.Z) - 0.3 - (b2.Y - s2.Y / 2), 0))
  c:SetAttribute("Extra", true)
  c.Name = "CercaCasa"
  c.Parent = Ad
end
local FX0, FX1, FZ0, FZ1, GATE = -40, 40, -29, 30, 9
local count = 0
for _, nome in { "CasaPequena", "CasaPequena2", "CasaPequena3" } do
  local pivot = W[nome]:GetPivot()
  local base = CFrame.new(pivot.X, 0, pivot.Z) * (pivot - pivot.Position)
  local function edge(x0, z0, x1, z1, yawAdd, gate)
    local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
    local n = math.max(1, math.floor(len / L + 0.5))
    for i = 0, n - 1 do
      local u = (i + 0.5) / n
      local x, z = x0 + (x1 - x0) * u, z0 + (z1 - z0) * u
      if not (gate and math.abs(x) < GATE) then
        put(base * CFrame.new(x, 0, z) * CFrame.Angles(0, yawAdd, 0))
        count += 1
      end
    end
  end
  edge(FX0, FZ0, FX1, FZ0, 0, true)
  edge(FX0, FZ1, FX1, FZ1, 0, false)
  edge(FX0, FZ0, FX0, FZ1, math.pi / 2, false)
  edge(FX1, FZ0, FX1, FZ1, math.pi / 2, false)
end
table.insert(log, "pecas de cerca: " .. count)
return table.concat(log, "\n")
