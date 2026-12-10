--!strict
-- PromptGuard — liga um ProximityPrompt ignorando acionamentos repetidos do mesmo jogador logo
-- em seguida (segurar a tecla além do HoldDuration dispara de novo).

local Players = game:GetService("Players")

local PromptGuard = {}

local REPEAT_GUARD = 1 -- segundos
local lastUse: { [Player]: { [ProximityPrompt]: number } } = {}

function PromptGuard.connect(prompt: ProximityPrompt, onTrigger: (Player) -> ())
	prompt.Triggered:Connect(function(player)
		local mine = lastUse[player] or {}
		lastUse[player] = mine
		if os.clock() - (mine[prompt] or -math.huge) < REPEAT_GUARD then
			return
		end
		mine[prompt] = os.clock()
		onTrigger(player)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
end)

return PromptGuard
