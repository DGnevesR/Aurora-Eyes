--!strict
-- InventoryService — materiais, fragmentos e runas (save Inventory: ItemId → quantidade).
-- Replica para o cliente no atributo "Inventory" (JSON). Só o servidor mexe.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local DataService = require(ServerScriptService.Services.DataService)

local InventoryService = {}

local function publish(player: Player, inventory: { [string]: number })
	player:SetAttribute(Keys.Attr.Inventory, HttpService:JSONEncode(inventory))
end

function InventoryService.count(player: Player, itemId: string): number
	local data = DataService.get(player)
	return if data then data.Inventory[itemId] or 0 else 0
end

function InventoryService.add(player: Player, itemId: string, amount: number)
	local data = DataService.get(player)
	if not data or amount <= 0 or amount ~= amount then
		return
	end
	data.Inventory[itemId] = (data.Inventory[itemId] or 0) + math.floor(amount)
	publish(player, data.Inventory)
end

function InventoryService.has(player: Player, items: { [string]: number }): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	for itemId, amount in items do
		if (data.Inventory[itemId] or 0) < amount then
			return false
		end
	end
	return true
end

-- Tira tudo ou nada
function InventoryService.remove(player: Player, items: { [string]: number }): boolean
	local data = DataService.get(player)
	if not data or not InventoryService.has(player, items) then
		return false
	end
	for itemId, amount in items do
		local left = data.Inventory[itemId] - amount
		data.Inventory[itemId] = if left > 0 then left else nil
	end
	publish(player, data.Inventory)
	return true
end

function InventoryService.Start()
	DataService.onLoaded(function(player, data)
		publish(player, data.Inventory)
	end)
end

return InventoryService
