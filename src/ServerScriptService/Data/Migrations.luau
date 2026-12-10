--!strict
-- Migrations — leva um save antigo até a versão atual do esquema.
-- Para mudar o esquema: suba GameConfig.Data.SchemaVersion e adicione aqui a função
-- [versãoAntiga] = function(data) ... end que transforma vN em vN+1.
-- Campos novos simples não precisam de migração: o Reconcile() do ProfileStore preenche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)

local steps: { [number]: (data: any) -> () } = {
	-- [1] = function(data) -- v1 → v2
	--     data.NovoCampo = data.CampoAntigo; data.CampoAntigo = nil
	-- end,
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
