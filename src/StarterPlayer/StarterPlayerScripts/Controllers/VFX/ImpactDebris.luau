-- ImpactDebris — destroços e cratera no ponto de impacto (somente cliente).
-- Um raio para baixo lê o MATERIAL e a COR exata da superfície atingida (terreno ou peça);
-- os pedaços herdam essa cor/material, saem com impulso radial e caem com gravidade.
--
-- A física é simulada aqui (peças ancoradas + raycast por passo), não pela física do Roblox:
-- pedaços soltos colidiriam com o personagem (tropeços) e custam caro no celular.
-- Um único loop move todos os pedaços; limite global de pedaços ativos.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local ImpactDebris = {}
ImpactDebris.Enabled = true
ImpactDebris.MaxActive = 70 -- teto de pedaços simultâneos (todos os efeitos juntos)
ImpactDebris.SmokeTexture = "rbxasset://textures/particles/smoke_main.dds"

local GRAVITY = Vector3.new(0, -workspace.Gravity * 0.55, 0) -- um pouco "flutuante": lê melhor
local RESTITUTION = 0.32
local FRICTION = 0.55

local folder = Instance.new("Folder")
folder.Name = "ImpactDebris"
folder.Parent = workspace

-- Superfícies que não viram pedaço sólido
local REMAP: { [Enum.Material]: Enum.Material } = {
	[Enum.Material.Grass] = Enum.Material.Ground, -- torrões de terra, não "bolas de grama"
	[Enum.Material.LeafyGrass] = Enum.Material.Ground,
	[Enum.Material.Water] = Enum.Material.Glass,
	[Enum.Material.ForceField] = Enum.Material.Glass,
}
-- Cor do torrão: puxa para marrom quando a superfície era grama
local DIRT = Color3.fromRGB(96, 72, 50)

type Chunk = {
	Part: BasePart,
	Vel: Vector3,
	Spin: Vector3,
	Born: number,
	Life: number,
	Resting: boolean,
	Fading: boolean,
	Size: Vector3,
}

local chunks: { Chunk } = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false

local function refreshFilter(extra: { Instance }?)
	local list: { Instance } = { folder }
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			table.insert(list, plr.Character)
		end
	end
	local fx = workspace:FindFirstChild("SpellFX")
	if fx then
		table.insert(list, fx)
	end
	if extra then
		for _, i in extra do
			table.insert(list, i)
		end
	end
	params.FilterDescendantsInstances = list
end

export type Surface = {
	Position: Vector3,
	Normal: Vector3,
	Material: Enum.Material,
	Color: Color3,
	Distance: number,
	Instance: Instance,
}

-- Lê a superfície embaixo/na frente de `pos`. Ignora personagens, bosses (modelos com
-- Humanoid) e efeitos. Devolve nil se não houver chão por perto.
function ImpactDebris.Surface(pos: Vector3, maxDown: number?): Surface?
	local down = maxDown or 40
	local ignore: { Instance } = {}
	refreshFilter()
	for _ = 1, 4 do
		local result = workspace:Raycast(pos + Vector3.new(0, 5, 0), Vector3.new(0, -(down + 5), 0), params)
		if not result then
			return nil
		end
		local hit = result.Instance
		local model = hit:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			table.insert(ignore, model) -- boss/NPC: procura o chão embaixo dele
			refreshFilter(ignore)
		elseif hit:IsA("BasePart") and hit.Transparency >= 0.95 then
			table.insert(ignore, hit) -- hitbox/zona invisível
			refreshFilter(ignore)
		else
			local material = result.Material
			local color: Color3
			if hit:IsA("Terrain") then
				local ok, c = pcall(function()
					return (hit :: Terrain):GetMaterialColor(material)
				end)
				color = if ok then c else Color3.fromRGB(120, 110, 100)
			else
				color = (hit :: BasePart).Color
			end
			return {
				Position = result.Position,
				Normal = result.Normal,
				Material = material,
				Color = color,
				Distance = (pos - result.Position).Magnitude,
				Instance = hit,
			}
		end
	end
	return nil
