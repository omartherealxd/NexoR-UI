return function(window, tab)
	local modes = {
		{ Value = "auto", LabelKey = "common.auto" },
		{ Value = "on", LabelKey = "common.on" },
		{ Value = "off", LabelKey = "common.off" },
	}
	window:Sync(tab:CreateDropdown({ NameKey = "mobile.mode", Options = modes, Callback = function(v)
		window:SetMobileMode(v)
	end }), function()
		return window.State.mobileMode
	end)
	window:Sync(tab:CreateToggle({ NameKey = "mobile.compact", Callback = function(v)
		window:SetCompact(v)
	end }), function()
		return window.State.compact
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.scale", Min = 60, Max = 140, Increment = 5, Suffix = "%", ReleaseOnly = true, Callback = function(v)
		window:SetUIScale(v / 100)
	end }), function()
		return window.State.uiScale * 100
	end)
	window:Sync(tab:CreateToggle({ NameKey = "mobile.floating", Callback = function(v)
		window:SetFloatingButton(v)
	end }), function()
		return window.State.floatingButton
	end)
	window:Sync(tab:CreateSlider({ NameKey = "mobile.size", Min = 36, Max = 72, Increment = 2, Suffix = "px", Callback = function(v)
		window:SetFloatingSize(v)
	end }), function()
		return window.State.floatingSize
	end)
	tab:CreateButton({ NameKey = "mobile.resetPos", Callback = function()
		window:ResetFloatingPosition()
	end })
	tab:CreateButton({ NameKey = "mobile.hide", Callback = function()
		window:Close()
	end })
	tab:CreateLabel({ TextKey = "mobile.hint" })
end
