-- NexoR | Core/Localization | Origin: original NexoR module.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local Signal = require(script.Parent.Signal)

local Localization = {}
Localization.Languages = { "en", "es", "pt", "fr", "de", "it", "ru", "ja", "ko", "zh" }
Localization.Names = {
	en = "English", es = "Español", pt = "Português", fr = "Français", de = "Deutsch",
	it = "Italiano", ru = "Русский", ja = "日本語", ko = "한국어", zh = "中文",
}

local dictionaries = {}
for _, code in ipairs(Localization.Languages) do
	dictionaries[code] = require(script.Parent.Parent.Locales[code])
end
Localization.Dictionaries = dictionaries

-- Add or replace strings for one language (used for developer keys).
function Localization.AddTranslations(code, entries)
	assert(dictionaries[code], "unsupported language code: " .. tostring(code))
	local merged = table.clone(dictionaries[code])
	for key, text in pairs(entries) do
		merged[key] = text
	end
	dictionaries[code] = merged
end

function Localization.CodeFromLocale(localeId)
	if typeof(localeId) ~= "string" then
		return nil
	end
	local code = string.lower(localeId):match("^(%a%a)")
	return code and dictionaries[code] and code or nil
end

function Localization.DetectLocale()
	local player = Players.LocalPlayer
	if player then
		local ok, locale = pcall(function()
			return player.LocaleId
		end)
		if ok and typeof(locale) == "string" and locale ~= "" then
			return locale
		end
	end
	local ok, locale = pcall(function()
		return LocalizationService.RobloxLocaleId
	end)
	return ok and locale or "en-us"
end

local Manager = {}
Manager.__index = Manager

function Localization.new(preference)
	local self = setmetatable({ Preference = "auto", Language = "en", Changed = Signal.new(), _bound = {}, _watched = {} }, Manager)
	if preference and preference ~= "auto" and dictionaries[preference] then
		self.Preference = preference
		self.Language = preference
	else
		self.Language = Localization.CodeFromLocale(Localization.DetectLocale()) or "en"
	end
	return self
end

function Manager:SetLanguage(preference)
	if preference ~= "auto" and not dictionaries[preference] then
		return false
	end
	self.Preference = preference
	if preference == "auto" then
		self.Language = Localization.CodeFromLocale(Localization.DetectLocale()) or "en"
	else
		self.Language = preference
	end
	for _, update in pairs(table.clone(self._bound)) do
		update()
	end
	self.Changed:Fire(self.Language)
	return true
end

-- The central Translate function. Missing keys fall back to English, then to the key itself.
function Manager:Translate(key, ...)
	local text = dictionaries[self.Language][key] or dictionaries.en[key] or key
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, text, ...)
		return ok and formatted or text
	end
	return text
end

-- Run fn(self) now and again whenever the language changes.
function Manager:BindFn(instance, fn)
	if not self._watched[instance] then
		self._watched[instance] = true
		instance.Destroying:Connect(function()
			self._bound[instance] = nil
			self._watched[instance] = nil
		end)
	end
	local function update()
		fn(self)
	end
	self._bound[instance] = update
	update()
end

function Manager:Bind(instance, property, key, ...)
	local args = table.pack(...)
	self:BindFn(instance, function(loc)
		instance[property] = loc:Translate(key, table.unpack(args, 1, args.n))
	end)
end

function Manager:Unbind(instance)
	self._bound[instance] = nil
end

return Localization
