--!strict

-- Client face of the QuestSystem: invokes the single RemoteFunction, unpacks the
-- numeric buffer, and merges it with the local QuestIndex into display-ready views
-- plus the claimable list. Holds no authority. init.luau root of the Client module.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Processor = require(script.Parent.Shared.Processor)
local Serializer = require(script.Parent.Shared.Serializer)
local Shared = require(script.Parent.Shared.Shared)
local Types = require(script.Parent.Shared.Types)

local REMOTE_NAME = "QuestRemote"

local QuestClient = {}

local remote: RemoteFunction? = nil

-- Caches the RemoteFunction handle, waiting once for the server to create it.
function QuestClient.Init(): ()
	assert(RunService:IsClient(), "QuestClient.Init must run on the client")
	remote = ReplicatedStorage:WaitForChild(REMOTE_NAME) :: RemoteFunction
end

-- Fetches the player's full quest set and builds views + claimable for display.
function QuestClient.fetch(): Types.ProcessedQuests
	assert(remote, "QuestClient.fetch called before Init")
	local packed = remote:InvokeServer(Shared.ACTION.Fetch)
	return Processor.buildView(Serializer.unpack(packed))
end

-- Requests a claim for one completed quest; returns the server's grant result.
function QuestClient.claim(questId: number): boolean
	assert(remote, "QuestClient.claim called before Init")
	return remote:InvokeServer(Shared.ACTION.Claim, questId)
end

return QuestClient
