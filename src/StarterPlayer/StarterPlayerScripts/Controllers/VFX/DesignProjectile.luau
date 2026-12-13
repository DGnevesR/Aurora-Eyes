-- DesignProjectile — projétil em camadas do design novo das magias (2026-12-13, noite).
-- Núcleo branco (ou escuro) + casca colorida + halo (borda mais clara que o centro), cabeça de malha,
-- fitas em hélice, túnel de anéis atrás e anéis que ficam no caminho (vídeo 3), órbitas de giroscópio,
-- treliça e riscos de tinta (vídeo 6), sulco de luz no chão. Mesmo tempo de viagem do servidor.

local RunService = game:GetService("RunService")

local D = require(script.Parent.DesignCore)
local K = D.K
local MeshLibrary = K.MeshLibrary
local fxPart, light = K.fxPart, K.light
local TEX_SPARKLE, TEX_FIRE = K.TEX_SPARKLE, K.TEX_FIRE
local ease = D.ease

--[[ Projétil em camadas. opts:
	head = nome da malha da cabeça (ex.: "IceSpear") ou nil (só esfera)
	headScale, headColor, headMat, headSpin (graus/s em Z)
	size = raio do núcleo; color, color2
	helix = true (fitas em hélice atrás), tunnel = true (anéis que ficam no caminho)
	orbits = número de órbitas de giroscópio em volta
	lattice = true (esfera de treliça girando), ink = true (riscos pretos)
	sparkle = partículas soltas no caminho; fire = labaredas no caminho
	groove = cor do sulco no chão (nil = sem); arc = altura da curva (barragem)
	onStep(pos, dir, t) e onArrive(pos, dir) ]]
