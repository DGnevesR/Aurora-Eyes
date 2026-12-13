--!strict
-- CameraController — câmera de terceira pessoa por cima do ombro, LIVRE (padrão do Roblox: o mouse
-- fica solto e o botão direito gira a câmera). Só aplica o deslocamento do ombro e o tremor de câmera
-- (respeita a configuração "tremor de câmera" no futuro menu).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)

local player = Players.LocalPlayer

local CameraController = {}

local shakeAmount = 0
CameraController.ShakeEnabled = true

function CameraController.shake(amount: number)
	if CameraController.ShakeEnabled then
		shakeAmount = math.max(shakeAmount, amount)
	end
end

function CameraController.Start()
	RunService:BindToRenderStep("OlhosCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not camera or not humanoid then
			return
		end

		humanoid.CameraOffset = CombatConfig.Camera.ShoulderOffset
		humanoid.AutoRotate = true

		if shakeAmount > 0.001 then
			local s = shakeAmount * 0.02
			camera.CFrame *= CFrame.Angles((math.random() - 0.5) * s, (math.random() - 0.5) * s, (math.random() - 0.5) * s * 0.5)
			shakeAmount *= math.exp(-dt * 14)
		end
	end)
end

return CameraController
