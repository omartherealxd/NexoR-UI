# NexoR UI Library

NexoR is a standalone UI library for Roblox, written in Luau. It ships as **one file hosted on GitHub** and is
started with a lightweight `loadstring` loader. Developer and owner: **Omartf14**.

Current stable version: **1.0.0** (see [CHANGELOG.md](CHANGELOG.md)).

## Installation

<!-- placeholder-note -->
> The repository URL is not final yet. Replace `YOUR_GITHUB_USER/YOUR_REPO` with the official repository
> (or run `python3 tools/configure_repo.py <user> <repo>` once, see [docs/Publishing.md](docs/Publishing.md)).
<!-- /placeholder-note -->

```lua
local NexoR = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_GITHUB_USER/YOUR_REPO/main/loader/loader.lua"))()

local Window = NexoR:CreateWindow({
	Title = "NexoR",
	Author = "Omartf14",
})

local Game = Window:CreateTab({ Name = "Game", Icon = "star" })
Game:CreateToggle({ Name = "Show hints", Default = true, Flag = "hints", Callback = function(on) print(on) end })
```

`RightShift` shows or hides the window (configurable). Pass `BuiltInPages = false` for an empty window.

### Choosing a version

The loader loads the exact release it belongs to, so a loader URL never changes behavior behind your back.
You can also choose explicitly (options are passed as a table to the loader chunk):

```lua
local LOADER = "https://raw.githubusercontent.com/YOUR_GITHUB_USER/YOUR_REPO/main/loader/loader.lua"

local NexoR = loadstring(game:HttpGet(LOADER))({
	Version = "1.0.0",   -- exact release (git tag v1.0.0); the loader checks the version it receives
	Minified = false,    -- true: dist/NexoR.min.lua (comments and indentation removed)
})
```

| Option | Default | Meaning |
|---|---|---|
| `Version` | the loader's own release | Loads tag `vX.Y.Z`. Fails if the file does not report that version. |
| `Channel` | `"stable"` | `"dev"` loads the `dev` branch (unstable, API may change). Cannot be combined with `Version`. |
| `Minified` | `false` | Loads `dist/NexoR.min.lua`. |
| `BaseUrl` | the repository's raw URL | Use a fork or mirror. |

You can also load `dist/NexoR.lua` directly (`loadstring(game:HttpGet(".../dist/NexoR.lua"))()`); the loader only adds
version selection and clear error messages. If anything is wrong, the loader raises an error starting with
`[NexoR Loader]` and never returns a partial library.

## Features

- **Components (23):** Button, Toggle, Slider, Dropdown, MultiDropdown, Textbox, Keybind, ColorPicker, Label,
  Paragraph, Separator, Badge, InfoPanel, ProgressBar, Loader, Section, Search, Dialog, Confirm, Popup, Tooltip,
  Notification and Radial Wheel Menu.
- **Ten built-in pages:** Dashboard, UI Components, Appearance, Theme Studio, Animation Studio, Mobile HUD,
  Configuration Manager, Notification Center, Settings and About NexoR.
- **Themes (5):** NexoR Orange (default), Dark Modern, Midnight, Liquid Glass, Minimal; live editing and custom themes.
- **Animations** with a studio page (speed, easing, intensity, on/off; respects the reduced-motion setting).
- **Configuration profiles:** save, load, rename, delete, default profile and auto-load; elements with a `Flag` are saved.
- **Localization (10):** English, Spanish, Portuguese, French, German, Italian, Russian, Japanese, Korean, Chinese.
  The language is detected from the player's locale; English is the fallback. Developers can add strings.
- **Layout:** drag, minimize, floating reopen button, compact mode, mobile layout, UI scale.
- **Ranks:** seven cosmetic ranks (Owner, Admin, Tester, VIP, Premium, Member, No Member).

## Visual identity

| Role | Color |
|---|---|
| Primary | `#FF6A00` |
| Secondary | `#D94A00` |
| Accent | `#FF8C32` |
| Background | `#080808` |
| Panels | `#151515` |
| Borders | `#292929` |
| Text | `#FFFFFF` |

Black surfaces with orange accents; these are the values of the default **NexoR Orange** theme.

