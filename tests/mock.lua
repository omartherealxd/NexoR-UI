-- Strict Roblox mock for headless tests (Lua 5.4). Unknown classes, properties, enum items
-- and wrong value types raise errors, so typos surface the same way they would in Studio.
-- It does not render or lay out anything: it checks behavior, not looks.

local mock = { errors = {}, warnings = {}, now = 0, viewport = { 1280, 720 }, failAssets = false }

------------------------------------------------------------------------------ Luau polyfills
function table.find(t, value, init)
	for i = init or 1, #t do
		if t[i] == value then
			return i
		end
	end
	return nil
end
function table.clear(t)
	for k in pairs(t) do
		t[k] = nil
	end
end
function table.clone(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = v
	end
	return setmetatable(out, getmetatable(t))
end
local frozen = setmetatable({}, { __mode = "k" })
function table.freeze(t)
	frozen[t] = true
	return t
end
function table.isfrozen(t)
	return frozen[t] == true
end
function math.clamp(x, lo, hi)
	assert(hi >= lo, "max must be greater than or equal to min")
	return x < lo and lo or (x > hi and hi or x)
end
function math.round(x)
	return math.floor(x + 0.5)
end

local function rbxtype(v)
	local t = type(v)
	if t == "table" then
		local mt = getmetatable(v)
		if mt and mt.__rbxtype then
			return mt.__rbxtype
		end
	end
	return t
end
_G.typeof = rbxtype

function _G.warn(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[#parts + 1] = tostring(select(i, ...))
	end
	table.insert(mock.warnings, table.concat(parts, " "))
end

------------------------------------------------------------------------------ Scheduler
local queue, seq = {}, 0
local cancelled = setmetatable({}, { __mode = "k" })

local function resume(thread, ...)
	if cancelled[thread] then
		return
	end
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		table.insert(mock.errors, debug.traceback(thread, tostring(err)))
	end
end

local function schedule(delay, thread, args)
	seq = seq + 1
	table.insert(queue, { at = mock.now + math.max(delay or 0, 0), seq = seq, thread = thread, args = args })
end

_G.task = {
	spawn = function(fn, ...)
		local thread = type(fn) == "thread" and fn or coroutine.create(fn)
		resume(thread, ...)
		return thread
	end,
	defer = function(fn, ...)
		local thread = coroutine.create(fn)
		schedule(0, thread, table.pack(...))
		return thread
	end,
	delay = function(time, fn, ...)
		local thread = coroutine.create(fn)
		schedule(time, thread, table.pack(...))
		return thread
	end,
	wait = function(time)
		local thread, main = coroutine.running()
		if main then
			mock.advance(time or 0.03)
			return time
		end
		schedule(time or 0.03, thread, {})
		coroutine.yield()
		return time
	end,
	cancel = function(thread)
		cancelled[thread] = true
	end,
}

function mock.advance(seconds)
	local target = mock.now + (seconds or 0)
	while true do
		local best, index
		for i, item in ipairs(queue) do
			if item.at <= target and (not best or item.at < best.at or (item.at == best.at and item.seq < best.seq)) then
				best, index = item, i
			end
		end
		if not best then
			break
		end
		table.remove(queue, index)
		mock.now = math.max(mock.now, best.at)
		resume(best.thread, table.unpack(best.args, 1, best.args.n or #best.args))
	end
	mock.now = target
end

function mock.pending()
	return #queue
end

------------------------------------------------------------------------------ Value types
local function vtype(name, methods)
	local mt = { __rbxtype = name }
	mt.__index = methods or {}
	return mt
end

local Vector2MT = vtype("Vector2")
local function vec2(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, Vector2MT)
end
Vector2MT.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y
end
Vector2MT.__add = function(a, b)
	return vec2(a.X + b.X, a.Y + b.Y)
end
Vector2MT.__sub = function(a, b)
	return vec2(a.X - b.X, a.Y - b.Y)
end
_G.Vector2 = { new = vec2, zero = vec2(0, 0) }

local Vector3MT = vtype("Vector3")
_G.Vector3 = {
	new = function(x, y, z)
		return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3MT)
	end,
}

local UDimMT = vtype("UDim")
UDimMT.__eq = function(a, b)
	return a.Scale == b.Scale and a.Offset == b.Offset
end
local function udim(s, o)
	assert(type(s or 0) == "number" and type(o or 0) == "number", "UDim.new expects numbers")
	return setmetatable({ Scale = s or 0, Offset = o or 0 }, UDimMT)
end
_G.UDim = { new = udim }

local UDim2MT = vtype("UDim2")
UDim2MT.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y
end
local function udim2(sx, ox, sy, oy)
	return setmetatable({ X = udim(sx, ox), Y = udim(sy, oy) }, UDim2MT)
end
_G.UDim2 = {
	new = udim2,
	fromOffset = function(x, y)
		return udim2(0, x, 0, y)
	end,
	fromScale = function(x, y)
		return udim2(x, 0, y, 0)
	end,
}

local Color3MT
local color3Methods = {}
local function color(r, g, b)
	return setmetatable({ R = r, G = g, B = b }, Color3MT)
end
Color3MT = vtype("Color3", color3Methods)
Color3MT.__eq = function(a, b)
	return a.R == b.R and a.G == b.G and a.B == b.B
end
function color3Methods:ToHex()
	return string.format("%02x%02x%02x", math.floor(self.R * 255 + 0.5), math.floor(self.G * 255 + 0.5), math.floor(self.B * 255 + 0.5))
end
function color3Methods:Lerp(other, a)
	return color(self.R + (other.R - self.R) * a, self.G + (other.G - self.G) * a, self.B + (other.B - self.B) * a)
end
function color3Methods:ToHSV()
	local r, g, b = self.R, self.G, self.B
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == r then
			h = ((g - b) / d) % 6
		elseif mx == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h = h / 6
	end
	return h, mx == 0 and 0 or d / mx, mx
end
_G.Color3 = {
	new = function(r, g, b)
		return color(r or 0, g or 0, b or 0)
	end,
	fromRGB = function(r, g, b)
		return color(r / 255, g / 255, b / 255)
	end,
	fromHex = function(hex)
		local s = tostring(hex):gsub("^#", "")
		if #s == 3 then
			s = s:gsub("(.)", "%1%1")
		end
		assert(#s == 6 and s:match("^%x+$"), "Unable to convert characters to hex value")
		return color(tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255)
	end,
	fromHSV = function(h, s, v)
		assert(h and s and v, "fromHSV needs h, s, v")
		local i = math.floor(h * 6)
		local f = h * 6 - i
		local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
		local m = { { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } }
		local c = m[(i % 6) + 1]
		return color(c[1], c[2], c[3])
	end,
}

local function simple(name, build)
	local mt = vtype(name)
	return { new = function(...)
		return setmetatable(build(...), mt)
	end }
end
_G.ColorSequenceKeypoint = simple("ColorSequenceKeypoint", function(t, c)
	assert(rbxtype(c) == "Color3", "keypoint color")
	return { Time = t, Value = c }
end)
_G.ColorSequence = simple("ColorSequence", function(points)
	assert(points[1].Time == 0 and points[#points].Time == 1, "ColorSequence must start at 0 and end at 1")
	return { Keypoints = points }
end)
_G.NumberSequenceKeypoint = simple("NumberSequenceKeypoint", function(t, v)
	return { Time = t, Value = v }
end)
_G.NumberSequence = simple("NumberSequence", function(points)
	assert(points[1].Time == 0 and points[#points].Time == 1, "NumberSequence must start at 0 and end at 1")
	return { Keypoints = points }
end)

------------------------------------------------------------------------------ Enums
local ENUMS = {
	Font = "SourceSans SourceSansSemibold SourceSansBold Gotham GothamMedium GothamBold BuilderSans BuilderSansMedium BuilderSansBold BuilderSansExtraBold Code Roboto RobotoMono",
	EasingStyle = "Linear Sine Back Quad Quart Quint Bounce Elastic Exponential Circular Cubic",
	EasingDirection = "In Out InOut",
	UserInputType = "MouseButton1 MouseButton2 MouseWheel MouseMovement Touch Keyboard None",
	KeyCode = "Unknown Escape Backspace Return Tab Space LeftShift RightShift LeftControl RightControl A B C D E F G H I J K L M N O P Q R S T U V W X Y Z",
	AutomaticSize = "None X Y XY",
	ScrollingDirection = "X Y XY",
	TextXAlignment = "Left Center Right",
	TextYAlignment = "Top Center Bottom",
	TextTruncate = "None AtEnd",
	ScaleType = "Stretch Slice Tile Fit Crop",
	FillDirection = "Horizontal Vertical",
	SortOrder = "Name LayoutOrder",
	HorizontalAlignment = "Left Center Right",
	VerticalAlignment = "Top Center Bottom",
	ApplyStrokeMode = "Contextual Border",
	ZIndexBehavior = "Global Sibling",
	AssetFetchStatus = "Success Failure None Loading TimedOut",
	MembershipType = "None Premium",
	PlaybackState = "Begin Delayed Playing Paused Completed Cancelled",
}
local enumItemMT = { __rbxtype = "EnumItem", __tostring = function(i)
	return "Enum." .. i.EnumTypeName .. "." .. i.Name
end }
local enumRoot = {}
for typeName, list in pairs(ENUMS) do
	local items = {}
	local enumType = setmetatable({}, {
		__index = function(_, key)
			if items[key] then
				return items[key]
			end
			error(tostring(key) .. " is not a valid member of Enum." .. typeName, 2)
		end,
	})
	local value = 0
	for name in list:gmatch("%S+") do
		items[name] = setmetatable({ Name = name, EnumType = enumType, EnumTypeName = typeName, Value = value }, enumItemMT)
		value = value + 1
	end
	enumRoot[typeName] = enumType
end
_G.Enum = setmetatable({}, {
	__index = function(_, key)
		return enumRoot[key] or error(tostring(key) .. " is not a valid Enum", 2)
	end,
})

local TweenInfoMT = vtype("TweenInfo")
_G.TweenInfo = {
	new = function(time, style, direction, repeatCount, reverses, delayTime)
		assert(type(time) == "number" and time >= 0, "TweenInfo time")
		style = style or Enum.EasingStyle.Quad
		direction = direction or Enum.EasingDirection.Out
		assert(style.EnumTypeName == "EasingStyle", "TweenInfo style")
		assert(direction.EnumTypeName == "EasingDirection", "TweenInfo direction")
		return setmetatable({ Time = time, EasingStyle = style, EasingDirection = direction, RepeatCount = repeatCount or 0, Reverses = reverses or false, DelayTime = delayTime or 0 }, TweenInfoMT)
	end,
}

------------------------------------------------------------------------------ Signals
local connectionMT = { __rbxtype = "RBXScriptConnection" }
connectionMT.__index = connectionMT
function connectionMT:Disconnect()
	if self.Connected then
		self.Connected = false
		local list = self.signal.list
		for i, c in ipairs(list) do
			if c == self then
				table.remove(list, i)
				break
			end
		end
	end
end

local signalMT = { __rbxtype = "RBXScriptSignal" }
signalMT.__index = signalMT
function signalMT:Connect(fn)
	assert(type(fn) == "function", "Connect needs a function")
	local c = setmetatable({ signal = self, fn = fn, Connected = true }, connectionMT)
	table.insert(self.list, c)
	return c
end
function signalMT:Fire(...)
	for _, c in ipairs(table.clone(self.list)) do
		if c.Connected then
			task.spawn(c.fn, ...)
		end
	end
end
local function newSignal()
	return setmetatable({ list = {} }, signalMT)
end
mock.newSignal = newSignal

------------------------------------------------------------------------------ Instances
local READ = "readonly"
local function merge(...)
	local out = {}
	for _, t in ipairs({ ... }) do
		for k, v in pairs(t) do
			out[k] = v
		end
	end
	return out
end

local base = { Name = "string", Parent = "Instance" }
local gui = merge(base, {
	Active = "boolean", AnchorPoint = "Vector2", AutomaticSize = "Enum.AutomaticSize", BackgroundColor3 = "Color3",
	BackgroundTransparency = "number", BorderSizePixel = "number", ClipsDescendants = "boolean", LayoutOrder = "number",
	Position = "UDim2", Rotation = "number", Size = "UDim2", Visible = "boolean", ZIndex = "number",
	AbsoluteSize = READ, AbsolutePosition = READ,
})
local textProps = {
	Text = "string", TextColor3 = "Color3", TextSize = "number", Font = "Enum.Font", TextXAlignment = "Enum.TextXAlignment",
	TextYAlignment = "Enum.TextYAlignment", TextWrapped = "boolean", TextTruncate = "Enum.TextTruncate", TextTransparency = "number",
}
local imageProps = { Image = "string", ImageColor3 = "Color3", ImageTransparency = "number", ScaleType = "Enum.ScaleType" }
local guiEvents = { "MouseEnter", "MouseLeave", "InputBegan", "InputChanged", "InputEnded" }

local CLASSES = {
	Frame = { props = gui, events = guiEvents },
	CanvasGroup = { props = merge(gui, { GroupTransparency = "number" }), events = guiEvents },
	ScrollingFrame = { props = merge(gui, {
		CanvasSize = "UDim2", AutomaticCanvasSize = "Enum.AutomaticSize", ScrollBarThickness = "number", ScrollBarImageColor3 = "Color3",
		ScrollingDirection = "Enum.ScrollingDirection", ScrollingEnabled = "boolean",
	}), events = guiEvents },
	TextLabel = { props = merge(gui, textProps), events = guiEvents },
	TextButton = { props = merge(gui, textProps, { AutoButtonColor = "boolean" }), events = merge(guiEvents, {}), extra = { "Activated" } },
	TextBox = { props = merge(gui, textProps, { PlaceholderText = "string", PlaceholderColor3 = "Color3", ClearTextOnFocus = "boolean", TextEditable = "boolean" }), events = guiEvents, extra = { "Focused", "FocusLost" } },
	ImageLabel = { props = merge(gui, imageProps), events = guiEvents },
	ScreenGui = { props = merge(base, { ResetOnSpawn = "boolean", ZIndexBehavior = "Enum.ZIndexBehavior", DisplayOrder = "number", Enabled = "boolean", AbsoluteSize = READ }), events = {} },
	UICorner = { props = merge(base, { CornerRadius = "UDim" }), events = {} },
	UIStroke = { props = merge(base, { Color = "Color3", Thickness = "number", Transparency = "number", ApplyStrokeMode = "Enum.ApplyStrokeMode" }), events = {} },
	UIPadding = { props = merge(base, { PaddingTop = "UDim", PaddingBottom = "UDim", PaddingLeft = "UDim", PaddingRight = "UDim" }), events = {} },
	UIListLayout = { props = merge(base, { Padding = "UDim", FillDirection = "Enum.FillDirection", SortOrder = "Enum.SortOrder", HorizontalAlignment = "Enum.HorizontalAlignment", VerticalAlignment = "Enum.VerticalAlignment" }), events = {} },
	UIScale = { props = merge(base, { Scale = "number" }), events = {} },
	UIGradient = { props = merge(base, { Color = "ColorSequence", Transparency = "NumberSequence", Rotation = "number" }), events = {} },
	BlurEffect = { props = merge(base, { Size = "number", Enabled = "boolean" }), events = {} },
	Folder = { props = base, events = {} },
	ModuleScript = { props = base, events = {} },
	RemoteFunction = { props = base, events = {} },
	PlayerGui = { props = base, events = {} },
	Player = { props = merge(base, { UserId = "number", DisplayName = "string", AccountAge = "number", MembershipType = "Enum.MembershipType", LocaleId = "string", HasVerifiedBadge = "boolean" }), events = {} },
	Service = { props = base, events = {} },
}
local DEFAULTS = {
	Visible = true, Text = "", BackgroundTransparency = 0, LayoutOrder = 0, ZIndex = 1, Rotation = 0, Active = false,
	AutomaticSize = false, GroupTransparency = 0, ScrollingEnabled = true, TextTransparency = 0, Thickness = 1, Transparency = 0,
	Scale = 1, TextEditable = true, Size = true, Position = true,
}

local instanceMT = { __rbxtype = "Instance" }
local methods = {}

local function data(self)
	return rawget(self, "__d")
end

local function checkType(expected, value, class, key)
	local actual = rbxtype(value)
	if expected == "Instance" then
		assert(value == nil or actual == "Instance", class .. "." .. key .. " expects Instance")
		return
	end
	if expected:sub(1, 5) == "Enum." then
		assert(actual == "EnumItem" and value.EnumTypeName == expected:sub(6), class .. "." .. key .. " expects " .. expected .. ", got " .. tostring(value))
		return
	end
	assert(actual == expected, class .. "." .. key .. " expects " .. expected .. ", got " .. actual)
	if actual == "number" then
		assert(value == value and value ~= math.huge and value ~= -math.huge, class .. "." .. key .. " got NaN or inf")
	end
end

local function event(self, name)
	local d = data(self)
	d.signals[name] = d.signals[name] or newSignal()
	return d.signals[name]
end

instanceMT.__index = function(self, key)
	local d = data(self)
	if methods[key] then
		return methods[key]
	end
	if d.extraMethods and d.extraMethods[key] then
		return d.extraMethods[key]
	end
	if d.schema.props[key] then
		if key == "AbsoluteSize" then
			if d.class == "ScreenGui" then
				return vec2(mock.viewport[1], mock.viewport[2])
			end
			return d.bounds and vec2(d.bounds[3], d.bounds[4]) or vec2(200, 30)
		end
		if key == "AbsolutePosition" then
			return d.bounds and vec2(d.bounds[1], d.bounds[2]) or vec2(0, 0)
		end
		return d.props[key]
	end
	if key == "Destroying" or table.find(d.schema.events, key) or (d.schema.extra and table.find(d.schema.extra, key)) then
		return event(self, key)
	end
	if d.custom and d.custom[key] ~= nil then
		return d.custom[key]
	end
	for _, child in ipairs(d.children) do
		if data(child).props.Name == key then
			return child
		end
	end
	error(tostring(key) .. " is not a valid member of " .. d.class .. " \"" .. tostring(d.props.Name) .. "\"", 2)
end

instanceMT.__newindex = function(self, key, value)
	local d = data(self)
	if d.custom and d.customWritable and d.customWritable[key] then
		d.custom[key] = value
		return
	end
	local expected = d.schema.props[key]
	if not expected then
		error(tostring(key) .. " is not a valid member of " .. d.class, 2)
	end
	assert(expected ~= READ, d.class .. "." .. key .. " is read only")
	checkType(expected, value, d.class, key)
	if key == "Parent" then
		assert(not d.destroyed or value == nil, "The Parent property of " .. d.class .. " is locked")
		local old = d.props.Parent
		if old then
			local list = data(old).children
			local i = table.find(list, self)
			if i then
				table.remove(list, i)
			end
		end
		d.props.Parent = value
		if value then
			table.insert(data(value).children, self)
		end
		return
	end
	local old = d.props[key]
	d.props[key] = value
	if old ~= value and d.changed[key] then
		d.changed[key]:Fire()
	end
end

local function instance(class, name)
	local schema = CLASSES[class]
	assert(schema, "Unable to create an Instance of type \"" .. tostring(class) .. "\"")
	local props = { Name = name or class }
	for key in pairs(schema.props) do
		local default = DEFAULTS[key]
		if key == "Size" and schema.props.Size == "UDim2" then
			props[key] = udim2(0, 0, 0, 0)
		elseif key == "Size" then
			props[key] = 0
		elseif key == "Position" then
			props[key] = udim2(0, 0, 0, 0)
		elseif key == "AutomaticSize" then
			props[key] = Enum.AutomaticSize.None
		elseif key == "Transparency" and class == "UIGradient" then
			props[key] = nil
		elseif default ~= nil and key ~= "Size" then
			props[key] = default
		end
	end
	return setmetatable({ __d = { class = class, schema = schema, props = props, children = {}, signals = {}, changed = {}, attributes = {} } }, instanceMT)
end
mock.instance = instance
_G.Instance = { new = function(class)
	assert(class ~= "Player" and class ~= "Service" and class ~= "PlayerGui", "cannot create " .. class)
	return instance(class)
end }

function methods:GetChildren()
	return table.clone(data(self).children)
end
function methods:GetDescendants()
	local out = {}
	local function walk(node)
		for _, child in ipairs(data(node).children) do
			out[#out + 1] = child
			walk(child)
		end
	end
	walk(self)
	return out
end
function methods:FindFirstChild(name, recursive)
	for _, child in ipairs(recursive and self:GetDescendants() or data(self).children) do
		if data(child).props.Name == name then
			return child
		end
	end
	return nil
end
function methods:FindFirstChildOfClass(class)
	for _, child in ipairs(data(self).children) do
		if data(child).class == class then
			return child
		end
	end
	return nil
end
function methods:WaitForChild(name, timeout)
	local found = self:FindFirstChild(name)
	if not found and timeout then
		task.wait(timeout)
		found = self:FindFirstChild(name)
	end
	assert(found or timeout, "infinite yield on WaitForChild " .. tostring(name))
	return found
end
function methods:IsA(class)
	local own = data(self).class
	if class == "Instance" or own == class then
		return true
	end
	if class == "GuiObject" then
		return data(self).schema.props.Position ~= nil
	end
	if class == "GuiButton" then
		return own == "TextButton"
	end
	return false
end
function methods:GetPropertyChangedSignal(name)
	local d = data(self)
	assert(d.schema.props[name], name .. " is not a valid property of " .. d.class)
	d.changed[name] = d.changed[name] or newSignal()
	return d.changed[name]
end
function methods:Destroy()
	local d = data(self)
	if d.destroyed then
		return
	end
	local function destroy(node)
		local nd = data(node)
		nd.destroyed = true
		if nd.signals.Destroying then
			nd.signals.Destroying:Fire()
		end
		for _, child in ipairs(table.clone(nd.children)) do
			destroy(child)
		end
		for _, signal in pairs(nd.signals) do
			for _, c in ipairs(table.clone(signal.list)) do
				c:Disconnect()
			end
		end
		for _, signal in pairs(nd.changed) do
			for _, c in ipairs(table.clone(signal.list)) do
				c:Disconnect()
			end
		end
	end
	self.Parent = nil
	destroy(self)
end
function methods:CaptureFocus()
	mock.focused = self
end
function methods:ReleaseFocus()
	mock.focused = nil
end
function methods:SetAttribute(name, value)
	data(self).attributes[name] = value
end
function methods:GetAttribute(name)
	return data(self).attributes[name]
end

function mock.isDestroyed(i)
	return data(i).destroyed == true
end
function mock.class(i)
	return data(i).class
end
function mock.setBounds(i, x, y, w, h)
	data(i).bounds = { x, y, w, h }
end

------------------------------------------------------------------------------ JSON
local function jsonEncode(value)
	local kind = rbxtype(value)
	if value == nil then
		return "null"
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "number" then
		assert(value == value and value ~= math.huge and value ~= -math.huge, "cannot encode NaN/inf")
		return math.type(value) == "integer" and tostring(value) or string.format("%.14g", value)
	elseif kind == "string" then
		return '"' .. value:gsub('[%c"\\]', function(c)
			local map = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
			return map[c] or string.format("\\u%04x", string.byte(c))
		end) .. '"'
	elseif kind == "table" then
		local n, count = #value, 0
		for _ in pairs(value) do
			count = count + 1
		end
		local parts = {}
		if count == n then
			for i = 1, n do
				parts[i] = jsonEncode(value[i])
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		for k, v in pairs(value) do
			assert(type(k) == "string", "cannot encode mixed table keys")
			parts[#parts + 1] = jsonEncode(k) .. ":" .. jsonEncode(v)
		end
		table.sort(parts)
		return "{" .. table.concat(parts, ",") .. "}"
	end
	error("cannot JSON encode " .. kind)
end

local function jsonDecode(text)
	local pos = 1
	local function ws()
		pos = text:find("[^%s]", pos) or #text + 1
	end
	local value
	local function str()
		local out = {}
		pos = pos + 1
		while true do
			local c = text:sub(pos, pos)
			assert(c ~= "", "unterminated string")
			if c == '"' then
				pos = pos + 1
				return table.concat(out)
			end
			if c == "\\" then
				local e = text:sub(pos + 1, pos + 1)
				if e == "u" then
					out[#out + 1] = utf8.char(tonumber(text:sub(pos + 2, pos + 5), 16))
					pos = pos + 6
				else
					local map = { n = "\n", t = "\t", r = "\r", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
					out[#out + 1] = assert(map[e], "bad escape")
					pos = pos + 2
				end
			else
				out[#out + 1] = c
				pos = pos + 1
			end
		end
	end
	function value()
		ws()
		local c = text:sub(pos, pos)
		if c == "{" then
			local out = {}
			pos = pos + 1
			ws()
			if text:sub(pos, pos) == "}" then
				pos = pos + 1
				return out
			end
			while true do
				ws()
				assert(text:sub(pos, pos) == '"', "expected key")
				local k = str()
				ws()
				assert(text:sub(pos, pos) == ":", "expected colon")
				pos = pos + 1
				out[k] = value()
				ws()
				local n = text:sub(pos, pos)
				pos = pos + 1
				if n == "}" then
					return out
				end
				assert(n == ",", "expected comma")
			end
		elseif c == "[" then
			local out = {}
			pos = pos + 1
			ws()
			if text:sub(pos, pos) == "]" then
				pos = pos + 1
				return out
			end
			while true do
				out[#out + 1] = value()
				ws()
				local n = text:sub(pos, pos)
				pos = pos + 1
				if n == "]" then
					return out
				end
				assert(n == ",", "expected comma")
			end
		elseif c == '"' then
			return str()
		elseif text:sub(pos, pos + 3) == "true" then
			pos = pos + 4
			return true
		elseif text:sub(pos, pos + 4) == "false" then
			pos = pos + 5
			return false
		elseif text:sub(pos, pos + 3) == "null" then
			pos = pos + 4
			return nil
		end
		local num = text:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
		assert(num, "unexpected character in JSON")
		pos = pos + #num
		return tonumber(num)
	end
	local result = value()
	ws()
	assert(pos > #text, "trailing data in JSON")
	return result
end

------------------------------------------------------------------------------ Services
local services = {}
local function service(name, custom, writable)
	local s = instance("Service", name)
	data(s).custom = custom or {}
	data(s).customWritable = writable
	services[name] = s
	return s
end

local playerGui = instance("PlayerGui", "PlayerGui")
local player = instance("Player", "Omartf14")
player.UserId = 123456789
player.DisplayName = "Omar"
player.AccountAge = 420
player.MembershipType = Enum.MembershipType.None
player.LocaleId = "en-us"
player.HasVerifiedBadge = false
playerGui.Parent = player
mock.player, mock.playerGui = player, playerGui

service("Players", { LocalPlayer = player, PlayerRemoving = newSignal() }, { LocalPlayer = true })

local tweens = {}
mock.tweenCount = 0
service("TweenService", {
	Create = function(_, target, info, goals)
		assert(rbxtype(target) == "Instance", "TweenService:Create needs an Instance")
		assert(rbxtype(info) == "TweenInfo", "TweenService:Create needs TweenInfo")
		local d = data(target)
		for key, goal in pairs(goals) do
			local expected = d.schema.props[key]
			assert(expected and expected ~= READ, "cannot tween " .. tostring(key) .. " on " .. d.class)
			checkType(expected, goal, d.class, key)
			local kind = rbxtype(goal)
			assert(kind == "number" or kind == "boolean" or kind == "Color3" or kind == "UDim" or kind == "UDim2" or kind == "Vector2", "type not tweenable: " .. kind)
		end
		local tween = { Completed = newSignal() }
		local token
		local function finish(state)
			token = nil
			tweens[tween] = nil
			tween.Completed:Fire(state)
		end
		function tween:Play()
			mock.tweenCount = mock.tweenCount + 1
			for other, entry in pairs(tweens) do
				if entry.target == target and other ~= tween then
					for key in pairs(goals) do
						if entry.goals[key] ~= nil then
							other:Cancel()
							break
						end
					end
				end
			end
			tweens[tween] = { target = target, goals = goals }
			for key, goal in pairs(goals) do
				target[key] = goal
			end
			if info.RepeatCount >= 0 then
				token = {}
				local mine = token
				task.delay(info.Time, function()
					if token == mine then
						finish(Enum.PlaybackState.Completed)
					end
				end)
			end
		end
		function tween:Cancel()
			if tweens[tween] then
				finish(Enum.PlaybackState.Cancelled)
			end
		end
		return tween
	end,
})
mock.activeTweens = tweens

local uis = service("UserInputService", {
	InputBegan = newSignal(), InputChanged = newSignal(), InputEnded = newSignal(),
	TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true,
	GetFocusedTextBox = function()
		return mock.focused
	end,
}, { TouchEnabled = true, KeyboardEnabled = true, MouseEnabled = true })
mock.uis = uis

mock.country = "HN"
service("LocalizationService", {
	RobloxLocaleId = "en-us",
	GetCountryRegionForPlayerAsync = function()
		if mock.country == nil then
			error("country unavailable")
		end
		return mock.country
	end,
}, { RobloxLocaleId = true })
service("HttpService", {
	JSONEncode = function(_, v)
		return jsonEncode(v)
	end,
	JSONDecode = function(_, s)
		return jsonDecode(s)
	end,
})
service("ContentProvider", {
	PreloadAsync = function(_, list, callback)
		for _, uri in ipairs(list) do
			if callback then
				callback(uri, mock.failAssets and Enum.AssetFetchStatus.Failure or Enum.AssetFetchStatus.Success)
			end
		end
	end,
})
service("Lighting")
service("ReplicatedStorage")
service("GuiService", { ReducedMotionEnabled = false }, { ReducedMotionEnabled = true })
mock.datastore = {}
service("DataStoreService", {
	GetDataStore = function(_, name)
		local store = {}
		function store:GetAsync(key)
			return mock.datastore[name .. "/" .. key]
		end
		function store:SetAsync(key, value)
			assert(type(value) == "string", "DataStore value")
			mock.datastore[name .. "/" .. key] = value
		end
		return store
	end,
})

_G.game = { GetService = function(_, name)
	return services[name] or error("unknown service " .. tostring(name))
end }
mock.services = services

-- RemoteFunction bridge: client InvokeServer calls the server's OnServerInvoke.
function mock.newRemote()
	local remote = instance("RemoteFunction", "RemoteFunction")
	local d = data(remote)
	d.custom = {}
	d.customWritable = { OnServerInvoke = true }
	d.extraMethods = {
		InvokeServer = function(self, ...)
			local handler = data(self).custom.OnServerInvoke
			assert(handler, "OnServerInvoke not set")
			return handler(player, ...)
		end,
	}
	return remote
end
local createInstance = _G.Instance.new
_G.Instance.new = function(class)
	if class == "RemoteFunction" then
		return mock.newRemote()
	end
	return createInstance(class)
end

------------------------------------------------------------------------------ Input helpers
function mock.input(inputType, x, y, keyCode)
	return { UserInputType = inputType, Position = Vector3.new(x or 0, y or 0, 0), KeyCode = keyCode or Enum.KeyCode.Unknown }
end
function mock.key(code, processed)
	uis.InputBegan:Fire(mock.input(Enum.UserInputType.Keyboard, 0, 0, code), processed or false)
	uis.InputEnded:Fire(mock.input(Enum.UserInputType.Keyboard, 0, 0, code), false)
end
function mock.press(target, x, y, touch)
	local kind = touch and Enum.UserInputType.Touch or Enum.UserInputType.MouseButton1
	local input = mock.input(kind, x, y)
	target.InputBegan:Fire(input)
	uis.InputBegan:Fire(input, false)
	return input
end
function mock.move(input, x, y)
	input.Position = Vector3.new(x, y, 0)
	if input.UserInputType == Enum.UserInputType.Touch then
		uis.InputChanged:Fire(input, false)
	else
		uis.InputChanged:Fire(mock.input(Enum.UserInputType.MouseMovement, x, y), false)
	end
end
function mock.release(input, target)
	uis.InputEnded:Fire(input, false)
	if target and not mock.isDestroyed(target) then
		target.InputEnded:Fire(input)
	end
end
function mock.click(button)
	assert(button, "click: no button")
	button.Activated:Fire()
end
function mock.focusLost(box, text, enter)
	box.Text = text
	box.FocusLost:Fire(enter == true)
end
function mock.setViewport(w, h)
	mock.viewport = { w, h }
	for _, child in ipairs(playerGui:GetChildren()) do
		child:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	end
end
function mock.connectionCount()
	local total = 0
	for _, name in ipairs({ "InputBegan", "InputChanged", "InputEnded" }) do
		total = total + #uis[name].list
	end
	return total
end

------------------------------------------------------------------------------ Module tree
local sources, cache, loading = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }), {}

local function readFile(path)
	local f = assert(io.open(path, "r"))
	local s = f:read("a")
	f:close()
	return s
end

function mock.loadTree(dir)
	local list = {}
	local pipe = assert(io.popen("find '" .. dir .. "' -name '*.lua' | sort"))
	for line in pipe:lines() do
		list[#list + 1] = line
	end
	pipe:close()
	assert(#list > 0, "no sources in " .. dir)
	local rootName = dir:match("([^/]+)$")
	local root = instance("ModuleScript", rootName)
	local function child(parent, name, class)
		local found = parent:FindFirstChild(name)
		if not found then
			found = instance(class, name)
			found.Parent = parent
		end
		return found
	end
	table.sort(list, function(a, b)
		local ai, bi = a:match("/init%.lua$") and 0 or 1, b:match("/init%.lua$") and 0 or 1
		if ai ~= bi then
			return ai < bi
		end
		return a < b
	end)
	for _, path in ipairs(list) do
		local rel = path:sub(#dir + 2)
		local parts = {}
		for part in rel:gmatch("[^/]+") do
			parts[#parts + 1] = part
		end
		local node = root
		for i = 1, #parts - 1 do
			local existing = node:FindFirstChild(parts[i])
			if not existing then
				local hasInit = io.open(dir .. "/" .. table.concat(parts, "/", 1, i) .. "/init.lua")
				if hasInit then
					hasInit:close()
				end
				existing = child(node, parts[i], hasInit and "ModuleScript" or "Folder")
			end
			node = existing
		end
		local file = parts[#parts]
		local module = file == "init.lua" and node or child(node, (file:gsub("%.lua$", "")), "ModuleScript")
		sources[module] = path
	end
	return root
end

function mock.require(module)
	assert(rbxtype(module) == "Instance" and mock.class(module) == "ModuleScript", "require needs a ModuleScript, got " .. tostring(module))
	if cache[module] then
		return cache[module].value
	end
	local path = assert(sources[module], "no source for module " .. module.Name)
	assert(not loading[module], "recursive require of " .. path)
	loading[module] = true
	local env = setmetatable({ script = module, require = mock.require }, { __index = _G, __newindex = function(_, key)
		error("accidental global: " .. tostring(key) .. " in " .. path, 2)
	end })
	local chunk = assert(load(readFile(path), "@" .. path, "t", env))
	local value = chunk()
	loading[module] = nil
	cache[module] = { value = value }
	return value
end

function mock.runScript(path)
	local env = setmetatable({ require = mock.require }, { __index = _G })
	assert(load(readFile(path), "@" .. path, "t", env))()
end

return mock
