--!strict
-- The pictures of a list that is drawn anew (audit C11). A new ViewportFrame is blank for a moment, and the model in it
-- costs work: what stays on the screen moves over from the old list, before that one goes.
export type Kept = { [string]: { GuiObject } }

local MARK = "Picture"

local Pictures = {}

-- All pictures below `old` by what they show.
function Pictures.of(old: Instance?): Kept
	local kept: Kept = {}
	for _, box in if old then old:GetDescendants() else {} do
		local key = box:GetAttribute(MARK)
		if typeof(key) == "string" and box:IsA("GuiObject") then
			kept[key] = kept[key] or {}
			table.insert(kept[key], box)
		end
	end
	return kept
end

-- The picture `key` in `parent`: one that is there already, or what `draw` puts there. The key has to tell everything
-- the picture depends on; its size is added here.
function Pictures.put(kept: Kept?, key: string, parent: Instance, draw: () -> GuiObject?)
	local size = if parent:IsA("GuiObject") then parent.Size else UDim2.new()
	local mark = string.format("%s@%dx%d", key, size.X.Offset, size.Y.Offset)
	local same = if kept then kept[mark] else nil
	local box = if same then table.remove(same) else nil
	if box then
		box.Parent = parent
		return
	end
	local new = draw()
	if new then
		new:SetAttribute(MARK, mark)
	end
end

return Pictures
