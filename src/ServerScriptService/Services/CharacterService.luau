--!strict
-- CharacterService — garante o corpo R6 para todos (GameConfig.Character.ForceR6).
-- As configurações de avatar do jogo só abrem num jogo publicado; então, no Init, cria um
-- StarterPlayer.StarterCharacter R6 vazio (o LoadCharacter padrão usa ele: nascimento, respawn e
-- StarterCharacterScripts continuam iguais) e, a cada personagem, veste a aparência do jogador
-- (roupa, cores, acessórios) com ApplyDescription.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)

local CharacterService = {}

local descriptions: { [number]: HumanoidDescription } = {}

local function descriptionFor(player: Player): HumanoidDescription?
	local cached = descriptions[player.UserId]
	if cached then
		return cached
	end
	local ok, desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(math.max(player.UserId, 1))
	end)
	if ok and desc then
		descriptions[player.UserId] = desc
		return desc
	end
	return nil
end

local function dress(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	local desc = descriptionFor(player)
	if desc and character.Parent then
		pcall(function()
			(humanoid :: Humanoid):ApplyDescription(desc:Clone())
		end)
	end
end

function CharacterService.Init()
	if not GameConfig.Character.ForceR6 then
		return
	end
	local old = StarterPlayer:FindFirstChild("StarterCharacter")
	if old then
		old:Destroy()
	end
	local desc = Instance.new("HumanoidDescription")
	local colors = GameConfig.Character.Colors
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = colors.Skin, colors.Skin, colors.Skin
	desc.TorsoColor = colors.Torso
	desc.LeftLegColor, desc.RightLegColor = colors.Legs, colors.Legs
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	-- os scripts do personagem vêm de StarterCharacterScripts (Animate vazio, Health sem regen)
	for _, name in { "Animate", "Health" } do
		local s = rig:FindFirstChild(name)
		if s then
			s:Destroy()
		end
	end
	rig.Name = "StarterCharacter"
	rig.Parent = StarterPlayer
end

function CharacterService.Start()
	if not (GameConfig.Character.ForceR6 and GameConfig.Character.ApplyAvatar) then
		return
	end
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			task.spawn(dress, player, character)
		end)
		if player.Character then
			task.spawn(dress, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		descriptions[player.UserId] = nil
	end)
end

return CharacterService
