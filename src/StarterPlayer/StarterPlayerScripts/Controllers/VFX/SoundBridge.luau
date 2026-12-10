--!strict
-- SoundBridge — traduz as chamadas de som do SpellVFX copiado do Mage Legends
-- (Play/Cast/Impact/ExpectImpact) para o SoundFX deste jogo. Os elementos chegam com os nomes
-- em inglês usados pelos efeitos (Fire, Ice, ...): ver SpellConfig.VfxElement.

local SoundFX = require(script.Parent.Parent.SoundFX)

local SoundBridge = {}

local CAST = {
	Fire = "CastFire", Ice = "CastIce", Lightning = "CastLightning", Wind = "CastWind", Nature = "CastWind",
	Arcane = "CastArcane", Star = "CastStar", Void = "CastVoid", Holy = "CastStar",
}
local IMPACT = {
	Fire = "ImpactFire", Ice = "ImpactIce", Lightning = "ImpactLightning", Wind = "ImpactWind", Nature = "ImpactNature",
	Arcane = "ImpactArcane", Star = "ImpactStar", Void = "ImpactVoid", Holy = "ImpactStar",
}
local CAST_LAYER = { Fire = "CastFire2", Ice = "CastIce2", Lightning = "CastLightning2" }
local IMPACT_LAYER = { Fire = "ImpactFire2", Lightning = "ImpactLightning2" }
-- nomes do Mage Legends que aqui têm outro nome
local RENAME = { BossSlam = "Slam" }

type PlayOpts = { Position: Vector3?, Parent: Instance?, Volume: number?, Range: number?, MinDistance: number? }

function SoundBridge.Play(name: string, opts: PlayOpts?)
	local where: any = if opts then (opts.Parent or opts.Position) else nil
	SoundFX.play(RENAME[name] or name, where, {
		volume = opts and opts.Volume,
		range = opts and opts.Range or 260,
		minDistance = opts and opts.MinDistance or 22,
	})
end

function SoundBridge.Cast(spell: any, from: Vector3)
	if spell.Visual == "WandBolt" then
		SoundBridge.Play("WandBolt", { Position = from, Range = 140 })
		return
	end
	local element = spell.Element or ""
	SoundBridge.Play(CAST[element] or "CastArcane", { Position = from, MinDistance = 30 })
	if CAST_LAYER[element] then
		SoundBridge.Play(CAST_LAYER[element], { Position = from, MinDistance = 30 })
	end
	if element == "Lightning" then
		SoundBridge.Play("ImpactThunder", { Position = from, Volume = 0.6 })
	end
end

local lastImpact = { At = -math.huge, Pos = Vector3.zero }

function SoundBridge.Impact(pos: Vector3, intensity: number, element: string?)
	lastImpact.At = os.clock()
	lastImpact.Pos = pos
	local e = element or ""
	SoundBridge.Play(IMPACT[e] or "ImpactArcane", { Position = pos, Volume = math.clamp(0.9 + intensity * 0.15, 0.9, 1.5), Range = 260 + intensity * 60, MinDistance = 30 })
	if IMPACT_LAYER[e] then
		SoundBridge.Play(IMPACT_LAYER[e], { Position = pos, MinDistance = 30 })
	end
	if intensity >= 2 then
		SoundBridge.Play("Boom", { Position = pos, Volume = math.clamp(intensity * 0.35, 0.6, 1.4), Range = 340 })
	end
end

-- Garante um som de explosão nos efeitos especiais que não chamam Impact
function SoundBridge.ExpectImpact(pos: Vector3, delay: number, element: string?, intensity: number?)
	local scheduled = os.clock()
	task.delay(math.max(0, delay) + 0.2, function()
		if lastImpact.At > scheduled and (lastImpact.Pos - pos).Magnitude < 40 then
			return
		end
		SoundBridge.Impact(pos, intensity or 1, element)
	end)
end

return SoundBridge
