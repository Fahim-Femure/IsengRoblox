-- Runs the game's builders outside Roblox, on the real instance types of @lune/roblox: a property that does not
-- exist, a wrong type or a typo fails here and not in front of a player. Used by tests/Map.spec and tools/look.
-- What needs a running game (terrain, lighting, physics, input) is a stand-in that takes everything.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Offline = {}

-- Random that gives the same numbers every time (Park-Miller); not Roblox's own numbers.
local Random = {}
function Random.new(seed)
	local state = (math.abs(math.floor(seed or 1)) % 2147483646) + 1
	local stream = {}
	function stream:NextNumber(low, high)
		state = (state * 48271) % 2147483647
		local share = state / 2147483647
		return if low then low + (high - low) * share else share
	end
	function stream:NextInteger(low, high)
		return math.min(high, low + math.floor(self:NextNumber() * (high - low + 1)))
	end
	return stream
end

-- An object that accepts every call, property and signal.
local function yes(name)
	local children = {}
	return setmetatable({ Name = name }, {
		__index = function(_, key)
			if key == "FindFirstChild" then
				return function()
					return nil
				end
			end
			children[key] = children[key] or yes(key)
			return children[key]
		end,
		__call = function()
			return yes(name)
		end,
		__newindex = function(self, key, value)
			rawset(self, key, value)
		end,
	})
end

-- A place in the tree of scripts. `path` is where it lies under src, without the ending.
local function node(path)
	return setmetatable({}, {
		__index = function(_, key)
			if key == "path" then
				return path
			elseif key == "Name" then
				return string.match(path, "[^/]+$")
			elseif key == "Parent" then
				return node(string.match(path, "^(.*)/[^/]+$") or "")
			elseif key == "WaitForChild" or key == "FindFirstChild" then
				return function(_, child)
					return node(path .. "/" .. child)
				end
			end
			return node(path .. "/" .. key)
		end,
	})
end

local extended = false
local function extend()
	if extended then
		return
	end
	extended = true
	roblox.implementMethod("Instance", "WaitForChild", function(self, name)
		return self:FindFirstChild(name)
	end)
	-- A pivot is kept as an attribute, so that copies have it too. Models are built around the origin.
	local function pivotOf(self)
		return self:GetAttribute("OfflinePivot") or roblox.CFrame.new()
	end
	local function eachPart(self, call)
		if self:IsA("BasePart") then
			call(self)
		end
		for _, part in self:GetDescendants() do
			if part:IsA("BasePart") then
				call(part)
			end
		end
	end
	roblox.implementMethod("PVInstance", "GetPivot", function(self)
		return if self:IsA("BasePart") then self.CFrame else pivotOf(self)
	end)
	roblox.implementMethod("PVInstance", "PivotTo", function(self, target)
		local from = if self:IsA("BasePart") then self.CFrame else pivotOf(self)
		local change = target * from:Inverse()
		eachPart(self, function(part)
			part.CFrame = change * part.CFrame
		end)
		self:SetAttribute("OfflinePivot", target)
	end)
	roblox.implementMethod("Model", "ScaleTo", function(self, scale)
		local pivot = pivotOf(self)
		eachPart(self, function(part)
			local at = pivot:Inverse() * part.CFrame
			part.Size = part.Size * scale
			part.CFrame = pivot * (at.Rotation + at.Position * scale)
		end)
	end)
	for _, signal in { "Activated", "MouseButton1Down", "MouseButton1Up", "MouseEnter", "MouseLeave" } do
		roblox.implementProperty("GuiObject", signal, function()
			return yes(signal)
		end)
	end
	roblox.implementProperty("ProximityPrompt", "Triggered", function()
		return yes("Triggered")
	end)
end

