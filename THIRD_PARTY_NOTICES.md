# Third-party notices

## WindUI

- Author: Footagesus
- Repository: https://github.com/Footagesus/WindUI
- Reference version: v1.6.66 (dist/main.lua header dated 2026-07-29, main branch, read 2026-11-26;
  exact commit hash not verified)
- License: MIT, full text at https://github.com/Footagesus/WindUI/blob/main/LICENSE

NexoR does **not** include WindUI source code. These ideas were studied and re-implemented:
instance factory with per-class defaults, theme-tag registry for live recoloring, central connection
cleanup, tab/section containers returning element objects, and saved "flags" for configuration.
Only parts of the bundled file could be inspected; the `src/` folder was not accessible.

WindUI targets exploit script hubs; NexoR targets regular Roblox games and does not port
executor-specific features.

Module origins are also noted at the top of each file in `src`.
