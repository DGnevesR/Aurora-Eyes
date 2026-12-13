--!strict
-- Migrations — leva um save antigo até a versão atual do esquema.
-- Para mudar o esquema: suba GameConfig.Data.SchemaVersion e adicione aqui a função
-- [versãoAntiga] = function(data) ... end que transforma vN em vN+1.
-- Campos novos simples não precisam de migração: o Reconcile() do ProfileStore preenche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)

local steps: { [number]: (data: any) -> () } = {
	-- v1 → v2: hotbar de combate passa de 4 para GameConfig.Hotbar.Combat slots (os novos vazios)
	[1] = function(data)
		local bar = data.Hotbar
		if type(bar) == "table" and type(bar.Combat) == "table" then
			for i = #bar.Combat + 1, GameConfig.Hotbar.Combat do
				bar.Combat[i] = ""
			end
		end
	end,
}

local Migrations = {}

-- Retorna false se o save vem de uma versão MAIS NOVA que este servidor (não mexer nele)
function Migrations.run(data: any): boolean
	local current = GameConfig.Data.SchemaVersion
	local version = if type(data.SchemaVersion) == "number" then data.SchemaVersion else 1
	if version > current then
		return false
	end
	while version < current do
		local step = steps[version]
		if step then
			step(data)
		end
		version += 1
	end
	data.SchemaVersion = current
	return true
end

return Migrations
