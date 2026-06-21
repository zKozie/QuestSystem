--!strict

-- The static quest index: one immutable QuestDefinition per numeric quest id. This
-- is the half deliberately separated from the save -- names, goals, and rewards live
-- ONLY here, are never serialized, and (being non-secret) are read directly on the
-- client to build display views. Add quests by adding numeric keys.
-- Owned by QuestSystem.Shared.

local Shared = require(script.Parent.Shared)
local Types = require(script.Parent.Types)

local QuestIndex: { [number]: Types.QuestDefinition } = {
	[1] = {
		name = "First Steps",
		description = "Defeat 10 enemies.",
		questType = Shared.QUEST_TYPE.Permanent,
		progressionType = Shared.PROGRESSION.Increment,
		goal = 10,
		reward = { kind = "Coins", amount = 100 },
	},
	[2] = {
		name = "Daily Grind",
		description = "Earn 500 coins this week.",
		questType = Shared.QUEST_TYPE.NotPermanent,
		progressionType = Shared.PROGRESSION.Increment,
		goal = 500,
		reward = { kind = "Gems", amount = 5 },
	},
	[3] = {
		name = "High Roller",
		description = "Reach a 25-win streak.",
		questType = Shared.QUEST_TYPE.NotPermanent,
		progressionType = Shared.PROGRESSION.Highest,
		goal = 25,
		reward = { kind = "Gems", amount = 10 },
	},
	[4] = {
		name = "Tutorial Complete",
		description = "Finish the tutorial.",
		questType = Shared.QUEST_TYPE.Permanent,
		progressionType = Shared.PROGRESSION.Complete,
		goal = 1,
		reward = { kind = "Coins", amount = 50 },
	},
}

return table.freeze(QuestIndex)
