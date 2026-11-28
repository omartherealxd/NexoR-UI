# Themes

Presets: **NexoR Orange** (default), **Dark Modern**, **Midnight**, **Liquid Glass**, **Minimal**.

| Key | Meaning | NexoR Orange |
|---|---|---|
| `Primary / Secondary / Light` | accent shades | #FF6A00 / #D94A00 / #FF8C32 |
| `Background / Surface / Panel / Element` | layers | #080808 / #101010 / #151515 / #1B1B1B |
| `Border / Text / SubText` | lines and text | #292929 / #FFFFFF / #A0A0A0 |
| `Success / Error / Warning / Info` | status colors | |
| `WindowTransparency, BackgroundTransparency, ElementTransparency` | 0 to 0.9 | 0 |
| `CornerRadius` (0-20), `Spacing` (2-16) | shape | 8, 8 |
| `BordersVisible` | boolean | true |
| `FontFamily` | "Builder Sans", "Gotham", "Source Sans" | Builder Sans |

Text on accent fills switches between black and white automatically for contrast.

```lua
NexoR:RegisterTheme("Ocean", {
	Primary = Color3.fromHex("0077CC"), Light = Color3.fromHex("3399DD"),
	Background = Color3.fromHex("07121C"), CornerRadius = 10,
})
Window:SetTheme("Ocean")
```

Missing keys come from NexoR Orange. Players can edit and save themes in Theme Studio; custom themes are
kept in storage and inside saved profiles. Bind your own instances with
`Window.ctx.theme:Bind(instance, { BackgroundColor3 = "Panel" })` so they follow theme changes.