function D.projectile(spell, from: Vector3, to: Vector3, opts)
	local color = opts.color or spell.Color
	local color2 = opts.color2 or spell.Color2 or D.WHITE
	local size = opts.size or 1
	local dist = (to - from).Magnitude
	local duration = D.impactTime(spell, from, to)
	local dir = if dist > 0.1 then (to - from).Unit else Vector3.new(0, 0, -1)
	local parts = {}

	local core = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Position = from, Color = opts.coreColor or D.WHITE, Material = if opts.coreColor then Enum.Material.SmoothPlastic else Enum.Material.Neon })
	local shell = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * size * 1.9, Position = from, Color = color, Transparency = 0.45 })
	local halo = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * size * 2.8, Position = from, Color = color2, Transparency = 0.82 })
	table.insert(parts, core)
	table.insert(parts, shell)
	table.insert(parts, halo)
	K.addTrail(shell, color, size * 1.4, 0.25)
	light(core, color, size * 10, 3, 2)
	if opts.sparkle ~= false then
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX_SPARKLE
		e.Color = ColorSequence.new(D.WHITE, color)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0, 1)
		e.Lifetime = NumberRange.new(0.25, 0.5)
		e.Speed = NumberRange.new(1, 4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = 60
		e.Parent = core
	end
	if opts.fire then
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX_FIRE
		e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, D.WHITE), ColorSequenceKeypoint.new(0.35, color), ColorSequenceKeypoint.new(1, color:Lerp(D.BLACK, 0.7)) })
		e.LightEmission = 0.7
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 1.6), NumberSequenceKeypoint.new(1, size * 0.3) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.25, 0.45)
		e.Speed = NumberRange.new(0.5, 2)
		e.RotSpeed = NumberRange.new(-180, 180)
		e.Rotation = NumberRange.new(0, 360)
		e.Rate = 70
		e.Parent = shell
	end

	local head: BasePart? = nil
	if opts.head then
		head = D.mesh(opts.head, CFrame.lookAt(from, to) * (opts.headRot or CFrame.identity), opts.headScale or size * 3, opts.headColor or color, opts.headMat or Enum.Material.Neon, opts.headTr or 0)
		if head then
			table.insert(parts, head)
		end
	end
	local helix: BasePart? = nil
	if opts.helix ~= false then
		helix = D.mesh("Helix", CFrame.lookAt(from, to), Vector3.new(size * 3, size * 3, size * 9), color2, Enum.Material.Neon, 0.15)
		if helix then
			table.insert(parts, helix)
		end
	end
	local tunnel: BasePart? = nil
	if opts.tunnel ~= false then
		tunnel = D.mesh("TunnelRings", CFrame.lookAt(from, to), Vector3.new(size * 2.4, size * 2.4, size * 7), color, Enum.Material.Neon, 0.35)
		if tunnel then
			table.insert(parts, tunnel)
		end
	end
	local orbits = {}
	for i = 1, (opts.orbits or 0) do
		local o = D.mesh("Orbit", CFrame.new(from), size * 2.2, if i % 2 == 0 then D.WHITE else color2, Enum.Material.Neon, 0.05)
		if o then
			table.insert(orbits, o)
			table.insert(parts, o)
		end
	end
	local lattice = if opts.lattice then D.mesh("Lattice", CFrame.new(from), size * 1.5, color2, Enum.Material.Neon, 0.3) else nil
	if lattice then
		table.insert(parts, lattice)
	end
	local ink = if opts.ink then D.mesh("InkStreaks", CFrame.new(from), size * 1.6, D.BLACK, Enum.Material.SmoothPlastic, 0) else nil
	if ink then
		table.insert(parts, ink)
	end

	local t0 = os.clock()
	local lastRing = 0
	local lastGroove = from
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local a = math.clamp(t / duration, 0, 1)
		local pos = from:Lerp(to, ease(a))
		if opts.arc then
			pos += Vector3.new(0, math.sin(a * math.pi) * opts.arc, 0) + (opts.side or Vector3.zero) * math.sin(a * math.pi)
		end
		if opts.wobble then
			pos += Vector3.new(math.sin(t * 17), math.cos(t * 13), 0) * opts.wobble
		end
		local look = CFrame.lookAt(pos, pos + dir)
		core.Position = pos
		shell.Position = pos
		halo.Position = pos
		halo.Size = Vector3.one * size * (2.6 + math.sin(t * 30) * 0.35)
		if head then
			head.CFrame = MeshLibrary.VFXCFrame(head, look * CFrame.Angles(0, 0, math.rad((opts.headSpin or 0) * t)) * (opts.headRot or CFrame.identity))
		end
		if helix then
			helix.CFrame = MeshLibrary.VFXCFrame(helix, look * CFrame.Angles(0, 0, t * 14))
		end
		if tunnel then
			tunnel.CFrame = MeshLibrary.VFXCFrame(tunnel, look * CFrame.Angles(0, 0, -t * 6))
		end
		for i, o in orbits do
			local r = CFrame.Angles(math.rad(i * 60 + t * 200), math.rad(i * 45 + t * 260), math.rad(t * 90))
			o.CFrame = MeshLibrary.VFXCFrame(o, CFrame.new(pos) * r)
		end
		if lattice then
			lattice.CFrame = MeshLibrary.VFXCFrame(lattice, CFrame.new(pos) * CFrame.Angles(t * 2, t * 3, 0))
		end
		if ink then
			ink.CFrame = MeshLibrary.VFXCFrame(ink, CFrame.new(pos) * CFrame.Angles(-t * 3, t * 4, 0))
		end
		-- anéis que ficam no caminho (túnel/vórtice do vídeo 3)
		if opts.rings ~= false and t - lastRing > 0.05 and (pos - from).Magnitude > 7 then
			lastRing = t
			local rc = look * CFrame.Angles(math.rad(90), 0, 0)
			D.burstMesh("Ring", rc, Vector3.new(size * 0.9, 1, size * 0.9), Vector3.new(size * 2.3, 1, size * 2.3), if math.random() < 0.5 then color else color2, Enum.Material.Neon, 0.3, 0.22, 0, 0.18)
		end
		if opts.groove and (pos - lastGroove).Magnitude > 6 then
			D.groove(lastGroove, pos, opts.groove, size * 0.8, 1.6)
			lastGroove = pos
		end
		if opts.onStep then
			opts.onStep(pos, dir, t)
		end
		if a >= 1 then
			conn:Disconnect()
			for _, p in parts do
				p:Destroy()
			end
			if opts.onArrive then
				task.spawn(opts.onArrive, to, dir)
			end
		end
	end)
end

return D
