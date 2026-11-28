-- Headless behavior tests. Run from the project root:
--   pandoc lua tests/run.lua                      tests the modules in src/
--   NEXOR_TARGET=dist pandoc lua tests/run.lua    tests dist/NexoR.lua exactly as a loadstring user gets it
--   NEXOR_TARGET=min  pandoc lua tests/run.lua    tests dist/NexoR.min.lua
local mock = dofile("tests/mock.lua")
local NexoR, TARGET, module = dofile("tests/target.lua")(mock)
print("target: " .. TARGET)

local passed, failed, expectedWarnings = 0, 0, 0

local function check(value, message)
	if not value then
		error(message or "check failed", 2)
	end
	return value
end
local function eq(actual, expected, message)
	if actual ~= expected then
		error((message or "not equal") .. ": got " .. tostring(actual) .. ", expected " .. tostring(expected), 2)
	end
end
local function takeWarnings()
	local n = #mock.warnings
	mock.warnings = {}
	expectedWarnings = expectedWarnings + n
	return n
end

local function test(name, fn)
	local errorsBefore = #mock.errors
	mock.warnings = {}
	local ok, err = xpcall(fn, debug.traceback)
	if ok then
		ok, err = xpcall(mock.advance, debug.traceback, 0)
	end
	local problems = {}
	if not ok then
		problems[#problems + 1] = err
	end
	for i = errorsBefore + 1, #mock.errors do
		problems[#problems + 1] = "thread error: " .. mock.errors[i]
	end
	for _, w in ipairs(mock.warnings) do
		problems[#problems + 1] = "unexpected warning: " .. w
	end
	if #problems == 0 then
		passed = passed + 1
		print("ok    " .. name)
	else
		failed = failed + 1
		print("FAIL  " .. name)
		for _, p in ipairs(problems) do
			print("      " .. p:gsub("\n", "\n      "))
		end
	end
end

local function fresh(config)
	NexoR:Destroy()
	mock.advance(30)
	mock.warnings = {}
	local window = NexoR:CreateWindow(config)
	mock.advance(10)
	return window
end

local function findInstance(parent, predicate)
	for _, d in ipairs(parent:GetDescendants()) do
		if predicate(d) then
			return d
		end
	end
	return nil
end
local function findElement(container, title)
	for _, element in ipairs(container.Elements) do
		if element.TitleLabel and element.TitleLabel.Text == title then
			return element
		end
		if element.Elements then
			local inner = findElement(element, title)
			if inner then
				return inner
			end
		end
	end
	return nil
end
local function buttonsIn(parent)
	local out = {}
	for _, d in ipairs(parent:GetDescendants()) do
		if mock.class(d) == "TextButton" then
			out[#out + 1] = d
		end
	end
	return out
end
local function dialogButton(window, text)
	for _, child in ipairs(window.Overlay:GetChildren()) do
		if child.Name == "Dialog" then
			for _, b in ipairs(buttonsIn(child)) do
				if b.Text == text then
					return b
				end
			end
		end
	end
	return nil
end
local function testTab(window)
	local tab = window:CreateTab({ Name = "Tests" })
	window:SelectTab(tab)
	return tab
end

------------------------------------------------------------------------------------------
test("mock is strict about properties, enums and types", function()
	local frame = Instance.new("Frame")
	check(not pcall(function() frame.BackgroundColour3 = Color3.new() end), "typo accepted")
	check(not pcall(function() frame.Size = Vector2.new(1, 1) end), "wrong type accepted")
	check(not pcall(function() return Enum.Font.Gothm end), "bad enum accepted")
	check(not pcall(function() return frame.Nope end), "unknown member accepted")
end)

test("window opens with the 10 built-in tabs in order", function()
	local w = fresh({ Title = "NexoR", Author = "Omartf14", Version = "1.0.0", Theme = "NexoR Orange" })
	local names = { "Dashboard", "UI Components", "Appearance", "Theme Studio", "Animation Studio", "Mobile HUD", "Configuration Manager", "Notification Center", "Settings", "About NexoR" }
	eq(#w.Navigation.Tabs, #names)
	for i, name in ipairs(names) do
		eq(w.Navigation.Tabs[i].Name, name)
	end
	check(w.IsOpen and w.Main.Visible)
	eq(w.Navigation.Current.Name, "Dashboard")
	eq(w.Main.GroupTransparency, 0)
end)

test("example API from the spec works", function()
	local w = fresh()
	local dash = w:CreateTab({ Name = "Dashboard", Icon = "home" })
	check(dash == w.Navigation.Tabs[1], "should reuse the built-in tab")
	local clicked, toggled
	local button = dash:CreateButton({ Name = "Example Button", Callback = function() clicked = true end })
	local toggle = dash:CreateToggle({ Name = "Example Toggle", Default = false, Callback = function(v) toggled = v end })
	mock.click(button.Instance)
	mock.click(toggle.Instance)
	check(clicked, "button callback")
	eq(toggled, true)
	eq(toggle:Get(), true)
	local about = check(findElement(dash, "About Me & NexoR"), "about section")
	check(about.Instance.LayoutOrder > toggle.Instance.LayoutOrder, "About Me stays at the bottom")
	w:CreateTab({ Name = "Game", Icon = "star" })
	eq(#w.Navigation.Tabs, 11)
end)

test("dashboard shows profile with rank badge beside the username", function()
	local w = fresh()
	local page = w.Navigation.ById["dashboard"].Page
	local nameRow = check(findInstance(page, function(i) return i.Name == "NameRow" end))
	local username, badge = nameRow.Username, nameRow.Badge
	eq(username.Text, "Omartf14")
	eq(badge.Text, "OWNER")
	eq(nameRow:FindFirstChildOfClass("UIListLayout").FillDirection, Enum.FillDirection.Horizontal)
	eq(w.ProfilePanel:Get("dash.userid"), "123456789")
	eq(w.ProfilePanel:Get("dash.country"), "HN")
	eq(w.ProfilePanel:Get("dash.rank"), "Owner")
	eq(w.ProfilePanel:Get("dash.language"), "English (en-us)")
	mock.country = nil
	w = fresh()
	eq(w.ProfilePanel:Get("dash.country"), "Unavailable")
	mock.country = "HN"
end)

test("unlisted players are No Member and verification can only grant Member", function()
	local Ranks = module("Core.RankSystem")
	eq(table.concat(NexoR.Ranks, ","), "Owner,Admin,Tester,VIP,Premium,Member,No Member")
	local guest = { UserId = 1, Name = "Guest" }
	eq(Ranks.Resolve(guest, { ByUserId = {}, ByUsername = {} }), "No Member")
	NexoR:SetVerificationProvider(function() return true end)
	eq(Ranks.Resolve(guest, {}), "Member")
	eq(Ranks.Resolve({ UserId = 2, Name = "Boss" }, { ByUsername = { boss = "Owner" } }), "Owner", "Member must not overwrite")
	eq(Ranks.Resolve(guest, { ByUserId = { [1] = "VIP" } }), "VIP")
	NexoR:SetVerificationProvider(function() return "Owner" end)
	eq(Ranks.Resolve(guest, {}), "No Member", "only true grants Member")
	NexoR:SetVerificationProvider(nil)
	eq(Ranks.Resolve(guest, { ByUserId = { [1] = "Superuser" } }), "No Member")
	eq(takeWarnings(), 1)
	mock.player.Name = "SomeoneElse"
	local w = fresh()
	eq(w.Rank, "No Member")
	eq(w.RankBadge.Instance.Text, "NO MEMBER")
	mock.player.Name = "Omartf14"
end)

test("locked elements ignore input and developer errors are contained", function()
	local w = fresh()
	local tab = testTab(w)
	local count = 0
	local button = tab:CreateButton({ Name = "B", ButtonText = "Go", Callback = function() count = count + 1 end })
	button:SetLocked(true)
	mock.click(button.Instance)
	eq(count, 0)
	button:SetLocked(false)
	mock.click(button.Instance)
	eq(count, 1)
	local boom = tab:CreateButton({ Name = "boom", Callback = function() error("developer bug") end })
	mock.click(boom.Instance)
	eq(takeWarnings(), 1)
	button:SetVisible(false)
	check(not button.Instance.Visible)
	button:Destroy()
	check(mock.isDestroyed(button.Instance))
	check(not table.find(tab.Elements, button))
end)

test("slider drags, snaps and supports release-only callbacks", function()
	local w = fresh()
	local tab = testTab(w)
	local values = {}
	local slider = tab:CreateSlider({ Name = "S", Min = 0, Max = 10, Increment = 0.5, Callback = function(v) values[#values + 1] = v end })
	local hit = slider.Instance.Hit
	mock.setBounds(hit.Track, 100, 0, 200, 6)
	local input = mock.press(hit, 150, 0)
	eq(slider:Get(), 2.5)
	check(not tab.Page.ScrollingEnabled, "page scroll locked during drag")
	mock.move(input, 233, 0)
	eq(slider:Get(), 6.5)
	mock.move(input, 999, 0)
	eq(slider:Get(), 10)
	mock.release(input)
	mock.move(input, 100, 0)
	eq(slider:Get(), 10, "drag ended")
	eq(#values, 3)
	check(tab.Page.ScrollingEnabled)

	local released = {}
	local deferred = tab:CreateSlider({ Name = "R", ReleaseOnly = true, Callback = function(v) released[#released + 1] = v end })
	local hit2 = deferred.Instance.Hit
	mock.setBounds(hit2.Track, 100, 0, 200, 6)
	local touch = mock.press(hit2, 150, 0, true)
	mock.move(touch, 200, 0)
	eq(#released, 0)
	mock.release(touch)
	eq(#released, 1)
	eq(released[1], 50)
	deferred:Set(0 / 0)
	deferred:Set("90")
	eq(deferred:Get(), 50, "invalid values ignored")
end)

test("dropdown and multi dropdown select, limit and refresh", function()
	local w = fresh()
	local tab = testTab(w)
	local got = {}
	local d = tab:CreateDropdown({ Name = "D", Options = { "A", "B", "C" }, Default = "B", Callback = function(v) got[#got + 1] = v end })
	eq(d:Get(), "B")
	local list = d.Instance.List
	local function option(owner, text)
		return check(findInstance(owner.Instance.List, function(i)
			return mock.class(i) == "TextButton" and i.Text:match("^%s*" .. text .. "$") ~= nil
		end), "option " .. text)
	end
	mock.click(d.Control.Selector)
	check(list.Visible)
	mock.click(option(d, "C"))
	eq(d:Get(), "C")
	eq(got[1], "C")
	mock.advance(1)
	check(not list.Visible)
	d:Set("Z")
	eq(d:Get(), "C")
	d:Refresh({ "C", "D" })
	eq(d:Get(), "C")
	d:Refresh({ "D" })
	eq(d:Get(), nil)

	local last
	local m = tab:CreateMultiDropdown({ Name = "M", Options = { "R", "G", "B" }, Default = { "B" }, Max = 2, Callback = function(v) last = v end })
	mock.click(option(m, "R"))
	mock.click(option(m, "G"))
	eq(table.concat(m:Get(), ","), "R,B", "max 2, option order")
	mock.click(option(m, "B"))
	eq(table.concat(last, ","), "R")
	m:Set("R")
	eq(table.concat(m:Get(), ","), "R", "non-table ignored")
end)

test("textbox validates numbers and length", function()
	local w = fresh()
	local tab = testTab(w)
	local seen = {}
	local box = tab:CreateTextbox({ Name = "T", Numeric = true, Callback = function(text, enter) seen[#seen + 1] = { text, enter } end })
	mock.focusLost(box.Box, "42", true)
	eq(box:Get(), "42")
	eq(seen[1][2], true)
	mock.focusLost(box.Box, "abc", false)
	eq(box:Get(), "42")
	eq(box.Box.Text, "42")
	local limited = tab:CreateTextbox({ Name = "L", MaxLength = 3 })
	limited:Set("abcdef")
	eq(limited:Get(), "abc")
	limited:Set("ñandú")
	eq(limited:Get(), "ñan", "UTF-8 safe truncation")
end)

test("keybind fires, rebinds, cancels and clears", function()
	local w = fresh()
	local tab = testTab(w)
	local presses, changes = 0, 0
	local k = tab:CreateKeybind({ Name = "K", Default = Enum.KeyCode.E, Callback = function() presses = presses + 1 end, ChangedCallback = function() changes = changes + 1 end })
	mock.key(Enum.KeyCode.E)
	eq(presses, 1)
	mock.key(Enum.KeyCode.E, true)
	eq(presses, 1, "ignored when game processed")
	mock.focused = {}
	mock.key(Enum.KeyCode.E)
	eq(presses, 1, "ignored while typing")
	mock.focused = nil
	local button = k.Control:FindFirstChildOfClass("TextButton")
	mock.click(button)
	mock.key(Enum.KeyCode.Q)
	eq(k:Get(), Enum.KeyCode.Q)
	eq(changes, 1)
	eq(presses, 1, "capture does not trigger")
	mock.key(Enum.KeyCode.Q)
	eq(presses, 2)
	mock.click(button)
	mock.key(Enum.KeyCode.Escape)
	eq(k:Get(), Enum.KeyCode.Q)
	mock.click(button)
	mock.key(Enum.KeyCode.Backspace)
	eq(k:Get(), Enum.KeyCode.Unknown)
	k:Destroy()
	mock.key(Enum.KeyCode.Q)
	eq(presses, 2)
end)

test("color picker edits by hex, saturation area and hue bar", function()
	local w = fresh()
	local tab = testTab(w)
	local last
	local c = tab:CreateColorPicker({ Name = "C", Default = Color3.fromHex("FF6A00"), Callback = function(v) last = v end })
	local panel = c.Instance.Panel
	mock.click(c.Control.Swatch)
	check(panel.Visible)
	mock.focusLost(panel.Hex, "#00FF00")
	eq(c:Get():ToHex(), "00ff00")
	eq(last:ToHex(), "00ff00")
	mock.focusLost(panel.Hex, "nonsense")
	eq(c:Get():ToHex(), "00ff00")
	eq(panel.Hex.Text, "#00FF00")
	local area, hue = panel.Saturation, panel.Hue
	mock.setBounds(area, 0, 0, 100, 100)
	mock.setBounds(hue, 0, 0, 360, 16)
	mock.release(mock.press(area, 0, 0))
	eq(c:Get():ToHex(), "ffffff")
	mock.release(mock.press(area, 100, 0))
	eq(c:Get():ToHex(), "00ff00", "hue kept after white")
	mock.release(mock.press(hue, 240, 0))
	eq(c:Get():ToHex(), "0000ff")
end)

test("informational components update", function()
	local w = fresh()
	local tab = testTab(w)
	local label = tab:CreateLabel({ Text = "Hello" })
	eq(label:Get(), "Hello")
	label:Set("Bye")
	eq(label:Get(), "Bye")
	local p = tab:CreateParagraph({ Title = "P", Content = "body", Code = true })
	eq(p:Get(), "body")
	eq(p.DescriptionLabel.Font, Enum.Font.Code)
	p:Set("new")
	eq(p:Get(), "new")
	tab:CreateSeparator({})
	tab:CreateSeparator({ Text = "Part" })
	local badge = tab:CreateBadge({ Text = "NEW", Style = "outline" })
	badge:Set("HOT")
	eq(badge:Get(), "HOT")
	badge:SetColor(Color3.new(1, 0, 0), true)
	local info = tab:CreateInfoPanel({ Title = "I", Items = { { "A", "1" } } })
	eq(info:Get("A"), "1")
	info:SetItem("A", "2")
	eq(info:Get("A"), "2")
	info:SetItem("B", "3")
	eq(info:Get("B"), "3")
	local bar = tab:CreateProgressBar({ Name = "PB", Value = 10 })
	bar:Set(250)
	eq(bar:Get(), 100)
	bar:Set(0 / 0)
	eq(bar:Get(), 100)
	local loader = tab:CreateLoader({ Name = "L" })
	check(loader.Running)
	loader:Stop()
	check(not loader.Running)
	loader:Start()
	check(loader.Running)
	loader:Destroy()
end)

test("sections collapse and header search filters components", function()
	local w = fresh()
	local tab = testTab(w)
	local section = tab:CreateSection({ Name = "Audio", Collapsible = true })
	local volume = section:CreateSlider({ Name = "Volume" })
	local mute = section:CreateToggle({ Name = "Mute" })
	local graphics = tab:CreateToggle({ Name = "Graphics" })
	w.SearchBox.Text = "vol"
	check(volume.Instance.Visible and section.Instance.Visible)
	check(not mute.Instance.Visible and not graphics.Instance.Visible)
	w.SearchBox.Text = "zzz"
	check(tab.NoResults.Visible)
	w.SearchBox.Text = "audio"
	check(mute.Instance.Visible, "matching section shows its children")
	w.SearchBox.Text = ""
	check(graphics.Instance.Visible and mute.Instance.Visible and not tab.NoResults.Visible)
	section:SetCollapsed(true)
	check(not section.Frame.Visible)
	section:Destroy()
	eq(#tab.Elements, 1)
end)

test("search component lists matches and reports the choice", function()
	local w = fresh()
	local tab = testTab(w)
	local picked
	local search = tab:CreateSearch({ Name = "Find", Items = { "Apple", "Banana", "Grape" }, Callback = function(x) picked = x end })
	search.Box.Text = "ap"
	local rows = buttonsIn(search.Instance.Results)
	eq(#rows, 2)
	mock.click(rows[1])
	eq(picked, "Apple")
	eq(search.Box.Text, "Apple")
	eq(#buttonsIn(search.Instance.Results), 0)
end)

test("tooltips show on hover and long press", function()
	local w = fresh()
	local tab = testTab(w)
	local b = tab:CreateButton({ Name = "Tip", Tooltip = "Helpful" })
	b.Instance.MouseEnter:Fire()
	mock.advance(0.5)
	local tip = w.Overlay.Tooltip
	check(tip.Visible)
	eq(tip.Text, "Helpful")
	b.Instance.MouseLeave:Fire()
	check(not tip.Visible)
	local touch = mock.input(Enum.UserInputType.Touch)
	b.Instance.InputBegan:Fire(touch)
	mock.advance(0.6)
	check(tip.Visible)
	b.Instance.InputEnded:Fire(touch)
	check(not tip.Visible)
end)

test("dialog, confirm and popup callbacks and cleanup", function()
	local w = fresh()
	local yes, no
	local h = w:Confirm({ Title = "T", Content = "C", OnConfirm = function() yes = true end })
	mock.click(h.Buttons[2])
	check(yes)
	mock.click(h.Buttons[2])
	mock.advance(1)
	check(mock.isDestroyed(h.Instance))
	h = w:Confirm({ Title = "T", OnCancel = function() no = true end })
	mock.click(h.Buttons[1])
	check(no)
	local d = w:Dialog({ Title = "x" })
	eq(#d.Buttons, 1)
	eq(d.Buttons[1].Text, "OK")
	d.Close()
	d.Close()
	local pop = w:Popup({ Title = "P", Content = "c", Duration = 2 })
	mock.advance(1)
	check(not mock.isDestroyed(pop.Instance))
	mock.advance(2)
	check(mock.isDestroyed(pop.Instance))
end)

test("notifications stack, expire, cap and respect preferences", function()
	local w = fresh()
	local center = w.Notifications
	center:Clear()
	mock.advance(1)
	local a = w:Notify({ Title = "A", Type = "Success", Duration = 2 })
	local b = w:Notify({ Title = "B", Type = "Error", Duration = 10 })
	local c = w:Notify({ Title = "C", Type = "Custom", Color = Color3.new(0, 1, 0), Position = "TopLeft", Icon = "bell", Duration = 0 })
	eq(center:Count(), 3)
	check(a.Instance.Parent == b.Instance.Parent and b.Instance.LayoutOrder > a.Instance.LayoutOrder, "stacked in one list")
	check(c.Instance.Parent ~= a.Instance.Parent)
	mock.advance(3)
	check(a.Dismissed and mock.isDestroyed(a.Instance))
	eq(center:Count(), 2)
	mock.advance(20)
	eq(center:Count(), 1, "duration 0 stays")
	for i = 1, 8 do
		w:Notify({ Title = "N" .. i, Duration = 0 })
	end
	eq(#center.active.BottomRight, 5)
	center:Clear()
	mock.advance(1)
	eq(center:Count(), 0)
	eq(#center.History, 0)
	center:SetPreference("enabled", false)
	eq(w:Notify({ Title = "muted" }), nil)
	eq(#center.History, 1)
	center:SetPreference("enabled", true)
	check(w:Notify({ Title = "bad", Type = "Nope", Position = "Middle" }))
end)

test("radial wheel opens by key and runs items", function()
	local w = fresh()
	local chosen
	local menu = w:CreateRadialMenu({ Key = Enum.KeyCode.G, Items = { { Name = "One", Callback = function() chosen = "one" end }, { Name = "Two", Icon = "gear" } } })
	mock.key(Enum.KeyCode.G)
	check(menu.IsOpen and menu.Instance.Visible)
	mock.click(menu.Buttons[1])
	eq(chosen, "one")
	check(not menu.IsOpen)
	mock.advance(1)
	check(not menu.Instance.Visible)
	menu:Open()
	mock.click(menu.Center)
	check(not menu.IsOpen)
	menu:Destroy()
	mock.key(Enum.KeyCode.G)
	check(mock.isDestroyed(menu.Instance))
end)

test("window open, close, minimize, drag and floating button", function()
	local w = fresh()
	mock.key(Enum.KeyCode.RightShift)
	check(not w.IsOpen)
	mock.advance(1)
	check(not w.Main.Visible and w.Floating.Visible)
	mock.release(mock.press(w.Floating, 40, 360))
	check(w.IsOpen, "tap reopens")
	w:Close()
	local i = mock.press(w.Floating, 40, 360)
	mock.move(i, 200, 100)
	mock.release(i)
	check(not w.IsOpen, "drag does not toggle")
	eq(w.Floating.Position.X.Offset, 200)
	eq(w.Floating.Position.Y.Offset, 100)
	w:ResetFloatingPosition()
	w:Open()
	w:Close()
	w:Open()
	mock.advance(2)
	check(w.IsOpen and w.Main.Visible, "quick reopen keeps window")

	local drag = mock.press(w.DragArea, 500, 200)
	mock.move(drag, 550, 260)
	mock.release(drag)
	eq(w.Main.Position.X.Offset, 50)
	eq(w.Main.Position.Y.Offset, 60)
	drag = mock.press(w.DragArea, 0, 0)
	mock.move(drag, 100000, 100000)
	mock.release(drag)
	local scale = w.Scale.Scale
	local centerX = 0.5 * 1280 + w.Main.Position.X.Offset
	local top = 0.5 * 720 + w.Main.Position.Y.Offset - w.Main.Size.Y.Offset * scale / 2
	check(centerX <= 1280 - 60 + w.Main.Size.X.Offset * scale / 2 + 0.01, "stays reachable horizontally")
	check(top <= 720 - 48 * scale + 0.01, "header stays on screen")

	mock.click(w.MinimizeButton)
	mock.advance(1)
	check(w.Minimized and not w.Body.Visible)
	eq(w.Main.Size.Y.Offset, 48)
	mock.click(w.MinimizeButton)
	mock.advance(1)
	eq(w.Main.Size.Y.Offset, 440)
	check(w.Body.Visible)
	mock.click(w.CloseButton)
	check(not w.IsOpen)
	w:SetToggleKey(Enum.KeyCode.P)
	mock.key(Enum.KeyCode.P)
	check(w.IsOpen)
	w:SetToggleKey(Enum.KeyCode.Unknown)
	eq(w.State.toggleKey, "P", "cannot unbind the toggle key")
end)

test("mobile layout is compact, fits the screen and stays reachable", function()
	mock.uis.TouchEnabled, mock.uis.KeyboardEnabled = true, false
	mock.viewport = { 640, 360 }
	local w = fresh()
	check(w:IsMobile() and w.Compact)
	check(w.Main.Size.X.Offset * w.Scale.Scale <= 640)
	check(w.Main.Size.Y.Offset * w.Scale.Scale <= 360)
	check(w.Floating.Visible)
	check(not w.Navigation.Tabs[1].Label.Visible, "icon-only sidebar")
	mock.setViewport(380, 720)
	check(w.Main.Size.X.Offset * w.Scale.Scale <= 380, "portrait fits")
	w:SetFloatingButton(false)
	check(not w.Floating.Visible)
	w:Close()
	check(w.Floating.Visible, "no keyboard: button must remain")
	mock.uis.TouchEnabled, mock.uis.KeyboardEnabled = false, true
	mock.setViewport(1280, 720)
	w:Open()
	check(not w.Compact and w.Navigation.Tabs[1].Label.Visible)
	w:SetMobileMode("on")
	check(w:IsMobile())
	w:SetCompact(true)
	check(w.Compact)
	w:SetUIScale(1.3)
	check(w.Scale.Scale <= 1.3)
end)

test("five themes, overrides and custom themes update components", function()
	local w = fresh()
	local Themes = module("Core.Themes")
	local tab = testTab(w)
	local button = tab:CreateButton({ Name = "x" })
	for _, name in ipairs({ "NexoR Orange", "Dark Modern", "Midnight", "Liquid Glass", "Minimal" }) do
		check(w:SetTheme(name))
		eq(w.Main.BackgroundColor3, Themes.Presets[name].Background)
		eq(button.Instance.BackgroundColor3, Themes.Presets[name].Element)
	end
	w:SetTheme("NexoR Orange")
	eq(w.Main.BackgroundColor3:ToHex(), "080808")
	eq(button.Instance.BackgroundColor3:ToHex(), "1b1b1b")
	eq(Themes.TextOn(Color3.fromHex("FF6A00")):ToHex(), "000000", "black text on orange")
	w:SetAccent(Color3.fromHex("00AAFF"))
	eq(w.ctx.theme.Current.Primary:ToHex(), "00aaff")
	w:SetThemeValue("Element", Color3.fromHex("222222"))
	eq(button.Instance.BackgroundColor3:ToHex(), "222222")
	w:SetThemeValue("BordersVisible", false)
	eq(button.Instance:FindFirstChildOfClass("UIStroke").Transparency, 1)
	w:SetThemeValue("CornerRadius", 12)
	eq(button.Instance:FindFirstChildOfClass("UICorner").CornerRadius.Offset, 12)
	w:SetThemeValue("FontFamily", "Gotham")
	eq(button.TitleLabel.Font, Enum.Font.GothamMedium)
	eq(w:SetThemeValue("CornerRadius", 999), false)
	eq(takeWarnings(), 1)
	check(w:SaveThemeAs("Mine"))
	eq(w.ctx.theme.Name, "Mine")
	check(not w:SaveThemeAs("Midnight"), "built-ins are protected")
	check(table.find(w.ctx.theme:List(), "Mine"))
	mock.advance(0)
	local picker = findElement(w.Navigation.ById["theme studio"], "Theme")
	eq(picker:Get(), "Mine")
	w:SetTheme("NexoR Orange")
	w:SetTheme("Mine")
	eq(w.ctx.theme.Current.Element:ToHex(), "222222")
	check(w:DeleteTheme("Mine"))
	eq(w.ctx.theme.Name, "NexoR Orange")
	w:SetThemeValue("Element", Color3.fromHex("333333"))
	w.ctx.theme:ClearOverrides()
	eq(button.Instance.BackgroundColor3:ToHex(), "1b1b1b")
	NexoR:RegisterTheme("Ocean", { Primary = Color3.fromHex("0077CC") })
	check(w:SetTheme("Ocean"))
	check(not pcall(function() NexoR:RegisterTheme("Midnight", {}) end))
end)

test("animations can be disabled, configured and validated", function()
	local w = fresh()
	local anim = w.ctx.anim
	anim:SetEnabled(false)
	w:Close()
	check(not w.Main.Visible, "immediate when disabled")
	w:Open()
	eq(w.Main.GroupTransparency, 0)
	anim:SetEnabled(true)
	check(not anim:Set("WindowOpen", "Duration", 99))
	check(anim:Set("WindowOpen", "Style", "Back"))
	check(not anim:Set("Nope", "Style", "Back"))
	check(not anim:Set("WindowOpen", "Direction", "Sideways"))
	local data = anim:Export()
	anim:Reset()
	eq(anim.Settings.WindowOpen.Style, "Quint")
	anim:Import(data)
	eq(anim.Settings.WindowOpen.Style, "Back")
	anim:Import({ enabled = "yes", intensity = 50, settings = { WindowOpen = { Duration = -1 } } })
	eq(anim.Intensity, 2)
	check(anim.Settings.WindowOpen.Duration >= 0)
	game:GetService("GuiService").ReducedMotionEnabled = true
	w = fresh()
	eq(w.ctx.anim.Enabled, false, "reduced motion respected")
	game:GetService("GuiService").ReducedMotionEnabled = false
end)

test("all ten languages have every key and every used key exists", function()
	local L = module("Core.Localization")
	eq(#L.Languages, 10)
	for _, code in ipairs(L.Languages) do
		for key in pairs(L.Dictionaries.en) do
			check(L.Dictionaries[code][key], code .. " is missing " .. key)
		end
	end
	local prefixes = {}
	for key in pairs(L.Dictionaries.en) do
		prefixes[key:match("^(%a+)%.")] = true
	end
	local used = 0
	local pipe = io.popen("find src -name '*.lua' ! -path '*/Locales/*'")
	for path in pipe:lines() do
		local source = io.open(path):read("a")
		for key, prefix in source:gmatch('"((%a+)%.%a+)"') do
			if prefixes[prefix] then
				used = used + 1
				check(L.Dictionaries.en[key], "unknown key " .. key .. " in " .. path)
			end
		end
	end
	pipe:close()
	check(used > 100, "key scan found too little: " .. used)
end)

test("language detection, switching, fallback and developer text", function()
	local L = module("Core.Localization")
	eq(L.CodeFromLocale("es-es"), "es")
	eq(L.CodeFromLocale("pt-br"), "pt")
	eq(L.CodeFromLocale("zh-tw"), "zh")
	eq(L.CodeFromLocale("th-th"), nil)
	mock.player.LocaleId = "pt-br"
	local w = fresh()
	eq(w.ctx.loc.Language, "pt")
	eq(w.Navigation.Tabs[1].Label.Text, "Painel")
	mock.player.LocaleId = "th-th"
	w = fresh()
	eq(w.ctx.loc.Language, "en")
	mock.player.LocaleId = "en-us"
	w = fresh()
	w:SetLanguage("es")
	eq(w.Navigation.Tabs[1].Label.Text, "Panel")
	local tab = w:CreateTab({ Name = "My Tab" })
	eq(tab.Label.Text, "My Tab", "developer text preserved")
	local kept = tab:CreateToggle({ Name = "Keep me" })
	w:SetLanguage("de")
	eq(kept.TitleLabel.Text, "Keep me")
	NexoR:AddTranslations("de", { ["demo.k"] = "Hallo" })
	NexoR:AddTranslations("en", { ["demo.k"] = "Hello" })
	local keyed = tab:CreateButton({ NameKey = "demo.k" })
	eq(keyed.TitleLabel.Text, "Hallo")
	w:SetLanguage("fr")
	eq(keyed.TitleLabel.Text, "Hello", "falls back to English")
	eq(w.ctx.loc:Translate("missing.key"), "missing.key")
	eq(w.ctx.loc:Translate("dash.days", "5"), "5 jours")
	for _, code in ipairs(L.Languages) do
		check(w:SetLanguage(code))
		mock.advance(0)
	end
	check(not w:SetLanguage("xx"))
end)

test("profiles save, load, rename, delete and restore flagged values", function()
	local w = fresh()
	local tab = testTab(w)
	local t = tab:CreateToggle({ Name = "t", Flag = "t" })
	local s = tab:CreateSlider({ Name = "s", Flag = "s", Default = 10 })
	local d = tab:CreateDropdown({ Name = "d", Flag = "d", Options = { "a", "b" }, Default = "a" })
	local m = tab:CreateMultiDropdown({ Name = "m", Flag = "m", Options = { "x", "y" } })
	local c = tab:CreateColorPicker({ Name = "c", Flag = "c" })
	local k = tab:CreateKeybind({ Name = "k", Flag = "k", Default = Enum.KeyCode.E })
	local x = tab:CreateTextbox({ Name = "x", Flag = "x" })
	t:Set(true); s:Set(77); d:Set("b"); m:Set({ "y", "x" }); c:Set(Color3.fromHex("123456")); k:Set("R"); x:Set("hi")
	w:SetTheme("Midnight"); w:SetLanguage("it"); w:SetUIScale(0.8)
	local ok, err = w:SaveConfig("  One  ")
	check(ok, err)
	t:Set(false); s:Set(0); d:Set("a"); m:Set({}); c:Set(Color3.new()); k:Set("F"); x:Set("")
	w:SetTheme("NexoR Orange"); w:SetLanguage("en"); w:SetUIScale(1)
	check(w:LoadConfig("One"))
	eq(t:Get(), true); eq(s:Get(), 77); eq(d:Get(), "b"); eq(table.concat(m:Get(), ","), "x,y")
	eq(c:Get():ToHex(), "123456"); eq(k:Get(), Enum.KeyCode.R); eq(x:Get(), "hi")
	eq(w.ctx.theme.Name, "Midnight"); eq(w.ctx.loc.Language, "it"); eq(w.State.uiScale, 0.8)

	local late = tab:CreateToggle({ Name = "late", Flag = "t2" })
	late:Set(true)
	check(w:SaveConfig("Late"))
	late:Destroy()
	check(w:LoadConfig("Late"))
	local again = tab:CreateToggle({ Name = "again", Flag = "t2" })
	mock.advance(0)
	eq(again:Get(), true, "value applies to elements created after loading")

	eq(table.concat(w:ListConfigs(), ","), "Late,One")
	check(w:DeleteConfig("Late"))
	check(w:RenameConfig("One", "Two"))
	check(not w:RenameConfig("Missing", "x"))
	check(w:SetDefaultConfig("Two"))
	eq(w.Store:GetDefault(), "Two")
	check(w:SaveConfig("Three"))
	check(not w:RenameConfig("Two", "Three"), "no silent overwrite")
	check(w:DeleteConfig("Two"))
	eq(w.Store:GetDefault(), nil)
	for _, bad in ipairs({ "", "   ", string.rep("a", 33), "bad\nname" }) do
		check(not w:SaveConfig(bad), "accepted " .. bad)
	end
	check(not w:LoadConfig("nope"))
end)

test("corrupted storage and hostile data are handled", function()
	local Configuration = module("Core.Configuration")
	local corrupt = Configuration.new({ Persistent = true, Load = function() return true, "{not json" end, Save = function() return true end })
	eq(#corrupt:List(), 0)
	eq(takeWarnings(), 1)
	local down = Configuration.new({ Persistent = true, Load = function() return false, nil, "down" end, Save = function() error("must not save") end })
	check(not down:Save("a", {}), "never overwrite when loading failed")
	local w = fresh()
	local tab = testTab(w)
	local t = tab:CreateToggle({ Name = "t", Flag = "t", Default = true })
	local x = tab:CreateTextbox({ Name = "x", Flag = "x", Default = "keep" })
	local m = tab:CreateMultiDropdown({ Name = "m", Flag = "m", Options = { "a" }, Default = { "a" } })
	check(w:ImportState({ theme = "x", animations = 5, language = 12, notifications = { position = "nowhere" }, interface = { uiScale = 50, mobileMode = "??", toggleKey = "NotAKey" }, flags = { t = "yes", x = {}, m = "a", missing = 1 } }))
	eq(w.State.uiScale, 1)
	eq(w.State.toggleKey, "RightShift")
	eq(w.Notifications.Prefs.position, "BottomRight")
	eq(t:Get(), true)
	eq(x:Get(), "keep")
	eq(#m:Get(), 1)
	check(not w:ImportState(nil))
end)

test("persistent profiles through the server script and auto-load", function()
	NexoR:Destroy()
	mock.advance(30)
	mock.runScript("server/NexoRStorage.server.lua")
	local storage = game:GetService("ReplicatedStorage")
	check(storage:FindFirstChild("NexoRStorage"))
	local w = fresh({ ConfigKey = "game1" })
	check(w.Store.Storage.Persistent, "uses the server bridge")
	local t = testTab(w):CreateToggle({ Name = "p", Flag = "p" })
	t:Set(true)
	local results = {}
	task.spawn(function()
		results[1] = w:SaveConfig("Main")
		results[2] = w:SetDefaultConfig("Main")
		w:SetThemeValue("Element", Color3.fromHex("202020"))
		results[3] = w:SaveThemeAs("Persisted")
	end)
	mock.advance(10)
	check(results[1] and results[2] and results[3])
	check(next(mock.datastore) ~= nil, "written to the data store")

	NexoR:Destroy()
	mock.advance(30)
	local w2 = NexoR:CreateWindow({ ConfigKey = "game1" })
	local t2 = testTab(w2):CreateToggle({ Name = "p", Flag = "p" })
	mock.advance(10)
	eq(t2:Get(), true, "default profile auto-loaded")
	check(table.find(w2.ctx.theme:List(), "Persisted"), "custom theme restored")
	local configPage = w2.Navigation.ById["configuration manager"]
	eq(findElement(configPage, "Storage"):Get(), "Saved to your account")

	local remote = storage:FindFirstChild("NexoRStorage")
	local ok, why = remote:InvokeServer("save", "../x", string.rep("a", 300000))
	check(not ok and why == "invalid data")
	check(not remote:InvokeServer("hack", "default"))
	remote:Destroy()
end)

test("reset interface restores defaults", function()
	local w = fresh()
	local tab = testTab(w)
	local t = tab:CreateToggle({ Name = "r", Flag = "r", Default = false })
	t:Set(true)
	w:SetTheme("Midnight"); w:SetThemeValue("Spacing", 12); w.ctx.anim:SetEnabled(false)
	w:SetLanguage("ru"); w:SetUIScale(1.2); w.Notifications:SetPreference("duration", 9)
	w:ResetInterface()
	eq(w.ctx.theme.Name, "NexoR Orange")
	eq(next(w.ctx.theme.Overrides), nil)
	eq(w.ctx.anim.Enabled, true)
	eq(w.ctx.loc.Language, "en")
	eq(w.State.uiScale, 1)
	eq(w.Notifications.Prefs.duration, 4)
	eq(t:Get(), false)
end)

test("settings stay in sync across pages", function()
	local w = fresh()
	w:SetUIScale(1.25)
	mock.advance(0)
	for _, id in ipairs({ "appearance", "mobile hud", "settings" }) do
		eq(findElement(w.Navigation.ById[id], "UI scale"):Get(), 125, id)
	end
	w.ctx.anim:SetEnabled(false)
	w:_changed()
	mock.advance(0)
	eq(findElement(w.Navigation.ById["settings"], "Animations"):Get(), false)
end)

test("component showcase demos are wired", function()
	local w = fresh()
	local page = w.Navigation.ById["ui components"]
	w:SelectTab(page)
	mock.click(findElement(page, "Toggle").Instance)
	local status = findInstance(page.Page, function(i) return mock.class(i) == "TextLabel" and i.Text:find("Toggle = true", 1, true) end)
	check(status, "status label updated")
	findElement(page, "Slider"):Set(70)
	-- Set() fires the callback, which drives the progress bar
	eq(findElement(page, "ProgressBar"):Get(), 70)
	mock.click(findElement(page, "Dialog").Instance)
	check(dialogButton(w, "OK"))
	mock.click(dialogButton(w, "OK"))
	mock.click(findElement(page, "Radial Wheel Menu").Instance)
	check(w.DemoRadialMenu.IsOpen)
	w.DemoRadialMenu:Close()
end)

test("configuration manager page buttons work", function()
	local w = fresh()
	local page = w.Navigation.ById["configuration manager"]
	local nameBox = findElement(page, "Profile name")
	nameBox:Set("Raid")
	mock.click(findElement(page, "Save").Instance)
	eq(w:ListConfigs()[1], "Raid")
	eq(findElement(page, "Profile"):Get(), "Raid")
	mock.click(findElement(page, "Set as default").Instance)
	eq(w.Store:GetDefault(), "Raid")
	nameBox:Set("Raid2")
	mock.click(findElement(page, "Rename").Instance)
	eq(w:ListConfigs()[1], "Raid2")
	mock.click(findElement(page, "Load").Instance)
	mock.click(findElement(page, "Delete").Instance)
	mock.click(check(dialogButton(w, "Confirm"), "confirm dialog"))
	mock.advance(1)
	eq(#w:ListConfigs(), 0)
end)

test("theme studio, animation studio, notification center and mobile HUD controls", function()
	local w = fresh()
	local themes = w.Navigation.ById["theme studio"]
	findElement(themes, "Custom theme name"):Set("Studio")
	mock.click(findElement(themes, "Save theme").Instance)
	eq(w.ctx.theme.Name, "Studio")
	mock.advance(0)
	check(not findElement(themes, "Delete custom theme").Locked)
	mock.click(findElement(themes, "Delete custom theme").Instance)
	eq(w.ctx.theme.Name, "NexoR Orange")
	check(findElement(themes, "Delete custom theme").Locked, "built-in cannot be deleted")

	local anims = w.Navigation.ById["animation studio"]
	findElement(anims, "Animation"):Set("Toggle")
	findElement(anims, "Duration"):Set(0.5)
	eq(w.ctx.anim.Settings.Toggle.Duration, 0.5)
	mock.click(findElement(anims, "Preview").Instance)
	mock.click(findElement(anims, "Reset animations").Instance)
	eq(w.ctx.anim.Settings.Toggle.Duration, 0.18)

	local notices = w.Navigation.ById["notification center"]
	findElement(notices, "Type"):Set("Warning")
	findElement(notices, "Title"):Set("Heads up")
	mock.click(findElement(notices, "Send").Instance)
	eq(w.Notifications.History[1].Type, "Warning")
	eq(w.Notifications.History[1].Title, "Heads up")
	check(findElement(notices, "History"):Get():find("Heads up", 1, true))
	mock.click(findElement(notices, "Clear all").Instance)
	eq(#w.Notifications.History, 0)

	local mobile = w.Navigation.ById["mobile hud"]
	mock.click(findElement(mobile, "Hide window").Instance)
	check(not w.IsOpen and w.Floating.Visible)
	w:Open()
end)

test("pressing every control on every page raises no errors", function()
	local w = fresh()
	for _, tab in ipairs(w.Navigation.Tabs) do
		w:Open()
		w:SelectTab(tab)
		for _, d in ipairs(tab.Page:GetDescendants()) do
			if not mock.isDestroyed(d) then
				local class = mock.class(d)
				if class == "TextButton" then
					if d.Name == "Hit" or d.Name == "Saturation" or d.Name == "Hue" then
						mock.release(mock.press(d, 50, 5))
					else
						mock.click(d)
					end
				elseif class == "TextBox" then
					mock.focusLost(d, "ff00aa", true)
				end
				mock.advance(0.01)
			end
		end
		for _, overlay in ipairs(w.Overlay:GetChildren()) do
			if overlay.Name == "Dialog" and not mock.isDestroyed(overlay) then
				local buttons = buttonsIn(overlay)
				if buttons[#buttons] then
					mock.click(buttons[#buttons])
				end
			end
		end
		mock.advance(2)
	end
	for _, code in ipairs(module("Core.Localization").Languages) do
		w:SetLanguage(code)
	end
	mock.advance(5)
	check(w.Gui)
	for _, message in ipairs(mock.warnings) do
		check(not message:find("error", 1, true), message)
	end
	if os.getenv("SHOW_WARNINGS") then
		for _, message in ipairs(mock.warnings) do
			print("      [warning] " .. message)
		end
	end
	takeWarnings()
end)

test("missing assets fall back to a text mark", function()
	mock.failAssets = true
	local w = fresh()
	local mark = w.Floating.Mark
	check(mark:FindFirstChildOfClass("TextLabel").Visible)
	eq(mark:FindFirstChildOfClass("ImageLabel").Image, "")
	mock.failAssets = false
	w = fresh()
	check(not w.Floating.Mark:FindFirstChildOfClass("TextLabel").Visible)
end)

test("blur is optional and destroy leaves nothing behind", function()
	NexoR:Destroy()
	mock.advance(30)
	eq(mock.connectionCount(), 0, "input connections before")
	local w = fresh()
	w:SetBlur(true)
	mock.advance(1)
	local lighting = game:GetService("Lighting")
	check(lighting:FindFirstChild("NexoRBlur"))
	w:Close()
	mock.advance(1)
	w:Open()
	w:Notify({ Title = "x", Duration = 3 })
	local menu = w:CreateRadialMenu({ Items = { { Name = "a" } }, Key = Enum.KeyCode.G })
	testTab(w):CreateLoader({ Name = "spin" })
	w:Destroy()
	mock.advance(30)
	eq(mock.connectionCount(), 0, "input connections after")
	check(not lighting:FindFirstChild("NexoRBlur"))
	check(mock.isDestroyed(w.Gui) and mock.isDestroyed(w.Overlay))
	check(mock.isDestroyed(menu.Instance))
	eq(#NexoR.Windows, 0)
	eq(next(mock.activeTweens), nil, "no tweens left running")
	mock.key(Enum.KeyCode.RightShift)
	eq(w:Notify({ Title = "after" }), nil)
end)

test("developer example script runs through the loadstring loader", function()
	NexoR:Destroy()
	mock.advance(30)
	local stub = dofile("tests/http_stub.lua")
	local env = stub.env()
	local chunk = assert(loadfile("examples/basic.lua", "t", env))
	chunk()
	mock.advance(10)
	check(stub.requests[1]:find("/loader/loader.lua", 1, true), "example downloads the loader first")
	check(stub.requests[2]:find("/dist/NexoR.lua", 1, true), "the loader downloads the distribution file")
	local gui = mock.playerGui:FindFirstChild("NexoR")
	check(gui, "the example opened a window")
	gui:Destroy()
	local overlay = mock.playerGui:FindFirstChild("NexoR_Overlay")
	if overlay then
		overlay:Destroy()
	end
end)

print(string.format("\n%d passed, %d failed (%d expected warnings) [target: %s]", passed, failed, expectedWarnings, TARGET))
os.exit(failed == 0 and 0 or 1)
