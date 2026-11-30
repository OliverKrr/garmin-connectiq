#!/usr/bin/env python3
"""Validate the Connect IQ Store text and refresh the copy-paste files.

Sources and paste files:
  1. Description       — store-assets/description.txt IS the paste file (pure content,
                         select all + copy + paste into the dashboard); used by BOTH listings.
  2. What's New (Beta) — CHANGELOG.md is the source; this script REGENERATES
                         store-assets/whats-new.txt from its whole released history
                         (everything from the first "## [x.y.z]" heading down), because
                         the Store field carries the rolling history. Paste into the Beta listing.
  3. What's New (Public) — store-assets/whats-new-public.txt IS an authored paste file (like the
                         description): one folded entry per public milestone. NOT generated — edit
                         it by hand at each public release. Paste into the Public listing.

Checked for both (violations fail the build):
  - at most 4000 characters (the Store validates only after the CAPTCHA, losing edits),
  - no '<' or '>' (the Store rejects the whole text),
  - plain printable ASCII only — non-ASCII (bullets, em-dashes, smart quotes,
    invisibles) makes the dashboard fail with the misleading "trouble communicating
    with our servers" error.
A warning is printed above 3600 characters so the next release still has room.

Run directly or via `just validate-store-text`; `just package` / `just publish-assist`
run it automatically.

With an app directory name as argument (`validate_store_text.py sauna-cockpit`), it checks that
app's own Store files instead: apps/<app>/store/description.txt as-is, and
apps/<app>/store/whats-new.txt regenerated from apps/<app>/CHANGELOG.md, and, once the app has a
public listing, the authored apps/<app>/store/whats-new-public.txt as-is. `just package-beta <app>`
and `just package-public <app>` run it this way.
"""
import re
import sys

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
        failures.append(f"{name}: contains forbidden character(s) {' '.join(bad)} — the Store rejects the whole text")
    for lineno, line in enumerate(text.split("\n"), 1):
        for col, ch in enumerate(line, 1):
            if ord(ch) > 126 or ord(ch) < 32:
                failures.append(
                    f"{name}: non-ASCII U+{ord(ch):04X} {ch!r} at line {lineno} col {col} — "
                    "the dashboard rejects these with a misleading 'trouble communicating with our servers' error"
                )


def regenerate_whats_new(changelog_path: str, out_path: str) -> None:
    """Write the changelog's released history to the What's New paste file and check it."""
    changelog = open(changelog_path, encoding="utf-8").read()
    m = re.search(r"^## \[\d", changelog, flags=re.M)
    if not m:
        failures.append(f"{changelog_path}: no released section found")
        return
    history = changelog[m.start():]
    # Store-ready: "## [0.6.0] - 2026-07-06" markdown headings would render literally,
    # so turn them into the "Version 0.6.0 - 2026-07-06" convention of top listings.
    history = re.sub(r"^## \[([^\]]+)\] - ", r"Version \1 - ", history, flags=re.M)
    # The changelog wraps long entries onto indented continuation lines. The Store shows every
    # newline as a line break, so join each continuation onto its entry.
    history = re.sub(r"\n[ \t]+(?=\S)", " ", history)
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(history)
    print(f"{out_path} regenerated from {changelog_path}")
    check(f"what's new / beta ({out_path})", history)


if len(sys.argv) > 1:
    app = sys.argv[1]
    store = f"apps/{app}/store"
    check(f"description ({store}/description.txt)", open(f"{store}/description.txt", encoding="utf-8").read())
    regenerate_whats_new(f"apps/{app}/CHANGELOG.md", f"{store}/whats-new.txt")
    try:
        public = open(f"{store}/whats-new-public.txt", encoding="utf-8").read()
    except FileNotFoundError:
        public = None
    if public is not None:
        check(f"what's new / public ({store}/whats-new-public.txt)", public)
else:
    # 1. Description: the paste file itself (used by both listings).
    check("description (store-assets/description.txt)", open("store-assets/description.txt", encoding="utf-8").read())
    # 2. What's New (Public): authored paste file, checked as-is (not regenerated).
    check("what's new / public (store-assets/whats-new-public.txt)", open("store-assets/whats-new-public.txt", encoding="utf-8").read())
    # 3. What's New (Beta): regenerate the paste file from the changelog's released history.
    regenerate_whats_new("CHANGELOG.md", "store-assets/whats-new.txt")

if failures:
    print("\nSTORE TEXT VALIDATION FAILED:")
    for f in failures:
        print(" -", f)
    sys.exit(1)
print("store text ok")
