<div align="center">
  <br />
  <img src="https://github.com/omartherealxd.png" width="145" height="145" alt="NexoR UI Logo" style="border-radius: 50%; border: 3px solid #FF6A00;" />

  <h1>NexoR UI</h1>
  <p><strong>A modern, modular, and high-craft Luau UI library for Roblox.</strong></p>

  <p>
    <a href="https://github.com/omartherealxd/NexoR-UI/releases">
      <img src="https://img.shields.io/badge/Release-v1.0.0-FF6A00?style=for-the-badge&logo=github&logoColor=white" alt="Version 1.0.0" />
    </a>
    <img src="https://img.shields.io/badge/Language-Luau-00A2FF?style=for-the-badge&logo=roblox&logoColor=white" alt="Language Luau" />
    <img src="https://img.shields.io/badge/Platform-Roblox-151515?style=for-the-badge&logo=roblox&logoColor=FF6A00" alt="Platform Roblox" />
    <img src="https://img.shields.io/badge/Maintained_By-Omartf14-D94A00?style=for-the-badge" alt="Solo Developer" />
  </p>

  <p>
    <a href="#-installation">Installation</a> •
    <a href="#-quick-start">Quick Start</a> •
    <a href="#-features--architecture">Features</a> •
    <a href="#-api-reference">API Reference</a> •
    <a href="#-visual-identity">Visual Identity</a> •
    <a href="#-documentation">Documentation</a>
  </p>
</div>

---

## 📖 Overview

**NexoR UI** is an independent Roblox interface library designed to deliver a smooth, highly customizable, and visually cohesive user experience for Luau projects.

Built around modularity and visual precision, NexoR combines **23 UI components**, a live **Theme & Animation Studio**, **multi-language localization**, and **profile configuration management** inside a clean, self-contained architecture.

<table>
  <tr>
    <td><strong>🏗️ Architecture</strong></td>
    <td>Modular Luau design with separated core, components, themes, animations, localization, and config layers.</td>
  </tr>
  <tr>
    <td><strong>🎨 Customization</strong></td>
    <td>5 curated themes, custom theme registration, dynamic UI scaling, compact mode, and mobile HUD support.</td>
  </tr>
  <tr>
    <td><strong>⚡ Motion Engine</strong></td>
    <td>Dedicated Animation Studio with speed, intensity, easing curves, and reduced-motion accessibility controls.</td>
  </tr>
  <tr>
    <td><strong>🌍 Global Ready</strong></td>
    <td>Native localization architecture supporting 10 languages out of the box.</td>
  </tr>
</table>

---

## 📦 Installation

### 1. Standard Distribution (Recommended)
Load the compiled stable build directly into your Luau environment:

