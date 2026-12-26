--!strict
-- Whether the player points with a mouse or with a finger, for the words on the screen and for what a click does (audit
-- A2). A laptop with a touch screen has both; there the last one used counts.
local UserInputService = game:GetService("UserInputService")

local Pointer = {}

function Pointer.isMouse(): boolean
	if not UserInputService.TouchEnabled then
		return true
	elseif not UserInputService.MouseEnabled then
		return false
	end
	local last = UserInputService:GetLastInputType()
	return last ~= Enum.UserInputType.Touch and last ~= Enum.UserInputType.None
end

return Pointer
