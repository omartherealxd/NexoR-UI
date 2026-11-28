<div align="center">
  <br />
  <img src="https://github.com/omartherealxd.png" width="145" height="145" alt="NexoR UI Logo" />

  <h1>NexoR UI Library</h1>
  <p><strong>A modern, modular, and high-craft Luau UI library for Roblox.</strong></p>
  <p>Created and maintained by <strong>Omartf14</strong></p>

  <p>
    <a href="https://github.com/omartherealxd/NexoR-UI/releases">
      <img src="https://img.shields.io/badge/Release-v1.0.0-FF6A00?style=for-the-badge&logo=github&logoColor=white" alt="Version 1.0.0" />
    </a>
    <img src="https://img.shields.io/badge/Language-Luau-151515?style=for-the-badge" alt="Language Luau" />
    <img src="https://img.shields.io/badge/Platform-Roblox-080808?style=for-the-badge" alt="Platform Roblox" />
    <img src="https://img.shields.io/badge/Maintainer-Omartf14-D94A00?style=for-the-badge" alt="Omartf14" />
  </p>

  <p>
    <a href="https://github.com/omartherealxd/NexoR-UI">GitHub Repository</a>
    ·
    <a href="https://github.com/omartherealxd">Creator Profile</a>
    ·
    <a href="CHANGELOG.md">Changelog</a>
  </p>

  <p>
    <a href="#about-nexor">About</a> •
    <a href="#installation">Installation</a> •
    <a href="#quick-start">Quick Start</a> •
    <a href="#features">Features</a> •
    <a href="#api-overview">API Overview</a> •
    <a href="#visual-identity">Visual Identity</a> •
    <a href="#project-structure">Structure</a> •
    <a href="#documentation">Docs</a>
  </p>
</div>

---

## About NexoR

**NexoR** is a standalone UI library for Roblox, written in Luau. It ships as a single file hosted on GitHub and is started with a lightweight `loadstring` loader.

The project focuses on visual quality, flexibility, functionality, and ease of use, combining UI components, themes, animations, configuration tools, and localization.

NexoR is developed independently by one developer: **Omartf14**. There is currently no development team behind the project; its design, programming, maintenance, updates, and documentation are handled by its creator.

> **One creator. One vision. One project. NexoR.**

---

## Project Identity

