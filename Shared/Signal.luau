--!strict

-- A minimal standalone signal: Connect handlers, Fire them synchronously, and
-- Disconnect. Self-contained, no external dependency. Owned by QuestSystem.Shared.
-- Signal and Connection are object instances, so they are invoked with `:`.

-- A live subscription. Disconnect removes its handler; calling it twice is safe.
export type Connection = {
	Disconnect: (self: Connection) -> (),
}

-- A typed event channel. Handlers connected to a Signal<T...> receive exactly the
-- arguments passed to Fire, in connection order.
export type Signal<T...> = {
	Connect: (self: Signal<T...>, handler: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
}

local Signal = {}
Signal.__index = Signal

-- Creates an empty signal whose handlers receive the typed arguments T....
function Signal.new<T...>(): Signal<T...>
	return (setmetatable({ handlers = {} }, Signal) :: any) :: Signal<T...>
end

-- Registers a handler and returns a connection that removes it on Disconnect.
function Signal.Connect(self: any, handler: (...any) -> ()): Connection
	table.insert(self.handlers, handler)
	return {
		Disconnect = function(_: any)
			local index = table.find(self.handlers, handler)
			if not index then return end
			table.remove(self.handlers, index)
		end,
	}
end

-- Fires every connected handler synchronously, in connection order.
function Signal.Fire(self: any, ...: any): ()
	for _, handler in self.handlers do
		handler(...)
	end
end

return Signal
