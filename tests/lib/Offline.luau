-- Runs the game's builders outside Roblox, on the real instance types of @lune/roblox: a property that does not
-- exist, a wrong type or a typo fails here and not in front of a player. Used by tests/Map.spec and tools/look.
-- What needs a running game (terrain, lighting, physics, input) is a stand-in that takes everything.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Offline = {}
Offline.screen = roblox.Vector2.new(1280, 720) -- of the screens the client code draws on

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
			elseif key == "WaitForChild" then
				return function(_, child)
					return node(path .. "/" .. child)
				end
			elseif key == "FindFirstChild" then
				return function(_, child)
					local at = "src/" .. path .. "/" .. child
					return if fs.isFile(at .. ".luau") or fs.isDir(at)
						then node(path .. "/" .. child)
						else nil
				end
			end
			return node(path .. "/" .. key)
		end,
	})
end

-- What was connected to the keys on the screens, by a number the key carries.
local pressed = {}
local keys = 0
local function keySignal(name)
	return function(inst)
		return setmetatable({
			Connect = function(_, callback)
				local id = inst:GetAttribute("OfflineKey")
				if not id then
					keys += 1
					id = keys
					inst:SetAttribute("OfflineKey", id)
				end
				pressed[id] = pressed[id] or {}
				pressed[id][name] = pressed[id][name] or {}
				table.insert(pressed[id][name], callback)
				return { Disconnect = function() end }
			end,
		}, { __index = yes(name) })
	end
end

