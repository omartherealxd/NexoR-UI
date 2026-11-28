NexoR UI



  



NexoR UI



  A modern, customizable and feature-rich Roblox UI library.




  Created and maintained by Omartf14




  GitHub Repository
  ·
  Creator Profile




About NexoR


NexoR is an independent Roblox UI library created to provide a modern, customizable and smooth interface experience for Roblox projects.


The project focuses on visual quality, flexibility, functionality and ease of use. It includes a collection of UI components, themes, animations, configuration tools and customization options.


NexoR is developed independently by one developer: Omartf14.


There is currently no development team behind the project. Its design, programming, maintenance, updates and documentation are handled by its creator.


Project Identity




Information
Details




Project
NexoR UI


Creator
Omartf14


Founder
Omartf14


Developer
Omartf14


Development Team
1 Developer


Platform
Roblox


Language
Luau


Current Version
1.0.0


Repository
GitHub




Creator



  



Omartf14



  Creator · Founder · Sole Developer



GitHub: @omartherealxd


Omartf14 is the creator and sole developer of NexoR. All development decisions and project maintenance are managed independently.


Responsibilities include:




Project architecture and development.


Interface design and visual identity.


UI component implementation.


Theme and customization systems.


Animation systems.


Configuration management.


Localization and translations.


Documentation and examples.


Testing, releases and maintenance.





  One creator. One vision. One project. NexoR.




Features


UI Components


NexoR includes 23 planned UI components:




Component
Description




Button
Interactive buttons


Toggle
Boolean switches


Slider
Adjustable numeric values


Dropdown
Select an option


MultiDropdown
Select multiple options


Textbox
Text input


Keybind
Keyboard shortcuts


ColorPicker
Color customization


Label
Simple text


Paragraph
Extended text


Separator
Visual separation


Badge
Small status indicators


InfoPanel
Information panels


ProgressBar
Progress indicators


Loader
Loading indicators


Section
Organize components


Search
Search functionality


Dialog
Dialog windows


Confirm
Confirmation prompts


Popup
Popup elements


Tooltip
Contextual information


Notification
Notification system


Radial Wheel Menu
Circular selection menu




Interface Pages


The interface is organized into 10 main pages:




Dashboard


UI Components


Appearance


Theme Studio


Animation Studio


Mobile HUD


Configuration Manager


Notification Center


Settings


About NexoR




Themes


NexoR includes five visual themes:




NexoR Orange


Dark Modern


Midnight


Liquid Glass


Minimal




The theme system is designed to allow customization and registration of additional themes.


Animation Studio


The Animation Studio provides controls for customizing interface animations.


Features include:




Animation speed.


Easing selection.


Animation intensity.


Enable and disable animations.


Reduced motion support.




Configuration Manager


The configuration system is designed to support:




Save configurations.


Load configurations.


Rename profiles.


Delete profiles.


Set a default profile.


Automatic profile loading.


Persistent flags when a compatible storage adapter is available.




Localization


NexoR is designed with support for 10 languages:




Language




English


Spanish


Portuguese


French


German


Italian


Russian


Japanese


Korean


Chinese




Interface Layout


The interface includes customization options such as:




Draggable window.


Minimize functionality.


Floating reopen button.


Compact mode.


Mobile layout.


UI scaling.




Cosmetic Ranks


NexoR includes seven cosmetic rank labels:




Owner


Admin


Tester


VIP


Premium


Member


No Member




These are presentation labels and do not automatically grant permissions or privileges.



Installation


NexoR is designed to be loaded from its hosted Luau source.


Basic Loader


local NexoR = loadstring(
    game:HttpGet(
        "https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/dist/NexoR.lua"
    )
)()





The URL requires the corresponding file to be published in the repository.




Loader Configuration


The loader is designed around these configuration options:




Option
Description




Version
Select a library version


Channel
Select a release channel


Minified
Use a minified build


BaseUrl
Set the source URL




Example configuration:


local NexoR = loadstring(
    game:HttpGet(
        "https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua"
    )
)({
    Version = "1.0.0",
    Channel = "stable",
    Minified = false
})



