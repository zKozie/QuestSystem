--!strict

-- The progression key table: maps a PROGRESSION value to the function that folds a
-- reported amount into a stored entry, then resolves Completed once the goal is met.
-- Owned by QuestSystem.Server.

local Shared = require(script.Parent.Parent.Shared.Shared)
local Types = require(script.Parent.Parent.Shared.Types)

-- Each handler returns the new progress amount for its progression kind. Unused
-- parameters are kept so every handler shares one signature for dispatch.
local APPLY: { [number]: (current: number, reported: number, goal: number) -> number } = {
	[Shared.PROGRESSION.Increment] = function(current, reported, _goal)
		return current + reported
	end,
	[Shared.PROGRESSION.Complete] = function(_current, _reported, goal)
		return goal
	end,
	[Shared.PROGRESSION.Highest] = function(current, reported, _goal)
		return math.max(current, reported)
	end,
}

local Progression = {}

-- Folds a reported amount into an entry per its progression kind, clamps to the
-- goal, and flips Active -> Completed when the goal is reached. Returns true only on
-- the transition into Completed, so the caller fires QuestCompleted exactly once.
function Progression.apply(entry: Types.SerializedEntry, definition: Types.QuestDefinition, reported: number): boolean
	local handler = APPLY[definition.progressionType]
	assert(handler, "Progression.apply: unknown progression type " .. definition.progressionType)
	entry.progress = math.min(handler(entry.progress, reported, definition.goal), definition.goal)
	if entry.state ~= Shared.STATE.Active then return false end
	if entry.progress < definition.goal then return false end
	entry.state = Shared.STATE.Completed
	return true
end

return Progression
