--!strict
-- One window at a time (audit C3): the lists, the Teleport list, the inventory, the shops and the offer of a band each
-- tell how they are closed. Whoever opens one says so here first, and the others go. The trade table is not among them:
-- it closes the others, but only the players at it close the table.
export type Window = { close: () -> (), isOpen: () -> boolean }

local Windows = {}

local windows: { [string]: Window } = {}

function Windows.register(name: string, window: Window)
	windows[name] = window
end

-- Something is about to take the screen. `keep`: a window it belongs to and stands in front of.
function Windows.opening(name: string, keep: string?)
	for other, window in windows do
		if other ~= name and other ~= keep and window.isOpen() then
			window.close()
		end
	end
end

-- Whether a window is open, other than `by`.
function Windows.isCovered(by: string?): boolean
	for name, window in windows do
		if name ~= by and window.isOpen() then
			return true
		end
	end
	return false
end

return Windows
