# Releasing

Every app releases the same way: a private **Beta** listing and, once the app is public, a
**Public** listing share one codebase and **one version number**, and every recipe takes the app's
directory name (`run-cockpit` by default). The per-app sections below hold each app's listing ids,
links and history.

There is **no Garmin upload API** — the upload is a web step at
https://apps-developer.garmin.com, which Claude runs in the signed-in browser ("An upload run by Claude").

## Files

Each app keeps its Store files with the app:

| File | What it is |
|---|---|
| `apps/<app>/manifest.xml` `id` | The public listing's app id. `just package-public` compiles the manifest as it is |
| `apps/<app>/store/beta-app-id` | The beta listing's app id. `just package-beta` writes it, with the "(Beta)" name, into the generated `manifest-beta.xml` (gitignored) |
| `apps/<app>/store/listings.json` | The page ids of the public and the beta listing, for `just check-listings` |
| `apps/<app>/CHANGELOG.md` | The granular per-iteration log, source of the beta What's New |
| `apps/<app>/store/description.txt` | Description paste file, authored; serves both listings |
| `apps/<app>/store/whats-new.txt` | Beta What's New paste file, regenerated from the changelog |
| `apps/<app>/store/whats-new-public.txt` | Public What's New paste file, authored: one folded entry per public milestone. Only apps with a public listing have it |
| `apps/<app>/store/cover.png`, `hero.png`, `screenshots/` | Listing images: cover 500x500, hero 1440x720 (the dashboard rejects other sizes); `cover.svg` and `hero.svg` are the sources (`just store-images <app>` renders the hero) |

`just validate-store-text [app]` checks the text files against the Store's limits (4000 printable
ASCII characters, no `<` or `>`) and regenerates `whats-new.txt`; the package recipes run it.

## App ids

An `.iq` only uploads to the listing registered with the app id it carries; otherwise the dashboard
rejects it with "The app ID within the manifest file deviates from the one originally registered
for this app." The first accepted upload registers the id it carries, and every later upload to
that listing must carry the same one. **A Garmin URL id is not the app id:** Run Cockpit's public
store page is `6eef6c69…` while its app id is `5f713bad…`; building its beta `.iq` with `6eef6c69…`
got rejected on 2026-09-30. Never change an app id to match a URL.

All apps are signed with the same release key. The first upload of a new app shows "Signature
check failed" because Garmin has no earlier key to compare with; from the second upload on it
checks against the first one's key.

## Versioning

One shared SemVer number lives in `apps/<app>/manifest.xml`. Bump **patch** for fixes, **minor**
for features. Both `.iq` carry that same version. You upload the Beta `.iq` on every iteration and
the Public `.iq` only at milestones — the two listings have independent version histories in Garmin,
which only requires each new upload to a listing to be greater than that listing's last.

## Changelog: two tracks

Each listing shows its own "What's New", so they don't carry the same text:

- **Beta** — the granular log. `apps/<app>/CHANGELOG.md` is the source; `just validate-store-text`
  regenerates `store/whats-new.txt` from it. Paste that into the Beta listing.
- **Public** — a *folded* log in `store/whats-new-public.txt` (authored, not generated). Each entry
  collapses all the betas since the previous public release into feature themes, so store visitors
  don't see beta churn (renames, build-only bumps, fixes to features they never saw broken). When
  you cut a public milestone, add its entry by hand next to the changelog section.

## Steps

0. For a new app, or a version that changes requests, permissions, a login or stored data, go through
   [docs/store-and-api-rules.md](docs/store-and-api-rules.md).
   Compare `cover.png`, `hero.png` and every screenshot with the app as it is now, and redo what
   changed ([docs/store-screenshots.md](docs/store-screenshots.md)). Replace changed images on the
   dashboard with the upload.
1. `just release X.Y.Z <app>` — bumps the version and builds `bin/<app>-beta.iq`, plus
   `bin/<app>.iq` when the app has a public listing (`just package-beta` / `package-public` build
   one each). Add the `## [X.Y.Z] - date` section to `apps/<app>/CHANGELOG.md`, and for a public
   milestone the folded entry in `store/whats-new-public.txt`.
2. `just publish-assist <app>` — prints the version, the paste files, the checklist and the
   dashboard URL (no upload).
3. In the dashboard: on the listing, Upload New Version with the matching `.iq`, wait for binary
   validation, paste the listing's own "What's New" (and the description when it changed), submit.
   - Beta: `bin/<app>-beta.iq`; paste `store/description.txt` + `store/whats-new.txt`.
   - Public: `bin/<app>.iq`; paste `store/description.txt` + `store/whats-new-public.txt`.
   A public upload always goes with the beta upload of the same version, and **an upload never touches the
   images**: a listing keeps its old icon, hero and screenshots until they are replaced under Edit Details,
   on the beta as on the public listing.
   Then run the listing check below for every app. The upload is done when it says `ok` for both
   listings, or when only a version differs that Garmin has not switched over yet (up to a few hours).
