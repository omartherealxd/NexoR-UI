<div align="center">
  <img src="https://github.com/omartherealxd.png" width="140" height="140" alt="Omartf14 GitHub Avatar" style="border-radius: 50%;" />
  <h1>NexoR UI</h1>
  <p><strong>A modern, customizable, and feature-rich Roblox UI library.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Version-1.0.0-FF6A00?style=for-the-badge" alt="Version" />
    <img src="https://img.shields.io/badge/Language-Luau-00A2FF?style=for-the-badge&logo=roblox&logoColor=white" alt="Luau" />
    <img src="https://img.shields.io/badge/Platform-Roblox-151515?style=for-the-badge&logo=roblox&logoColor=FF6A00" alt="Platform" />
    <img src="https://img.shields.io/badge/Developer-Solo_Project-D94A00?style=for-the-badge" alt="Solo Project" />
  </p>

  <p>
    <a href="#-installation">Installation</a> •
    <a href="#-quick-start">Quick Start</a> •
    <a href="#-features">Features</a> •
    <a href="#-api-overview">API Overview</a> •
    <a href="#-documentation">Documentation</a>
  </p>
</div>

---

## 📖 About NexoR

**NexoR** is an independent Roblox UI library engineered to deliver a modern, customizable, and fluid interface experience for Roblox projects.

The library prioritizes visual polish, modular flexibility, performance, and developer ergonomics—featuring a complete suite of UI components, dynamic themes, an animation engine, persistent configuration tools, and multi-language localization.

> **One creator. One vision. One project. NexoR.**

### Project Identity