-- A tap on a key. Fails if there is none, or if it takes no taps.
function Offline.tap(key)
	assert(key and key:IsA("GuiButton"), "no key to tap")
	assert(key.Interactable, key.Name .. " takes no taps")
	local id = key:GetAttribute("OfflineKey")
	local callbacks = id and pressed[id] and pressed[id].Activated
	assert(callbacks, key.Name .. " does nothing")
	for _, callback in callbacks do
		callback()
	end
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
	-- Along the axes of the world, which is right for models that were not turned.
	roblox.implementMethod("Model", "GetBoundingBox", function(self)
		local low, high = roblox.Vector3.new(1e9, 1e9, 1e9), roblox.Vector3.new(-1e9, -1e9, -1e9)
		eachPart(self, function(part)
			local cf, size = part.CFrame, part.Size / 2
			local function reach(axis)
				return math.abs(cf.RightVector[axis]) * size.X
					+ math.abs(cf.UpVector[axis]) * size.Y
					+ math.abs(cf.LookVector[axis]) * size.Z
			end
			local half = roblox.Vector3.new(reach("X"), reach("Y"), reach("Z"))
			low = low:Min(cf.Position - half)
			high = high:Max(cf.Position + half)
		end)
		return roblox.CFrame.new((low + high) / 2), high - low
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
		roblox.implementProperty("GuiObject", signal, keySignal(signal))
	end
	for _, signal in { "DescendantAdded", "ChildAdded", "ChildRemoved", "AncestryChanged", "Changed" } do
		roblox.implementProperty("Instance", signal, function()
			return yes(signal)
		end)
	end
	for _, signal in { "InputBegan", "InputEnded", "InputChanged" } do
		roblox.implementProperty("GuiObject", signal, function()
			return yes(signal)
		end)
	end
	-- For a Workspace that is a real folder.
	roblox.implementMethod("Instance", "BulkMoveTo", function(_, parts, goals)
		for i, part in parts do
			part.CFrame = goals[i]
		end
	end)
	roblox.implementMethod("Instance", "GetServerTimeNow", function()
		return 1000
	end)
	roblox.implementMethod("ParticleEmitter", "Emit", function() end)
	roblox.implementMethod("Sound", "Play", function() end)
	-- A video only plays in Roblox. Here it knows whether it should, and a spec moves it and says when it is loaded.
	roblox.implementMethod("VideoFrame", "Play", function(self)
		self.Playing = true
	end)
	roblox.implementMethod("VideoFrame", "Pause", function(self)
		self.Playing = false
	end)
	-- Not kept in place files, so Lune does not know it.
	local seenThrough = setmetatable({}, { __mode = "k" })
	roblox.implementProperty("BasePart", "LocalTransparencyModifier", function(part)
		return seenThrough[part] or 0
	end, function(part, value)
		seenThrough[part] = value
	end)
	roblox.implementMethod("Instance", "GetPropertyChangedSignal", function()
		return yes("Changed")
	end)
	-- Where something is on a screen, worked out like Roblox does for plain frames.
	local function place(inst)
		if inst:IsA("LayerCollector") or not inst:IsA("GuiObject") then
			local size = Offline.screen
			return 0, 0, size.X, size.Y
		end
		local x, y, w, h = 0, 0, Offline.screen.X, Offline.screen.Y
		if inst.Parent then
			x, y, w, h = place(inst.Parent)
		end
		local size, at, anchor = inst.Size, inst.Position, inst.AnchorPoint
		local mw, mh = size.X.Scale * w + size.X.Offset, size.Y.Scale * h + size.Y.Offset
		local limit = inst:FindFirstChildOfClass("UISizeConstraint")
		if limit then
			mw = math.clamp(mw, limit.MinSize.X, limit.MaxSize.X)
			mh = math.clamp(mh, limit.MinSize.Y, limit.MaxSize.Y)
		end
		return x + at.X.Scale * w + at.X.Offset - anchor.X * mw,
			y + at.Y.Scale * h + at.Y.Offset - anchor.Y * mh,
			mw,
			mh
	end
	Offline.place = place
	-- Path2D keeps its points in a method; here they become an attribute.
	roblox.implementMethod("Instance", "SetControlPoints", function(self, points)
		local list = {}
		for _, p in points do
			table.insert(list, string.format("%.5f,%.5f", p.X.Scale, p.Y.Scale))
		end
		self:SetAttribute("Points", table.concat(list, " "))
	end)
	for _, signal in { "Triggered", "PromptButtonHoldBegan", "PromptButtonHoldEnded" } do
		roblox.implementProperty("ProximityPrompt", signal, function()
			return yes(signal)
		end)
	end
end

-- `fakes`: modules to use instead of the real ones, by name; `services`: Roblox services, by name; `remote`: gives
-- the stand-in for a remote event.
function Offline.new(fakes, services, remote)
	extend()
	pressed = {}
	local env = {}
	env.warnings = {} -- what the game would have warned about
	-- Nothing runs later or beside the caller, unless a spec sets a function here before it loads a module.
	env.task = {
		spawn = function() end,
		delay = function() end,
		defer = function() end,
		wait = function() end,
	}
	local loaded = {}
	services = services or {}
	env.services = services -- a spec may put in others before it loads a module
	fakes = fakes or {}
	local workspaceFolder = roblox.Instance.new("Folder")
	workspaceFolder.Name = "Workspace"
	-- Terrain is kept as the shapes it was filled with; what is taken out again is only noted.
	env.terrain = {}
	env.Random = Random
	local terrain = yes("Terrain")
	function terrain:FillBlock(cf, size, material)
		table.insert(env.terrain, { shape = "Block", cf = cf, size = size, material = material.Name })
	end
	function terrain:FillBall(at, radius, material)
		local size = roblox.Vector3.new(2 * radius, 2 * radius, 2 * radius)
		local cf = roblox.CFrame.new(at)
		table.insert(env.terrain, { shape = "Ball", cf = cf, size = size, material = material.Name })
	end
	local soundService = roblox.Instance.new("Folder") -- the channels of world/Mixer lie in it
	local standard = {
		SoundService = soundService,
		ReplicatedStorage = setmetatable({}, {
			__index = function(_, key)
				if key == "WaitForChild" or key == "FindFirstChild" then
					return function(_, name)
						if name == "Remotes" and remote then
							return {
								WaitForChild = function(_, remoteName)
									return remote(remoteName)
								end,
							}
						end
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
				elseif key == "BulkMoveTo" then
					return function(_, parts, goals)
						for i, part in parts do
							part.CFrame = goals[i]
						end
					end
				elseif key == "GetServerTimeNow" then
					return function()
						return 1000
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
		-- `env.clock`: a spec may set the time.
		os = setmetatable({
			clock = function()
				return if env.clock then env.clock() else os.clock()
			end,
		}, { __index = os }),
		task = env.task,
		warn = function(...)
			table.insert(env.warnings, table.concat({ ... }, " "))
		end,
		TweenInfo = {
			new = function(...)
				return { ... }
			end,
		},
		Path2DControlPoint = {
			new = function(at)
				return at
			end,
		},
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

	-- A new screen knows its size at once.
	globals.Instance = {
		new = function(class, parent)
			local inst = roblox.Instance.new(class)
			if class == "ScreenGui" then
				inst.AbsoluteSize = Offline.screen
			elseif class == "ViewportFrame" then
				inst.AbsoluteSize = roblox.Vector2.new(100, 100) -- it has no parent yet
			elseif class == "VideoFrame" then
				inst.IsLoaded = false
			end
			inst.Parent = parent
			return inst
		end,
	}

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
		if type(path) ~= "string" then
			return yes("Module") -- from a service that is not here, such as ProfileStore
		end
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
			if p:FindFirstChildOfClass("SpecialMesh") then
				shape = p:FindFirstChildOfClass("SpecialMesh").MeshType.Name
			elseif shape == "Part" then
				shape = p.Shape.Name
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
