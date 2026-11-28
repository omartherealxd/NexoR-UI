# Animations

All motion uses TweenService and these kinds: `WindowOpen, WindowClose, TabTransition, ButtonHover,
ButtonClick, Toggle, DropdownOpen, Notification, Popup, Element`.

Each kind has `Duration` (0-2 s), `Style` (EasingStyle name), `Direction` ("In", "Out", "InOut") and
`Enabled`. Global `Enabled` and `Intensity` (0-2, scales slide and zoom distance) apply to all.
If Roblox's reduced-motion setting is on, animations start disabled.

```lua
local anim = Window.ctx.anim
anim:Set("WindowOpen", "Style", "Back")
anim:Set("Toggle", "Duration", 0.25)
anim:Set("ButtonHover", "Enabled", false)
anim:SetIntensity(0.5)
anim:SetEnabled(false) -- everything instant
anim:Reset()
```

`anim:Play(kind, instance, goals, onDone)` tweens your own objects with the same settings.
The Animation Studio page edits all of this with a live preview, and profiles save it.
