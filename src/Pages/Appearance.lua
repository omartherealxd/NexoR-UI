local Themes = require(script.Parent.Parent.Core.Themes)

return function(window, tab)
	local theme = window.ctx.theme

	window:Sync(tab:CreateSlider({ NameKey = "app.scale", Min = 60, Max = 140, Increment = 5, Suffix = "%", ReleaseOnly = true, Callback = function(v)
		window:SetUIScale(v / 100)
	end }), function()
		return window.State.uiScale * 100
	end)

	local function percent(nameKey, key)
		window:Sync(tab:CreateSlider({ NameKey = nameKey, Min = 0, Max = 90, Suffix = "%", Callback = function(v)
			window:SetThemeValue(key, v / 100)
		end }), function()
			return theme.Current[key] * 100
		end)
	end
	percent("app.windowAlpha", "WindowTransparency")
	percent("app.bgAlpha", "BackgroundTransparency")

	window:Sync(tab:CreateToggle({ NameKey = "app.borders", Callback = function(v)
		window:SetThemeValue("BordersVisible", v)
	end }), function()
		return theme.Current.BordersVisible
	end)
	window:Sync(tab:CreateColorPicker({ NameKey = "app.borderColor", Callback = function(c)
		window:SetThemeValue("Border", c)
	end }), function()
		return theme.Current.Border
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.radius", Min = 0, Max = 20, Callback = function(v)
		window:SetThemeValue("CornerRadius", v)
	end }), function()
		return theme.Current.CornerRadius
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.spacing", Min = 2, Max = 16, Callback = function(v)
		window:SetThemeValue("Spacing", v)
	end }), function()
		return theme.Current.Spacing
	end)
	window:Sync(tab:CreateDropdown({ NameKey = "app.font", Options = Themes.FontOrder, Callback = function(v)
		window:SetThemeValue("FontFamily", v)
	end }), function()
		return theme.Current.FontFamily
	end)
	window:Sync(tab:CreateColorPicker({ NameKey = "app.accent", Callback = function(c)
		window:SetAccent(c)
	end }), function()
		return theme.Current.Primary
	end)
	window:Sync(tab:CreateToggle({ NameKey = "app.blur", DescriptionKey = "app.blurHint", Callback = function(v)
		window:SetBlur(v)
	end }), function()
		return window.State.blur
	end)
end