end

local function chunkMaterial(surface: Surface): (Enum.Material, Color3)
	local m = REMAP[surface.Material]
	if m == Enum.Material.Ground then
		return m, surface.Color:Lerp(DIRT, 0.55)
	end
	if surface.Material == Enum.Material.Air then
		return Enum.Material.Slate, surface.Color
	end
	return m or surface.Material, surface.Color
end

local function makeChunk(material: Enum.Material, color: Color3, size: Vector3, cf: CFrame): BasePart
	-- mistura de blocos e cunhas: estilhaço lê melhor que cubo
	local p: BasePart = if math.random() < 0.45 then Instance.new("WedgePart") else Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = size.Magnitude > 1.6
	p.Material = material
	-- variação leve de tom: pedaços idênticos parecem falsos
	local v = 0.85 + math.random() * 0.25
	p.Color = Color3.new(math.clamp(color.R * v, 0, 1), math.clamp(color.G * v, 0, 1), math.clamp(color.B * v, 0, 1))
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

local function fade(c: Chunk)
	if c.Fading then
		return
	end
	c.Fading = true
	local t = 0.55 + math.random() * 0.3
	local goal = { Size = c.Size * 0.15, Transparency = 1, CFrame = c.Part.CFrame - Vector3.new(0, c.Size.Y * 0.6, 0) }
	TweenService:Create(c.Part, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal):Play()
	task.delay(t + 0.05, function()
		c.Part:Destroy()
	end)
end

-- Poeira da cor da superfície (sobe e se espalha devagar)
local function dust(pos: Vector3, color: Color3, radius: number, amount: number)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.one
	a.Position = pos + Vector3.new(0, 1, 0)
	a.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture = ImpactDebris.SmokeTexture
	e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.25), color:Lerp(Color3.new(0, 0, 0), 0.25))
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.25), NumberSequenceKeypoint.new(1, radius * 0.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(radius * 0.4, radius * 1.1)
	e.Drag = 3
	e.Acceleration = Vector3.new(0, 2, 0)
	e.SpreadAngle = Vector2.new(80, 80)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-30, 30)
	e.Rate = 0
	e.Parent = a
	e:Emit(amount)
	task.delay(2.3, function()
		a:Destroy()
	end)
end

