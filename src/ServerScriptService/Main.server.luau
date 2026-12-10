--!strict
-- Main (servidor) — carrega os serviços em ordem: primeiro todos os Init() (criar remotes,
-- estado), depois todos os Start() (conectar eventos, laços).

local ServerScriptService = game:GetService("ServerScriptService")
local Services = ServerScriptService.Services

local ORDER = {
	"Net",
	"DataService",
	"StatsService",
	"DamageService",
	"AltarService",
	"DummyService",
	"EquipmentService",
	"CombatService",
	"SpellService",
	"TrialService",
	"InventoryService",
	"RuneService",
	"GatherService",
	"ChestService",
	"LibraryService",
	"WorldService",
	"DayNightService",
	"BloodMoonService",
	"POIService",
	"EnemyService",
	"SandboxService",
	"DevService",
}

local loaded: { { name: string, module: any } } = {}
for _, name in ORDER do
	local module = require(Services:FindFirstChild(name) :: ModuleScript) :: any
	table.insert(loaded, { name = name, module = module })
end

for _, entry in loaded do
	if type(entry.module.Init) == "function" then
		entry.module.Init()
	end
end

for _, entry in loaded do
	if type(entry.module.Start) == "function" then
		local ok, err = pcall(entry.module.Start)
		if not ok then
			warn(`[Main] {entry.name}.Start falhou: {err}`)
		end
	end
end

print("[Olhos de Aurora] servidor pronto")
