--!strict
-- FallGuardService — rede de segurança contra queda: guarda a última posição com o pé no chão e,
-- se o personagem cair abaixo de WorldConfig.Island.FallRescue.BelowY (caiu da ilha ou atravessou
-- algum buraco), leva de volta para lá em vez de deixar morrer no vazio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local WorldConfig = require(ReplicatedStorage.Configs.WorldConfig)
local Keys = require(ReplicatedStorage.Shared.Keys)
local Net = require(ServerScriptService.Services.Net)

local CFG = WorldConfig.Island.FallRescue
local FallGuardService = {}

local safe: { [Player]: CFrame } = {}

local function step(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local pos = root.Position
	if pos.Y < CFG.BelowY then
		local back = safe[player]
		if not back then
			local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
			if not spawn then
				return
			end
			back = (spawn :: SpawnLocation).CFrame + Vector3.new(0, 3, 0)
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(back + Vector3.new(0, 3, 0))
		if CFG.Penalty > 0 then
			humanoid:TakeDamage(CFG.Penalty)
		end
		Net.fire(Keys.Remotes.Notify.Name, player, "Você caiu da ilha e voltou ao chão firme.", "bad")
		return
	end
	if humanoid.FloorMaterial ~= Enum.Material.Air and humanoid.FloorMaterial ~= Enum.Material.Water then
		safe[player] = CFrame.new(pos)
	end
end

function FallGuardService.Start()
	Players.PlayerRemoving:Connect(function(player)
		safe[player] = nil
	end)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			safe[player] = nil
		end)
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(step, player)
				if not ok then
					warn(`[FallGuard] {err}`)
				end
			end
			task.wait(CFG.SafeSampleSeconds)
		end
	end)
end

return FallGuardService
