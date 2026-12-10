--!strict
-- Remotes (cliente) — acesso aos remotes que o servidor cria em ReplicatedStorage.Remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Keys = require(ReplicatedStorage.Shared.Keys)

local Remotes = {}

local folder: Instance? = nil

local function getFolder(): Instance
	if not folder then
		folder = ReplicatedStorage:WaitForChild(Keys.RemotesFolder)
	end
	return folder :: Instance
end

function Remotes.event(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.func(name: string): RemoteFunction
	return getFolder():WaitForChild(name) :: RemoteFunction
end

return Remotes