## Basic usage

```lua
Window:Notify({ Title = "NexoR", Description = "Loaded.", Type = "Success" })

local Tab = Window:CreateTab({ Name = "Example", Icon = "gear" })
local Section = Tab:CreateSection({ Name = "Audio" })
Section:CreateSlider({ Name = "Volume", Min = 0, Max = 100, Default = 60, Suffix = "%", Flag = "volume", Callback = print })
Tab:CreateDropdown({ Name = "Mode", Options = { "Easy", "Hard" }, Default = "Easy", Callback = print })
Tab:CreateKeybind({ Name = "Dash", Default = Enum.KeyCode.Q, Callback = function() print("dash") end })

Window:SaveConfig("Default")
```

A longer script is in [examples/basic.lua](examples/basic.lua).

## API documentation

- [docs/API.md](docs/API.md): library, window, tabs, overlays, configuration, advanced objects
- [docs/Components.md](docs/Components.md): every component and its options
- [docs/Themes.md](docs/Themes.md), [docs/Animations.md](docs/Animations.md), [docs/Localization.md](docs/Localization.md)
- [docs/Configuration.md](docs/Configuration.md): profiles and storage
- [docs/Ranks.md](docs/Ranks.md): the rank system
- [docs/Runtime.md](docs/Runtime.md): what the environment must provide
- [docs/Publishing.md](docs/Publishing.md): building and releasing from GitHub

Library members: `NexoR:CreateWindow(config)`, `NexoR:RegisterTheme(name, colors)`, `NexoR:AddTranslations(code, entries)`,
`NexoR:SetVerificationProvider(fn)`, `NexoR:GetRank(player?)`, `NexoR:Notify(options)`, `NexoR:Destroy()` and the
read-only `NexoR.Version / Ranks / Themes / Languages / Windows`.

## Versioning and releases

- `VERSION` holds the version; `NexoR.Version` returns it at runtime (for example `"1.0.0"`).
- Stable releases are git tags `vX.Y.Z` with `dist/` committed, plus notes in [CHANGELOG.md](CHANGELOG.md) and
  [docs/releases](docs/releases). The `main` branch always holds the latest stable release.
- Development happens on the `dev` branch, whose version ends in `-dev` (for example `1.1.0-dev`).
- Public API changes are documented in the changelog before a release; breaking changes only in a new major version.

## Runtime requirements

NexoR runs on the **client** and needs an environment that provides `loadstring` and `game:HttpGet` (to download it),
a `LocalPlayer` with a `PlayerGui` (or a `Parent` you pass to `CreateWindow`), and the standard Roblox UI classes.
The details, what was tested and what was not, are in [docs/Runtime.md](docs/Runtime.md). Profiles are kept in memory
unless you give the window a storage adapter; see [docs/Configuration.md](docs/Configuration.md).

## Development

```
src/            library source (init.lua, Core/, Components/, Pages/, Config/, Locales/, Assets.lua)
dist/           NexoR.lua and NexoR.min.lua, generated by tools/build.py (committed: GitHub serves them)
loader/         loader.lua, the file users loadstring
examples/       basic.lua
server/         optional DataStore bridge for game developers (see docs/Configuration.md)
tests/          headless tests against a strict Roblox mock
tools/          build.py, build_locales.py, configure_repo.py, check.sh
docs/           guides and release notes
```

```
sh tools/check.sh      # build, verify dist is current, run every test against src and dist
```

## Español (resumen)

NexoR se distribuye como un solo archivo en GitHub y se inicia con `loadstring` (ver "Installation" arriba, cambia
`YOUR_GITHUB_USER/YOUR_REPO` por el repositorio oficial). `RightShift` muestra u oculta la ventana. El rango Owner
se define en `src/Config/Ranks.lua` y queda incluido al generar `dist/` con `python3 tools/build.py`.

## Credits and license

Architecture patterns informed by [WindUI](https://github.com/Footagesus/WindUI) by Footagesus (MIT); see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Copyright (c) 2026 Omartf14. The current [LICENSE](LICENSE) is
"all rights reserved": it grants no right to copy or redistribute, so decide on a license before making the repository public.
