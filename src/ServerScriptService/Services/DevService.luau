--!strict
-- DevService — ganchos de TESTE que só existem no Studio (ServerStorage.DevHooks).
-- Servem para testar pelo Studio MCP o que depende de inimigos que ainda não existem
-- (ex.: levar um golpe para testar bloqueio/aparar/esquiva). Nunca roda no jogo publicado.

local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DamageService = require(ServerScriptService.Services.DamageService)
local EquipmentService = require(ServerScriptService.Services.EquipmentService)
local SpellService = require(ServerScriptService.Services.SpellService)
local StatsService = require(ServerScriptService.Services.StatsService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local DayNightService = require(ServerScriptService.Services.DayNightService)
local ElementConfig = require(game:GetService("ReplicatedStorage").Configs.ElementConfig)
local SpellConfig = require(game:GetService("ReplicatedStorage").Configs.SpellConfig)
local SupportConfig = require(game:GetService("ReplicatedStorage").Configs.SupportConfig)

local DevService = {}

function DevService.Start()
	if not RunService:IsStudio() then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "DevHooks"

	-- DamagePlayer(player, valor, pesado?) → { Final, Outcome } — golpe vindo da FRENTE do jogador
	local damage = Instance.new("BindableFunction")
	damage.Name = "DamagePlayer"
	damage.OnInvoke = function(player: Player, amount: number, heavy: boolean?)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not root or not root:IsA("BasePart") then
			return nil
		end
		local result = DamageService.apply(character, {
			Amount = amount,
			Type = "Fisico",
			Origin = root.Position + root.CFrame.LookVector * 5,
			Heavy = heavy == true,
		})
		return if result then { Final = result.Final, Outcome = result.Outcome or "Hit" } else nil
	end
	damage.Parent = folder

	-- Equip(player, itemId)
	local equip = Instance.new("BindableFunction")
	equip.Name = "Equip"
	equip.OnInvoke = function(player: Player, itemId: string)
		if itemId ~= "" and not EquipmentService.owns(player, itemId) then
			EquipmentService.give(player, itemId)
		end
		return EquipmentService.equip(player, itemId, "MainHand")
	end
	equip.Parent = folder

	-- UnlockAllSpells(player) → desbloqueia as 24 + suporte (no jogo, isso vem das Runas na Fase 4)
	local unlockAll = Instance.new("BindableFunction")
	unlockAll.Name = "UnlockAllSpells"
	unlockAll.OnInvoke = function(player: Player)
		for _, s in SpellConfig.Spells do
			SpellService.unlock(player, s.Id)
		end
		for _, s in SupportConfig.Spells do
			SpellService.unlock(player, s.Id)
		end
		return true
	end
	unlockAll.Parent = folder

	-- SetClock(hora, luaDeSangue?) — pula o ciclo dia/noite (Fase 5)
	local setClock = Instance.new("BindableFunction")
	setClock.Name = "SetClock"
	setClock.OnInvoke = function(hour: number, blood: boolean?)
		DayNightService.setClock(hour, blood)
		return true
	end
	setClock.Parent = folder

	-- SetElement(player, elemento, rank, maestria)
	local setElement = Instance.new("BindableFunction")
	setElement.Name = "SetElement"
	setElement.OnInvoke = function(player: Player, element: string, rank: number, mastery: number)
		SpellService.devSetElement(player, element, rank, mastery)
		return true
	end
	setElement.Parent = folder

	-- Refill(player) → enche Vida/Mana/Stamina (testes de magia sem esperar a regeneração)
	local refill = Instance.new("BindableFunction")
	refill.Name = "Refill"
	refill.OnInvoke = function(player: Player)
		StatsService.restoreAll(player)
		return true
	end
	refill.Parent = folder

	-- GiveItem(player, itemId, quantidade) → materiais/fragmentos/runas para testar a Mesa
	local giveItem = Instance.new("BindableFunction")
	giveItem.Name = "GiveItem"
	giveItem.OnInvoke = function(player: Player, itemId: string, amount: number)
		InventoryService.add(player, itemId, amount)
		return InventoryService.count(player, itemId)
	end
	giveItem.Parent = folder

	folder.Parent = ServerStorage

	-- Tomo de teste no sandbox (só Studio): desbloqueia todas as magias e põe todos os elementos
	-- em Arquimago, para experimentar tudo sem esperar as Runas (Fase 4) e as Provações.
	-- No mapa (Fase 5) fica no Pátio de Treino do Vale de Lúmen; sem mapa, no sandbox.
	local patio = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("PatioDeTreino", true)
	local sandbox = workspace:FindFirstChild("Sandbox") or (patio and patio.Parent)
	if sandbox then
		local spot = if patio and patio:IsA("BasePart") then patio.Position + Vector3.new(-12, 0, 14) else Vector3.new(-12, 0, -4)
		local ground = workspace:Raycast(spot + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
		local y = if ground then ground.Position.Y else 0
		local tome = Instance.new("Part")
		tome.Name = "TomoDeTeste"
		tome.Size = Vector3.new(2, 0.5, 2.6)
		tome.CFrame = CFrame.new(spot.X, y + 1.65, spot.Z)
		tome.Anchored = true
		tome.Material = Enum.Material.Neon
		tome.Color = Color3.fromRGB(170, 90, 255)
		local stand = Instance.new("Part")
		stand.Name = "Suporte"
		stand.Size = Vector3.new(1.2, 1.4, 1.2)
		stand.CFrame = CFrame.new(-12, y + 0.7, -4)
		stand.Anchored = true
		stand.Material = Enum.Material.Wood
		stand.Parent = tome
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "Tomo de Teste [Studio]"
		prompt.ActionText = "Aprender tudo"
		prompt.HoldDuration = 0.5
		prompt.Triggered:Connect(function(player)
			unlockAll:Invoke(player)
			for _, element in ElementConfig.Order do
				SpellService.devSetElement(player, element, #ElementConfig.Ranks, 0)
			end
		end)
		prompt.Parent = tome
		tome.Parent = sandbox
	end

	-- DevDamageMe (RemoteFunction, SÓ NO STUDIO): o próprio cliente pede para levar um golpe
	-- vindo da frente — permite testar aparar/esquiva com tempo preciso (janelas de 0,2 s).
	local devRemote = Instance.new("RemoteFunction")
	devRemote.Name = "DevDamageMe"
	devRemote.OnServerInvoke = function(player: Player, amount: any, heavy: any)
		if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount > 1000 then
			return nil
		end
		return damage:Invoke(player, amount, heavy == true)
	end
	devRemote.Parent = game:GetService("ReplicatedStorage")
end

return DevService
