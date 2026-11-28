# Components

Shared options: `Name` or `NameKey`, `Description` or `DescriptionKey`, `Tooltip` or `TooltipKey`,
`Flag` (saved in profiles), `Visible`, `LayoutOrder`. `NameKey` values are translated; `Name` is shown as is.

| Create... | Options | Methods | Callback |
|---|---|---|---|
| `Button` | `ButtonText` | `Fire()` | `()` |
| `Toggle` | `Default` | `Set(bool, silent)`, `Get()` | `(bool)` |
| `Slider` | `Min, Max, Default, Increment, Suffix, ReleaseOnly` | `Set(n, silent)`, `Get()` | `(number)` |
| `Dropdown` | `Options, Default` | `Set, Get, Refresh(options), Open, Close` | `(value)` |
| `MultiDropdown` | `Options, Default = {}, Max` | same as Dropdown | `({values})` |
| `Textbox` | `Default, Placeholder, ClearOnFocus, Numeric, MaxLength` | `Set, Get`, `.Box` | `(text, enterPressed)` |
| `Keybind` | `Default, ChangedCallback` | `Set(key), Get` | `(key)` on press |
| `ColorPicker` | `Default` | `Set(Color3 or hex), Get` | `(Color3)` |
| `Label` | `Text, TextKey, Color` | `Set, Get` | |
| `Paragraph` | `Title, Content, Code` | `Set, Get, SetTitle` | |
| `Separator` | `Text` | | |
| `Badge` | `Text, Color, Style = "filled"/"outline"` | `Set, Get, SetColor(color, filled)` | |
| `InfoPanel` | `Title, Items = { { "Label", "Value" } }` | `SetItem(label, value), Get(label)` | |
| `ProgressBar` | `Value, Max, Color` | `Set(n), Get` | `(value)` |
| `Loader` | `Speed, Color, Running` | `Start(), Stop()` | |
| `Section` | `Name, Collapsible, Collapsed` | all `Create*`, `SetCollapsed(bool)` | |
| `Search` | `Items, Limit, Placeholder` | `Search(q), SetItems, Set, Get` | `(item)` |

Keybind capture: Escape cancels, Backspace clears. Dropdown options may be strings or
`{ Value, Label, LabelKey }`. Overlays (Dialog, Confirm, Popup, Tooltip, Notification, Radial Wheel Menu)
are window methods; see API.md. The header search box filters the current tab.

## Examples

```lua
local Tab = Window:CreateTab({ Name = "Examples" })
Tab:CreateButton({ Name = "Reset", ButtonText = "Go", Callback = function() print("reset") end })
Tab:CreateToggle({ Name = "Hints", Default = true, Flag = "hints", Callback = print })
Tab:CreateSlider({ Name = "Volume", Min = 0, Max = 100, Default = 60, Suffix = "%", Callback = print })
Tab:CreateDropdown({ Name = "Mode", Options = { "Easy", "Hard" }, Default = "Easy", Callback = print })
Tab:CreateMultiDropdown({ Name = "Maps", Options = { "A", "B", "C" }, Max = 2, Callback = function(l) print(#l) end })
Tab:CreateTextbox({ Name = "Code", Numeric = true, MaxLength = 6, Callback = print })
Tab:CreateKeybind({ Name = "Dash", Default = Enum.KeyCode.Q, Callback = function() print("dash") end })
Tab:CreateColorPicker({ Name = "Trail", Default = Color3.fromHex("FF6A00"), Callback = print })

Tab:CreateLabel({ Text = "Hello" })
Tab:CreateParagraph({ Title = "About", Content = "Some longer text." })
Tab:CreateSeparator({ Text = "Status" })
Tab:CreateBadge({ Name = "Event", Text = "LIVE", Style = "outline" })
local info = Tab:CreateInfoPanel({ Title = "Match", Items = { { "Round", "1" } } })
info:SetItem("Round", "2")
local bar = Tab:CreateProgressBar({ Name = "XP", Max = 500 }); bar:Set(120)
local loader = Tab:CreateLoader({ Name = "Syncing" }); loader:Stop()

local Audio = Tab:CreateSection({ Name = "Audio", Collapsible = true })
Audio:CreateToggle({ Name = "Music" })
Tab:CreateSearch({ Name = "Items", Items = { "Sword", "Shield" }, Callback = print })
Tab:CreateButton({ Name = "Help", Tooltip = "Opens help", Callback = function() end })
```
