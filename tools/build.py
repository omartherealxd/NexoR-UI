#!/usr/bin/env python3
"""Builds the single-file distribution of NexoR.

    python3 tools/build.py            write dist/NexoR.lua, dist/NexoR.min.lua and sync loader/loader.lua
    python3 tools/build.py --check    fail if dist/ or the loader is out of date (for CI / before a release)

How it works
------------
The library is written as a tree of ModuleScript-style files (src/init.lua, src/Core/*.lua, ...), where
modules find each other with `script.Parent` and `require(<module object>)`. A loadstring script has no
such tree, so the bundle embeds every file as a function and ships a tiny module system:

  * every module gets its own `script` object with `.Name`, `.Parent` and child lookup, so the library
    code is byte-for-byte the code in src/ (nothing is rewritten);
  * `require` resolves those objects, runs each module once and caches the result;
  * the last line returns the library (src/init.lua).

The "min" file only removes comments and indentation (no renaming), and the build proves that its token
stream is identical to the readable bundle.
"""
import hashlib
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
DIST = ROOT / "dist"
LOADER = ROOT / "loader" / "loader.lua"

VERSION_RE = re.compile(r"^\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?$")


def read_version():
    version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
    if not VERSION_RE.match(version):
        sys.exit(f"VERSION '{version}' is not semantic (x.y.z or x.y.z-suffix)")
    return version


def module_files():
    """Returns [(module path, file)] with '' for src/init.lua and 'Pages' for src/Pages/init.lua."""
    files = []
    for file in sorted(SRC.rglob("*.lua")):
        rel = file.relative_to(SRC).with_suffix("")
        parts = list(rel.parts)
        if parts[-1] == "init":
            parts.pop()
        files.append((".".join(parts), file))
    # Deterministic order: root last, everything else alphabetical.
    files.sort(key=lambda item: (item[0] == "", item[0]))
    return files


# ---------------------------------------------------------------------------------------------
# Lua tokenizer (comments / strings / long brackets aware). Used by the minifier and by the check.
# ---------------------------------------------------------------------------------------------
LONG_OPEN = re.compile(r"\[(=*)\[")


def lex(source):
    """Yields (kind, text) where kind is 'ws', 'comment', 'string', 'long', 'word' or 'sym'."""
    i, n = 0, len(source)
    while i < n:
        c = source[i]
        if c in " \t\r\n":
            j = i
            while j < n and source[j] in " \t\r\n":
                j += 1
            yield "ws", source[i:j]
            i = j
        elif source.startswith("--", i):
            m = LONG_OPEN.match(source, i + 2)
            if m:
                close = "]" + m.group(1) + "]"
                end = source.find(close, m.end())
                if end < 0:
                    raise ValueError("unterminated long comment")
                end += len(close)
                yield "comment", source[i:end]
                i = end
            else:
                end = source.find("\n", i)
                end = n if end < 0 else end
                yield "comment", source[i:end]
                i = end
        elif c in "\"'":
            j = i + 1
            while j < n and source[j] != c:
                if source[j] == "\\":
                    j += 1
                if source[j] == "\n":
                    raise ValueError("newline in string")
                j += 1
            if j >= n:
                raise ValueError("unterminated string")
            yield "string", source[i:j + 1]
            i = j + 1
        elif c == "[" and LONG_OPEN.match(source, i):
            m = LONG_OPEN.match(source, i)
            close = "]" + m.group(1) + "]"
            end = source.find(close, m.end())
            if end < 0:
                raise ValueError("unterminated long string")
            end += len(close)
            yield "long", source[i:end]
            i = end
        elif c.isalnum() or c == "_" or ord(c) > 127:
            j = i
            while j < n and (source[j].isalnum() or source[j] == "_" or ord(source[j]) > 127):
                j += 1
            yield "word", source[i:j]
            i = j
        else:
            yield "sym", c
            i += 1


def minify(source):
    """Removes comments and indentation. Never touches strings, long strings or token order."""
    out = []
    pending_ws = None
    for kind, text in lex(source):
        if kind == "comment":
            pending_ws = pending_ws or " "
            continue
        if kind == "ws":
            pending_ws = "\n" if "\n" in text else (pending_ws or " ")
            continue
        if pending_ws:
            if pending_ws == "\n":
                if out and out[-1] != "\n":
                    out.append("\n")
            elif out and out[-1] != "\n":
                out.append(" ")
            pending_ws = None
        out.append(text)
    return "".join(out).strip() + "\n"


def tokens(source):
    return [(k, t) for k, t in lex(source) if k not in ("ws", "comment")]


