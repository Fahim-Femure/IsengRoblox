--!strict
-- Shift runs in this game (client MoveController), so it must not lock the mouse as well. Only the server may
-- turn that off.
local Players = game:GetService("Players")

local MovementService = {}

local function prepare(player: Player)
	player.DevEnableMouseLock = false
end

function MovementService.start()
	Players.PlayerAdded:Connect(prepare)
	for _, player in Players:GetPlayers() do
		prepare(player)
	end
end

return MovementService
