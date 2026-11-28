local function trim(text)
	return (tostring(text or ""):match("^%s*(.-)%s*$"))
end

return function(window, tab)
	local loc = window.ctx.loc

	local status = tab:CreateParagraph({ TitleKey = "config.storage", Content = "" })
	local profiles = tab:CreateDropdown({ NameKey = "config.profile", Options = {} })
	local nameBox = tab:CreateTextbox({ NameKey = "config.name", Default = "Default", MaxLength = 32 })
	local current = tab:CreateLabel({ Text = "" })
	local autoLoad = tab:CreateToggle({ NameKey = "config.autoLoad", Default = true, Callback = function(v)
		window:SetAutoLoad(v)
		window:_changed()
	end })
	profiles:OnChanged(function(name)
		nameBox:Set(name or "", true)
	end)

	local function report(ok, err, successKey)
		window:Notify({
			Title = loc:Translate(ok and successKey or "config.error"),
			Description = not ok and tostring(err) or "",
			Type = ok and "Success" or "Error",
		})
	end
	local function refresh(select)
		local store = window.Store
		status:Set(loc:Translate(store.Storage.Persistent and "config.persistent" or "config.session"))
		profiles:Refresh(window:ListConfigs())
		if select then
			profiles:Set(select, true)
		end
		current:Set(loc:Translate("config.default", store:GetDefault() or "—"))
		autoLoad:Set(store:GetAutoLoad(), true)
	end
	local function chosen()
		return profiles:Get() or trim(nameBox.Box.Text)
	end

	tab:CreateButton({ NameKey = "common.save", Callback = function()
		local name = trim(nameBox.Box.Text)
		local ok, err = window:SaveConfig(name)
		report(ok, err, "config.saved")
		if ok then
			refresh(name)
		end
	end })
	tab:CreateButton({ NameKey = "common.load", Callback = function()
		local ok, err = window:LoadConfig(chosen())
		report(ok, err, "config.loaded")
	end })
	tab:CreateButton({ NameKey = "common.rename", Callback = function()
		local new = trim(nameBox.Box.Text)
		local ok, err = window:RenameConfig(chosen(), new)
		report(ok, err, "config.renamed")
		if ok then
			refresh(new)
		end
	end })
	tab:CreateButton({ NameKey = "common.delete", Callback = function()
		local name = chosen()
		window:Confirm({ TitleKey = "common.delete", ContentKey = "config.deleteAsk", ContentArgs = { name }, Danger = true, OnConfirm = function()
			local ok, err = window:DeleteConfig(name)
			report(ok, err, "config.deleted")
			refresh()
		end })
	end })
	tab:CreateButton({ NameKey = "config.setDefault", Callback = function()
		local name = chosen()
		local ok, err = window:SetDefaultConfig(name)
		report(ok, err, "config.defaultSet")
		refresh(name)
	end })
	tab:CreateButton({ NameKey = "common.reset", Callback = function()
		window:Confirm({ TitleKey = "common.reset", ContentKey = "set.resetAsk", Danger = true, OnConfirm = function()
			window:ResetInterface()
			window:Notify({ Title = loc:Translate("config.resetDone"), Type = "Success" })
		end })
	end })

	window.StorageChanged:Connect(function()
		task.spawn(refresh)
	end)
	loc.Changed:Connect(function()
		task.spawn(refresh)
	end)
	window:Sync(autoLoad, function()
		return window.Store:GetAutoLoad()
	end)
	refresh()
end