| Information | Details |
| :--- | :--- |
| **Project** | NexoR UI |
| **Creator** | Omartf14 |
| **Founder** | Omartf14 |
| **Developer** | Omartf14 |
| **Development Team** | 1 Developer |
| **Platform** | Roblox |
| **Language** | Luau |
| **Current Version** | 1.0.0 |
| **Repository** | [https://github.com/omartherealxd/NexoR-UI](https://github.com/omartherealxd/NexoR-UI) |

---

## Creator

<div align="center">
  <img src="https://github.com/omartherealxd.png" width="120" height="120" alt="Omartf14" />
  <h3>Omartf14</h3>
  <p><strong>Creator · Founder · Sole Developer</strong></p>
  <p>GitHub: <a href="https://github.com/omartherealxd">@omartherealxd</a></p>
</div>

**Omartf14** is the creator and sole developer of NexoR. All development decisions and project maintenance are managed independently.

Responsibilities include:

- Project architecture and development.
- Interface design and visual identity.
- UI component implementation.
- Theme and customization systems.
- Animation systems.
- Configuration management.
- Localization and translations.
- Documentation and examples.
- Testing, releases, and maintenance.

---

## Installation

`RightShift` shows or hides the window (configurable). Pass `BuiltInPages = false` for an empty window.

### Basic Loader

~~~lua
local NexoR = loadstring(game:HttpGet("https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua"))()

local Window = NexoR:CreateWindow({
	Title = "NexoR",
	Author = "Omartf14",
})

local Game = Window:CreateTab({ Name = "Game", Icon = "star" })
Game:CreateToggle({ Name = "Show hints", Default = true, Flag = "hints", Callback = function(on) print(on) end })
~~~

> Note: If you fork or configure a custom repository target, you can update the raw URL or run `python3 tools/configure_repo.py <user> <repo>` (see [docs/Publishing.md](docs/Publishing.md)).

### Choosing a Version

The loader loads the exact release it belongs to, so a loader URL never changes behavior behind your back. You can also choose explicitly (options are passed as a table to the loader chunk):

~~~lua
local LOADER = "https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua"

local NexoR = loadstring(game:HttpGet(LOADER))({
	Version = "1.0.0",   -- exact release (git tag v1.0.0); the loader checks the version it receives
	Minified = false,    -- true: dist/NexoR.min.lua (comments and indentation removed)
})
~~~

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `Version` | the loader's own release | Loads tag `vX.Y.Z`. Fails if the file does not report that version. |
| `Channel` | `"stable"` | `"dev"` loads the `dev` branch (unstable, API may change). Cannot be combined with `Version`. |
| `Minified` | `false` | Loads `dist/NexoR.min.lua`. |
| `BaseUrl` | the repository's raw URL | Use a fork or mirror. |

You can also load `dist/NexoR.lua` directly (`loadstring(game:HttpGet("https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua"))()`); the loader only adds version selection and clear error messages. If anything is wrong, the loader raises an error starting with `[NexoR Loader]` and never returns a partial library.

---

## Quick Start

~~~lua
Window:Notify({ Title = "NexoR", Description = "Loaded.", Type = "Success" })

local Tab = Window:CreateTab({ Name = "Example", Icon = "gear" })
local Section = Tab:CreateSection({ Name = "Audio" })
Section:CreateSlider({ Name = "Volume", Min = 0, Max = 100, Default = 60, Suffix = "%", Flag = "volume", Callback = print })
Tab:CreateDropdown({ Name = "Mode", Options = { "Easy", "Hard" }, Default = "Easy", Callback = print })
Tab:CreateKeybind({ Name = "Dash", Default = Enum.KeyCode.Q, Callback = function() print("dash") end })

Window:SaveConfig("Default")
~~~

A longer example is available in [examples/basic.lua](examples/basic.lua).

---

## Features

### UI Components

NexoR includes 23 planned UI components:

<details>
<summary><strong>Click to view all 23 UI components</strong></summary>

| Component | Description |
| :--- | :--- |
| `Button` | Interactive buttons |
| `Toggle` | Boolean switches |
| `Slider` | Adjustable numeric values |
| `Dropdown` | Select an option |
| `MultiDropdown` | Select multiple options |
| `Textbox` | Text input |
| `Keybind` | Keyboard shortcuts |
| `ColorPicker` | Color customization |
| `Label` | Simple text |
| `Paragraph` | Extended text |
| `Separator` | Visual separation |
| `Badge` | Small status indicators |
| `InfoPanel` | Information panels |
| `ProgressBar` | Progress indicators |
| `Loader` | Loading indicators |
| `Section` | Organize components |
| `Search` | Search functionality |
| `Dialog` | Dialog windows |
| `Confirm` | Confirmation prompts |
| `Popup` | Popup elements |
| `Tooltip` | Contextual information |
| `Notification` | Notification system |
| `Radial Wheel Menu` | Circular selection menu |

</details>

### Interface Pages

The interface is organized into 10 main pages:

| # | Page | # | Page |
| :---: | :--- | :---: | :--- |
| **1** | Dashboard | **6** | Mobile HUD |
| **2** | UI Components | **7** | Configuration Manager |
| **3** | Appearance | **8** | Notification Center |
| **4** | Theme Studio | **9** | Settings |
| **5** | Animation Studio | **10** | About NexoR |

### Themes

NexoR includes five visual themes:

- NexoR Orange (default)
- Dark Modern
- Midnight
- Liquid Glass
- Minimal

The theme system is designed to allow live editing, customization, and registration of additional themes.

### Animation Studio

The Animation Studio provides controls for customizing interface animations.

Features include:

- Animation speed.
- Easing selection.
- Animation intensity.
- Enable and disable animations.
- Reduced motion support.

### Configuration Manager

The configuration system is designed to support:

- Save configurations.
- Load configurations.
- Rename profiles.
- Delete profiles.
- Set a default profile.
- Automatic profile loading.
- Persistent flags when a compatible storage adapter is provided.

### Localization

NexoR is designed with support for 10 languages:

- English
- Spanish
- Portuguese
- French
- German
- Italian
- Russian
- Japanese
- Korean
- Chinese

The language is detected from the player's locale with English as the fallback, and developers can add strings.

### Interface Layout

The interface includes customization options such as:

- Draggable window.
- Minimize functionality.
- Floating reopen button.
- Compact mode.
- Mobile layout.
- UI scaling.

### Cosmetic Ranks

NexoR includes seven cosmetic rank labels:

- Owner
- Admin
- Tester
- VIP
- Premium
- Member
- No Member

These are presentation labels and do not automatically grant permissions or privileges.

---

## API Overview

- [docs/API.md](docs/API.md): library, window, tabs, overlays, configuration, advanced objects
- [docs/Components.md](docs/Components.md): every component and its options
- [docs/Themes.md](docs/Themes.md), [docs/Animations.md](docs/Animations.md), [docs/Localization.md](docs/Localization.md)
- [docs/Configuration.md](docs/Configuration.md): profiles and storage
- [docs/Ranks.md](docs/Ranks.md): the rank system
- [docs/Runtime.md](docs/Runtime.md): what the environment must provide
- [docs/Publishing.md](docs/Publishing.md): building and releasing from GitHub

<details>
<summary><strong>Library Methods & Read-Only Properties</strong></summary>

~~~lua
-- Methods
NexoR:CreateWindow(config)
NexoR:RegisterTheme(name, colors)
NexoR:AddTranslations(code, entries)
NexoR:SetVerificationProvider(fn)
NexoR:GetRank(player?)
NexoR:Notify(options)
NexoR:Destroy()

-- Read-only properties
NexoR.Version
NexoR.Ranks
NexoR.Themes
NexoR.Languages
NexoR.Windows
~~~

</details>

---

## Visual Identity

NexoR uses a dark interface (`#080808` / `#151515`) with orange accents (`#FF6A00`), matching the default **NexoR Orange** theme across components, menus, and interface pages.

| Role | Color |
| :--- | :--- |
| Primary | `#FF6A00` |
| Secondary | `#D94A00` |
| Accent | `#FF8C32` |
| Background | `#080808` |
| Panels | `#151515` |
| Borders | `#292929` |
| Text | `#FFFFFF` |

---

## Requirements

NexoR runs on the **client** and needs an environment that provides:

- `loadstring` and `game:HttpGet` support (to download the library).
- Access to `LocalPlayer` with a `PlayerGui` (or a `Parent` passed to `CreateWindow`).
- Standard Roblox UI classes.

Full environment details are in [docs/Runtime.md](docs/Runtime.md). Configuration profiles are kept in memory unless you provide a compatible storage adapter; see [docs/Configuration.md](docs/Configuration.md).

---

## Project Structure

~~~text
src/            library source (init.lua, Core/, Components/, Pages/, Config/, Locales/, Assets.lua)
dist/           NexoR.lua and NexoR.min.lua, generated by tools/build.py (committed: GitHub serves them)
loader/         loader.lua, the file users loadstring
examples/       basic.lua
server/         optional DataStore bridge for game developers (see docs/Configuration.md)
tests/          headless tests against a strict Roblox mock
tools/          build.py, build_locales.py, configure_repo.py, check.sh
docs/           guides and release notes
~~~

Run checks and build verification:

~~~sh
sh tools/check.sh      # build, verify dist is current, run every test against src and dist
~~~

---

## Versioning

- `VERSION` holds the version; `NexoR.Version` returns it at runtime (for example `"1.0.0"`).
- Stable releases are git tags `vX.Y.Z` with `dist/` committed, plus notes in [CHANGELOG.md](CHANGELOG.md) and [docs/releases](docs/releases). The `main` branch always holds the latest stable release.
- Development happens on the `dev` branch, whose version ends in `-dev` (for example `1.1.0-dev`).
- Public API changes are documented in the changelog before a release; breaking changes only in a new major version.

---

## Documentation

| File | Description |
| :--- | :--- |
| [docs/API.md](docs/API.md) | Main API reference |
| [docs/Components.md](docs/Components.md) | UI component documentation |
| [docs/Themes.md](docs/Themes.md) | Theme customization |
| [docs/Animations.md](docs/Animations.md) | Animation settings |
| [docs/Localization.md](docs/Localization.md) | Language support |
| [docs/Configuration.md](docs/Configuration.md) | Configuration management |
| [docs/Ranks.md](docs/Ranks.md) | Cosmetic ranks |
| [docs/Runtime.md](docs/Runtime.md) | Runtime requirements |
| [docs/Publishing.md](docs/Publishing.md) | Build and release process |

---

## Español (resumen)

NexoR se distribuye como un solo archivo en GitHub y se inicia con `loadstring` (ver "Installation" arriba). `RightShift` muestra u oculta la ventana. El rango Owner se define en `src/Config/Ranks.lua` y queda incluido al generar `dist/` con `python3 tools/build.py`.

---

## Credits

Architecture patterns informed by [WindUI](https://github.com/Footagesus/WindUI) by Footagesus (MIT); see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Copyright (c) 2026 Omartf14.

---

## License

See the [LICENSE](LICENSE) file for applicable terms. The current `LICENSE` is "all rights reserved": it grants no right to copy or redistribute, so decide on a license before making the repository public.

---

## Links

- GitHub Repository: https://github.com/omartherealxd/NexoR-UI
- Creator: https://github.com/omartherealxd
- Creator Avatar: https://github.com/omartherealxd.png

---

<p align="center">
  <strong>NexoR UI — Built with vision, developed independently.</strong>
</p>
<p align="center">
  Created by <a href="https://github.com/omartherealxd">Omartf14</a>
</p>
