-- VfxTextures — texturas de partícula próprias do Mage Legends (geradas por tools/make_particles.py e
-- tools/make_flipbooks.py, enviadas ao Roblox). Brancas com alfa: a cor vem do ParticleEmitter.Color.
--
-- As "Flip" são flipbooks 4x4 (16 quadros animados): fogo, explosão, fumaça, arco elétrico, redemoinho.
-- VfxTextures.Apply(emitter, nome) coloca a textura e configura a animação do flipbook.
-- Qualquer emitter cuja Texture seja uma Flip pode ser corrigido depois com VfxTextures.Fix(emitter).

local VfxTextures = {}

local IDS = {
	Glow = "rbxassetid://88759712358279",
	Spark = "rbxassetid://85985991032074",
	Streak = "rbxassetid://132152179307282",
	Flame = "rbxassetid://103090137079127",
	Smoke = "rbxassetid://123523828568772",
	IceShard = "rbxassetid://103805928804323",
	Lightning = "rbxassetid://81076505292533",
	Leaf = "rbxassetid://102459982255548",
	Star = "rbxassetid://121441029884059",
	Rune = "rbxassetid://106491058114891",
	VoidWisp = "rbxassetid://105218976547060",
	HolyRays = "rbxassetid://131164399528179",
	ShockRing = "rbxassetid://101128655062904",
	FireFlip = "rbxassetid://105269620975212",
	ExplodeFlip = "rbxassetid://84869475224337",
	SmokeFlip = "rbxassetid://116711744848410",
	ArcFlip = "rbxassetid://137747411672712",
	SwirlFlip = "rbxassetid://75493428653611",
}
VfxTextures.Ids = IDS

-- Como cada flipbook anima: Loop (fogo, raio, redemoinho) ou OneShot (explosão e fumaça
-- tocam uma vez ao longo da vida da partícula)
local FLIP: { [string]: { Mode: Enum.ParticleFlipbookMode, Fps: number? } } = {
	[IDS.FireFlip] = { Mode = Enum.ParticleFlipbookMode.Loop, Fps = 24 },
	[IDS.ArcFlip] = { Mode = Enum.ParticleFlipbookMode.Random, Fps = 20 },
	[IDS.SwirlFlip] = { Mode = Enum.ParticleFlipbookMode.Loop, Fps = 20 },
	[IDS.ExplodeFlip] = { Mode = Enum.ParticleFlipbookMode.OneShot },
	[IDS.SmokeFlip] = { Mode = Enum.ParticleFlipbookMode.OneShot },
}

function VfxTextures.Fix(e: ParticleEmitter)
	local f = FLIP[e.Texture]
	if not f then
		return
	end
	pcall(function()
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = f.Mode
		if f.Fps then
			e.FlipbookFramerate = NumberRange.new(f.Fps * 0.8, f.Fps * 1.2)
		end
		e.FlipbookStartRandom = f.Mode ~= Enum.ParticleFlipbookMode.OneShot
	end)
end

function VfxTextures.Apply(e: ParticleEmitter, name: string)
	e.Texture = IDS[name] or IDS.Spark
	VfxTextures.Fix(e)
	return e
end

-- Textura de rastro/explosão de cada elemento
local ELEMENT = {
	Fire = "FireFlip",
	Ice = "IceShard",
	Lightning = "ArcFlip",
	Nature = "Leaf",
	Wind = "SwirlFlip",
	Arcane = "Spark",
	Star = "Star",
	Void = "VoidWisp",
	Holy = "HolyRays",
}
function VfxTextures.ForElement(element: string?): string
	return IDS[ELEMENT[element or ""] or "Spark"]
end

-- Ajusta automaticamente os flipbooks de todo emitter que aparecer dentro de `root`
function VfxTextures.Watch(root: Instance)
	root.DescendantAdded:Connect(function(d)
		if d:IsA("ParticleEmitter") then
			VfxTextures.Fix(d)
		end
	end)
end

return VfxTextures
