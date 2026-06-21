--!strict

-- Pure quest processing shared by both layers. The server clones a save and fills
-- in missing quests before packing; the client builds display views and the
-- claimable list from the unpacked save. No state, no side effects.
-- Owned by QuestSystem.Shared.

local QuestIndex = require(script.Parent.QuestIndex)
local Shared = require(script.Parent.Shared)
local Types = require(script.Parent.Types)

local Processor = {}

-- Deep-copies a save so later processing never mutates the authoritative store.
function Processor.clone(save: Types.SerializedSave): Types.SerializedSave
	local copy: Types.SerializedSave = {}
	for questId, entry in save do
		copy[questId] = { progress = entry.progress, state = entry.state }
	end
	return copy
end

-- Adds a Locked default entry, in place, for every indexed quest the save lacks, so
-- a fetched buffer always carries the full quest set. Expects an already-cloned save.
function Processor.fillMissing(save: Types.SerializedSave): Types.SerializedSave
	for questId in QuestIndex do
		if save[questId] then continue end
		save[questId] = { progress = 0, state = Shared.STATE.Locked }
	end
	return save
end

-- Merges a save with the static index into display views plus the ids currently
-- claimable (state Completed). Built client-side; skips any id absent from the index.
function Processor.buildView(save: Types.SerializedSave): Types.ProcessedQuests
	local views: { Types.QuestView } = {}
	local claimable: { number } = {}
	for questId, entry in save do
		local definition = QuestIndex[questId]
		if not definition then continue end
		table.insert(views, {
			id = questId,
			name = definition.name,
			description = definition.description,
			questType = definition.questType,
			progressionType = definition.progressionType,
			goal = definition.goal,
			reward = definition.reward,
			progress = entry.progress,
			state = entry.state,
		})
		if entry.state == Shared.STATE.Completed then
			table.insert(claimable, questId)
		end
	end
	return { views = views, claimable = claimable }
end

return Processor
