# Publishing to GitHub

## One-time setup

1. Create an empty repository on GitHub (for example `NexoR`). Branches: `main` (stable) and `dev`.
2. In this folder run the placeholder replacement with the real names:

   ```
   python3 tools/configure_repo.py <github-user> <repo-name>
   ```

   It fills `YOUR_GITHUB_USER` / `YOUR_REPO` in `loader/loader.lua`, the README, the examples and the docs, and rebuilds `dist/`.
3. Check everything: `sh tools/check.sh`.
4. Decide on the license (the current `LICENSE` is "all rights reserved", which forbids others from using or copying
   the code). Replace it if the library should be usable by others, then update the README license line.
5. Publish:

   ```
   git init -b main
   git add .
   git commit -m "NexoR 1.0.0"
   git remote add origin https://github.com/<github-user>/<repo-name>.git
   git push -u origin main
   git tag v1.0.0
   git push origin v1.0.0
   git checkout -b dev && git push -u origin dev
   ```

6. On GitHub, create a Release from tag `v1.0.0` and paste `docs/releases/1.0.0.md` as the notes.
7. Open `https://raw.githubusercontent.com/<github-user>/<repo-name>/v1.0.0/dist/NexoR.lua` in a browser to confirm
   that raw URLs work (a private repository does not serve raw files to anonymous downloads).

`dist/` must stay committed: the raw URLs serve those files.

## Releasing a new version

1. Edit `src/`, then set the new number in `VERSION` and `src/init.lua` (`Version = "x.y.z"`).
2. Add a `## [x.y.z] - date` section to `CHANGELOG.md` and a file `docs/releases/x.y.z.md`.
3. `python3 tools/build.py` (rebuilds `dist/` and the loader's `STABLE_VERSION`), then `sh tools/check.sh`.
4. Commit on `main`, tag `vx.y.z`, push the tag, create the GitHub Release.

Tags are immutable references: never move or reuse a tag, because pinned users rely on it.

## Development version

Work on `dev` with a version such as `1.1.0-dev` in `VERSION` and `src/init.lua`. Users reach it with
`loadstring(game:HttpGet(LOADER))({ Channel = "dev" })`, which downloads `dev/dist/NexoR.lua`. Merge to `main` only when
the release steps above are done.

## Stable URLs

| What | URL |
|---|---|
| Latest stable loader | `https://raw.githubusercontent.com/<user>/<repo>/main/loader/loader.lua` |
| Pinned loader | `https://raw.githubusercontent.com/<user>/<repo>/v1.0.0/loader/loader.lua` |
| Library file | `https://raw.githubusercontent.com/<user>/<repo>/v1.0.0/dist/NexoR.lua` |
