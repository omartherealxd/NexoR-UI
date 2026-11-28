NexoR UI Library


A modern, customizable and feature-rich UI library for Roblox.


NexoR is a standalone UI library written in Luau, designed to help developers create clean, modern and interactive interfaces for their Roblox projects.


Built with customization, performance and simplicity in mind, NexoR provides a collection of UI components, themes, animations and configuration tools in one package.



  **Developer:** Omartf14  
  **Version:** 1.0.0  
  **Platform:** Roblox  
  **Language:** Luau




Features


NexoR includes a wide range of tools to help create and customize interfaces.




23+ UI Components — A collection of interface elements for different purposes.


5 Built-in Themes — Multiple visual styles to customize your interface.


Animations — Smooth interface transitions and interactions.


Configuration Profiles — Save and manage interface configurations.


10 Languages — Built-in localization support.


Integrated Pages — Ready-to-use interface pages.


Customizable Windows — Configure titles, authors and interface behavior.


Rank System — Built-in rank-related functionality.


Lightweight Loader — Load the library directly from GitHub.


Standalone Design — No separate UI framework installation required.




Installation


You can load NexoR directly from its GitHub repository using the loader.


local NexoR = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua"
))()

local Window = NexoR:CreateWindow({
    Title = "NexoR",
    Author = "Omartf14",
})

local Game = Window:CreateTab({
    Name = "Game",
    Icon = "star"
})

Game:CreateToggle({
    Name = "Show hints",
    Default = true,
    Flag = "hints",

    Callback = function(on)
        print(on)
    end
})



Default visibility key: RightShift (configurable).


You can also use BuiltInPages = false to create an empty window.


UI Customization


NexoR is designed to give developers control over the appearance and behavior of their interfaces.


Available customization features include:




Window titles and author information.


Built-in themes.


Component settings.


Interface visibility.


Configuration profiles.


Localization options.


Animation behavior.




Themes


NexoR includes five built-in themes.


Each theme provides a different visual appearance, allowing developers to adapt the interface to their preferred style.


Components


NexoR provides more than 23 UI components.


These components are designed to support different interface interactions and configuration options.


Refer to the source code and documentation for the available component methods and properties.


Localization


NexoR includes support for 10 languages.


This allows developers to configure the interface language and make their projects more accessible to different users.


Configuration Profiles


The configuration system allows supported interface settings to be saved and managed through profiles.


This makes it easier to maintain interface preferences between sessions.


Choosing a Version


The loader loads the exact release it belongs to, so a loader URL does not change behavior behind your back.


You can also choose explicitly by passing a configuration table to the loader.


local LOADER = "https://raw.githubusercontent.com/omartherealxd/NexoR-UI/main/loader/loader.lua"



Requirements


NexoR requires an environment that supports the following functionality:




Luau execution.


loadstring.


game:HttpGet.


Roblox UI classes.


Access to LocalPlayer and PlayerGui, or a valid custom parent.




Availability depends on the execution environment.


Project Structure


NexoR-UI/
│
├── src/
├── dist/
├── loader/
├── docs/
├── examples/
├── tests/
├── tools/
├── server/
│
├── CHANGELOG.md
├── LICENSE
└── README.md



Updates & Releases


NexoR follows versioned releases.


Current stable version: 1.0.0


Check the CHANGELOG to review version history and updates.


For future releases, use the official GitHub repository as the source of truth.


Support & Contributions


Found an issue or have a suggestion?


You can use the repository's GitHub Issues section to report bugs, suggest improvements or share feedback.


Please include:




A description of the issue.


Steps to reproduce it.


Expected behavior.


Actual behavior.




Official Repository


GitHub: https://github.com/omartherealxd/NexoR-UI


Developer & Owner: Omartf14


License


NexoR is distributed under the license included in this repository.


See LICENSE for the applicable permissions and restrictions.




  **NexoR UI Library**

Designed for developers. Built for customization.


© Omartf14