4. **Tag the source** — after the upload is accepted, `just tag <app>` creates the annotated,
   app-scoped tag `<app>-vX.Y.Z` at the shipped commit (local only), then push it:
   `git push origin <app>-vX.Y.Z`. This is the only durable link from a Store version to its exact
   source, since CI cannot rebuild the binary (Garmin's MFA blocks headless SDK logins). Tag
   **every** shipped version.
5. **GitHub Release (every public version, without asking)** — once the public Store page shows the
   version, `just github-release X.Y.Z <app>` pushes the tag
   and publishes a GitHub Release carrying that version's folded public note with the built `.iq`
   attached, so the repo the Store links to shows a real release history. Betas get **no** GitHub
   Release. The `.iq` is the Store bundle (archival) — sideloaders build a per-device `.prg` with
   `just build <app>`.

## Listing check

`just check-listings` compares each listing with the repo: version, description, What's New, icon, hero and
every screenshot. The beta listings need the signed-in dashboard: run the snippet from
`python3 tools/check_listings.py --js` in its tab, save the JSON it returns to `bin/betas.json`, then
`just check-listings bin/betas.json`. Run it after every upload, and whenever a file in `store/` changed.
Until December 2026 only versions were compared, and only on the public side: Run Cockpit's beta stayed on
1.3.2 after 1.4.0 went public, and three betas kept their old icons and screenshots.

To replace images: Edit Details on the listing (`…/apps/<page id>/edit`). The file inputs are, in order, hero,
icon, each screenshot, and an empty one that adds a screenshot. The form can take 30 seconds to appear.

## A new app's first listings (one-time)

1. **Beta**: in the dashboard, Upload an App with `bin/<app>-beta.iq` and "This app is for testing
   purposes only" ticked (Garmin's "Beta App": only the developer account can install it), then
   copy the app id Garmin registers into `store/beta-app-id`. Garmin requires another app id for a
   public release.
2. **Public**: Upload an App with `bin/<app>.iq` **without** that box, which registers the
   manifest's own id. It needs more than a beta: category, keywords (what makes it discoverable),
   cover, hero, screenshots (on-watch captures are best: Settings -> System -> Hot Keys ->
   Screenshot, files in `GARMIN/SCRNSHOT`), the description and `store/whats-new-public.txt`. Keep
   the manifest's permissions minimal, since the install screen shows them. Public apps go through
   Garmin's manual review; test on a couple of the listed device simulators before submitting.
   Bump to `1.0.0` for the public launch.

> Claude prepares the `.iq`, notes and tag, and uploads and submits when you ask for the release; the tag is pushed as soon as the upload is accepted (step 4), and the GitHub Release of a public version that is live follows by itself
> (step 5). Never report an app as "published" before its Store page shows the version.

## An upload run by Claude

When the user asks for a release, the session uploads and submits it itself, **beta and public**
(Oliver, 2026-12-31). Garmin has no upload API and its sign-in asks for a second factor,
so this runs in a signed-in browser, never as a script:

1. `just package-beta <app>` or `just package-public <app>` (or `just release` for both), commit, push with `--no-follow-tags`.
2. In the browser, the listing's **Upload New Version** (a new app: **Upload an App** with "This
   app is for testing purposes only" ticked; the form opens directly at `…/developer/<developer id>/apps/<page id>/update`): attach `bin/<app>-beta.iq` (public: `bin/<app>.iq`), enter the version,
   continue. The green box must say Status and Signature: Verified, with the app id of that listing.
3. Replace Description and What's New with `store/description.txt` and `store/whats-new.txt` (public:
   `store/whats-new-public.txt`), then Submit. A public version then shows "Version update pending" until Garmin approves it. The listing page shows the new What's New.
   When an image differs, replace it under Edit Details; the "Listing check" above must then pass.
4. `just tag <app>`, then push the tag without asking: `git push origin <app>-vX.Y.Z`.

Attaching files: both browsers attach the `.iq` themselves, so the whole run needs no click from
the user. In the desktop app's browser pane (normally signed in to the dashboard), `file_upload`
takes the hidden input that `find` reports as `button "File Path" type="file"`; in Claude in Chrome
its own `file_upload` does the same once Chrome is signed in to apps-developer.garmin.com.
Run the upload in the session the user talks to, never in one that Claude started from it: there the pane
refuses `file_upload` without asking. In a session the user started from another device it waited for their approval; in one opened in the app on the
computer itself it asks nothing, even with Remote Control switched on (all seen 2026-12-31, the last two on the same app version). So release from such a session, and
if `get_session` says `startedViaRemoteControl`, say before the call that a question is coming. After typing the version, look up the button's ref again: the page rebuilds it, and a click on the old one does nothing.

# Run Cockpit

