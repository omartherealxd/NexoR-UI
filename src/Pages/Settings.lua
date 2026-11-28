local Root = script.Parent.Parent
local Localization = require(Root.Core.Localization)
local Notifications = require(Root.Core.Notifications)

return function(window, tab)
	local ctx = window.ctx
	local anim, theme, loc = ctx.anim, ctx.theme, ctx.loc
	local center = window.Notifications

	local general = tab:CreateSection({ NameKey = "set.general" })
	window:Sync(general:CreateToggle({ NameKey = "anim.enable", Callback = function(v)
		anim:SetEnabled(v)
		window:_changed()
	end }), function()
		return anim.Enabled
	end)
	window:Sync(general:CreateSlider({ NameKey = "app.scale", Min = 60, Max = 140, Increment = 5, Suffix = "%", ReleaseOnly = true, Callback = function(v)
		window:SetUIScale(v / 100)
	end }), function()
		return window.State.uiScale * 100
	end)
	local defaultTheme = general:CreateDropdown({ NameKey = "set.defaultTheme", Options = theme:List(), Default = theme.Name, Callback = function(name)
		window:SetDefaultTheme(name)
	end })
	local listed = table.concat(theme:List(), "\n")
	theme.Changed:Connect(function()
		local now = table.concat(theme:List(), "\n")
		if now ~= listed then
			listed = now
			defaultTheme:Refresh(theme:List())
		end
	end)

	local languages = { { Value = "auto", LabelKey = "common.auto" } }
	for _, code in ipairs(Localization.Languages) do
		table.insert(languages, { Value = code, Label = Localization.Names[code] })
	end
	window:Sync(general:CreateDropdown({ NameKey = "set.language", Options = languages, Callback = function(code)
		window:SetLanguage(code)
	end }), function()
		return loc.Preference
	end)
	window:Sync(general:CreateKeybind({ NameKey = "set.toggleKey", ChangedCallback = function(key)
		window:SetToggleKey(key)
		window:_changed()
	end }), function()
		return Enum.KeyCode[window.State.toggleKey]
	end)
	general:CreateButton({ NameKey = "set.reopen", Callback = function()
		window:Close()
		task.delay(0.8, function()
			window:Open()
		end)
	end })
	general:CreateButton({ NameKey = "set.reset", Callback = function()
		window:Confirm({ TitleKey = "set.reset", ContentKey = "set.resetAsk", Danger = true, OnConfirm = function()
			window:ResetInterface()
		end })
	end })

	local notices = tab:CreateSection({ NameKey = "set.notifications" })
	local positions = {}
	for _, position in ipairs(Notifications.Positions) do
		table.insert(positions, { Value = position, LabelKey = "pos." .. position })
	end
	window:Sync(notices:CreateToggle({ NameKey = "set.notifEnabled", Callback = function(v)
		center:SetPreference("enabled", v)
	end }), function()
		return center.Prefs.enabled
	end)
	window:Sync(notices:CreateDropdown({ NameKey = "notif.position", Options = positions, Callback = function(v)
		center:SetPreference("position", v)
		window:_changed()
	end }), function()
		return center.Prefs.position
	end)
	window:Sync(notices:CreateSlider({ NameKey = "notif.duration", Min = 0, Max = 15, Suffix = "s", Callback = function(v)
		center:SetPreference("duration", v)
	end }), function()
		return center.Prefs.duration
	end)

	local mobile = tab:CreateSection({ NameKey = "tab.mobile" })
	window:Sync(mobile:CreateDropdown({ NameKey = "mobile.mode", Options = {
		{ Value = "auto", LabelKey = "common.auto" }, { Value = "on", LabelKey = "common.on" }, { Value = "off", LabelKey = "common.off" },
	}, Callback = function(v)
		window:SetMobileMode(v)
	end }), function()
		return window.State.mobileMode
	end)

	local config = tab:CreateSection({ NameKey = "set.configs" })
	local autoLoad = config:CreateToggle({ NameKey = "config.autoLoad", Default = true, Callback = function(v)
		window:SetAutoLoad(v)
		window:_changed()
	end })
	window:Sync(autoLoad, function()
		return window.Store:GetAutoLoad()
	end)
	config:CreateButton({ NameKey = "set.openConfigs", Callback = function()
		window:SelectTab("Configuration Manager")
	end })

	window.StorageChanged:Connect(function()
		task.spawn(function()
			local preferred = window.Store:GetPreference("defaultTheme")
			defaultTheme:Refresh(theme:List())
			defaultTheme:Set(preferred or theme.Name, true)
			window:RefreshControls()
		end)
	end)
end
