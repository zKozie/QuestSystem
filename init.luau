--!strict

-- QuestSystem facade. Routes to the server authority or the client requester so
-- neither context loads the other's code. init.luau root of QuestSystem.

local QuestSystem = {}

-- Static-only type queries: these do not require the modules at runtime, so the
-- client never loads server code and vice versa.
type ServerApi = typeof(require(script.Server))
type ClientApi = typeof(require(script.Client))

-- Initialises and returns the server authority. Call once from a Server Script.
function QuestSystem.InitServer(): ServerApi
	local QuestServer = require(script.Server)
	QuestServer.Init()
	return QuestServer
end

-- Initialises and returns the client requester. Call once from a LocalScript.
function QuestSystem.InitClient(): ClientApi
	local QuestClient = require(script.Client)
	QuestClient.Init()
	return QuestClient
end

return QuestSystem
