--[[
	NexoR UI Library v1.0.0
	Developer and owner: Omartf14
	A client-side Roblox UI library (Luau), distributed as a single file through GitHub.
	Load it with loader/loader.lua; see README.md.
	NexoR — Designed by Omartf14.
]]
local Players = game:GetService("Players")

local Core = script.Core
local Components = script.Components
local Window = require(Core.Window)
local Themes = require(Core.Themes)
local Localization = require(Core.Localization)
local RankSystem = require(Core.RankSystem)
local Container = require(Components.Container)
local Ranks = require(script.Config.Ranks)

for _, name in ipairs({
	"Button", "Toggle", "Slider", "Dropdown", "MultiDropdown", "Textbox", "Keybind", "ColorPicker",
	"Label", "Paragraph", "Separator", "Badge", "InfoPanel", "ProgressBar", "Loader", "Section", "Search",
}) do
	Container.Register(name, require(Components[name]))
end

local NexoR = {
	Version = "1.0.0",
	Author = "Omartf14",
	Windows = {},
	Ranks = RankSystem.Ranks,
	Themes = Themes.Order,
	Languages = Localization.Languages,
}

-- config: Title, Author, Version, Theme, Language, Size (Vector2), ToggleKey, Blur, UIScale,
-- BuiltInPages (default true), ConfigKey, Storage (adapter), Parent
function NexoR:CreateWindow(config)
	local window = Window.new(self, config or {})
	table.insert(self.Windows, window)
	return window
end

function NexoR:RegisterTheme(name, definition)
	Themes.Register(name, definition)
end

function NexoR:AddTranslations(code, entries)
	Localization.AddTranslations(code, entries)
end

-- Future Discord verification: fn(player) -> boolean. Can only grant "Member".
function NexoR:SetVerificationProvider(fn)
	RankSystem.SetVerificationProvider(fn)
end

function NexoR:GetRank(player)
	return RankSystem.Resolve(player or Players.LocalPlayer, Ranks)
end

-- Notifies through the most recently created window.
function NexoR:Notify(options)
	local window = self.Windows[#self.Windows]
	return window and window:Notify(options)
end

function NexoR:Destroy()
	for _, window in ipairs(table.clone(self.Windows)) do
		window:Destroy()
	end
end

return NexoR