| Track | App id | Name | Visibility | Artifact | Store page |
|---|---|---|---|---|---|
| Beta | `2aa9eff51b0642519e6214de6db52342` | Run Cockpit (Beta) | Private / unlisted | `bin/run-cockpit-beta.iq` | [dashboard only](https://apps-developer.garmin.com/apps/5f713bad-3e25-4455-9f1b-a1cff9e59aa3) (private) |
| Public | `5f713bad3e2544559f1ba1cff9e59aa3` | Run Cockpit | Public | `bin/run-cockpit.iq` | [apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c](https://apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c) |

The public listing was created on 2026-06-29. Category: running data field; keywords: running,
pace, power, training zones, 80/20, threshold, terrain. Its screenshots are `just shoot`
captures (fenix 9 Pro 51 mm, 1.3.2, GAP as the climb metric); on-watch captures from a real run are
welcome replacements when they show the current screen.

# Sauna Cockpit

The **public listing** was submitted with 1.0.0 on 2026-11-30 and was published by 2026-12-03:
[apps.garmin.com/apps/c5f36f7b-e69a-4011-b20f-05c4dcfb1681](https://apps.garmin.com/apps/c5f36f7b-e69a-4011-b20f-05c4dcfb1681)
(a Store page id; the app id is the manifest's `12be28f6...`; the dashboard page is the same id
under apps-developer.garmin.com). Category Health & Fitness / Other,
keywords sauna, heat, heart rate, HRV, recovery, timer. Tag `sauna-cockpit-v1.0.0` and its
[GitHub Release](https://github.com/OliverKrr/garmin-connectiq/releases/tag/sauna-cockpit-v1.0.0)
were published on 2026-12-04.

The **beta listing** was created on 2026-10-18 (app id in `apps/sauna-cockpit/store/beta-app-id`):
[apps-developer.garmin.com/apps/c322d003-bb45-41c0-9382-8f2aa579e777](https://apps-developer.garmin.com/apps/c322d003-bb45-41c0-9382-8f2aa579e777)
(a Store page id, not the app id). Its signature showed "Verified" from 0.1.1 on.

Its `store/screenshots/` are VM simulator captures (fenix 9 Pro 51 mm, 1.0.1) of a made-up session of
three rounds: heat, cool-down, and the three summary pages.

# Voice Notes

The **public listing** was submitted with 1.0.0 on 2026-11-30 and was published by 2026-12-03:
[apps.garmin.com/apps/e931390f-b18c-4461-b535-8c3c7205a479](https://apps.garmin.com/apps/e931390f-b18c-4461-b535-8c3c7205a479)
(a Store page id; the app id is the manifest's `aeb19bae...`; the dashboard page is the same id
under apps-developer.garmin.com). Category Tools (it has no
subcategory; the form has no keywords field), user data collected: no. Tag `voice-notes-v1.0.0` (at the release commit, not the later doc
commits) and its [GitHub Release](https://github.com/OliverKrr/garmin-connectiq/releases/tag/voice-notes-v1.0.0)
were published on 2026-12-04.

The **beta listing** was created on 2026-11-02 with the "Beta App" option (app id in
`apps/voice-notes/store/beta-app-id`):
[apps-developer.garmin.com/apps/6c28aa67-4a12-4a47-b3ef-afde20d7a808](https://apps-developer.garmin.com/apps/6c28aa67-4a12-4a47-b3ef-afde20d7a808)
(a Store page id, not the app id). Keep `store/description.txt` one line per paragraph or
bullet: the Store renders every line break as a new paragraph. `screenshots/01` to `04` are VM
simulator captures (fenix 9 Pro 51 mm) of a real recording uploaded to a local mock of the server
API; `05-notes-page.png` is the server's notes page rendered from its own code with example notes.

# Coach Glance

The **beta listing** was created on 2026-12-13 with 0.1.0 and the "Beta App" option (app id in
`apps/coach-glance/store/beta-app-id`):
[apps-developer.garmin.com/apps/9a20f381-03e1-4ba9-be6e-0ca012b159c7](https://apps-developer.garmin.com/apps/9a20f381-03e1-4ba9-be6e-0ca012b159c7)
(a Store page id, not the app id). Category Health & Fitness / Running, user data collected: no.
`store/cover.svg` and `hero.svg` are the image sources (`just store-images coach-glance`; the hero
embeds the screenshots); `store/screenshots/` are VM simulator captures (fenix 9 Pro 51 mm, 0.6.0) with the
demo feed: week, today, fitness over a year, weekly load, volume per sport.

The **public listing** was submitted with 1.0.0 on 2026-12-28 and was public on 2026-12-29:
[apps.garmin.com/apps/89c26703-facc-46fc-81ab-c012d02f5a10](https://apps.garmin.com/apps/89c26703-facc-46fc-81ab-c012d02f5a10)
(a Store page id; the app id is the manifest's `e8c89934...`; the dashboard page is the same id under
apps-developer.garmin.com). Category Health & Fitness / Running, user data collected: no; the form has no
keywords field. Tag `coach-glance-v1.0.0` is at the release commit, not at a later one.
