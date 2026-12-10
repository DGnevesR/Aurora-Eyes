--!strict
-- SoundFX — toca sons de SoundConfig (somente cliente). Em uma peça/posição = som 3D;
-- sem lugar = som de interface. A Fase 9 adiciona música, ambiente e volume nas Configurações.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SoundConfig = require(ReplicatedStorage.Configs.SoundConfig)

local SoundFX = {}

-- Opções extras: volume (multiplica), range (alcance 3D), minDistance
export type Opts = { volume: number?, range: number?, minDistance: number? }

local function make(name: string, opts: Opts?): Sound?
	local def = SoundConfig[name]
	if not def then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. def.Id
	s.Volume = def.Volume * (if opts and opts.volume then opts.volume else 1)
	if def.Pitch then
		s.PlaybackSpeed = def.Pitch[1] + math.random() * (def.Pitch[2] - def.Pitch[1])
	end
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = if opts and opts.minDistance then opts.minDistance else 10
	s.RollOffMaxDistance = if opts and opts.range then opts.range else 120
	if def.Cut then
		local cut = def.Cut
		task.delay(cut, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(0.2), { Volume = 0 }):Play()
			end
		end)
	end
	return s
end

-- where: BasePart, Attachment, Vector3 ou nil (interface)
function SoundFX.play(name: string, where: any, opts: Opts?)
	local s = make(name, opts)
	if not s then
		return
	end
	if typeof(where) == "Vector3" then
		local att = Instance.new("Attachment")
		att.WorldPosition = where
		att.Parent = workspace.Terrain
		s.Parent = att
		s.Ended:Connect(function()
			att:Destroy()
		end)
		s:Play()
		task.delay(8, function()
			if att.Parent then
				att:Destroy()
			end
		end)
		return
	end
	if typeof(where) == "Instance" and (where:IsA("BasePart") or where:IsA("Attachment")) then
		s.Parent = where
	else
		s.Parent = SoundService
	end
	s.Ended:Connect(function()
		s:Destroy()
	end)
	s:Play()
	task.delay(8, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

return SoundFX
