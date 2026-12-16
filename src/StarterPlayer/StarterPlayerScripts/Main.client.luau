--!strict
-- Main (cliente) — inicia interface e controles. O cliente só mostra e pede; o servidor decide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Keys = require(ReplicatedStorage.Shared.Keys)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local UI = script.Parent:WaitForChild("UI")
local Controllers = script.Parent:WaitForChild("Controllers")

local Notifications = require(UI:WaitForChild("Notifications") :: ModuleScript)

-- Esconde a barra de vida padrão do Roblox (o HUD tem a nossa)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

local ORDER: { Instance } = {
	UI:WaitForChild("HUD"),
	UI:WaitForChild("Minimap"),
	UI:WaitForChild("Nameplates"),
	UI:WaitForChild("AttributesMenu"),
	Controllers:WaitForChild("SpellState"),
	UI:WaitForChild("Hotbar"),
	UI:WaitForChild("Grimoire"),
	UI:WaitForChild("InventoryMenu"),
	UI:WaitForChild("InscriptionMenu"),
	UI:WaitForChild("LoreReader"),
	UI:WaitForChild("SettingsMenu"),
	UI:WaitForChild("TravelMenu"),
	UI:WaitForChild("BossBar"),
	Controllers:WaitForChild("DamageNumbers"),
	Controllers:WaitForChild("AmbienceController"),
	Controllers:WaitForChild("VisualProfile"), -- visual "Aurora Encantada"
	Controllers:WaitForChild("VillageFX"),
	Controllers:WaitForChild("YggdrasilFX"),
	Controllers:WaitForChild("CharacterAnimator"),
	Controllers:WaitForChild("VFX"):WaitForChild("FloatingBook"),
	Controllers:WaitForChild("CameraController"),
	Controllers:WaitForChild("CombatController"),
	Controllers:WaitForChild("SpellController"),
	Controllers:WaitForChild("InputController"),
	Controllers:WaitForChild("FlightController"),
}

for _, moduleScript in ORDER do
	local module = require(moduleScript :: ModuleScript) :: any
	if type(module.Start) == "function" then
		local ok, err = pcall(module.Start)
		if not ok then
			warn(`[Main] {moduleScript.Name}.Start falhou: {err}`)
		end
	end
end

Remotes.event(Keys.Remotes.Notify.Name).OnClientEvent:Connect(function(text, kind)
	if type(text) == "string" then
		Notifications.show(text, if type(kind) == "string" then kind else nil)
	end
end)
