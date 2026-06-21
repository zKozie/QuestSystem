--!strict

-- Authoritative per-player quest save. Holds only the numeric SerializedSave per
-- player and exposes scoped getters / setters; no other module touches the backing
-- table directly. Owned by QuestSystem.Server.

local Types = require(script.Parent.Parent.Shared.Types)

local Store = {}

local savesByPlayer: { [Player]: Types.SerializedSave } = {}

-- Creates an empty save for a player on join, replacing any existing one.
function Store.load(player: Player): ()
	savesByPlayer[player] = {}
end

-- Drops a player's save on leave so the table never leaks memory.
function Store.release(player: Player): ()
	savesByPlayer[player] = nil
end

-- Returns a snapshot list of every player whose save is currently loaded.
function Store.loadedPlayers(): { Player }
	local players = {}
	for player in savesByPlayer do
		table.insert(players, player)
	end
	return players
end

-- Returns the live save for a player, asserting it was loaded first.
function Store.get(player: Player): Types.SerializedSave
	local save = savesByPlayer[player]
	assert(save, "Store.get: no save loaded for " .. player.Name)
	return save
end

-- Returns one quest entry, or nil when the player has no entry for that quest.
function Store.getEntry(player: Player, questId: number): Types.SerializedEntry?
	return Store.get(player)[questId]
end

-- Writes one quest entry, creating it if absent.
function Store.setEntry(player: Player, questId: number, entry: Types.SerializedEntry): ()
	Store.get(player)[questId] = entry
end

return Store
