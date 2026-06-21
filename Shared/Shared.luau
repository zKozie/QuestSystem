--!strict

-- THE single shared definitions file for QuestSystem: the frozen key dictionaries
-- (the "key dictionary") and the live signal instances (the event bus). Required by
-- both the Server and Client layers; each context gets its own signal table, so a
-- server-fired signal never crosses to the client (use the RemoteFunction for that).
-- Note: requiring this constructs the signals as a deliberate load-time side effect.

local Signal = require(script.Parent.Signal)
local Types = require(script.Parent.Types)

-- Quest persistence categories. Permanent quests are kept forever once claimed;
-- NotPermanent quests are the ones a weekly prune would clear (prune not included).
local QUEST_TYPE = table.freeze({
	Permanent = 1,
	NotPermanent = 2,
})

-- How a reported amount is folded into a quest's stored progress.
local PROGRESSION = table.freeze({
	Increment = 1, -- add the reported amount
	Complete = 2,  -- jump straight to the goal
	Highest = 3,   -- keep the largest amount ever reported
})

-- Lifecycle of a single quest entry, persisted as the numeric `state` field.
local STATE = table.freeze({
	Locked = 0,    -- not yet given to the player
	Active = 1,    -- given; accepting progress
	Completed = 2, -- goal reached; awaiting claim
	Claimed = 3,   -- reward granted
})

-- Selector for the single RemoteFunction (the key table on the wire).
local ACTION = table.freeze({
	Fetch = 1, -- request the packed save buffer
	Claim = 2, -- claim one completed quest
})

local Shared = {
	QUEST_TYPE = QUEST_TYPE,
	PROGRESSION = PROGRESSION,
	STATE = STATE,
	ACTION = ACTION,

	-- Fired after a player's save is loaded and ready for give/progress/claim: (player).
	PlayerReady = (Signal.new() :: any) :: Signal.Signal<Player>,
	-- Fired after a quest's progress changes: (player, questId, progress, state).
	QuestProgressed = (Signal.new() :: any) :: Signal.Signal<Player, number, number, number>,
	-- Fired once when a quest first reaches Completed: (player, questId).
	QuestCompleted = (Signal.new() :: any) :: Signal.Signal<Player, number>,
	-- Fired when a completed quest is claimed: (player, questId, reward).
	QuestClaimed = (Signal.new() :: any) :: Signal.Signal<Player, number, Types.Reward>,
}

return table.freeze(Shared)
