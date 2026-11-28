#!/usr/bin/env python3
"""Replaces the YOUR_GITHUB_USER / YOUR_REPO placeholders once the official repository exists.

    python3 tools/configure_repo.py <github-user> <repo-name>

Rewrites README.md, examples/, docs/ and loader/loader.lua, then rebuilds dist/. Run it before the first release.
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    user, repo = sys.argv[1:]
    for value in (user, repo):
        if not re.fullmatch(r"[A-Za-z0-9._-]+", value):
            sys.exit(f"'{value}' is not a valid GitHub user or repository name")
    changed = []
    candidates = [ROOT / "README.md", ROOT / "loader" / "loader.lua"]
    candidates += sorted((ROOT / "examples").glob("*.lua")) + [p for p in sorted((ROOT / "docs").rglob("*.md")) if p.name != "Publishing.md"]
    for path in candidates:
        text = path.read_text(encoding="utf-8")
        new = text.replace("YOUR_GITHUB_USER", user).replace("YOUR_REPO", repo)
        new = re.sub(r"<!-- placeholder-note -->.*?<!-- /placeholder-note -->\n\n", "", new, flags=re.S)
        if new != text:
            path.write_text(new, encoding="utf-8", newline="\n")
            changed.append(str(path.relative_to(ROOT)))
    print("updated:", ", ".join(changed) or "nothing (already configured?)")
    subprocess.check_call([sys.executable, str(ROOT / "tools" / "build.py")])


if __name__ == "__main__":
    main()
