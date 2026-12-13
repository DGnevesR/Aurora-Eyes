--!strict
-- SpellState — o que o cliente sabe das magias do jogador local, lido dos atributos que o
-- SpellService replica (desbloqueadas, hotbar, rank e maestria por elemento) + as recargas
-- confirmadas pelo servidor. Usado pela hotbar, pelo Grimório e pelo SpellController.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ElementConfig = require(ReplicatedStorage.Configs.ElementConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local SpellMath = require(ReplicatedStorage.Shared.SpellMath)

local player = Players.LocalPlayer
local A = Keys.Attr

local SpellState = {}

local changed = Instance.new("BindableEvent")
local failed = Instance.new("BindableEvent")
SpellState.Changed = changed.Event -- algo mudou (hotbar, desbloqueio, rank, maestria)
SpellState.Failed = failed.Event -- (kind, slot, motivo): a hotbar pisca o slot

local cooldowns: { [string]: { endsAt: number, duration: number } } = {}

local function split(attr: string, count: number): { string }
	local raw = player:GetAttribute(attr)
	local out = {}
	if type(raw) == "string" then
		for piece in (raw .. ","):gmatch("([^,]*),") do
			table.insert(out, piece)
		end
	end
	for i = 1, count do
		out[i] = out[i] or ""
	end
	return out
end

function SpellState.hotbar(kind: string): { string }
	return if kind == "Combat" then split(A.HotbarCombat, GameConfig.Hotbar.Combat) else split(A.HotbarSupport, GameConfig.Hotbar.Support)
end

function SpellState.unlocked(): { [string]: boolean }
	local set = {}
	for _, id in split(A.Spells, 0) do
		if id ~= "" then
			set[id] = true
		end
	end
	return set
end

function SpellState.isUnlocked(id: string): boolean
	return SpellMath.isUnlocked(id, SpellState.unlocked())
end

function SpellState.rank(element: string): number
	local r = player:GetAttribute(A.RankPrefix .. element)
	return if type(r) == "number" then r else 1
end

function SpellState.mastery(element: string): number
	local m = player:GetAttribute(A.MasteryPrefix .. element)
	return if type(m) == "number" then m else 0
end

-- Pode usar (desbloqueada e rank suficiente)?
function SpellState.usable(id: string): boolean
	local spell, support = SpellMath.find(id)
	local def: any = spell or support
	return def ~= nil and SpellState.isUnlocked(id) and SpellState.rank(def.Element) >= def.MinRank
end

-- Inventário (materiais, fragmentos, runas): ItemId → quantidade
function SpellState.inventory(): { [string]: number }
	local raw = player:GetAttribute(A.Inventory)
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(decoded) == "table" then decoded else {}
end

-- Já viu a runa desta magia (pode fabricar na Mesa)?
function SpellState.seen(id: string): boolean
	return table.find(split(A.RunesSeen, 0), id) ~= nil
end

function SpellState.startCooldown(id: string, duration: number)
	cooldowns[id] = { endsAt = os.clock() + duration, duration = duration }
end

-- (segundos que faltam, fração 0..1)
function SpellState.cooldown(id: string): (number, number)
	local c = cooldowns[id]
	if not c then
		return 0, 0
	end
	local left = c.endsAt - os.clock()
	if left <= 0 then
		cooldowns[id] = nil
		return 0, 0
	end
	return left, left / c.duration
end

function SpellState.fail(kind: string, slot: number, reason: string)
	failed:Fire(kind, slot, reason)
end

function SpellState.Start()
	local watched = { A.Spells, A.HotbarCombat, A.HotbarSupport, A.Inventory, A.RunesSeen }
	for _, element in ElementConfig.Order do
		table.insert(watched, A.RankPrefix .. element)
		table.insert(watched, A.MasteryPrefix .. element)
	end
	for _, attr in watched do
		player:GetAttributeChangedSignal(attr):Connect(function()
			changed:Fire()
		end)
	end
end

return SpellState
