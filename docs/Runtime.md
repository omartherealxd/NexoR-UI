# Runtime requirements

NexoR is a client-side library. This page lists what the environment must provide, based on what the code calls,
and says what has and has not been tested.

## What NexoR needs

| Area | Requirement |
|---|---|
| Download | `loadstring` and `game:HttpGet(url)` (needed by `loader/loader.lua`, which stops with `[NexoR Loader] ...` if either is missing). A script that already has `dist/NexoR.lua` as text only needs `loadstring`. |
| Network | HTTPS access to `raw.githubusercontent.com` (or the `BaseUrl` you set). |
| Player | `Players.LocalPlayer` with `PlayerGui`, or a `Parent` passed to `CreateWindow` (a `ScreenGui` parent such as `PlayerGui`). |
| Services | `Players`, `UserInputService`, `TweenService`, `GuiService`, `Lighting` (optional blur), `ContentProvider`, `HttpService` (only `JSONEncode`/`JSONDecode`, for profiles; NexoR makes no HTTP requests), `LocalizationService`, `ReplicatedStorage` (looks for the optional storage bridge). |
| UI | Standard classes: `ScreenGui`, `Frame`, `ScrollingFrame`, `CanvasGroup`, `TextLabel`, `TextButton`, `TextBox`, `ImageLabel`, `UICorner`, `UIStroke`, `UIGradient`, `UIListLayout`, `UIPadding`, `UIScale`, `BlurEffect`. |
| Luau | `task` (`spawn`, `defer`, `delay`, `cancel`), `table.clone`, `utf8`, `os.time`, `typeof`, `Enum`, `Color3`, `UDim2`, `Vector2`. |
| Dependencies | None. The library does not download anything else and has no external modules. |

NexoR does not use executor-only functions itself (no `getgenv`, `syn`, `readfile`...). The loader uses `loadstring`
and `game:HttpGet` because that is the distribution method.

## Where the window is created

By default the window goes to `LocalPlayer.PlayerGui`. If your environment hides GUIs there, pass your own parent:

```lua
local Window = NexoR:CreateWindow({ Title = "NexoR", Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") })
```

## Configuration storage

| Situation | Behavior |
|---|---|
| Default | Profiles live in memory for the session. The Configuration Manager says so. |
| Game with `server/NexoRStorage.server.lua` running | The window finds the `NexoRStorage` RemoteFunction in `ReplicatedStorage` and stores one entry per player. Only the game owner can add this script. |
| Your own adapter | Pass `Storage = { Persistent, Load, Save }` to `CreateWindow` (see [Configuration.md](Configuration.md)). Whether your environment offers files or other storage is up to you; NexoR does not assume any. |

## Assets

The logo and header texture are loaded by asset id (`src/Assets.lua`). If they do not load, a text mark is shown.

## Fixed at build time

The rank list (`src/Config/Ranks.lua`), the Dashboard "About Me" text (`src/Config/AboutMe.lua`) and the asset ids
are part of the build. Players using the loader cannot edit them; the repository owner changes the source and
rebuilds `dist/` (see [Publishing.md](Publishing.md)). Ranks are cosmetic: enforce permissions on the server.

## What was tested

- The bundle (`dist/NexoR.lua` and `dist/NexoR.min.lua`) and the loader run against a strict Roblox mock with
  the same 36 behavior tests as the source, 12 loader tests, 18+ documentation examples and a visual audit. See [Testing.md](Testing.md).
- The mock does not render anything, and it reflects our understanding of Roblox APIs.
- **Not tested:** a real Roblox client or any specific executor, real HTTP downloads from GitHub, rendering and
  layout, touch input, and the DataStore bridge on real servers. Do not assume a feature works in a given
  environment until you have tried it there. Run the manual checklist in [Testing.md](Testing.md) before a release.
