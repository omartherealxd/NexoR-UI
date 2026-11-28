# Localization

Languages: `en es pt fr de it ru ja ko zh` (Simplified Chinese). With `Language = "auto"` NexoR uses the
player's `LocaleId`, falling back to English. Players can pick a language in Settings.

Only text with a translation key changes. `Name = "..."` is developer text and stays as written.
Nothing is machine-translated at runtime.

```lua
NexoR:AddTranslations("en", { ["shop.buy"] = "Buy %s" })
NexoR:AddTranslations("es", { ["shop.buy"] = "Comprar %s" })
Tab:CreateButton({ NameKey = "shop.buy" })
print(Window.ctx.loc:Translate("shop.buy", "Sword")) -- central Translate function
```

Built-in dictionaries live in `src/Locales/`. Edit `tools/locales.txt` and run
`python3 tools/build_locales.py` to regenerate them (it checks that placeholders match), then
`python3 tools/build.py` to rebuild `dist/`.
Please have native speakers review the translations before release.
