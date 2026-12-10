--!strict
-- CameraController — câmera de terceira pessoa por cima do ombro.
-- No PC: mouse travado no centro (mira pelo centro da tela) e o personagem vira junto com a
-- câmera. Menus abertos (ou Ctrl) soltam o mouse. No celular: câmera normal de toque + ombro.
-- Também faz o tremor de câmera (respeita a configuração "tremor de câmera" no futuro menu).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CombatConfig = require(ReplicatedStorage.Configs.CombatConfig)

local player = Players.LocalPlayer

local CameraController = {}

-- Funções que dizem "preciso do mouse solto" (ex.: um menu aberto)
local freeChecks: { [string]: () -> boolean } = {}
local userUnlocked = false
local shakeAmount = 0
CameraController.ShakeEnabled = true

local function isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- O mouse está travado (modo combate)?
function CameraController.isLocked(): boolean
	if isTouch() or userUnlocked then
		return false
	end
	for _, check in freeChecks do
		if check() then
			return false
		end
	end
	return true
end

-- Registra um motivo para soltar o mouse (ex.: "Atributos" → AttributesMenu.isOpen)
function CameraController.addFreeCheck(name: string, check: () -> boolean)
	freeChecks[name] = check
end

function CameraController.toggleUserLock()
	userUnlocked = not userUnlocked
end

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
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not camera or not humanoid or not root or not root:IsA("BasePart") then
			return
		end

		humanoid.CameraOffset = CombatConfig.Camera.ShoulderOffset
		local locked = CameraController.isLocked() and humanoid.Health > 0
		if locked then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			humanoid.AutoRotate = false
			-- personagem olha para onde a câmera olha (só no plano horizontal)
			local look = camera.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude > 0.01 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
			end
		else
			if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
			humanoid.AutoRotate = true
		end

		if shakeAmount > 0.001 then
			local s = shakeAmount * 0.02
			camera.CFrame *= CFrame.Angles((math.random() - 0.5) * s, (math.random() - 0.5) * s, (math.random() - 0.5) * s * 0.5)
			shakeAmount *= math.exp(-dt * 14)
		end
	end)
end

return CameraController