# ---------------------------------------------------------------------------------------------
# Bundle
# ---------------------------------------------------------------------------------------------
RUNTIME = r'''
-- ---------------------------------------------------------------------------------------------
-- Module system: gives every embedded file its own `script` object and a `require` that resolves it.
-- ---------------------------------------------------------------------------------------------
local realRequire = require
local NODE = {}
NODE.__index = function(node, key)
	local child = rawget(node, "Children")[key]
	if child == nil then
		error(("NexoR bundle: %q is not a member of %q"):format(tostring(key), rawget(node, "Name")), 2)
	end
	return child
end
NODE.__tostring = function(node)
	return "NexoR." .. rawget(node, "Name")
end

local root = setmetatable({ Name = "NexoR", Parent = nil, Children = {}, Class = "ModuleScript" }, NODE)

local function nodeAt(path)
	local node = root
	if path == "" then
		return node
	end
	for part in string.gmatch(path, "[^.]+") do
		local child = rawget(node, "Children")[part]
		if not child then
			child = setmetatable({ Name = part, Parent = node, Children = {}, Class = "Folder" }, NODE)
			rawget(node, "Children")[part] = child
		end
		node = child
	end
	return node
end

local function define(path, factory)
	local node = nodeAt(path)
	rawset(node, "Factory", factory)
	rawset(node, "Class", "ModuleScript")
end

local results, running = {}, {}

local function bundleRequire(target)
	if getmetatable(target) ~= NODE then
		return realRequire(target)
	end
	local factory = rawget(target, "Factory")
	if not factory then
		error("NexoR bundle: " .. tostring(target) .. " is a folder, not a module", 2)
	end
	local cached = results[target]
	if cached then
		return cached[1]
	end
	if running[target] then
		error("NexoR bundle: recursive require of " .. tostring(target), 2)
	end
	running[target] = true
	local value = factory(target, bundleRequire)
	running[target] = nil
	results[target] = { value }
	return value
end
'''


def build_bundle(version):
    files = module_files()
    digest = hashlib.sha256()
    parts = []
    for path, file in files:
        text = file.read_text(encoding="utf-8").replace("\r\n", "\n")
        if not text.endswith("\n"):
            text += "\n"
        digest.update(path.encode() + b"\0" + text.encode("utf-8") + b"\0")
        label = "init" if path == "" else path
        parts.append(
            f"-- >>> src/{file.relative_to(SRC).as_posix()}\n"
            f'define("{path}", function(script, require)\n{text}end)\n'
        )
    header = (
        f"-- NexoR UI Library v{version}\n"
        "-- Developer and owner: Omartf14. Single-file distribution built by tools/build.py.\n"
        "-- Do not edit: change the files in src/ and rebuild.\n"
        f"-- Source SHA-256: {digest.hexdigest()}\n"
        "-- Usage: local NexoR = loadstring(game:HttpGet(\"<URL of this file or of loader/loader.lua>\"))()\n"
    )
    body = header + RUNTIME + "\n" + "\n".join(parts) + "\nreturn bundleRequire(root)\n"
    return body, digest.hexdigest(), len(files)


def sync_loader(version):
    text = LOADER.read_text(encoding="utf-8")
    new, count = re.subn(r'(local STABLE_VERSION = ")[^"]*(")', rf"\g<1>{version}\g<2>", text)
    if count != 1:
        sys.exit("loader/loader.lua must contain exactly one STABLE_VERSION line")
    return new


def check_consistency(version):
    init = (SRC / "init.lua").read_text(encoding="utf-8")
    m = re.search(r'Version = "([^"]+)"', init)
    if not m or m.group(1) != version:
        sys.exit(f"src/init.lua Version ({m.group(1) if m else None}) does not match VERSION ({version})")
    changelog = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    if not re.search(rf"^## \[?{re.escape(version)}\]?\b", changelog, re.M):
        sys.exit(f"CHANGELOG.md has no entry for {version}")


def main():
    check = "--check" in sys.argv[1:]
    version = read_version()
    check_consistency(version)
    full, sha, count = build_bundle(version)
    mini = minify(full)
    if tokens(full) != tokens(mini):
        sys.exit("internal error: minified bundle does not have the same tokens as the bundle")
    # The version stamp in the minified header: keep the first two comment lines readable.
    mini = f"-- NexoR UI Library v{version} (minified: comments and indentation removed). Source SHA-256: {sha}\n" + mini
    loader = sync_loader(version)

    targets = {DIST / "NexoR.lua": full, DIST / "NexoR.min.lua": mini, LOADER: loader}
    if check:
        stale = [str(p.relative_to(ROOT)) for p, text in targets.items() if not p.exists() or p.read_text(encoding="utf-8") != text]
        if stale:
            sys.exit("out of date, run python3 tools/build.py: " + ", ".join(stale))
        print(f"dist is up to date (v{version}, {count} modules, sha256 {sha[:12]})")
        return
    DIST.mkdir(exist_ok=True)
    for path, text in targets.items():
        path.write_text(text, encoding="utf-8", newline="\n")
    print(f"NexoR v{version}: {count} modules")
    print(f"  dist/NexoR.lua      {len(full.encode('utf-8')):>8} bytes")
    print(f"  dist/NexoR.min.lua  {len(mini.encode('utf-8')):>8} bytes")
    print(f"  source sha256       {sha}")


if __name__ == "__main__":
    main()
