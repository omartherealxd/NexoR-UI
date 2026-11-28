-- NexoR | Pages | Origin: original NexoR module. Built-in tabs, in order.
local PAGES = {
	{ "Dashboard", "tab.dashboard", "home", "Dashboard" },
	{ "UI Components", "tab.components", "grid", "UIComponents" },
	{ "Appearance", "tab.appearance", "sliders", "Appearance" },
	{ "Theme Studio", "tab.themes", "palette", "ThemeStudio" },
	{ "Animation Studio", "tab.animations", "motion", "AnimationStudio" },
	{ "Mobile HUD", "tab.mobile", "phone", "MobileHUD" },
	{ "Configuration Manager", "tab.configs", "save", "ConfigurationManager" },
	{ "Notification Center", "tab.notifications", "bell", "NotificationCenter" },
	{ "Settings", "tab.settings", "gear", "Settings" },
	{ "About NexoR", "tab.about", "info", "About" },
}

local builders = {}
for _, page in ipairs(PAGES) do
	builders[page[4]] = require(script[page[4]])
end

return function(window)
	for order, page in ipairs(PAGES) do
		local tab = window.Navigation:AddTab({ Id = string.lower(page[1]), Name = page[1], NameKey = page[2], Icon = page[3], Order = order })
		builders[page[4]](window, tab)
	end
end
