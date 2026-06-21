--!strict

-- Packs / unpacks a SerializedSave to and from one binary buffer for the wire (and
-- a DataStore-ready blob). The layout is fixed-width and version-headered so it can
-- migrate later. Used by the server to pack and the client to unpack.
-- Owned by QuestSystem.Shared.

local Types = require(script.Parent.Types)

local VERSION = 1
local HEADER_SIZE = 3 -- u8 version + u16 entry count
local ENTRY_SIZE = 7  -- u16 questId + u32 progress + u8 state

local Serializer = {}

-- Packs every entry of a save into one versioned buffer of fixed-width records.
function Serializer.pack(save: Types.SerializedSave): buffer
	local questIds = {}
	for questId in save do
		table.insert(questIds, questId)
	end
	local packed = buffer.create(HEADER_SIZE + #questIds * ENTRY_SIZE)
	buffer.writeu8(packed, 0, VERSION)
	buffer.writeu16(packed, 1, #questIds)
	for index, questId in questIds do
		local entry = save[questId]
		local offset = HEADER_SIZE + (index - 1) * ENTRY_SIZE
		buffer.writeu16(packed, offset, questId)
		buffer.writeu32(packed, offset + 2, entry.progress)
		buffer.writeu8(packed, offset + 6, entry.state)
	end
	return packed
end

-- Reads a packed buffer back into a save, asserting on an unknown layout version.
function Serializer.unpack(packed: buffer): Types.SerializedSave
	local version = buffer.readu8(packed, 0)
	assert(version == VERSION, "Serializer.unpack: unsupported save version " .. version)
	local count = buffer.readu16(packed, 1)
	local save: Types.SerializedSave = {}
	for index = 1, count do
		local offset = HEADER_SIZE + (index - 1) * ENTRY_SIZE
		local questId = buffer.readu16(packed, offset)
		save[questId] = {
			progress = buffer.readu32(packed, offset + 2),
			state = buffer.readu8(packed, offset + 6),
		}
	end
	return save
end

return Serializer