-- Gera destroços no impacto. `radius` = área da magia; `intensity` ~0.5 (leve) a 4 (apocalíptico).
-- `surface` opcional (se já lido). Devolve a superfície usada (ou nil se o impacto foi no ar).
function ImpactDebris.Spawn(pos: Vector3, radius: number, intensity: number, surface: Surface?): Surface?
	if not ImpactDebris.Enabled then
		return nil
	end
	local s = surface or ImpactDebris.Surface(pos, radius * 0.8 + 10)
	if not s then
		return nil -- explosão no ar: sem chão, sem destroço
	end
	local material, color = chunkMaterial(s)
	local center = s.Position
	local normal = s.Normal
	local count = math.clamp(math.floor(3 + intensity * 3 + radius * 0.18), 3, 18)
	count = math.min(count, ImpactDebris.MaxActive - #chunks)

	-- Base local alinhada à superfície (funciona em parede e rampa)
	local up = normal
	local right = up:Cross(Vector3.new(0, 0, 1))
	if right.Magnitude < 0.1 then
		right = up:Cross(Vector3.new(1, 0, 0))
	end
	right = right.Unit
	local fwd = right:Cross(up).Unit

	local now = os.clock()
	local sizeBase = math.clamp(radius * 0.065, 0.4, 1.9) * (0.8 + math.min(intensity, 4) * 0.1)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + math.random() * 0.8
		local dir = (right * math.cos(a) + fwd * math.sin(a)).Unit
		local sz = sizeBase * (0.5 + math.random() * 0.9)
		local size = Vector3.new(sz * (0.8 + math.random() * 0.5), sz * (0.5 + math.random() * 0.5), sz * (0.8 + math.random() * 0.5))
		local start = center + dir * radius * 0.15 * math.random() + up * (size.Y * 0.5 + 0.2)
		local cf = CFrame.new(start) * CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
		local part = makeChunk(material, color, size, cf)
		local out = (10 + radius * 0.9) * (0.5 + math.random() * 0.7) * (0.7 + math.min(intensity, 4) * 0.15)
		local lift = (16 + radius * 0.6) * (0.6 + math.random() * 0.7) * (0.7 + math.min(intensity, 4) * 0.12)
		table.insert(chunks, {
			Part = part,
			Vel = dir * out + up * lift,
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18,
			Born = now,
			Life = 2.2 + math.random() * 1.2,
			Resting = false,
			Fading = false,
			Size = size,
		})
	end

	-- Cratera: borda de pedras enterradas que ficam um pouco mais (magias fortes)
	if intensity >= 2 and #chunks < ImpactDebris.MaxActive then
		local rim = math.clamp(math.floor(5 + intensity * 2), 6, 12)
		local rimR = math.clamp(radius * 0.45, 3, 22)
		for i = 1, rim do
			local a = (i / rim) * math.pi * 2 + math.random() * 0.3
			local dir = (right * math.cos(a) + fwd * math.sin(a)).Unit
			local sz = sizeBase * (0.9 + math.random() * 0.8)
			local size = Vector3.new(sz * 1.4, sz * (0.6 + math.random() * 0.5), sz)
			local p = center + dir * rimR * (0.85 + math.random() * 0.3)
			-- inclinada para fora, metade enterrada
			local cf = CFrame.lookAt(p, p + dir, up) * CFrame.Angles(math.rad(-25 - math.random() * 20), 0, 0)
			local part = makeChunk(material, color:Lerp(Color3.new(0, 0, 0), 0.15), size * 0.2, cf)
			TweenService:Create(part, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = size }):Play()
			table.insert(chunks, {
				Part = part,
				Vel = Vector3.zero,
				Spin = Vector3.zero,
				Born = now,
				Life = 3 + math.random(),
				Resting = true,
				Fading = false,
				Size = size,
			})
		end
	end

	dust(center, color, radius, math.clamp(math.floor(4 + intensity * 3), 4, 14))
	return s
end

local lastFilter = 0
RunService.Heartbeat:Connect(function(dt)
	if #chunks == 0 then
		return
	end
	dt = math.min(dt, 1 / 20)
	local now = os.clock()
	if now - lastFilter > 0.5 then
		lastFilter = now
		refreshFilter()
	end
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		if not c.Part.Parent then
			table.remove(chunks, i)
			continue
		end
		if now - c.Born > c.Life then
			fade(c)
			continue
		end
		if c.Resting or c.Fading then
			continue
		end
		c.Vel += GRAVITY * dt
		local pos = c.Part.Position
		local step = c.Vel * dt
		if step.Magnitude < 1e-4 then
			c.Resting = true
			continue
		end
		local hit = workspace:Raycast(pos, step + step.Unit * (c.Size.Y * 0.5), params)
		if hit then
			-- quica: reflete na normal, perde energia
			local n = hit.Normal
			local vn = n * c.Vel:Dot(n)
			local vt = c.Vel - vn
			c.Vel = vt * FRICTION - vn * RESTITUTION
			c.Spin *= 0.5
			pos = hit.Position + n * (c.Size.Y * 0.5)
			if c.Vel.Magnitude < 4 then
				c.Resting = true
				c.Vel = Vector3.zero
			end
		else
			pos += step
		end
		local rot = c.Part.CFrame.Rotation * CFrame.Angles(c.Spin.X * dt, c.Spin.Y * dt, c.Spin.Z * dt)
		c.Part.CFrame = CFrame.new(pos) * rot
	end
end)

return ImpactDebris
