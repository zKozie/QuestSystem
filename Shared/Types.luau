--!strict

-- Public types for the QuestSystem. The numeric save shapes (SerializedEntry /
-- SerializedSave) are the ONLY structures that ever reach a DataStore or the wire;
-- everything descriptive lives in QuestIndex and is joined back in at display time.
-- Owned by QuestSystem.Shared.

-- One quest's mutable, savable state. Both fields are plain numbers so a whole save
-- packs cleanly into a buffer. `state` is a value from Shared.STATE.
export type SerializedEntry = {
	progress: number, -- current progress amount toward the quest's goal
	state: number,    -- Shared.STATE value (Locked / Active / Completed / Claimed)
}

-- A player's entire savable quest state: questId -> entry. Keys are numeric quest
-- ids matching QuestIndex; nothing static (name / goal / reward) is stored here.
export type SerializedSave = { [number]: SerializedEntry }

-- Opaque reward payload carried by the QuestClaimed signal. The host game decides
-- how to grant it; the QuestSystem never mutates currencies itself.
export type Reward = {
	kind: string,   -- host-defined reward category (e.g. "Coins")
	amount: number, -- host-defined magnitude
}

-- An immutable quest definition held only in QuestIndex, never saved or sent.
-- `questType` is a Shared.QUEST_TYPE value; `progressionType` a Shared.PROGRESSION
-- value; `goal` is the progress amount that marks the quest complete.
export type QuestDefinition = {
	name: string,
	description: string,
	questType: number,       -- Shared.QUEST_TYPE (Permanent / NotPermanent)
	progressionType: number, -- Shared.PROGRESSION (Increment / Complete / Highest)
	goal: number,            -- progress amount required to complete
	reward: Reward,
}

-- A fully merged, display-ready quest: the saved numbers joined with their static
-- definition. Built client-side by Processor; never stored or transmitted as-is.
export type QuestView = {
	id: number,
	name: string,
	description: string,
	questType: number,
	progressionType: number,
	goal: number,
	reward: Reward,
	progress: number,
	state: number,
}

-- Result of processing a save against the index: every defined quest as a view,
-- plus the ids whose state is Completed and therefore claimable right now.
export type ProcessedQuests = {
	views: { QuestView },
	claimable: { number },
}

return {}
