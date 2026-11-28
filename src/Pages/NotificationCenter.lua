local Notifications = require(script.Parent.Parent.Core.Notifications)

return function(window, tab)
	local loc = window.ctx.loc
	local center = window.Notifications

	local types, positions = {}, {}
	for _, kind in ipairs(Notifications.Types) do
		table.insert(types, { Value = kind, LabelKey = "type." .. kind })
	end
	for _, position in ipairs(Notifications.Positions) do
		table.insert(positions, { Value = position, LabelKey = "pos." .. position })
	end

	local kind = tab:CreateDropdown({ NameKey = "notif.type", Options = types, Default = "Info" })
	local title = tab:CreateTextbox({ NameKey = "notif.title" })
	local body = tab:CreateTextbox({ NameKey = "notif.description" })
	local duration = tab:CreateSlider({ NameKey = "notif.duration", Min = 0, Max = 15, Default = 4, Suffix = "s" })
	local position = window:Sync(tab:CreateDropdown({ NameKey = "notif.position", Options = positions, Callback = function(v)
		center:SetPreference("position", v)
		window:_changed()
	end }), function()
		return center.Prefs.position
	end)
	local color = tab:CreateColorPicker({ NameKey = "notif.color", Default = Color3.fromHex("FF8C32") })

	tab:CreateButton({ NameKey = "common.send", Callback = function()
		local chosen = kind:Get() or "Info"
		window:Notify({
			Type = chosen,
			Title = title.Box.Text ~= "" and title.Box.Text or loc:Translate("notif.test"),
			Description = body.Box.Text ~= "" and body.Box.Text or loc:Translate("notif.testBody"),
			Duration = duration:Get(),
			Position = position:Get(),
			Color = chosen == "Custom" and color:Get() or nil,
		})
	end })

	local history = tab:CreateParagraph({ TitleKey = "notif.history", Content = "" })
	local function render()
		local lines = {}
		for i = 1, math.min(8, #center.History) do
			local entry = center.History[i]
			local line = "[" .. loc:Translate("type." .. entry.Type) .. "] " .. entry.Title
			if entry.Description ~= "" then
				line = line .. ": " .. entry.Description
			end
			table.insert(lines, line)
		end
		history:Set(#lines > 0 and table.concat(lines, "\n") or loc:Translate("notif.empty"))
	end
	center.Changed:Connect(render)
	loc.Changed:Connect(render)
	render()
	tab:CreateButton({ NameKey = "notif.clear", Callback = function()
		center:Clear()
	end })
end
