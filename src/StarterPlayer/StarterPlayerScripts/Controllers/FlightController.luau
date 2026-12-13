--!strict
-- FlightController — voo liberado pelo servidor (atributo CanFly, dado pelo código "begod").
-- F liga/desliga. W/A/S/D seguem a câmera, Espaço sobe, X desce, Shift acelera.
-- O personagem já é controlado pelo cliente (network owner), então o movimento roda aqui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage.Shared.Keys)
local CodeConfig = require(ReplicatedStorage.Configs.CodeConfig)

local cfg = CodeConfig.Flight
local player = Players.LocalPlayer

local FlightController = {}

local flying = false
local velocity: LinearVelocity? = nil
local align: AlignOrientation? = nil
local attachment: Attachment? = nil
local conn: RBXScriptConnection? = nil

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function stop()
	flying = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
	for _, obj: Instance? in { velocity, align, attachment } do
		if obj then
			obj:Destroy()
		end
	end
	velocity, align, attachment = nil, nil, nil
	local humanoid = parts()
	if humanoid then
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function start()
	local humanoid, root = parts()
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	flying = true
	humanoid.PlatformStand = true

	local att = Instance.new("Attachment")
	att.Name = "FlightAttachment"
	att.Parent = root
	attachment = att

	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge
	lv.VectorVelocity = Vector3.zero
	lv.Parent = root
	velocity = lv

	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = math.huge
	ao.Responsiveness = cfg.Responsiveness
	ao.CFrame = root.CFrame
	ao.Parent = root
	align = ao

	conn = RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera or not velocity or not align or humanoid.Health <= 0 then
			stop()
			return
		end
		local look = camera.CFrame.LookVector
		local right = camera.CFrame.RightVector
		local move = humanoid.MoveDirection -- já relativo à câmera, no plano XZ
		-- Converte o "para frente" do plano para a direção real da câmera (inclui subir/descer olhando)
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local forwardAmount = if flatLook.Magnitude > 0 then move:Dot(flatLook.Unit) else 0
		local flatRight = Vector3.new(right.X, 0, right.Z)
		local rightAmount = if flatRight.Magnitude > 0 then move:Dot(flatRight.Unit) else 0
		local dir = look * forwardAmount + right * rightAmount
		if not UserInputService:GetFocusedTextBox() then
			if UserInputService:IsKeyDown(cfg.UpKey) then
				dir += Vector3.yAxis
			end
			if UserInputService:IsKeyDown(cfg.DownKey) then
				dir -= Vector3.yAxis
			end
		end
		local speed = if UserInputService:IsKeyDown(cfg.BoostKey) then cfg.BoostSpeed else cfg.Speed
		velocity.VectorVelocity = if dir.Magnitude > 0 then dir.Unit * speed else Vector3.zero
		if flatLook.Magnitude > 0.01 then
			align.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
		end
	end)
end

function FlightController.Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= cfg.ToggleKey then
			return
		end
		if flying then
			stop()
		elseif player:GetAttribute(Keys.Attr.CanFly) == true then
			start()
		end
	end)
	player.CharacterRemoving:Connect(function()
		if flying then
			stop()
		end
	end)
	player:GetAttributeChangedSignal(Keys.Attr.CanFly):Connect(function()
		if player:GetAttribute(Keys.Attr.CanFly) ~= true and flying then
			stop()
		end
	end)
end

return FlightController
