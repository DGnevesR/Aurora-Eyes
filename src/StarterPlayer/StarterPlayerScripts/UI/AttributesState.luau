--!strict
-- AttributesState — estado da tela de atributos no cliente: pontos pendentes (ainda não
-- confirmados) e leitura dos atributos replicados pelo servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Keys)
local StatsConfig = require(ReplicatedStorage.Configs.StatsConfig)
local StatsMath = require(ReplicatedStorage.Shared.StatsMath)

local A = Keys.Attr
local player = Players.LocalPlayer

local State = {}

-- atributo → pontos a adicionar quando o jogador confirmar
State.pending = {} :: { [string]: number }
local pending = State.pending

function State.currentAttrs(): StatsMath.Attributes
	local attrs: StatsMath.Attributes = {}
	for _, name in StatsConfig.AttributeOrder do
		local v = player:GetAttribute(A.StatPrefix .. name)
		attrs[name] = if type(v) == "number" then v else StatsConfig.BaseAttributeValue
	end
	return attrs
end

function State.previewAttrs(): StatsMath.Attributes
	local attrs = State.currentAttrs()
	for name, count in pending do
		attrs[name] += count
	end
	return attrs
end

function State.pendingTotal(): number
	local total = 0
	for _, count in pending do
		total += count
	end
	return total
end

function State.xp(): number
	local v = player:GetAttribute(A.XP)
	return if type(v) == "number" then v else 0
end

function State.atAltar(): boolean
	local v = player:GetAttribute(A.AtAltar)
	return type(v) == "string" and v ~= ""
end

return State
