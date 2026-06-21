--!strict

-- Server authority for the QuestSystem: gives quests, folds reported progress,
-- validates claims, and answers the single action-keyed RemoteFunction. Quest state
-- lives in Store; client-reported progress is never trusted (clients may only fetch
-- and claim). init.luau root of the Server module.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Processor = require(script.Parent.Shared.Processor)
local Progression = require(script.Progression)
local QuestIndex = require(script.Parent.Shared.QuestIndex)
local Serializer = require(script.Parent.Shared.Serializer)
local Shared = require(script.Parent.Shared.Shared)
local Store = require(script.Store)

local REMOTE_NAME = "QuestRemote"

local QuestServer = {}

-- Gives a quest to a player: creates its entry and activates progress tracking.
-- Never downgrades a quest already past Locked (e.g. a claimed Permanent quest).
function QuestServer.give(player: Player, questId: number): ()
	assert(QuestIndex[questId], "QuestServer.give: unknown quest " .. questId)
	local existing = Store.getEntry(player, questId)
	if existing and existing.state ~= Shared.STATE.Locked then return end
	Store.setEntry(player, questId, { progress = 0, state = Shared.STATE.Active })
end

-- Folds a reported amount into a player's quest and fires the matching signals.
-- Ignores unknown quests and any quest that is not currently Active.
function QuestServer.progress(player: Player, questId: number, reported: number): ()
	local definition = QuestIndex[questId]
	if not definition then return end
	local entry = Store.getEntry(player, questId)
	if not entry then return end
	if entry.state ~= Shared.STATE.Active then return end
	local justCompleted = Progression.apply(entry, definition, reported)
	Shared.QuestProgressed:Fire(player, questId, entry.progress, entry.state)
	if not justCompleted then return end
	Shared.QuestCompleted:Fire(player, questId)
end

-- Validates a claim, flips Completed -> Claimed, and fires QuestClaimed once.
-- Returns true only when a reward was actually granted.
function QuestServer.claim(player: Player, questId: number): boolean
	local definition = QuestIndex[questId]
	if not definition then return false end
	local entry = Store.getEntry(player, questId)
	if not entry then return false end
	if entry.state ~= Shared.STATE.Completed then return false end
	entry.state = Shared.STATE.Claimed
	Shared.QuestClaimed:Fire(player, questId, definition.reward)
	return true
end

-- Runs `callback` for every already-loaded player and for each future join, once
-- that player's save is loaded -- so consumers give quests without racing the load.
function QuestServer.onPlayerReady(callback: (player: Player) -> ()): ()
	Shared.PlayerReady:Connect(callback)
	for _, player in Store.loadedPlayers() do
		callback(player)
	end
end

-- Action handlers for the single RemoteFunction (the wire-side key table). Fetch
-- deep-clones, fills, and packs the save; Claim defers to the validated claim path.
local INVOKE: { [number]: (player: Player, payload: any) -> any } = {
	[Shared.ACTION.Fetch] = function(player)
		return Serializer.pack(Processor.fillMissing(Processor.clone(Store.get(player))))
	end,
	[Shared.ACTION.Claim] = function(player, payload)
		return QuestServer.claim(player, payload)
	end,
}

-- Creates the RemoteFunction, wires save lifecycle, and routes invocations by action.
function QuestServer.Init(): ()
	assert(RunService:IsServer(), "QuestServer.Init must run on the server")
	local remote = ReplicatedStorage:FindFirstChild(REMOTE_NAME) :: RemoteFunction
	if not remote then
		remote = Instance.new("RemoteFunction")
		remote.Name = REMOTE_NAME
		remote.Parent = ReplicatedStorage
	end
	for _, player in Players:GetPlayers() do
		Store.load(player)
	end
	Players.PlayerAdded:Connect(function(player)
		Store.load(player)
		Shared.PlayerReady:Fire(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		Store.release(player)
	end)
	remote.OnServerInvoke = function(player, action, payload)
		local handler = INVOKE[action]
		if not handler then return nil end
		return handler(player, payload)
	end
end

return QuestServer
