-- NexoR | Core/Themes | Origin: theme-tag registry pattern adapted from WindUI (re-implemented); themes are NexoR's own.
local Signal = require(script.Parent.Signal)

local Themes = {}

local COLOR_KEYS = {
	"Primary", "Secondary", "Light", "Background", "Surface", "Panel", "Element",
	"Border", "Text", "SubText", "Success", "Error", "Warning", "Info",
}
local NUMBER_KEYS = {
	WindowTransparency = { 0, 0.9 },
	BackgroundTransparency = { 0, 0.9 },
	ElementTransparency = { 0, 0.9 },
	CornerRadius = { 0, 20 },
	Spacing = { 2, 16 },
}

Themes.Fonts = {
	["Builder Sans"] = { "BuilderSans", "BuilderSansMedium", "BuilderSansBold" },
	["Gotham"] = { "Gotham", "GothamMedium", "GothamBold" },
	["Source Sans"] = { "SourceSans", "SourceSansSemibold", "SourceSansBold" },
}
Themes.FontOrder = { "Builder Sans", "Gotham", "Source Sans" }

local function hex(value)
	return Color3.fromHex(value)
end

local BASE = {
	Primary = hex("FF6A00"), Secondary = hex("D94A00"), Light = hex("FF8C32"),
	Background = hex("080808"), Surface = hex("101010"), Panel = hex("151515"), Element = hex("1B1B1B"),
	Border = hex("292929"), Text = hex("FFFFFF"), SubText = hex("A0A0A0"),
	Success = hex("30A46C"), Error = hex("E5484D"), Warning = hex("F5C518"), Info = hex("4C9AFF"),
	WindowTransparency = 0, BackgroundTransparency = 0, ElementTransparency = 0,
	BordersVisible = true, CornerRadius = 8, Spacing = 8, FontFamily = "Builder Sans",
}

local function extend(changes)
	local theme = table.clone(BASE)
	for key, value in pairs(changes) do
		theme[key] = value
	end
	return theme
end

Themes.Presets = {
	["NexoR Orange"] = extend({}),
	["Dark Modern"] = extend({
		Primary = hex("5B8CFF"), Secondary = hex("3A66D6"), Light = hex("8FB0FF"),
		Background = hex("0F1115"), Surface = hex("14171D"), Panel = hex("1A1E26"), Element = hex("222732"),
		Border = hex("303744"), SubText = hex("9AA3B2"), CornerRadius = 10,
	}),
	["Midnight"] = extend({
		Primary = hex("8B7CFF"), Secondary = hex("5E4FD8"), Light = hex("ADA2FF"),
		Background = hex("060916"), Surface = hex("0B1024"), Panel = hex("10162E"), Element = hex("171F3D"),
		Border = hex("27315A"), SubText = hex("97A0C3"),
	}),
	["Liquid Glass"] = extend({
		Primary = hex("FF8C32"), Secondary = hex("FF6A00"), Light = hex("FFB578"),
		Background = hex("1C1D22"), Surface = hex("2A2C33"), Panel = hex("30323A"), Element = hex("3A3D46"),
		Border = hex("8E929E"), SubText = hex("C4C7CF"),
		WindowTransparency = 0.12, BackgroundTransparency = 0.35, ElementTransparency = 0.35, CornerRadius = 14,
	}),
	["Minimal"] = extend({
		Primary = hex("EDEDED"), Secondary = hex("BDBDBD"), Light = hex("FFFFFF"),
		Background = hex("0C0C0C"), Surface = hex("0C0C0C"), Panel = hex("101010"), Element = hex("141414"),
		Border = hex("232323"), SubText = hex("8F8F8F"), CornerRadius = 4, Spacing = 6,
	}),
}
Themes.Order = { "NexoR Orange", "Dark Modern", "Midnight", "Liquid Glass", "Minimal" }
local BUILT_IN = table.clone(Themes.Order)

local function validValue(key, value)
	if table.find(COLOR_KEYS, key) then
		return typeof(value) == "Color3"
	end
	local range = NUMBER_KEYS[key]
	if range then
		return typeof(value) == "number" and value >= range[1] and value <= range[2]
	end
	if key == "BordersVisible" then
		return typeof(value) == "boolean"
	end
	if key == "FontFamily" then
		return Themes.Fonts[value] ~= nil
	end
	return false
end

-- Library-wide registration for developer themes. Missing keys fall back to NexoR Orange.
function Themes.Register(name, definition)
	assert(typeof(name) == "string" and name ~= "", "theme name required")
	assert(not table.find(BUILT_IN, name), "built-in themes cannot be replaced")
	local theme = table.clone(BASE)
	for key, value in pairs(definition or {}) do
		if validValue(key, value) then
			theme[key] = value
		else
			warn("[NexoR] ignored invalid theme value: " .. tostring(key))
		end
	end
	if not Themes.Presets[name] then
		table.insert(Themes.Order, name)
	end
	Themes.Presets[name] = theme
end

-- WCAG relative luminance, used to pick readable text on accent fills.
function Themes.TextOn(color)
	local function channel(c)
		return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
	end
	local luminance = 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
	return luminance > 0.18 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end

