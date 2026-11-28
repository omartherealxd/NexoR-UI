-- Showcase: each demo's description is the call that creates it. Full docs: docs/Components.md
return function(window, tab)
	local loc = window.ctx.loc

	local interactive = tab:CreateSection({ NameKey = "comp.interactive" })
	local status = interactive:CreateLabel({ Text = "—" })
	local function report(name, value)
		status:Set(loc:Translate("comp.callback", name .. " = " .. tostring(value)))
	end
	local progress

	interactive:CreateButton({ Name = "Button", Description = "CreateButton({ Name, Description, ButtonText, Callback })", Callback = function()
		report("Button", "click")
	end })
	interactive:CreateToggle({ Name = "Toggle", Description = "CreateToggle({ Name, Default, Flag, Callback(bool) })", Callback = function(v)
		report("Toggle", v)
	end })
	interactive:CreateSlider({ Name = "Slider", Description = "CreateSlider({ Min, Max, Default, Increment, Suffix, Callback(n) })", Default = 40, Suffix = "%", Callback = function(v)
		report("Slider", v)
		if progress then
			progress:Set(v)
		end
	end })
	interactive:CreateDropdown({ Name = "Dropdown", Description = "CreateDropdown({ Options, Default, Callback(value) })", Options = { "Alpha", "Beta", "Gamma" }, Default = "Alpha", Callback = function(v)
		report("Dropdown", v)
	end })
	interactive:CreateMultiDropdown({ Name = "MultiDropdown", Description = "CreateMultiDropdown({ Options, Default, Max, Callback(list) })", Options = { "Red", "Green", "Blue" }, Default = { "Red" }, Callback = function(list)
		report("MultiDropdown", table.concat(list, ", "))
	end })
	interactive:CreateTextbox({ Name = "Textbox", Description = "CreateTextbox({ Placeholder, Numeric, MaxLength, Callback(text, enter) })", Placeholder = "NexoR", Callback = function(text)
		report("Textbox", text)
	end })
	interactive:CreateKeybind({ Name = "Keybind", Description = "CreateKeybind({ Default, Callback(key), ChangedCallback(key) })", Default = Enum.KeyCode.H, Callback = function(key)
		report("Keybind", key.Name)
	end })
	interactive:CreateColorPicker({ Name = "ColorPicker", Description = "CreateColorPicker({ Default, Callback(Color3) })", Default = Color3.fromHex("FF6A00"), Callback = function(color)
		report("ColorPicker", "#" .. color:ToHex())
	end })

	local info = tab:CreateSection({ NameKey = "comp.info" })
	info:CreateLabel({ Text = "Label: CreateLabel({ Text }) then :Set(text)" })
	info:CreateParagraph({ Title = "Paragraph", Content = "CreateParagraph({ Title, Content, Code })" })
	info:CreateSeparator({ Text = "Separator: CreateSeparator({ Text })" })
	info:CreateBadge({ Name = "Badge", Description = "CreateBadge({ Text, Color, Style })", Text = "NEW" })
	info:CreateInfoPanel({ Title = "InfoPanel", Items = { { "Library", "NexoR" }, { "Version", window.Library.Version } } })
	progress = info:CreateProgressBar({ Name = "ProgressBar", Description = "CreateProgressBar({ Value, Max }) then :Set(n)", Value = 40 })
	info:CreateLoader({ Name = "Loader", Description = "CreateLoader({ Speed, Color }) then :Start() / :Stop()" })
	local nested = info:CreateSection({ Name = "Section", Collapsible = true })
	nested:CreateLabel({ Text = "CreateSection({ Name, Collapsible }) returns a container." })

	local advanced = tab:CreateSection({ NameKey = "comp.advanced" })
	advanced:CreateButton({ Name = "Dialog", Description = "window:Dialog({ Title, Content, Buttons })", Callback = function()
		window:Dialog({ Title = "Dialog", Content = "A modal dialog with custom buttons.", Buttons = {
			{ NameKey = "common.close" },
			{ Name = "OK", Style = "primary", Callback = function()
				report("Dialog", "OK")
			end },
		} })
	end })
	advanced:CreateButton({ Name = "Confirm", Description = "window:Confirm({ Title, Content, Danger, OnConfirm, OnCancel })", Callback = function()
		window:Confirm({ Title = "Confirm", Content = "Continue?", OnConfirm = function()
			report("Confirm", true)
		end, OnCancel = function()
			report("Confirm", false)
		end })
	end })
	advanced:CreateButton({ Name = "Popup", Description = "window:Popup({ Title, Content, Duration, Buttons })", Callback = function()
		window:Popup({ Title = "Popup", Content = "A non-blocking card that closes after 5 seconds.", Duration = 5 })
	end })
	advanced:CreateButton({ Name = "Tooltip", Description = "Any element: Tooltip = \"text\", or window:AttachTooltip(gui, text)", Tooltip = "NexoR tooltip" })
	advanced:CreateButton({ Name = "Notification", Description = "window:Notify({ Title, Description, Type, Duration, Position })", Callback = function()
		window:Notify({ Title = "NexoR", Description = loc:Translate("notif.testBody"), Type = "Success" })
	end })
	advanced:CreateSearch({ Name = "Search", Description = "CreateSearch({ Items, Limit, Callback(item) })", Items = { "Button", "Toggle", "Slider", "Dropdown", "Textbox", "Keybind", "ColorPicker", "Dialog", "Popup", "Radial Wheel Menu" }, Callback = function(item)
		report("Search", item)
	end })
	local radial = window:CreateRadialMenu({ Items = {
		{ NameKey = "tab.dashboard", Icon = "home", Callback = function()
			window:SelectTab("Dashboard")
		end },
		{ NameKey = "tab.settings", Icon = "gear", Callback = function()
			window:SelectTab("Settings")
		end },
		{ NameKey = "tab.themes", Icon = "palette", Callback = function()
			window:SelectTab("Theme Studio")
		end },
		{ NameKey = "common.close", Icon = "x", Callback = function()
			window:Close()
		end },
	} })
	window.DemoRadialMenu = radial
	advanced:CreateButton({ Name = "Radial Wheel Menu", Description = "window:CreateRadialMenu({ Items, Key, Radius })", Callback = function()
		radial:Open()
	end })
end