-- `fakes`: modules to use instead of the real ones, by name; `services`: Roblox services, by name.
function Offline.new(fakes, services)
	extend()
	local env = {}
	local loaded = {}
	services = services or {}
	fakes = fakes or {}
	local workspaceFolder = roblox.Instance.new("Folder")
	workspaceFolder.Name = "Workspace"
	-- Terrain is kept as the shapes it was filled with; what is taken out again is only noted.
	env.terrain = {}
	local terrain = yes("Terrain")
	function terrain:FillBlock(cf, size, material)
		table.insert(env.terrain, { shape = "Block", cf = cf, size = size, material = material.Name })
	end
	function terrain:FillBall(at, radius, material)
		local size = roblox.Vector3.new(2 * radius, 2 * radius, 2 * radius)
		local cf = roblox.CFrame.new(at)
		table.insert(env.terrain, { shape = "Ball", cf = cf, size = size, material = material.Name })
	end
	local standard = {
		ReplicatedStorage = setmetatable({}, {
			__index = function(_, key)
				if key == "WaitForChild" or key == "FindFirstChild" then
					return function(_, name)
						return if name == "Shared" then node("shared") else nil
					end
				end
				return nil
			end,
		}),
		Workspace = setmetatable({ Terrain = terrain }, {
			__index = function(_, key)
				if key == "FindFirstChild" then
					return function(_, name)
						return workspaceFolder:FindFirstChild(name)
					end
				end
				return nil
			end,
		}),
	}
	local globals = {
		game = {
			GetService = function(_, name)
				services[name] = services[name] or standard[name] or yes(name)
				return services[name]
			end,
		},
		Random = Random,
		task = {
			spawn = function() end,
			delay = function() end,
			defer = function() end,
			wait = function() end,
		},
		warn = function() end,
	}
	for _, name in
		{
			"Instance",
			"Enum",
			"Vector3",
			"Vector2",
			"CFrame",
			"Color3",
			"UDim",
			"UDim2",
			"BrickColor",
			"NumberRange",
			"NumberSequence",
			"NumberSequenceKeypoint",
			"ColorSequence",
			"ColorSequenceKeypoint",
			"Font",
			"Rect",
			"Ray",
			"Region3",
			"PhysicalProperties",
		}
	do
		globals[name] = roblox[name]
	end

	local load
	-- "../config/shop", asked for by the module at `from`.
	local function resolve(from, target)
		local folders = string.split(from, "/")
		table.remove(folders)
		for _, step in string.split(target, "/") do
			if step == ".." then
				table.remove(folders)
			elseif step ~= "." then
				table.insert(folders, step)
			end
		end
		return node(table.concat(folders, "/"))
	end
	function load(target)
		local path = target.path
		local name = string.match(path, "[^/]+$")
		if fakes[name] ~= nil then
			return fakes[name]
		elseif loaded[path] == nil then
			local scope = table.clone(globals)
			scope.script = node(path)
			scope.require = function(wanted)
				return load(if type(wanted) == "string" then resolve(path, wanted) else wanted)
			end
			local source = fs.readFile("src/" .. path .. ".luau")
			loaded[path] =
				luau.load(source, { debugName = path, environment = scope, codegenEnabled = false })()
		end
		return loaded[path]
	end
	-- `path`: "server/lib/Scenery"
	function env.require(path)
		return load(node(path))
	end
	return env
end

-- Every part below `root` as plain numbers, for tools/look and the specs.
function Offline.parts(root)
	local list = {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local c = p.CFrame
			local shape = p.ClassName
			if shape == "Part" then
				shape = p.Shape.Name
			elseif p:FindFirstChildOfClass("SpecialMesh") then
				shape = p:FindFirstChildOfClass("SpecialMesh").MeshType.Name
			end
			table.insert(list, {
				name = p.Name,
				group = if p.Parent then p.Parent.Name else "",
				shape = shape,
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				at = { c:GetComponents() },
				color = { p.Color.R, p.Color.G, p.Color.B },
				material = p.Material.Name,
				clear = p.Transparency,
				solid = p.CanCollide,
			})
		end
	end
	return list
end

return Offline
