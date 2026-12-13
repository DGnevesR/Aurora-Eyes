--!strict
-- TravelService — viagem entre regiões (Fase 5 da jogabilidade). O cliente só pede o RegionId;
-- aqui se confere: região existe e está no TravelConfig, nível, fora de combate, recarga. Depois de
-- TravelConfig.ChannelTime parado (sem tomar dano e fora de combate), leva à praça da região.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TravelConfig = require(ReplicatedStorage.Configs.TravelConfig)
local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Net = require(ServerScriptService.Services.Net)
local StatsService = require(ServerScriptService.Services.StatsService)

local A = Keys.Attr
local TravelService = {}

local readyAt: { [Player]: number } = {}
local channeling: { [Player]: boolean } = {}

-- Ponto no chão da praça da região (Hub é deslocamento a partir do centro)
local function destination(regionId: string): Vector3?
	local region = WorldConfig.region(regionId)
	if not region then
		return nil
	end
	local flat = region.Center + ((region :: any).Hub or Vector2.zero)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	-- pula copas de árvore, folhagem e peças sem colisão (mesma regra do gerador do mapa)
	local skip = (WorldConfig :: any).Island and (WorldConfig :: any).Island.GroundIgnorePrefixes or {}
	local function ignored(part: BasePart): boolean
		if not part.CanCollide then
			return true
		end
		for _, prefix in skip do
			if string.sub(part.Name, 1, #prefix) == prefix then
				return true
			end
		end
		return false
	end
	local hit
	for _ = 1, 12 do
		params.FilterDescendantsInstances = ignore
		hit = workspace:Raycast(Vector3.new(flat.X, 1500, flat.Y), Vector3.new(0, -3000, 0), params)
		if not hit or not ignored(hit.Instance :: BasePart) then
			break
		end
		table.insert(ignore, hit.Instance)
	end
	local y = if hit then hit.Position.Y else 20
	return Vector3.new(flat.X, y + TravelConfig.DropHeight, flat.Y)
end

local function onTravel(player: Player, regionId: any): (boolean, string?)
	if not Net.Validate.string(regionId, 40) then
		return false, "Destino inválido."
	end
	local minLevel = (TravelConfig.MinLevel :: any)[regionId]
	if not minLevel or not WorldConfig.region(regionId) then
		return false, "Destino desconhecido."
	end
	local level = player:GetAttribute(A.Level)
	if type(level) ~= "number" or level < minLevel then
		return false, `Precisa do nível {minLevel}.`
	end
	if StatsService.inCombat(player) then
		return false, "Não dá para viajar em combate."
	end
	if channeling[player] then
		return false, "Já está viajando."
	end
	local now = os.clock()
	if (readyAt[player] or 0) > now then
		return false, `Aguarde {math.ceil(readyAt[player] - now)} s.`
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return false, "Sem personagem."
	end
	channeling[player] = true
	local startHealth = humanoid.Health
	task.delay(TravelConfig.ChannelTime, function()
		channeling[player] = nil
		if player.Character ~= character or humanoid.Health <= 0 then
			return
		end
		if humanoid.Health < startHealth or StatsService.inCombat(player) then
			Net.fire(Keys.Remotes.Notify.Name, player, "Viagem cancelada: você entrou em combate.", "bad")
			return
		end
		local to = destination(regionId)
		if not to then
			return
		end
		readyAt[player] = os.clock() + TravelConfig.Cooldown
		character:PivotTo(CFrame.new(to))
		local region = WorldConfig.region(regionId)
		Net.fire(Keys.Remotes.Notify.Name, player, `Você chegou a {region and region.Name or regionId}.`, "good")
	end)
	return true, nil
end

function TravelService.Start()
	Net.handle(Keys.Remotes.RequestTravel.Name, onTravel)
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
		channeling[player] = nil
	end)
end

return TravelService
