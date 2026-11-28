-- NexoR | Core/Animations | Origin: original NexoR module (TweenService).
local TweenService = game:GetService("TweenService")
local Signal = require(script.Parent.Signal)

local Animations = {}

Animations.Types = {
	"WindowOpen", "WindowClose", "TabTransition", "ButtonHover", "ButtonClick",
	"Toggle", "DropdownOpen", "Notification", "Popup", "Element",
}
Animations.Styles = { "Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Exponential", "Circular", "Back", "Bounce", "Elastic" }
Animations.Directions = { "In", "Out", "InOut" }

local DEFAULTS = {
	WindowOpen = { 0.32, "Quint", "Out" }, WindowClose = { 0.2, "Quint", "In" },
	TabTransition = { 0.2, "Quad", "Out" }, ButtonHover = { 0.12, "Quad", "Out" },
	ButtonClick = { 0.08, "Quad", "Out" }, Toggle = { 0.18, "Quint", "Out" },
	DropdownOpen = { 0.2, "Quint", "Out" }, Notification = { 0.3, "Back", "Out" },
	Popup = { 0.22, "Back", "Out" }, Element = { 0.18, "Quad", "Out" },
}

local function defaults()
	local out = {}
	for kind, d in pairs(DEFAULTS) do
		out[kind] = { Duration = d[1], Style = d[2], Direction = d[3], Enabled = true }
	end
	return out
end

local Animator = {}
Animator.__index = Animator

function Animations.new()
	return setmetatable({ Enabled = true, Intensity = 1, Settings = defaults(), Changed = Signal.new() }, Animator)
end

function Animator:IsEnabled(kind)
	local setting = self.Settings[kind]
	return self.Enabled and setting ~= nil and setting.Enabled and setting.Duration > 0
end

-- Travel distance or scale amount, multiplied by intensity (0 when that animation is off).
function Animator:Offset(amount, kind)
	if kind and not self:IsEnabled(kind) then
		return 0
	end
	return amount * self.Intensity
end

function Animator:Play(kind, instance, goals, onDone)
	if not self:IsEnabled(kind) then
		for property, value in pairs(goals) do
			instance[property] = value
		end
		if onDone then
			onDone()
		end
		return nil
	end
	local setting = self.Settings[kind]
	local info = TweenInfo.new(setting.Duration, Enum.EasingStyle[setting.Style], Enum.EasingDirection[setting.Direction])
	local tween = TweenService:Create(instance, info, goals)
	if onDone then
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end
	tween:Play()
	return tween
end

function Animator:Set(kind, field, value)
	local setting = self.Settings[kind]
	if not setting then
		return false
	end
	local valid = (field == "Duration" and typeof(value) == "number" and value >= 0 and value <= 2)
		or (field == "Style" and table.find(Animations.Styles, value) ~= nil)
		or (field == "Direction" and table.find(Animations.Directions, value) ~= nil)
		or (field == "Enabled" and typeof(value) == "boolean")
	if not valid then
		return false
	end
	setting[field] = value
	self.Changed:Fire()
	return true
end

function Animator:SetEnabled(value)
	self.Enabled = value == true
	self.Changed:Fire()
end

function Animator:SetIntensity(value)
	if typeof(value) == "number" then
		self.Intensity = math.clamp(value, 0, 2)
		self.Changed:Fire()
	end
end

function Animator:Reset()
	self.Enabled, self.Intensity, self.Settings = true, 1, defaults()
	self.Changed:Fire()
end

function Animator:Export()
	local settings = {}
	for kind, setting in pairs(self.Settings) do
		settings[kind] = table.clone(setting)
	end
	return { enabled = self.Enabled, intensity = self.Intensity, settings = settings }
end

function Animator:Import(data)
	if typeof(data) ~= "table" then
		return
	end
	if typeof(data.enabled) == "boolean" then
		self.Enabled = data.enabled
	end
	self:SetIntensity(data.intensity)
	if typeof(data.settings) == "table" then
		for kind, setting in pairs(data.settings) do
			if typeof(setting) == "table" then
				for field, value in pairs(setting) do
					self:Set(kind, field, value)
				end
			end
		end
	end
	self.Changed:Fire()
end

return Animations