The loader configuration must match the options implemented in the published loader.



Quick Start


Example of the intended API style:


local Window = NexoR:CreateWindow({
    Title = "NexoR",
    Subtitle = "Modern UI Library"
})

Window:Notify({
    Title = "NexoR",
    Content = "Interface initialized successfully."
})

local Tab = Window:CreateTab({
    Name = "Dashboard"
})

local Section = Tab:CreateSection({
    Name = "Main"
})

Section:CreateSlider({
    Name = "Example Slider",
    Min = 0,
    Max = 100,
    Default = 50
})



This example illustrates the intended API structure. Exact configuration fields and method signatures depend on the published implementation.



API Overview


Main Library


NexoR:CreateWindow(config)
NexoR:RegisterTheme(theme)
NexoR:AddTranslations(language, translations)
NexoR:SetVerificationProvider(provider)
NexoR:GetRank(player)
NexoR:Notify(config)
NexoR:Destroy()



Read-only Properties


NexoR.Version
NexoR.Ranks
NexoR.Themes
NexoR.Languages
NexoR.Windows



Window Methods


Window:Notify(config)
Window:CreateTab(config)
Window:SaveConfig(name)
Window:Destroy()



Tab Methods


Tab:CreateSection(config)
Tab:CreateDropdown(config)
Tab:CreateKeybind(config)



Section Methods


Section:CreateSlider(config)



Refer to the API documentation for the exact parameters and supported return values.



Visual Identity


NexoR uses a dark interface with orange accents.




Color
Hex




Primary Orange
#FF6A00


Dark Orange
#D94A00


Light Orange
#FF8C32


Background
#080808


Secondary Background
#151515


Borders
#292929


Text
#FFFFFF




The visual identity is designed to remain consistent across components, menus and interface pages.



Requirements


The intended runtime environment requires:




Roblox environment capable of executing Luau.


loadstring support.


game:HttpGet support.


Access to LocalPlayer.


Access to PlayerGui or a compatible parent.


Standard Roblox UI classes.




Some functionality, especially persistent configuration storage, may require an additional compatible storage adapter.



Project Structure


The intended project organization is:


NexoR-UI/
│
├── src/
│   ├── core/
│   ├── components/
│   ├── themes/
│   ├── animations/
│   ├── localization/
│   └── configuration/
│
├── loader/
│   └── loader.lua
│
├── dist/
│   ├── NexoR.lua
│   └── NexoR.min.lua
│
├── examples/
│
├── server/
│
├── tests/
│
├── tools/
│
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
│
├── VERSION
├── README.md
├── LICENSE
└── THIRD_PARTY_NOTICES



This describes the intended organization; individual files should be included in the repository as their implementation becomes available.



Versioning


NexoR follows semantic versioning:


MAJOR.MINOR.PATCH


Example:




1.0.0 — Initial stable release.


1.1.0 — New features.


1.1.1 — Bug fixes.


2.0.0 — Major changes.




Release tags follow this format:


v1.0.0
v1.1.0
v1.1.1



Release Channels




Channel
Purpose




stable
Stable public releases


dev
Development builds




The main branch is intended for stable releases, while the dev branch is intended for ongoing development.



Documentation


The documentation is organized into these planned sections:




File
Description




API.md
Main API reference


Components.md
UI component documentation


Themes.md
Theme customization


Animations.md
Animation settings


Localization.md
Language support


Configuration.md
Configuration management


Ranks.md
Cosmetic ranks


Runtime.md
Runtime requirements


Publishing.md
Build and release process





Credits


NexoR is an independent project.


The project acknowledges WindUI for MIT-licensed architecture patterns and inspiration.


Third-party notices and applicable license information should be maintained in THIRD_PARTY_NOTICES.



License


NexoR is distributed under its repository license.


See the LICENSE file for the applicable terms.



Links




GitHub Repository: https://github.com/omartherealxd/NexoR-UI


Creator: https://github.com/omartherealxd


Creator Avatar: https://github.com/omartherealxd.png






  NexoR UI — Built with vision, developed independently.




  Created by Omartf14


