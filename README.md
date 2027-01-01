# Garmin Connect IQ apps

Open-source [Garmin Connect IQ](https://developer.garmin.com/connect-iq/) apps in Monkey C, one
directory per app under `apps/`. Each app has its own README (features, controls, settings), its
own `CHANGELOG.md`, and its Store listing files in `store/`.

| | App | Type | Store |
|---|---|---|---|
| <img src="apps/run-cockpit/store/cover.png" width="80" alt=""> | **[Run Cockpit](apps/run-cockpit)** — a full-screen running page: pace or power coloured by zone, HR with a fractional zone, live time-in-zone, terrain-adaptive GAP or power on climbs | Data field | [Public](https://apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c) + beta |
| <img src="apps/sauna-cockpit/store/cover.png" width="80" alt=""> | **[Sauna Cockpit](apps/sauna-cockpit)** — sauna rounds: phase countdown, HR and watch-temperature alerts, round stats, session history | Watch app | [Public](https://apps.garmin.com/apps/c5f36f7b-e69a-4011-b20f-05c4dcfb1681) + beta |
| <img src="apps/voice-notes/store/cover.png" width="80" alt=""> | **[Voice Notes](apps/voice-notes)** — records voice notes and uploads them to a self-hosted [voice-notes](https://github.com/OliverKrr/voice-notes) server for transcription | Watch app | [Public](https://apps.garmin.com/apps/e931390f-b18c-4461-b535-8c3c7205a479) + beta |
| <img src="apps/coach-glance/store/cover.png" width="80" alt=""> | **[Coach Glance](apps/coach-glance)** — your coach's daily note from Intervals.icu (status, workout range from floor to ceiling, why) and the load numbers Garmin does not show; talk back through Voice Notes | Watch app | [Public](https://apps.garmin.com/apps/89c26703-facc-46fc-81ab-c012d02f5a10) + beta |

Screens, buttons and every setting with pictures, and how the apps play together: **[oliverkrr.de](https://oliverkrr.de/)**

## Ask your AI assistant

Everything here is meant to be read by an assistant too. Give Claude, ChatGPT or another one that can
open links this prompt:

> Read https://github.com/OliverKrr/garmin-connectiq and the README of the app I use under `apps/`.
> Help me set it up on my watch and choose its settings; ask me what you need to know.

For Coach Glance, whose daily note an assistant can write, use the prompt in
[its README](apps/coach-glance/README.md). An assistant that changes the code starts from
[CLAUDE.md](CLAUDE.md).

## Repository layout

- `apps/<app>/` — one Connect IQ app: `manifest.xml`, `monkey.jungle`, `source/`, `resources/`,
  `tests/`, `README.md`, `CHANGELOG.md`, and `store/` (description, What's New paste files,
  cover/hero images and their SVG sources, screenshots, `beta-app-id`)
- `tools/` — store-text validation, simulator VM and screenshot tooling, FIT helpers
- `docs/` — the simulator VM and Store screenshot guides
- `bin/` — build output (gitignored)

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

Every app recipe takes the app's directory name under `apps/` and defaults to `run-cockpit`.

```sh
just doctor                    # confirm SDK / device / key
just build sauna-cockpit       # compile -> bin/sauna-cockpit.prg (override device: CIQ_DEVICE=<id>)
just test sauna-cockpit        # unit tests in the simulator VM
just screenshot sauna-cockpit  # the app's screen in the simulator VM -> bin/vm/sauna-cockpit.png
just dev sauna-cockpit         # load the app into the VM's simulator; `just vm screen` to watch and click
just sideload sauna-cockpit    # copy the .prg to a USB-mounted watch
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
(`brew install --cask openmtp`): connect the watch, then copy `bin/<app>.prg` into
`GARMIN/APPS/` on the device and restart it.

### Releasing
Each app has a private Beta and (once public) a Public Store listing that share one version;
`just release X.Y.Z <app>` bumps it and builds both signed `.iq`. Each listing shows its own
"What's New": `apps/<app>/store/whats-new.txt` for Beta, generated from `apps/<app>/CHANGELOG.md`,
and `apps/<app>/store/whats-new-public.txt` for Public, an authored folded log.
`just validate-store-text` checks every app's Store text. Every shipped version is tagged
(`just tag <app>`); public milestones also get a GitHub Release (`just github-release X.Y.Z <app>`).
Garmin has no upload API, so publishing the `.iq` is a step in its web dashboard — see [RELEASING.md](RELEASING.md) and
`just publish-assist <app>`.

### VS Code
The official **Monkey C** extension reads an app's `manifest.xml` and `monkey.jungle`
(e.g. in `apps/run-cockpit/`) directly — open the repo and build/debug from the extension if you prefer a GUI workflow.

## Related projects

![You speak into the watch, your server writes it down, the AI coach decides, your calendar gets the note, and the watch shows it](docs/together.svg)

This is how they play together. Each also works alone: **[oliverkrr.de](https://oliverkrr.de/)** shows them all with pictures and helps you pick the parts you need.

- [**voice-notes**](https://github.com/OliverKrr/voice-notes): speak a note into the watch; it arrives transcribed, also in an agent's inbox folder
- [**coachctl**](https://github.com/OliverKrr/coachctl): the single-user coaching CLI for coding agents, with the record as plain files
- [**coaching-mcp**](https://github.com/OliverKrr/coaching-mcp): the multi-user coaching server for chat apps such as Claude or ChatGPT
- [**hevy2garmin**](https://github.com/OliverKrr/hevy2garmin): puts Hevy gym workouts on Garmin Connect with exercises, sets and weights

## Support

The apps are free, with no paid features. If one is useful to you, you can
[leave a tip on Ko-fi](https://ko-fi.com/oliverkrr). It is optional and unlocks nothing.

## License

MIT — see [LICENSE](LICENSE).
