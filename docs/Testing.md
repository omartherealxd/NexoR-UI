# Testing

Run everything with `sh tools/check.sh` (needs `python3` and `pandoc`, whose built-in Lua 5.4 runs the tests).

## Automated (headless)

| Command | What it checks |
|---|---|
| `python3 tools/build.py --check` | `dist/` and the loader's version line are up to date with `src/` and `VERSION`; `NexoR.min.lua` has exactly the same tokens as `NexoR.lua`. |
| `pandoc lua tests/run.lua` | 36 behavior tests against the modules in `src/`. |
| `NEXOR_TARGET=dist pandoc lua tests/run.lua` | The same 36 tests against `dist/NexoR.lua` as shipped. |
| `NEXOR_TARGET=min pandoc lua tests/run.lua` | The same against `dist/NexoR.min.lua`. |
| `pandoc lua tests/loader.lua` | 12 tests of `loader/loader.lua`: default, pinned version, dev channel, minified, base URL, missing `loadstring`/`HttpGet`, 404 bodies, empty or broken files, incomplete libraries. |
| `pandoc lua tests/docs_examples.lua` | Every Lua block in the README and `docs/`, including the `loadstring` install example, against `dist/` through the loader. |
| `pandoc lua tests/visual_audit.lua` (also with `NEXOR_TARGET`) | Unstyled or zero-size objects, positions a `UIListLayout` would ignore, rotated objects Roblox would not clip. |

The tests use `tests/mock.lua`, a strict Roblox mock (unknown properties, enum items and wrong types fail), and
`tests/http_stub.lua`, which answers `game:HttpGet` from local files. Nothing touches the network.

The mock does not render or lay out anything, and it reflects our understanding of Roblox APIs. A real Roblox client
and real downloads from GitHub are **not** covered.

## Manual checklist (before a release, in the environment you support)

- [ ] `loadstring(game:HttpGet(<loader URL>))()` returns the library and no errors or warnings appear
- [ ] Pinned load works: `{ Version = "X.Y.Z" }` and `{ Minified = true }`
- [ ] Logo and header texture appear (otherwise the text mark is shown)
- [ ] Text does not overlap or clip on each of the 10 pages, in a few languages (try de, ru, ja)
- [ ] Drag window, minimize, close, reopen with the toggle key and the floating button
- [ ] Sliders, color picker and dropdowns with mouse and touch
- [ ] Phone portrait and landscape, tablet
- [ ] All five themes, including Liquid Glass with blur
- [ ] Notifications stack in each corner
- [ ] Re-running the script after `NexoR:Destroy()` leaves no leftover GUI
