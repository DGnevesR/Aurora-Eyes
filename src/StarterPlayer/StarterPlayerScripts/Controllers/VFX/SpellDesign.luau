-- SpellDesign — escolhe o design novo de cada magia pelo Id (2026-12-13, noite).
-- As receitas (DesignA: Fogo/Natureza/Vento, DesignB: Gelo/Raio/Arcano, DesignC: Estelar/Vazio/Sagrado)
-- desenham a magia inteira: soltura na mão → viagem → impacto, no estilo dos vídeos de referência.
-- Magia sem receita (ou VfxConfig.Design.Enabled = false) usa o efeito antigo do SpellVFX.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxConfig = require(ReplicatedStorage.Configs.VfxConfig)
require(script.Parent.DesignProjectile) -- acrescenta D.projectile ao DesignCore

local ALL = {}
for _, name in { "DesignA", "DesignB", "DesignC" } do
	local ok, mod = pcall(require, script.Parent:FindFirstChild(name))
	if ok and type(mod) == "table" then
		for id, fn in mod do
			ALL[id] = fn
		end
	else
		warn("[SpellDesign] " .. name .. ": " .. tostring(mod))
	end
end

local SpellDesign = {}

function SpellDesign.Has(spell): boolean
	local cfg = VfxConfig.Design
	return (cfg == nil or cfg.Enabled ~= false) and spell ~= nil and spell.Id ~= nil and ALL[spell.Id] ~= nil
end

function SpellDesign.Play(spell, from: Vector3, to: Vector3)
	local fn = ALL[spell.Id]
	if not fn then
		return
	end
	local ok, err = pcall(fn, spell, from, to)
	if not ok then
		warn("[SpellDesign] " .. tostring(spell.Id) .. ": " .. tostring(err))
	end
end

function SpellDesign.Ids(): { string }
	local t = {}
	for id in ALL do
		table.insert(t, id)
	end
	table.sort(t)
	return t
end

return SpellDesign
