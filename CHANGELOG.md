# Changelog

All notable changes are listed here. Versions follow [semantic versioning](https://semver.org): the public API
(`NexoR.*`, `Window:*`, component options) only breaks in a new major version, and such changes are listed under
"Changed (breaking)" before they ship. The `dev` branch carries the next version with a `-dev` suffix.

## [Unreleased]

Nothing yet.

## [1.0.0] - 2026-11

First distribution as a single file hosted on GitHub. The library itself is unchanged: same API, components,
themes, animations, localization and configuration behavior as the original Roblox-module release.

### Added

- `dist/NexoR.lua` (readable single-file bundle) and `dist/NexoR.min.lua` (comments and indentation removed),
  generated from `src/` by `tools/build.py`. The bundle embeds every module with its own `script` object and a small
  `require`, so the source files are used unmodified.
- `loader/loader.lua`: downloads the right distribution file, supports `Version`, `Channel`, `Minified` and `BaseUrl`,
  validates the download and raises `[NexoR Loader] ...` errors. It contains no copy of the library.
- `VERSION`, consistency checks between `VERSION`, `src/init.lua` and this changelog, release notes in `docs/releases`.
- `tools/check.sh`, `tools/configure_repo.py`, loader tests, bundle tests (the 36 behavior tests also run against `dist/`),
  documentation examples that exercise the `loadstring` installation path.
- `docs/Runtime.md` and `docs/Publishing.md`.

### Changed

- Source layout: `src/NexoR/*` moved to `src/*` (`src/init.lua` is the library entry point). No code changes.
- Installation is now `loadstring(game:HttpGet(...))()`; README, examples and documentation rewritten for it.
- Error text when no player exists: "NexoR needs a LocalPlayer (client) or a Parent in CreateWindow".
- `examples/Example.client.lua` became `examples/basic.lua` and loads NexoR through the loader.
- Rank assignments, About Me text and asset ids are fixed when `dist/` is built (see `docs/Runtime.md`).

### Removed

- Roblox Studio model files `dist/NexoR.rbxmx`, `dist/NexoRExample.rbxmx`, `dist/NexoRStorage.rbxmx`.
- `tools/build_rbxmx.py` and the Rojo project `default.project.json`.
- Studio insertion instructions.

### Previous release notes (original module release, 1.0.0)

- Window with sidebar, drag, minimize, close/reopen, floating button, responsive and mobile layouts.
- Ten built-in pages and 23 components (including dialog, confirm, popup, tooltip, search, radial menu).
- Five themes with live editing and custom themes; animation studio; notification center.
- Ten languages; seven-rank badge system with a verification hook for later Discord support.
- Configuration profiles with an optional DataStore server bridge.
