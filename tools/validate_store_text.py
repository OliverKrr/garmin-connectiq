#!/usr/bin/env python3
"""Validate an app's Connect IQ Store text and refresh its copy-paste files.

Each app keeps its Store files in apps/<app>/store/:
  1. description.txt      — the Description paste file itself (pure content, select all + copy +
                            paste into the dashboard); used by both listings.
  2. whats-new.txt        — the Beta listing's What's New, REGENERATED from apps/<app>/CHANGELOG.md's
                            whole released history (everything from the first "## [x.y.z]"
                            heading down), because the Store field carries the rolling history.
  3. whats-new-public.txt — the Public listing's What's New, authored (not generated): one folded
                            entry per public milestone. Only apps with a public listing have it.

Checked for all (violations fail the build):
  - at most 4000 characters (the Store validates only after the CAPTCHA, losing edits),
  - no '<' or '>' (the Store rejects the whole text),
  - plain printable ASCII only — non-ASCII (bullets, em-dashes, smart quotes,
    invisibles) makes the dashboard fail with the misleading "trouble communicating
    with our servers" error.
A warning is printed above 3600 characters so the next release still has room.

Usage: validate_store_text.py [app ...] — without an app it checks every app with a store/ dir.
`just validate-store-text`, `just package-beta <app>` and `just package-public <app>` run it.
"""

import glob
import os
import re
import sys
from pathlib import Path

LIMIT = 4000
WARN = 3600

failures = []


def check(name: str, text: str) -> None:
    n = len(text)
    status = "ok"
    if n > LIMIT:
        status = f"OVER LIMIT ({LIMIT})"
        failures.append(f"{name}: {n} chars exceeds the {LIMIT}-char Store limit")
    elif n > WARN:
        status = f"warning: within {LIMIT - n} chars of the limit"
    print(f"{name}: {n}/{LIMIT} chars — {status}")
    bad = sorted(set(re.findall(r"[<>]", text)))
    if bad:
        failures.append(
            f"{name}: contains forbidden character(s) {' '.join(bad)} — the Store rejects the whole text"
        )
    for lineno, line in enumerate(text.split("\n"), 1):
        for col, ch in enumerate(line, 1):
            if ord(ch) > 126 or ord(ch) < 32:
                failures.append(
                    f"{name}: non-ASCII U+{ord(ch):04X} {ch!r} at line {lineno} col {col} — "
                    "the dashboard rejects these with a misleading 'trouble communicating with our servers' error"
                )


def regenerate_whats_new(changelog_path: str, out_path: str) -> None:
    """Write the changelog's released history to the What's New paste file and check it."""
    changelog = Path(changelog_path).read_text(encoding="utf-8")
    m = re.search(r"^## \[\d", changelog, flags=re.MULTILINE)
    if not m:
        failures.append(f"{changelog_path}: no released section found")
        return
    history = changelog[m.start() :]
    # Store-ready: "## [0.6.0] - 2026-07-06" markdown headings would render literally,
    # so turn them into the "Version 0.6.0 - 2026-07-06" convention of top listings.
    history = re.sub(
        r"^## \[([^\]]+)\] - ", r"Version \1 - ", history, flags=re.MULTILINE
    )
    # The changelog wraps long entries onto indented continuation lines. The Store shows every
    # newline as a line break, so join each continuation onto its entry.
    history = re.sub(r"\n[ \t]+(?=\S)", " ", history)
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(history)
    print(f"{out_path} regenerated from {changelog_path}")
    check(f"what's new / beta ({out_path})", history)


def validate_app(app: str) -> None:
    store = f"apps/{app}/store"
    check(
        f"description ({store}/description.txt)",
        Path(f"{store}/description.txt").read_text(encoding="utf-8"),
    )
    regenerate_whats_new(f"apps/{app}/CHANGELOG.md", f"{store}/whats-new.txt")
    if os.path.exists(f"{store}/whats-new-public.txt"):
        public = Path(f"{store}/whats-new-public.txt").read_text(encoding="utf-8")
        check(f"what's new / public ({store}/whats-new-public.txt)", public)


apps = sys.argv[1:] or sorted(d.split("/")[1] for d in glob.glob("apps/*/store"))
for app in apps:
    validate_app(app)

if failures:
    print("\nSTORE TEXT VALIDATION FAILED:")
    for f in failures:
        print(" -", f)
    sys.exit(1)
print("store text ok")