```lua
local NexoR = loadstring(
    game:HttpGet("[https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua](https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua)")
)()



2. Configurable Loader


Use loader.lua to specify a version, release channel, or minified bundle:


local NexoR = loadstring(
    game:HttpGet("[https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua](https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua)")
)({
    Version = "1.0.0",
    Channel = "stable", -- "stable" | "dev"
    Minified = false
})


ParameterTypeDefaultDescription
Versionstring"1.0.0"Target library release version
Channelstring"stable"Release branch channel ("stable" or "dev")
MinifiedbooleanfalseLoads NexoR.min.lua when set to true
BaseUrlstringRepo URLCustom raw repository endpoint


Note: Ensure the target dist/ or loader/ files are published on the corresponding branch before invoking game:HttpGet.


🚀 Quick Start


Create a window, trigger a notification, and populate tabs and sections in a few lines of Luau:


local NexoR = loadstring(
    game:HttpGet("[https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua](https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua)")
)()

-- 1. Initialize the Main Window
local Window = NexoR:CreateWindow({
    Title = "NexoR",
    Subtitle = "Modern UI Library"
})

-- 2. Trigger a Welcome Notification
Window:Notify({
    Title = "NexoR Initialized",
    Content = "Interface loaded and ready."
})

-- 3. Create a Tab & Section
local DashboardTab = Window:CreateTab({
    Name = "Dashboard"
})

local MainSection = DashboardTab:CreateSection({
    Name = "Player Controls"
})

-- 4. Add Interactive Components
MainSection:CreateSlider({
    Name = "WalkSpeed",
    Min = 16,
    Max = 200,
    Default = 16
})



✨ Features & Architecture


🧩 UI Component Suite (23 Planned)


<details>
<summary><strong>Click to expand the full 23-component catalog</strong></summary>
<br />

CategoryComponentDescription
Inputs & ActionsButtonInteractive trigger buttons
ToggleBoolean state switches
SliderNumeric range sliders
DropdownSingle-item selection menus
MultiDropdownMulti-item selection menus
TextboxText input fields
KeybindKeyboard shortcut listeners
ColorPickerInteractive color selection controls
Display & FeedbackLabelSingle-line text elements
ParagraphMulti-line formatted text blocks
BadgeCompact status tags
InfoPanelHighlighted information callout panels
ProgressBarVisual completion indicators
LoaderAnimated loading spinners/indicators
Layout & NavigationSectionGrouped component containers
SeparatorClean horizontal dividers
SearchReal-time component & option search
Radial Wheel MenuCircular quick-action selection wheel
Overlays & AlertsDialogModal dialog windows
ConfirmAction confirmation prompts
PopupContextual floating popups
TooltipHover-triggered informational hints
NotificationNon-intrusive toast notification system


</details>


🖥️ Interface Pages (10 Built-In Views)

#PagePurpose#PagePurpose
01DashboardCentral hub & status overview06Mobile HUDTouch-optimized overlay controls
02UI ComponentsInteractive component showcase07Configuration ManagerProfile save, load & auto-load
03AppearanceLayout, scaling & compact mode08Notification CenterAlert logs & history
04Theme StudioLive theme preview & editor09SettingsCore runtime preferences
05Animation StudioSpeed, easing & motion tuning10About NexoRVersion, credits & creator info


🎨 Themes, Motion & Localization




5 Built-In Themes: NexoR Orange, Dark Modern, Midnight, Liquid Glass, and Minimal — plus full support for registering custom themes via NexoR:RegisterTheme().


Animation Studio: Fine-tune animation speed, easing curves, motion intensity, global animation toggles, and Reduced Motion mode.


Configuration Manager: Save, load, rename, delete, and set default profiles with automatic loading and persistent flags (when a compatible storage adapter is present).


10 Supported Languages: English, Spanish, Portuguese, French, German, Italian, Russian, Japanese, Korean, and Chinese.


Adaptive Window Controls: Draggable frame, minimize state, floating reopen button, compact mode, mobile layout, and UI scaling.


Cosmetic Ranks: Visual identity badges (Owner, Admin, Tester, VIP, Premium, Member, No Member). Ranks are purely presentational and do not grant automatic permissions.




📚 API Reference


<details>
<summary><strong>Core Library Methods & Read-Only Properties</strong></summary>


-- Library Methods
NexoR:CreateWindow(config)
NexoR:RegisterTheme(theme)
NexoR:AddTranslations(language, translations)
NexoR:SetVerificationProvider(provider)
NexoR:GetRank(player)
NexoR:Notify(config)
NexoR:Destroy()

-- Read-Only Properties
NexoR.Version    -- Current library version string
NexoR.Ranks      -- Registered cosmetic rank definitions
NexoR.Themes     -- Available theme registry
NexoR.Languages  -- Registered localization dictionaries
NexoR.Windows    -- Active window instances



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


Refer to docs/API.md for full parameter schemas, callbacks, and return values.


🎨 Visual Identity


NexoR is designed around a high-contrast dark palette accented with vibrant orange highlights:

TokenHexSwatchUsage
Primary Orange#FF6A00Primary accents, active toggles, highlights
Dark Orange#D94A00Pressed states, gradients, secondary accents
Light Orange#FF8C32Hover states, glowing borders
Background#080808Main window canvas
Secondary Background#151515Cards, sections, inputs, sidebars
Borders#292929Subtle structural dividers and strokes
Text#FFFFFFPrimary typography


🛠️ Runtime Requirements & Versioning


Environment Requirements




Roblox client/runtime supporting Luau execution


loadstring and game:HttpGet enabled


Access to Players.LocalPlayer and PlayerGui (or a compatible UI container)


(Optional) Compatible file-system/storage adapter for persistent configuration profiles




Semantic Versioning & Channels


NexoR follows Semantic Versioning (MAJOR.MINOR.PATCH — e.g., v1.0.0, v1.1.0, v1.1.1, v2.0.0):

ChannelBranchDescription
stablemainVerified, production-ready releases
devdevActive development and experimental updates


📁 Project Structure & Documentation


<table>
<tr>
<td valign="top" width="48%">


Repository Layout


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
├── examples/
├── server/
├── tests/
├── tools/
├── VERSION
├── README.md
├── LICENSE
└── THIRD_PARTY_NOTICES



</td>
<td valign="top" width="52%">


Documentation Index (/docs)

FileDescription
API.mdMain API reference
Components.mdUI component documentation
Themes.mdTheme customization & creation
Animations.mdAnimation & easing configuration
Localization.mdMulti-language support
Configuration.mdProfile & flag persistence
Ranks.mdCosmetic rank badges
Runtime.mdRuntime environment specs
Publishing.mdBuild & release pipeline


</td>
</tr>
</table>


👨‍💻 Creator & Maintenance


<div align="center">
<img src="https://github.com/omartherealxd.png" width="110" height="110" alt="Omartf14" style="border-radius: 50%; border: 2px solid #FF6A00;" />
<h3>Omartf14</h3>
<p><strong>Creator · Founder · Sole Developer</strong></p>
<p>
<a href="https://github.com/omartherealxd">
<img src="https://img.shields.io/badge/GitHub-@omartherealxd-151515?style=for-the-badge&logo=github&logoColor=FF6A00" alt="Omartf14 GitHub" />
</a>
</p>
<p><em>One creator. One vision. One project. NexoR.</em></p>
</div>


NexoR is an independent solo project. All core architecture, UI/UX design, component engineering, animation systems, localization, documentation, and release maintenance are handled directly by Omartf14.


🙏 Credits & License




Inspiration: Acknowledges WindUI for MIT-licensed architectural patterns and inspiration. Refer to THIRD_PARTY_NOTICES for full attributions.


License: Distributed under the terms specified in LICENSE.




<div align="center">
<br />
<strong>NexoR UI — Built with vision, developed independently.</strong><br />
Created and maintained by <a href="https://github.com/omartherealxd">Omartf14</a>
</div>