local function font(name)
	local ok, item = pcall(function()
		return Enum.Font[name]
	end)
	return ok and item or Enum.Font.Gotham
end

local function serialize(values)
	local out = {}
	for key, value in pairs(values) do
		out[key] = typeof(value) == "Color3" and ("#" .. value:ToHex()) or value
	end
	return out
end

local function deserialize(data)
	local out = {}
	if typeof(data) ~= "table" then
		return out
	end
	for key, value in pairs(data) do
		if table.find(COLOR_KEYS, key) and typeof(value) == "string" then
			local ok, color = pcall(Color3.fromHex, value)
			value = ok and color or nil
		end
		if value ~= nil and validValue(key, value) then
			out[key] = value
		end
	end
	return out
end

local Manager = {}
Manager.__index = Manager

function Themes.new(name)
	local self = setmetatable({ Name = "NexoR Orange", Overrides = {}, Custom = {}, Current = {}, Changed = Signal.new(), _bindings = {} }, Manager)
	if Themes.Presets[name] then
		self.Name = name
	end
	self:_rebuild()
	return self
end

function Manager:Resolve(name)
	return self.Custom[name] or Themes.Presets[name]
end

function Manager:List()
	local names = table.clone(Themes.Order)
	local custom = {}
	for name in pairs(self.Custom) do
		table.insert(custom, name)
	end
	table.sort(custom)
	for _, name in ipairs(custom) do
		table.insert(names, name)
	end
	return names
end

function Manager:_rebuild()
	local current = table.clone(self:Resolve(self.Name) or BASE)
	for key, value in pairs(self.Overrides) do
		current[key] = value
	end
	local set = Themes.Fonts[current.FontFamily] or Themes.Fonts["Builder Sans"]
	current.Font, current.FontMedium, current.FontBold = font(set[1]), font(set[2]), font(set[3])
	current.OnPrimary = Themes.TextOn(current.Primary)
	current.ElementHover = current.Element:Lerp(current.Text, 0.06)
	current.BorderTransparency = current.BordersVisible and 0 or 1
	self.Current = current
end

local function apply(instance, map, current)
	for property, key in pairs(map) do
		local value
		if typeof(key) == "function" then
			value = key(current)
		else
			value = current[key]
		end
		if value ~= nil then
			instance[property] = value
		end
	end
end

-- Bind instance properties to theme keys (string) or functions of the theme table.
function Manager:Bind(instance, map)
	local existing = self._bindings[instance]
	if existing then
		for property, key in pairs(map) do
			existing[property] = key
		end
	else
		self._bindings[instance] = table.clone(map)
		instance.Destroying:Connect(function()
			self._bindings[instance] = nil
		end)
	end
	apply(instance, map, self.Current)
	return instance
end

function Manager:Refresh(instance)
	local map = self._bindings[instance]
	if map then
		apply(instance, map, self.Current)
	end
end

function Manager:Update()
	self:_rebuild()
	for instance, map in pairs(self._bindings) do
		apply(instance, map, self.Current)
	end
	self.Changed:Fire(self.Current)
end

function Manager:SetTheme(name)
	if not self:Resolve(name) then
		return false
	end
	self.Name = name
	self.Overrides = {}
	self:Update()
	return true
end

function Manager:Override(key, value)
	if not validValue(key, value) then
		warn("[NexoR] invalid theme override: " .. tostring(key))
		return false
	end
	self.Overrides[key] = value
	self:Update()
	return true
end

function Manager:ClearOverrides()
	self.Overrides = {}
	self:Update()
end

local function values(theme)
	local out = {}
	for key in pairs(BASE) do
		out[key] = theme[key]
	end
	return out
end

function Manager:SaveCustom(name)
	if typeof(name) ~= "string" then
		return false
	end
	name = name:match("^%s*(.-)%s*$")
	if name == "" or #name > 40 or Themes.Presets[name] then
		return false
	end
	self.Custom[name] = values(self.Current)
	self.Name = name
	self.Overrides = {}
	self:Update()
	return true
end

function Manager:DeleteCustom(name)
	if not self.Custom[name] then
		return false
	end
	self.Custom[name] = nil
	if self.Name == name then
		self:SetTheme("NexoR Orange")
	end
	return true
end

function Manager:Export()
	local custom = {}
	for name, theme in pairs(self.Custom) do
		custom[name] = serialize(theme)
	end
	return { name = self.Name, overrides = serialize(self.Overrides), custom = custom }
end

-- Adds saved custom themes without changing the current selection.
function Manager:ImportCustom(custom)
	if typeof(custom) ~= "table" then
		return
	end
	for name, stored in pairs(custom) do
		if typeof(name) == "string" and not Themes.Presets[name] then
			local theme = table.clone(BASE)
			for key, value in pairs(deserialize(stored)) do
				theme[key] = value
			end
			self.Custom[name] = theme
		end
	end
	self:Update()
end

function Manager:Import(data)
	if typeof(data) ~= "table" then
		return
	end
	self:ImportCustom(data.custom)
	if typeof(data.name) == "string" and self:Resolve(data.name) then
		self.Name = data.name
	end
	self.Overrides = deserialize(data.overrides)
	self:Update()
end

return Themes
