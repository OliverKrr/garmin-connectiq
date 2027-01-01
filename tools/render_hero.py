# /// script
# requires-python = ">=3.11"
# dependencies = ["playwright"]
# ///
"""Render apps/<app>/store/hero.svg to hero.png (1440x720) with the installed Chrome: `just store-images <app>`."""

import sys
from pathlib import Path

from playwright.sync_api import sync_playwright

store = Path(__file__).resolve().parent.parent / "apps" / sys.argv[1] / "store"
with sync_playwright() as p:
    browser = p.chromium.launch(channel="chrome")
    page = browser.new_page(viewport={"width": 1440, "height": 720})
    page.goto((store / "hero.svg").as_uri())
    page.wait_for_timeout(300)  # the linked screenshots
    page.screenshot(path=store / "hero.png")
    browser.close()
print(f"{store.relative_to(store.parents[2])}/hero.png rendered")
