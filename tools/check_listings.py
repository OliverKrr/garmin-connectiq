"""Compare every Store listing with the repo: version, texts, icon, hero and screenshots.

    python3 tools/check_listings.py               # public listings (no sign-in needed)
    python3 tools/check_listings.py --js          # print the snippet that reads the beta listings
    python3 tools/check_listings.py betas.json    # public and beta listings

Garmin serves a beta's data only to its signed-in developer. So run the --js snippet in a tab of
https://apps-developer.garmin.com that is signed in, save the JSON it returns, and pass that file.
Each app's listing page ids are in apps/<app>/store/listings.json. Exits 1 on any difference.
"""

import hashlib
import json
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API = "/api/appsLibraryExternalServices/api/asw/apps/"
IMAGES = "https://services.garmin.com/appsLibraryExternalServices/api"
HERO = "https://services.garmin.com/appsLibraryBusinessServices_v0/rest/apps/%s/heroimagefile/en"

JS = """const r={}; for (const id of %s) {
  const j = await (await fetch('%s'+id, {headers:{Accept:'application/json'}})).json();
  const l = (j.appLocalizations||[]).find(l => l.locale=='en') || {};
  const h = async s => [...new Uint8Array(await crypto.subtle.digest('SHA-1',
    new TextEncoder().encode((s||'').trim())))].map(b => b.toString(16).padStart(2,'0')).join('');
  r[id] = {latestExternalVersion: j.latestExternalVersion, iconFileId: j.iconFileId,
    screenshotFileIds: j.screenshotFileIds, description: await h(l.description), whatsNew: await h(l.whatsNew)};
} JSON.stringify(r)"""


def sha(data: bytes) -> str:
    return hashlib.sha1(data).hexdigest()


def text_sha(text: str) -> str:
    return sha(text.replace("\r\n", "\n").strip().encode())


def fetch(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"Accept": "application/json, image/*"})
    # One of the ~70 downloads now and then hangs; a second try gets through.
    for last_try in (False, True):
        try:
            with urllib.request.urlopen(request, timeout=15) as response:
                return response.read()
        except OSError as error:
            if last_try or isinstance(error, urllib.error.HTTPError):
                raise


def public_listing(page_id: str) -> dict:
    data = json.loads(fetch("https://apps.garmin.com" + API + page_id))
    text = next(entry for entry in data["appLocalizations"] if entry["locale"] == "en")
    return data | {key: text_sha(text.get(key) or "") for key in ("description", "whatsNew")}


def check(app: Path, kind: str, page_id: str, live: dict) -> list[str]:
    store = app / "store"
    manifest = ET.parse(app / "manifest.xml").getroot()
    version = next(e.get("version") for e in manifest.iter() if e.tag.endswith("}application"))
    notes = "whats-new.txt" if kind == "beta" else "whats-new-public.txt"
    problems = []
    if live.get("latestExternalVersion") != version:
        problems.append(f"version {live.get('latestExternalVersion')}, repo {version}")
    for key, name in (("description", "description.txt"), ("whatsNew", notes)):
        if live[key] != text_sha((store / name).read_text()):
            problems.append(f"{name} differs")
    if sha(fetch(f"{IMAGES}/icons/{live['iconFileId']}")) != sha((store / "cover.png").read_bytes()):
        problems.append("icon differs from cover.png")
    if sha(fetch(HERO % page_id)) != sha((store / "hero.png").read_bytes()):
        problems.append("hero.png differs")
    ours = [(p.name, sha(p.read_bytes())) for p in sorted((store / "screenshots").glob("*.png"))]
    shown = [sha(fetch(f"{IMAGES}/screenshots/{i}")) for i in live.get("screenshotFileIds") or []]
    if shown != [digest for _, digest in ours]:
        missing = [name for name, digest in ours if digest not in shown]
        old = len([digest for digest in shown if digest not in dict(ours).values()])
        problems.append(f"screenshots: missing {missing or 'none'}, {old} not in the repo, or another order")
    return problems


def main() -> int:
    listings = [
        (path.parent.parent, kind, page_id)
        for path in sorted(ROOT.glob("apps/*/store/listings.json"))
        for kind, page_id in json.loads(path.read_text()).items()
    ]
    if sys.argv[1:] == ["--js"]:
        print(JS % (json.dumps([i for _, kind, i in listings if kind == "beta"]), API))
        return 0
    betas = json.loads(Path(sys.argv[1]).read_text()) if len(sys.argv) > 1 else {}

    def run(item):
        app, kind, page_id = item
        if kind == "beta" and page_id not in betas:
            return None
        return check(app, kind, page_id, betas[page_id] if kind == "beta" else public_listing(page_id))

    with ThreadPoolExecutor(8) as pool:
        results = list(pool.map(run, listings))
    for (app, kind, _), problems in zip(listings, results):
        state = "not checked (needs the signed-in JSON, see --js)" if problems is None else "; ".join(problems) or "ok"
        print(f"{app.name:14} {kind:7} {state}")
    return 1 if any(results) else 0


if __name__ == "__main__":
    sys.exit(main())