| Attribute | Details |
| :--- | :--- |
| **Project** | NexoR UI |
| **Creator & Founder** | [Omartf14](https://github.com/omartherealxd) |
| **Development Team** | 1 Sole Developer |
| **Platform** | Roblox |
| **Language** | Luau |
| **Current Version** | `1.0.0` |

---

## ✨ Features

### 🧩 UI Components (23 Planned)

<details>
<summary><strong>Click to view all 23 UI components</strong></summary>
<br>

| Component | Description |
| :--- | :--- |
| **Button** | Interactive action buttons |
| **Toggle** | Boolean on/off switches |
| **Slider** | Adjustable numeric range controls |
| **Dropdown** | Single-option selection menu |
| **MultiDropdown** | Multiple-option selection menu |
| **Textbox** | Text input fields |
| **Keybind** | Custom keyboard shortcut listeners |
| **ColorPicker** | Interactive RGB/HSV color customization |
| **Label** | Simple single-line text display |
| **Paragraph** | Extended multi-line text blocks |
| **Separator** | Visual section dividers |
| **Badge** | Compact status indicators |
| **InfoPanel** | Highlighted information callouts |
| **ProgressBar** | Visual progress indicators |
| **Loader** | Animated loading states |
| **Section** | Structural containers to organize elements |
| **Search** | Real-time component filtering |
| **Dialog** | Modal dialog windows |
| **Confirm** | User confirmation prompts |
| **Popup** | Floating contextual overlays |
| **Tooltip** | Hover-triggered contextual hints |
| **Notification** | Toast notification system |
| **Radial Wheel Menu** | Circular quick-selection menu |

</details>

### 🖥️ Interface Pages
The interface is cleanly organized into **10 core views**:
1. `Dashboard` — Overview and quick stats
2. `UI Components` — Live component showcase
3. `Appearance` — Layout and visual adjustments
4. `Theme Studio` — Real-time theme editor
5. `Animation Studio` — Motion and easing controls
6. `Mobile HUD` — Touch-friendly controls
7. `Configuration Manager` — Save/load user profiles
8. `Notification Center` — Alert history and logs
9. `Settings` — Core library preferences
10. `About NexoR` — Version, credits, and creator info

### 🎨 Themes & Visual Identity
NexoR ships with **5 built-in themes** and supports registering custom themes at runtime:
* **NexoR Orange** *(Default)*
* **Dark Modern**
* **Midnight**
* **Liquid Glass**
* **Minimal**

#### Core Color Palette

| Role | Hex | Preview |
| :--- | :--- | :--- |
| **Primary Orange** | `#FF6A00` | ![#FF6A00](https://placehold.co/15x15/FF6A00/FF6A00.png) |
| **Dark Orange** | `#D94A00` | ![#D94A00](https://placehold.co/15x15/D94A00/D94A00.png) |
| **Light Orange** | `#FF8C32` | ![#FF8C32](https://placehold.co/15x15/FF8C32/FF8C32.png) |
| **Background** | `#080808` | ![#080808](https://placehold.co/15x15/080808/080808.png) |
| **Secondary Background** | `#151515` | ![#151515](https://placehold.co/15x15/151515/151515.png) |
| **Borders** | `#292929` | ![#292929](https://placehold.co/15x15/292929/292929.png) |
| **Text** | `#FFFFFF` | ![#FFFFFF](https://placehold.co/15x15/FFFFFF/FFFFFF.png) |

### ⚙️ Additional Systems
* **Animation Studio:** Control animation speed, easing styles, intensity, global toggles, and reduced-motion accessibility.
* **Configuration Manager:** Save, load, rename, delete, and auto-load default profiles with persistent flag storage (when a compatible storage adapter is available).
* **Localization (10 Languages):** Built-in support for `English`, `Spanish`, `Portuguese`, `French`, `German`, `Italian`, `Russian`, `Japanese`, `Korean`, and `Chinese`.
* **Adaptive Layout:** Draggable windows, minimize states, floating reopen button, compact mode, mobile layout, and dynamic UI scaling.
* **Cosmetic Ranks:** Display visual presentation badges (`Owner`, `Admin`, `Tester`, `VIP`, `Premium`, `Member`, `No Member`). *Note: Ranks are purely cosmetic and do not grant automatic privileges.*

---

## 📦 Installation

### Basic Loader
Load the latest compiled distribution directly via `loadstring`:

```lua
local NexoR = loadstring(
    game:HttpGet("[https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua](https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua)")
)()



Configurable Loader


Specify a target version, release channel, or minified build using the loader script:


local NexoR = loadstring(
    game:HttpGet("[https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua](https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua)")
)({
    Version = "1.0.0",
    Channel = "stable",
    Minified = false
})


OptionTypeDescription
VersionstringTarget library version (e.g., "1.0.0")
ChannelstringRelease channel ("stable" or "dev")
MinifiedbooleanLoad the minified production bundle
BaseUrlstringCustom source repository URL


🚀 Quick Start


local NexoR = loadstring(
    game:HttpGet("[https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua](https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua)")
)()

-- Create Main Window
local Window = NexoR:CreateWindow({
    Title = "NexoR",
    Subtitle = "Modern UI Library"
})

-- Send Welcome Notification
Window:Notify({
    Title = "NexoR",
    Content = "Interface initialized successfully."
})

-- Create Tab & Section
local Tab = Window:CreateTab({
    Name = "Dashboard"
})

local Section = Tab:CreateSection({
    Name = "Main Controls"
})

-- Add a Slider Component
Section:CreateSlider({
    Name = "WalkSpeed",
    Min = 16,
    Max = 200,
    Default = 16
})



📚 API Overview


<details>
<summary><strong>Library Methods & Properties</strong></summary>


-- Core Methods
NexoR:CreateWindow(config)
NexoR:RegisterTheme(theme)
NexoR:AddTranslations(language, translations)
NexoR:SetVerificationProvider(provider)
NexoR:GetRank(player)
NexoR:Notify(config)
NexoR:Destroy()

-- Read-Only Properties
NexoR.Version
NexoR.Ranks
NexoR.Themes
NexoR.Languages
NexoR.Windows



</details>


<details>
<summary><strong>Window, Tab & Section Methods</strong></summary>


-- Window Methods
Window:Notify(config)
Window:CreateTab(config)
Window:SaveConfig(name)
Window:Destroy()

-- Tab Methods
Tab:CreateSection(config)
Tab:CreateDropdown(config)
Tab:CreateKeybind(config)

-- Section Methods
Section:CreateSlider(config)



</details>


🛠️ Requirements




Roblox environment capable of executing Luau


loadstring and game:HttpGet enabled


Access to Players.LocalPlayer and PlayerGui (or a compatible UI container)


(Optional) Compatible file-system/storage adapter for persistent configuration profiles




📁 Project Structure


NexoR-UI/
├── src/
│   ├── core/
│   ├── components/
│   ├── themes/
│   ├── animations/
│   ├── localization/
│   └── configuration/
├── loader/
│   └── loader.lua
├── dist/
│   ├── NexoR.lua
│   └── NexoR.min.lua
├── docs/
│   ├── API.md
│   ├── Components.md
│   ├── Themes.md
│   ├── Animations.md
│   ├── Localization.md
│   ├── Configuration.md
│   ├── Ranks.md
│   ├── Runtime.md
│   └── Publishing.md
├── examples/
├── server/
├── tests/
├── tools/
├── VERSION
├── README.md
├── LICENSE
└── THIRD_PARTY_NOTICES



🏷️ Versioning & Release Channels


NexoR adheres to Semantic Versioning (MAJOR.MINOR.PATCH):




v1.0.0 — Initial stable release


v1.1.0 — New features and components


v1.1.1 — Bug fixes and performance patches


v2.0.0 — Major architectural updates



ChannelBranchPurpose
stablemainProduction-ready public releases
devdevActive development and experimental builds


📄 Documentation


Detailed guides and API specifications are maintained in the /docs directory:

DocumentTopic
API.mdComplete API reference
Components.mdComponent properties and callbacks
Themes.mdCreating and registering custom themes
Animations.mdEasing curves and motion settings
Localization.mdAdding custom language dictionaries
Configuration.mdProfile saving and storage adapters
Ranks.mdCosmetic rank badges and verification
Runtime.mdEnvironment compatibility
Publishing.mdBuild pipeline and release workflow


👨‍💻 Creator


<div align="center">
<img src="https://github.com/omartherealxd.png" width="100" height="100" alt="Omartf14" style="border-radius: 50%;" />
<h3>Omartf14</h3>
<p><strong>Creator · Founder · Sole Developer</strong></p>
<p>
<a href="https://github.com/omartherealxd">
<img src="https://img.shields.io/badge/GitHub-@omartherealxd-151515?style=flat-square&logo=github" alt="GitHub Profile" />
</a>
</p>
</div>


NexoR is designed, programmed, documented, and maintained independently by Omartf14—covering architecture, UI/UX design, animation systems, localization, and release management.


🙏 Credits & License




Inspiration: Acknowledges WindUI for MIT-licensed architectural patterns and inspiration. See THIRD_PARTY_NOTICES for full attributions.


License: Distributed under the terms specified in the LICENSE file.




<div align="center">


<strong>NexoR UI — Built with vision, developed independently.</strong>

Created by <a href="https://github.com/omartherealxd">Omartf14</a>
</div>


### Mejoras principales aplicadas:
1. **Syntax Highlighting en Lua:** Todos tus ejemplos de código ahora tienen bloques ```` ```lua ```` para que GitHub los coloree automáticamente.
2. **Badges y paleta visual:** Se agregaron insignias con los colores exactos de tu marca (`#FF6A00`, `#D94A00`, `#151515`) y muestras visuales de color en la tabla de *Visual Identity*.
3. **Secciones colapsables (`<details>`):** La tabla de 23 componentes y los métodos de la API están dentro de desplegables para que el README no se vea saturado a primera vista.
4. **Limpieza estructural:** Se corrigieron las tablas sin barras iniciales (`|`), los encabezados (`##`, `###`) y los enlaces directos hacia tus archivos de `/docs`.


