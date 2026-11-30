# Releasing Run Cockpit

Two Connect IQ Store listings share one codebase and **one version number**. `just release`
builds both signed `.iq` files at that version, so the listings never drift.

| Track | App id | Name | Visibility | Artifact | Store page |
|---|---|---|---|---|---|
| Beta | `2aa9eff51b0642519e6214de6db52342` | Run Cockpit (Beta) | Private / unlisted | `bin/run-cockpit-beta.iq` | none (private) |
| Public | `5f713bad3e2544559f1ba1cff9e59aa3` | Run Cockpit | Public | `bin/run-cockpit.iq` | [apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c](https://apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c) |

Both listings exist. An `.iq` only uploads to the listing registered with the app id it carries;
otherwise the dashboard rejects it with "The app ID within the manifest file deviates from the one
originally registered for this app." **A Garmin URL id is not the app id:** the public listing's
store page is `6eef6c69…` while its app id is `5f713bad…`. Building the beta `.iq` with `6eef6c69…`
got rejected on 2026-09-30. Never change an app id to match a URL; the registered id is the one the
last accepted upload carried. Open either listing from https://apps-developer.garmin.com. `public_app_id` in `justfile`
must match the `id="…"` in `apps/run-cockpit/manifest.xml`; `beta_app_id` lives only in `justfile`
(`just package` writes it into the generated beta manifest).

There is **no Garmin upload API** — the upload is a manual web step. The pipeline prepares
everything; you click submit.

## Versioning

One shared SemVer number lives in `apps/run-cockpit/manifest.xml`. Bump **patch** for fixes, **minor**
for features. Both `.iq` carry that same version. You upload the Beta `.iq` on every iteration and
the Public `.iq` only at milestones — the two listings have independent version histories in Garmin,
which only requires each new upload to a listing to be greater than that listing's last.

## Changelog: two tracks

Each listing shows its own "What's New", so they don't carry the same text:

- **Beta** — the granular per-iteration log. `CHANGELOG.md` is the source; `just validate-store-text`
  regenerates the paste file `store-assets/whats-new.txt` from it. Paste that into the Beta listing.
- **Public** — a *folded* log: one hand-authored entry per public milestone, in
  `store-assets/whats-new-public.txt` (authored, not generated). Each entry collapses all the betas
  since the previous public release into feature themes, so store visitors don't see beta churn
  (renames, build-only bumps, fixes to features they never saw broken). Paste that into the Public
  listing. When you cut a public milestone, add its entry here by hand and re-run
  `just validate-store-text`.

## First public launch (one-time)

The public listing is a first-time submit, not just an upload, so it needs more than the beta:

1. *(done 2026-06-29)* **Create the listing** in the developer dashboard and copy the app id Garmin assigns. Replace the
   placeholder `public_app_id` in `justfile` **and** the `id="…"` in `apps/run-cockpit/manifest.xml`
   with it (keep the two in sync), then re-run `just package` so `bin/run-cockpit.iq` binds to it.
   Until this is done, `run-cockpit.iq` cannot be uploaded.
2. **Version** — bump to `1.0.0` for the public launch (`just release 1.0.0`); conventional signal for
   "stable / public". The mechanics work at any version, but the public history starts clean here.
3. **Keywords / search tags + category** — this is what makes it discoverable. Category: running data
   field. Suggested keywords: running, pace, power, training zones, 80/20, threshold, terrain.
4. **Screenshots** — matter far more for a public listing than beta; on-watch captures from a real run
   are best (Settings -> System -> Hot Keys -> Screenshot; files land in `GARMIN/SCRNSHOT`).
5. **Permissions** — the install screen shows what the app requests; keep the manifest minimal so
   nothing looks alarming.
6. **Review** — public apps go through Garmin's manual review (unlisted beta usually skips it). Expect a
   turnaround and test on a couple of the listed device simulators before submitting.

## Steps
1. `just release X.Y.Z` — bumps the version, then builds **both** `bin/run-cockpit.iq` and
   `bin/run-cockpit-beta.iq`. Edit `CHANGELOG.md` for the version.
2. `just publish-assist` — prints the version + "What's New" + checklist + dashboard URL (no upload).
3. In the dashboard (apps.garmin.com -> developer): upload the matching `.iq`, wait for binary
   validation, paste the description + the listing's own "What's New", add screenshots, set
   visibility, submit.
   - Beta: upload `bin/run-cockpit-beta.iq` to the Beta listing (keep it private/unlisted);
     paste `store-assets/description.txt` + `store-assets/whats-new.txt`.
   - Public: upload `bin/run-cockpit.iq` to the Public listing (once it exists);
     paste `store-assets/description.txt` + `store-assets/whats-new-public.txt`.
4. **Tag the source** — after the upload is accepted, `just tag` creates the annotated, app-scoped tag
   `run-cockpit-vX.Y.Z` at the shipped commit (local only), then push it: `git push origin
   run-cockpit-vX.Y.Z`. This is the only durable link from a Store version to its exact source, since CI
   cannot rebuild the binary (Garmin's MFA blocks headless SDK logins). Tag **every** shipped version.
5. **GitHub Release (public milestones only)** — `just github-release X.Y.Z` pushes the tag and
   publishes a GitHub Release carrying that version's folded public note (its section of
   `store-assets/whats-new-public.txt`) with the built `.iq` attached, so the repo the Store links to
   shows a real release history. Betas get **no** GitHub Release. Note the `.iq` is the Store bundle
   (archival) — sideloaders build a per-device `.prg` with `just build`, not from the `.iq`.

> Claude prepares the `.iq`, notes, and local tag; it does **not** upload, push, or publish a release.
> Those outward-facing steps (`git push`, `just github-release`, the dashboard submit) are yours.
> Never report an app as "published" — hand the artifact to the human for the final submit.

# Releasing Sauna Cockpit

Sauna Cockpit has a **private beta listing** and a **public listing**, submitted with 1.0.0 on
2026-11-30 and in Garmin's review then:
[apps-developer.garmin.com/apps/c5f36f7b-e69a-4011-b20f-05c4dcfb1681](https://apps-developer.garmin.com/apps/c5f36f7b-e69a-4011-b20f-05c4dcfb1681)
(a Store page id; the app id is the manifest's `12be28f6...`). The beta was
created on 2026-10-18 with Garmin's "Beta App" option (only the developer account can install it;
Garmin requires another app id for a public release):
[apps-developer.garmin.com/apps/c322d003-bb45-41c0-9382-8f2aa579e777](https://apps-developer.garmin.com/apps/c322d003-bb45-41c0-9382-8f2aa579e777)
(a Store page id, not the app id). The first upload of a new app shows "Signature check failed"
because Garmin has no earlier key to compare with; from the second upload on it checks against
the first one's key ("Signature: Verified" on 0.1.1). Its Store files live
with the app, not in the root `store-assets/`, which stays Run Cockpit's:

| File | What it is |
|---|---|
| `apps/sauna-cockpit/store/beta-app-id` | The beta listing's app id. `just package-beta` writes it into the generated `manifest-beta.xml` |
| `apps/sauna-cockpit/manifest.xml` `id` | The public listing's app id (`12be28f6...`); `just package-public` compiles it as is. Registered by the first public upload |
| `apps/sauna-cockpit/store/description.txt` | Description paste file, authored |
| `apps/sauna-cockpit/store/whats-new.txt` | Beta What's New paste file, regenerated from `apps/sauna-cockpit/CHANGELOG.md` |
| `apps/sauna-cockpit/store/whats-new-public.txt` | Public What's New paste file, authored: one folded entry per public milestone, as for Run Cockpit |
| `apps/sauna-cockpit/store/cover.png`, `hero.png`, `screenshots/` | Listing images: cover 500x500, hero 1440x720 (the dashboard rejects other sizes); `cover.svg` and `hero.svg` are the sources. The screenshots are VM simulator captures with test data, to be replaced by on-watch captures before a public launch |

The ids follow the Run Cockpit rule above: the first accepted upload registers the id it carries,
and every later upload to that listing must carry the same one. Signing uses the same release key.

**Beta steps**

1. `just bump X.Y.Z sauna-cockpit` and add the `## [X.Y.Z] - date` section to
   `apps/sauna-cockpit/CHANGELOG.md`.
2. `just package-beta sauna-cockpit` validates the Store text, regenerates `store/whats-new.txt` and
   builds `bin/sauna-cockpit-beta.iq` for every product in the manifest.
3. In the dashboard: on the beta listing, Upload New Version with `bin/sauna-cockpit-beta.iq` and
   paste `store/whats-new.txt` (and `store/description.txt` when it changed). The first upload went
   through Upload an App with "This app is for testing purposes only" ticked, category Health &
   Fitness / Other, hero, cover and screenshots from `store/`.
4. After the upload is accepted: `just tag sauna-cockpit`, then `git push origin sauna-cockpit-vX.Y.Z`.

**Public steps** (one shared version with the beta; the description serves both listings)

1. For a public milestone, add its entry to `store/whats-new-public.txt` by hand, next to the
   CHANGELOG section.
2. `just package-public sauna-cockpit` validates the text (both What's New files) and builds
   `bin/sauna-cockpit.iq` with the manifest's own app id and the plain name.
3. First submit only (done 2026-11-30): in the dashboard, Upload an App with `bin/sauna-cockpit.iq` and **without**
   "This app is for testing purposes only", category Health & Fitness / Other, the cover, hero and
   screenshots from `store/`, the description and `store/whats-new-public.txt`, keywords (sauna,
   heat, heart rate, HRV, recovery, timer). It goes through Garmin's manual review. Later
   milestones: Upload New Version on that listing.
4. After the upload is accepted: `just tag sauna-cockpit` (if the beta upload did not already
   create the tag), then `just github-release X.Y.Z sauna-cockpit`, which pushes the tag and
   publishes the GitHub Release with the public note and the `.iq`.

Before the first public submit, replace the simulator screenshots in `store/screenshots/` with
on-watch captures (hot key, files in `GARMIN/SCRNSHOT`).

The same guardrail applies: Claude prepares the `.iq`, the text and the local tag; the upload, the
submit, pushing tags and `github-release` are yours.

# Releasing Voice Notes

Voice Notes follows the Sauna Cockpit beta procedure above with `voice-notes` as the app name
(`just bump X.Y.Z voice-notes`, `just package-beta voice-notes`, upload `bin/voice-notes-beta.iq`).
Its beta listing was created on 2026-11-02 with the "Beta App" option (app id in
`apps/voice-notes/store/beta-app-id`):
[apps-developer.garmin.com/apps/6c28aa67-4a12-4a47-b3ef-afde20d7a808](https://apps-developer.garmin.com/apps/6c28aa67-4a12-4a47-b3ef-afde20d7a808)
(a Store page id, not the app id). Keep `store/description.txt` one line per paragraph or
bullet: the Store renders every line break as a new paragraph. Images:
`apps/voice-notes/store/cover.png` and `hero.png` (sources `cover.svg`, `hero.svg`), and
`screenshots/01-notes-page.png`, the server's notes page rendered from its own code with example
notes. On-watch captures (hot key) are to join them once the app runs on the watch.
