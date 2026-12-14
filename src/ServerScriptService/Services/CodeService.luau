--!strict
-- CodeService — resgata códigos digitados no menu de Configurações (remote RedeemCode).
-- Os códigos e as recompensas ficam em Configs/CodeConfig. Códigos DevOnly só valem no Studio,
-- para o dono do jogo ou para os UserIds de CodeConfig.DevUserIds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local CodeConfig = require(ReplicatedStorage.Configs.CodeConfig)
local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local RuneConfig = require(ReplicatedStorage.Configs.RuneConfig)
local SpellConfig = require(ReplicatedStorage.Configs.SpellConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local SupportConfig = require(ReplicatedStorage.Configs.SupportConfig)

local Services = ServerScriptService.Services
local Net = require(Services.Net)
local DataService = require(Services.DataService)
local StatsService = require(Services.StatsService)
local SpellService = require(Services.SpellService)
local InventoryService = require(Services.InventoryService)
local RuneService = require(Services.RuneService)
local EquipmentService = require(Services.EquipmentService)

local CodeService = {}

local function isDev(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	return table.find(CodeConfig.DevUserIds, player.UserId) ~= nil
end

local function allSpellIds(): { string }
	local ids = {}
	for _, s in SpellConfig.Spells do
		table.insert(ids, s.Id)
	end
	for _, s in SupportConfig.Spells do
		table.insert(ids, s.Id)
	end
	return ids
end

local function apply(player: Player, reward: CodeConfig.Reward)
	local data = DataService.get(player)
	if not data then
		return
	end
	if reward.XP then
		StatsService.addXP(player, reward.XP, "código")
	end
	if reward.Coroas then
		data.Coroas += reward.Coroas
		player:SetAttribute(Keys.Attr.Coroas, data.Coroas)
	end
	if reward.MaterialAmount then
		for id in RuneConfig.Materials do
			InventoryService.add(player, id, reward.MaterialAmount)
		end
	end
	local ids = allSpellIds()
	if reward.FragmentAmount then
		for _, id in ids do
			InventoryService.add(player, "Fragmento_" .. id, reward.FragmentAmount)
		end
	end
	if reward.UnlockAllSpells then
		for _, id in ids do
			SpellService.unlock(player, id)
			RuneService.markSeen(player, id)
		end
	end
	if reward.MaxElements then
		for _, element in ElementConfig.Order do
			SpellService.devSetElement(player, element, #ElementConfig.Ranks, 0)
		end
	end
	if reward.MaxAttributes then
		StatsService.setAllAttributes(player, StatsConfig.MaxAttributeValue)
	end
	if reward.Flight then
		player:SetAttribute(Keys.Attr.CanFly, true)
	end
	if reward.AllEquipment then
		for itemId in ItemConfig.Items do
			if not EquipmentService.owns(player, itemId) then
				EquipmentService.give(player, itemId)
			end
		end
	end
end

local function redeem(player: Player, text: any): (boolean, string?)
	if not Net.Validate.string(text, CodeConfig.MaxLength) then
		return false, "Código inválido."
	end
	local code = string.lower((string.gsub(text, "%s", "")))
	local reward = CodeConfig.Codes[code]
	if not reward then
		return false, "Código inválido."
	end
	if reward.DevOnly and not isDev(player) then
		return false, "Código inválido."
	end
	if not DataService.get(player) then
		return false, "Dados ainda não carregados."
	end
	apply(player, reward)
	local msg = if reward.Flight then "Código ativado! Aperte F para voar." else "Código ativado!"
	return true, msg
end

function CodeService.Start()
	Net.handle(Keys.Remotes.RedeemCode.Name, redeem)
end

return CodeService
