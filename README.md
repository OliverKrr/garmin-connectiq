# Run Cockpit

![Run Cockpit — a full-screen running data field for Garmin](store-assets/hero.png)

**Run Cockpit** is a full-screen [Garmin Connect IQ](https://developer.garmin.com/connect-iq/)
**data field** for running. One glanceable page shows current / lap / average **pace or power** —
coloured by training zone — **heart rate** with a fractional zone number, a live **time-in-zone**
bar chart, plus distance, duration, average power, and the clock. On climbs it switches from pace to
power - or to grade-adjusted pace (GAP) - automatically, and back on the flat.

**[Get it on the Connect IQ Store](https://apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c)** · **[Settings & full feature docs](store-assets/description.txt)** · **[Changelog](CHANGELOG.md)**

## Features

- **Pace or power** as current / lap / average, coloured by training zone; current pace is a 10-second
  rolling pace.
- **Terrain-adaptive** — on climbs the current and lap cells switch from pace to power or GAP, and
  back to pace on the flat (or force either).
- **Grade-adjusted pace (GAP)** as an alternative to power: on climbs the current and lap cells
  switch to GAP, and the bottom row shows average GAP, coloured by pace zones. The curve is
  calibrated to Garmin's own lap GAP; `just gap-check <fit files>` re-scores it against your runs.
- **GAP in the activity file** — current, lap and average GAP, the grade and the climb metric shown
  are recorded as FIT developer fields on every run ([Recorded data](#recorded-data-fit-developer-fields)).
- **Heart rate** as current / lap / average, coloured by HR zone with a fractional zone number.
- **Time-in-zone bar chart** — each bar grows with the time spent in that zone, drawn in that zone's colour.
- **Distance, duration, and average power** (or average GAP) always on screen (useful on hilly runs, where average
  pace alone misleads).
- **Pace-zone models** derived from your threshold pace: 80/20 Run, Joe Friel, CTS, MyProCoach, or
  your own custom boundaries.
- Large, bold numbers and high-contrast zone colours tuned for the sunlight (MIP) display, with a
  brighter palette on dark / AMOLED backgrounds.

Full setup and per-setting documentation: [store-assets/description.txt](store-assets/description.txt).

## Recorded data (FIT developer fields)

Every run's FIT file carries Run Cockpit's own grade-adjusted pace as Connect IQ developer fields,
whatever the climb metric, so an analysis can set it beside Garmin's lap GAP
(`avg_grade_adjusted_speed`) or another service's. This is what the FIT Contributor permission is
for. Garmin Connect shows the fields with the activity. Intervals.icu drops developer fields from its
streams, so read them from the original FIT (`GET /api/v1/activity/{id}/file`). Speeds are in m/s
(pace in s/km = 1000 / speed), 0 while there is none.

| Message | Field (id) | Meaning |
|---|---|---|
| record (per second) | `gap_speed` (0) | current GAP as the field shows it: 10 s rolling, m/s |
| record | `gap_grade` (1) | the grade GAP used, % (barometric altitude, smoothed) |
| record | `climb_metric` (2) | what the current and lap cells showed: 0 pace, 1 GAP, 2 power |
| lap | `lap_gap_speed` (3) | lap GAP, m/s |
| session | `avg_gap_speed` (4) | average GAP over the timer time, m/s |

A settings change during a run restarts lap and average GAP from that moment, as on screen. Field
ids are never reused. The record fields take 9 of the 32 bytes per message Connect IQ allows a data
field, so check that budget before adding one.

## Screenshots

On-watch captures from real runs on an Enduro 3 (280x280, sunlight/MIP palette):

![A surge: current pace and heart rate in zone 3](store-assets/screenshots/01-surge.png)
![Easy start: current pace in the grey avoid zone, power coloured by zone](store-assets/screenshots/02-easy-start-power.png)
![Steady run with heart rate just into zone 3](store-assets/screenshots/03-hr-zone3.png)

---

## Repository

An open-source monorepo of Garmin Connect IQ apps (Monkey C), structured to host multiple apps and
shared barrels.

| App | Type | Status |
|---|---|---|
| [`apps/run-cockpit`](apps/run-cockpit) | Data field | Full-screen running stats page |
| [`apps/sauna-cockpit`](apps/sauna-cockpit) | Watch app | Sauna rounds: phase countdown, HR and watch-temperature alerts, round stats, session history (private beta) |
| [`apps/voice-notes`](apps/voice-notes) | Watch app | Records voice notes and uploads them to a self-hosted [voice-notes](https://github.com/OliverKrr/voice-notes) server for transcription (beta) |
| [`apps/voice-spike`](apps/voice-spike) | Watch app | Throwaway probe for SDK 9.3's microphone and LTE web requests (sideload only) |

- `apps/` — Connect IQ applications (one dir per app)
- `barrels/` — Shared Monkey C code (Connect IQ "barrels")
- `bin/` — Build output (gitignored)

## Development Setup

### Prerequisites
- macOS (or Linux/WSL) with [`just`](https://github.com/casey/just) and `openssl`.
- The **Connect IQ SDK**, via either:
  - GUI: `brew install --cask connectiq-sdk-manager`, sign in, download the latest SDK
    (Set as current) and the devices you target (at least one, e.g. **fēnix 9 Pro 51 mm**, the default) + simulator; or
  - CLI: [`connect-iq-sdk-manager`](https://github.com/lindell/connect-iq-sdk-manager-cli)
    (`login`, `sdk set <ver>`, `device download --manifest=apps/run-cockpit/manifest.xml`).
- For `test`, `dev` and the screenshot recipes: an Apple Silicon Mac with
  [Tart](https://tart.run) and the simulator VM ([docs/simulator-vm.md](docs/simulator-vm.md)).
- A signing key, `developer_key.der` (gitignored; never commit it). Updates to an existing Store
  listing must be signed with the key it was first uploaded with, so restore that one; `just key`
  creates a key for a new app or your own fork.

### Everyday loop

```sh
just doctor     # confirm SDK / device / key
just build      # compile -> bin/run-cockpit.prg   (override device: CIQ_DEVICE=<id> just build)
just build sauna-cockpit   # build/test/dev/screenshot/sideload take the app dir name; default run-cockpit
just test       # unit tests in the simulator VM
just screenshot # the app's screen in the simulator VM -> bin/vm/run-cockpit.png
just dev        # load the app into the VM's simulator; `just vm screen` to watch and click
just sideload   # copy the .prg to a USB-mounted watch
```

The simulator runs in a local macOS VM, so its window and any scripted clicks never take over
your desktop; set it up once with [docs/simulator-vm.md](docs/simulator-vm.md). Without the VM,
the `*-local` recipes use the SDK's simulator on your own desktop: `just sim-local`, then
`just run-local` (or `dev-local`) and `just test-local`. The simulator opens blank until an app is
pushed into it. To advance the activity timer, use **Simulation → Activity Data** in the simulator
menu.

### Sideloading on macOS
Newer Garmin watches (incl. the Enduro 3) use **MTP**, which macOS does not mount as a disk
(`/Volumes/GARMIN` will be absent). Google's Android File Transfer is deprecated and unreliable
on recent macOS — use **[OpenMTP](https://openmtp.ganeshrvel.com/)** instead
(`brew install --cask openmtp`): connect the watch, then copy `bin/run-cockpit.prg` into
`GARMIN/APPS/` on the device and restart it.

### Releasing
Two Store listings (Public + private Beta) share one codebase and one version; `just release X.Y.Z`
builds both signed `.iq` at that version. Each listing shows its own "What's New"
([store-assets/whats-new.txt](store-assets/whats-new.txt) for Beta, generated from `CHANGELOG.md`;
[store-assets/whats-new-public.txt](store-assets/whats-new-public.txt) for Public, an authored folded
log). `just validate-store-text` validates the description and both. Every shipped version is tagged
(`just tag`); public milestones also get a GitHub Release (`just github-release X.Y.Z`). Publishing the
`.iq` is a manual dashboard step — see [RELEASE.md](RELEASE.md) and the `just publish-assist` recipe.

### VS Code
The official **Monkey C** extension reads `apps/run-cockpit/manifest.xml` and `monkey.jungle`
directly — open the repo and build/debug from the extension if you prefer a GUI workflow.

## License

MIT — see [LICENSE](LICENSE).
