# NexoR API

Methods that start with `_` are internal. Options tables are described per component in Components.md.

## Library

| Member | What it does |
|---|---|
| `NexoR:CreateWindow(config)` | Creates a window. Config: `Title, Author, Version, Theme, Language ("auto"), Size (Vector2), ToggleKey, Blur, UIScale, BuiltInPages, ConfigKey, Storage, Parent`. |
| `NexoR:RegisterTheme(name, colors)` | Adds a theme for every window. |
| `NexoR:AddTranslations(code, entries)` | Adds strings to one language. |
| `NexoR:SetVerificationProvider(fn)` | `fn(player) -> boolean`; true grants Member only. |
| `NexoR:GetRank(player?)` | Returns the rank name (may yield). |
| `NexoR:Notify(options)` | Notifies through the newest window. |
| `NexoR:Destroy()` | Destroys all windows. |
| `NexoR.Version / Ranks / Themes / Languages / Windows` | Read-only information. |

```lua
local Window = NexoR:CreateWindow({ Title = "NexoR", Theme = "NexoR Orange", ConfigKey = "mygame" })
NexoR:RegisterTheme("Ocean", { Primary = Color3.fromHex("0077CC") })
NexoR:AddTranslations("es", { ["shop.buy"] = "Comprar" })
NexoR:SetVerificationProvider(function(player) return player:GetAttribute("Verified") == true end)
print(NexoR:GetRank())
NexoR:Notify({ Title = "Hi" })
NexoR:Destroy()
```

## Window

### Tabs

- `Window:CreateTab({ Name, Icon, NameKey, Order })` returns a tab. A built-in name returns that tab.
- `Window:SelectTab(nameOrTab)` shows a tab.

```lua
local Shop = Window:CreateTab({ Name = "Shop", Icon = "star" })
Window:SelectTab("Settings")
```

Icons: `home grid sliders palette motion phone save bell gear info search x minus check chevron
chevronUp chevronRight dot star`, or any `rbxassetid://...`.

### Visibility and layout

| Method | Description |
|---|---|
| `Open()`, `Close()`, `Toggle()` | Animated show/hide. |
| `Minimize()`, `Restore()` | Collapse to the title bar and back. |
| `Destroy()` | Removes the GUI and disconnects every input connection. |
| `SetUIScale(n)` | 0.6 to 1.4 (also limited so the window fits the screen). |
| `SetCompact(bool)` | Smaller window with an icon-only sidebar. |
| `SetMobileMode(mode)` | `"auto"`, `"on"` or `"off"`. |
| `IsMobile()`, `ScreenSize()` | Current layout facts. |
| `SetFloatingButton(bool)`, `SetFloatingSize(36..72)`, `ResetFloatingPosition()` | Reopen button. |
| `SetBlur(bool)` | World blur while open. |
| `SetToggleKey(keyCodeOrName)` | Show/hide hotkey (cannot be cleared). |

```lua
Window:SetCompact(true); Window:SetUIScale(0.9); Window:SetToggleKey(Enum.KeyCode.K)
```

### Themes and language

| Method | Description |
|---|---|
| `SetTheme(name)` | Switches theme and drops overrides. Returns false if unknown. |
| `SetThemeValue(key, value)` | Overrides one theme key (see Themes.md). |
| `SetPrimary(color)` / `SetAccent(color)` | Primary + light shade / also secondary. |
| `SaveThemeAs(name)`, `DeleteTheme(name)` | Custom themes. Built-ins are protected. |
| `SetDefaultTheme(name)` | Applies now and on the next start. |
| `SetLanguage(code)` | `"auto"` or one of `NexoR.Languages`. |

```lua
Window:SetTheme("Midnight"); Window:SetThemeValue("CornerRadius", 12)
Window:SetAccent(Color3.fromHex("00AAFF")); Window:SaveThemeAs("My theme")
Window:SetLanguage("pt")
```

### State and configuration (may yield with DataStore storage)

| Method | Description |
|---|---|
| `ExportState()` / `ImportState(data)` | Plain table of all settings and flags; invalid values are ignored. |
| `SaveConfig(name)`, `LoadConfig(name)`, `DeleteConfig(name)`, `RenameConfig(old, new)` | Return `ok, err`. |
| `ListConfigs()` | Sorted profile names. |
| `SetDefaultConfig(name)`, `SetAutoLoad(bool)` | Auto-load behaviour. |
| `ResetInterface()` | Restores defaults, including flagged elements with a `Default`. |

```lua
local ok, err = Window:SaveConfig("Raid")
Window:SetDefaultConfig("Raid")
for _, name in ipairs(Window:ListConfigs()) do print(name) end
```

### Overlays

| Method | Returns |
|---|---|
| `Notify(options)` | handle with `Dismiss()`, or nil if muted |
| `Dialog({ Title, Content, Buttons = { { Name, Style, Callback, CloseOnClick } } })` | `Close()`, `Buttons` |
| `Confirm({ Title, Content, ConfirmText, CancelText, Danger, OnConfirm, OnCancel })` | same |
| `Popup({ Title, Content, Duration, Buttons })` | `Close()` |
| `CreateRadialMenu({ Items = { { Name, Icon, Callback } }, Key, Radius })` | `Open() Close() Toggle() Destroy() IsOpen` |
| `AttachTooltip(guiObject, text)` | tooltip on your own GUI object |

```lua
Window:Notify({ Title = "Saved", Type = "Success", Duration = 3, Position = "TopRight", Icon = "check" })
Window:Confirm({ Title = "Delete?", Danger = true, OnConfirm = function() print("deleted") end })
local wheel = Window:CreateRadialMenu({ Key = Enum.KeyCode.G, Items = { { Name = "Hide", Callback = function() Window:Close() end } } })
```

### Helpers

- `Sync(element, getter)` keeps a control showing `getter()`; `RefreshControls()` re-reads all of them.
- `BrandMark(parent, size)` draws the logo tile.

```lua
local muted = false
local mute = Window:CreateTab("Audio"):CreateToggle({ Name = "Mute", Callback = function(v) muted = v end })
Window:Sync(mute, function() return muted end)
muted = true
Window:RefreshControls() -- the toggle now shows "on"
```

## Tabs, sections and elements

Every tab and section has `Create<Component>(options)` (see Components.md). `tab:Select()` shows a tab.

Every element has: `Instance`, `SetTitle(text)`, `SetDescription(text)`, `SetVisible(bool)`,
`SetLocked(bool)`, `OnChanged(fn)` (returns a connection) and `Destroy()`.

```lua
local speed = Tab:CreateSlider({ Name = "Speed" })
local connection = speed:OnChanged(function(v) print(v) end)
speed:SetLocked(true); speed:SetTitle("Speed (locked)"); connection:Disconnect()
```

## Advanced objects

- `Window.Notifications`: `Push(options)`, `Clear()`, `Count()`, `SetPreference("enabled"|"position"|"duration", v)`, `History`.
- `Window.ctx.anim`: `Play(kind, instance, goals, onDone)`, `Set(kind, field, value)`, `SetEnabled`, `SetIntensity`, `Reset`.
- `Window.ctx.theme`: `Bind(instance, { Property = "ThemeKey" })`, `Current`, `Changed`.
- `Window.ctx.loc`: `Translate(key, ...)`, `Bind(instance, property, key)`, `Changed`.

```lua
local frame = Instance.new("Frame")
Window.ctx.theme:Bind(frame, { BackgroundColor3 = "Element" })
Window.ctx.anim:Play("Element", frame, { BackgroundTransparency = 0.5 })
print(Window.ctx.loc:Translate("common.save"))
```
