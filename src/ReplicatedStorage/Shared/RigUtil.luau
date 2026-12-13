--!strict
-- RigUtil — acha partes do corpo em R6 ou R15 (o jogo usa R6; o R15 continua funcionando).
--   hand(character, "Right") → RightHand (R15) ou "Right Arm" (R6)
--   gripAttachment(character, "Right") → RightGripAttachment da mão/braço

local RigUtil = {}

export type Side = "Right" | "Left"

function RigUtil.hand(character: Model, side: Side): BasePart?
	local part = character:FindFirstChild(side .. "Hand") or character:FindFirstChild(side .. " Arm")
	return if part and part:IsA("BasePart") then part else nil
end

function RigUtil.gripAttachment(character: Model, side: Side): Attachment?
	local hand = RigUtil.hand(character, side)
	local grip = hand and hand:FindFirstChild(side .. "GripAttachment")
	return if grip and grip:IsA("Attachment") then grip else nil
end

-- Espera a mão existir (o personagem chega aos poucos pela rede)
function RigUtil.waitHand(character: Model, side: Side, timeout: number): BasePart?
	local deadline = os.clock() + timeout
	while os.clock() < deadline do
		local hand = RigUtil.hand(character, side)
		if hand then
			return hand
		end
		character.ChildAdded:Wait()
	end
	return nil
end

return RigUtil
