# Voice Notes

![Voice Notes — record on the watch, read on your own server](store/hero.png)

Screens, buttons and every setting with pictures: [oliverkrr.de/projects/voice-notes](https://oliverkrr.de/projects/voice-notes/)

A watch app that records voice notes and uploads them to a server you run
([voice-notes](https://github.com/OliverKrr/voice-notes)), which transcribes
them and lists them on a web page. It needs the microphone API of Connect IQ
6.0.3 (SDK 9.3). Notes upload through the phone; LTE upload is built but switched off (see
"Open questions").

**[Get it on the Connect IQ Store](https://apps.garmin.com/apps/e931390f-b18c-4461-b535-8c3c7205a479)** · **[Store description](store/description.txt)** · **[Changelog](CHANGELOG.md)** · **[Privacy](PRIVACY.md)**

![You speak into the watch, your server writes it down, and the first word sorts it to mail, calendar or an agent](store/flow.svg)

## Screens

<img src="store/screenshots/01-recording.png" width="180" alt="Recording: time, save, pause and discard">
<img src="store/screenshots/02-uploaded.png" width="180" alt="Ready to record, all notes uploaded">
<img src="store/screenshots/03-note-playback.png" width="180" alt="One note with its play button">
<img src="store/screenshots/04-settings.png" width="180" alt="Settings on the watch">

## Controls

The app always opens on the record screen.

| Button | Record screen | On a note |
| --- | --- | --- |
| START | Start recording; again to stop and save (green check) | Play; again to stop |
| DOWN / UP | Step to the newest note / back. While recording or paused: DOWN asks "Discard recording?", UP pauses and resumes | Older note / newer note, then the record screen |
| BACK | While recording: asks "Discard recording?" (red X); yes deletes it, no keeps recording. While paused: leave the app, the note stays paused. Otherwise: leave the app | Back to the record screen |
| MENU (hold UP) | Upload now, delete the notes still waiting, or settings | Delete this note |

Two-button watches (Venu 4, Venu X1, Approach S72) have only START and BACK: swipe up and down
step through the notes (while recording, swipe up asks to discard, like DOWN, and swipe down pauses, like UP), and a long press on
the screen or a swipe left opens the menu; the screen says "hold: menu" and "swipe up: N notes".
The long press and the swipe left open the menu on every watch.

While recording, a green check by START, a red X by BACK and an orange pause button at the left edge
show what each does; a tap on the check saves, on the X asks to discard, on the orange button pauses or
resumes, other taps do nothing. While paused, a grey arrow takes the place by BACK and leaves the app, and the
red X sits at the lower left, by DOWN.

**Pause:** the microphone is off, the time stands still, and nothing uploads. Resuming continues the same
note; START saves it and DOWN (swipe up on two-button watches) asks to discard, without resuming first. A short
vibration confirms pausing and resuming.
The longest-note setting counts recorded time only. A discarded recording leaves
nothing on the watch and never uploads.

**Leaving the app:** pause, then BACK. A paused note stays paused. The next start shows it with its recorded time, however
often the app was closed in between, and it uploads only after START saves it. The glance says
"paused note" meanwhile, and other waiting notes still upload in the background. Leaving while
the recording runs saves the note, and it uploads in the background or at the next start; pause first to
continue it later.

The record screen shows the elapsed time while recording, otherwise how many notes wait, the last
upload result and how many notes are on the watch. The result names its route and keeps the error
code, e.g. `LTE: all uploaded` or `phone: upload failed (-1004, 3 tries)`; `bg:` marks one from the
background service. A playback error shows under the note with its code; one that ended the app
shows on the next start as `last playback: ...`.
A note shows its date, length, size and whether it is uploaded. The glance in the widget loop
shows how many notes wait, or that a note is paused.

## Devices

The app lists the 23 watches that have both Connect IQ's `Audio.Capture` API (SDK 9.3, API
6.0.3) and a built-in microphone; all of them also have a speaker for playback. Seven more watches
expose the API but have no microphone, so they are left out (checked 2026-11-07; Garmin publishes
no single list, so the sources are reviews and spec sheets, linked below).

| Device (SDK id) | Screen | Microphone | Source |
| --- | --- | --- | --- |
| fenix 9 / 9 Pro / 9 Pro Solar, all sizes (`fenix943mm`, `fenix947mm`, `fenix9pro43mm`, `fenix9pro47mm`, `fenix9pro51mm`, `fenix9prosolar47mm`, `fenix9prosolar51mm`) | 416-466 AMOLED; Solar 260/280 MIP | yes | [DC Rainmaker, fenix 9 review](https://www.dcrainmaker.com/2026/09/garmin-fenix9-series-pro-inreach-solar-in-depth-review.html), [the5krunner, fenix 9](https://the5krunner.com/specs/garmin/fenix-9/) |
| fenix 8 / 8 Pro / 8 Solar (`fenix843mm`, `fenix847mm`, `fenix8pro47mm`, `fenix8solar47mm`, `fenix8solar51mm`) | 416/454 AMOLED; Solar 260/280 MIP | yes | [DC Rainmaker, fenix 8 review](https://dcrainmaker.com/2024/08/garmin-fenix-8-in-depth-review.html) |
| Forerunner 970, 570 42/47 mm (`fr970`, `fr57042mm`, `fr57047mm`) | 390/454 AMOLED | yes | [Tom's Guide](https://www.tomsguide.com/wellness/fitness-trackers/garmin-announces-forerunner-570-and-970-heres-everything-you-need-to-know-about-the-new-watches) |
| Venu 4 41/45 mm, D2 Air X15 (`venu441mm`, `venu445mm`) | 390/454 AMOLED, two buttons | yes | [Garmin blog](https://www.garmin.com/en-US/blog/general/which-garmin-smartwatch-is-right-for-me/), [the5krunner, D2 Air X15](https://the5krunner.com/2025/10/22/garmin-d2-air-x15-a-buyers-guide/) |
| Venu X1 (`venux1`) | 448x486 AMOLED, rectangular, two buttons | yes | [Garmin blog](https://www.garmin.com/en-US/blog/general/which-garmin-smartwatch-is-right-for-me/) |
| MARQ Gen 3 (`marq3`) | 454 AMOLED | yes | [the5krunner, MARQ Gen 3](https://the5krunner.com/specs/garmin/marq-3/) |
| D2 Mach 2, D2 Mach 2 Pro (`d2mach2`, `d2mach2pro`) | 454 AMOLED | yes | [Garmin newsroom, Mach 2 Pro](https://www.garmin.com/en-US/newsroom/?p=6179), [Garmin manual, voice notes](https://www8.garmin.com/manuals/webhelp/GUID-EA112C95-8563-4EED-AADF-2AADFBB95646/EN-US/GUID-700E76C4-F7E2-4984-8199-D59D6A31DFB9.html) |
| Approach S72 43/47 mm (`approachs7243mm`, `approachs7247mm`) | 416/454 AMOLED, two buttons | yes | [Wareable](https://www.wareable.com/garmin/garmin-approach-s72-golf-watch-voice-calling-flashlight-swing-analysis-features-price) |
| Enduro 3 (`enduro3`) | | no | [Tom's Guide review](https://www.tomsguide.com/wellness/smartwatches/garmin-enduro-3-review) |
| Enduro 4 (`enduro4`) | | no (beeper only) | [DC Rainmaker](https://www.dcrainmaker.com/2026/10/garmin-enduro-4-vs-fenix9-vs-enduro3-detailed-comparison-review.html) |
| fenix E (`fenixe`) | | no | [Gadgets & Wearables](https://gadgetsandwearables.com/technical-specs/garmin-fenix-e) |
| Forerunner 70, 170, 170 Music (`fr70`, `fr170`, `fr170m`) | | no (170 Music: beeper only) | [DC Rainmaker, FR70 vs FR170](https://www.dcrainmaker.com/2026/05/garmin-forerunner70-vs-forerunner170-detailed-comparison-review.html) |
| vivoactive 6 (`vivoactive6`) | | no (sources conflict; TechRadar's review notes it has none) | [TechRadar review](https://www.inkl.com/news/garmin-vivoactive-6-review-a-feature-stuffed-pocket-rocket) |

`Audio.Capture` support per device comes from each device's `<id>.api.debug.xml` in the SDK's
Devices folder. All 23 build; the screen layout and the save/discard cues scale with the screen and
sit next to START (about 2 o'clock) and BACK (about 4 o'clock) on every listed watch, per the key
positions in each device's `simulator.json`; on the rectangular Venu X1 they hug the right edge.
Only the fenix 9 Pro 51 mm has been tested on a real watch.

## Settings (phone app, most also on the watch)

| Setting | Default | Meaning |
| --- | --- | --- |
| Upload URL | empty | The server's `.../api/notes` URL |
| Upload token | empty | Bearer token the server expects |
| Upload piece size | 16 KB | Size of each upload request and Storage value (1–32) |
| Longest note | 10 min | Recording stops by itself after this |
| Keep uploaded notes | 7 days | Uploaded notes stay for playback this long; 0 deletes them right after upload |
| Watch space for notes | 1024 KB | Above this, the oldest uploaded notes go first |
| Retry interval | 15 min | How often the background retries waiting notes (5–60; the platform minimum is 5) |

MENU, Settings on the watch changes keep days (0, 1, 3, 7, 14, 30), watch space (256–2048 KB),
retry interval (5, 15, 30, 60 min) and longest note (5, 10, 20, 30 min). It writes
the same settings the phone app edits; URL, token and piece size are phone-only.

Notes that are not uploaded yet are never deleted automatically, only from MENU. Cleanup runs after
every upload and when the app starts. When the watch's storage is full, a recording stops and keeps
what it has ("watch storage full").

## Opened by another app

Another watch app can open Voice Notes with `System.Intent` and the argument `{"to" => "<name>"}`,
as [Coach Glance](../coach-glance)'s "Talk to coach" does. The app then starts recording at once and
shows "for <name>" while it records; the saved note keeps the name and uploads with
`&target=<name>`, which a voice-notes server uses to file it into that inbox without a keyword. The
name is a lowercase word (letters, digits, hyphens). While a paused note is open, nothing starts: the app
says "save or discard first" and keeps the name for the next recording.

## How a note travels

1. `Recorder` captures Ogg Opus, 16 kHz mono, with Garmin's noise filter when the watch has it,
   and writes the stream to `Application.Storage` in pieces of the piece size while recording.
   The recording in progress is stored too (`cur`), so a note survives the app being closed.
   `Audio.Capture` has no pause, so pausing ends the capture and resuming starts another one, which
   begins a new Ogg stream. `OggJoiner` turns the pieces into one stream while they arrive (it drops
   the repeated headers and rewrites page numbers, times and checksums), so players and servers see
   an ordinary recording. When the app closes on a paused note, `cur` also keeps the joiner's
   state, and the last Ogg page is stored beside it, because resuming has to clear its "last page" flag.
2. On stop the note joins the queue (`Queue`) and `Uploader` starts: through the phone when one
   is connected. Without one the note waits; the LTE route (`Communications.enableConnection`)
   is off while `Features.LTE` is false.
3. Each piece is one `POST <url>/<id>/parts/<n>?total=&recorded=&duration=`. The server answers
   `{"complete": true}` once it holds every piece; only then is the note deleted from the watch.
   A failed request leaves the note, and every request is safe to repeat. A dropped connection
   or a timeout (`-2`, `-3`, `-300`, `-1004`) is retried twice at once before the run gives up.
4. While notes wait, a background service (`UploadService`) retries every retryMin minutes (default 15) and after
   each recorded activity, without opening the app. It stays out while the app is open (the app
   stamps `fg` in Storage), so the two never save the note list at the same time. It queues a recording
   the app could not finish, but leaves a paused one alone.
5. Uploaded notes stay for playback (`Player` streams their stored pieces to the speaker) until
   `Queue.prune()` removes them under the two cleanup settings.

The server side is [voice-notes](https://github.com/OliverKrr/voice-notes), a small FastAPI
service you host yourself: it transcribes each note with Whisper and lists them on a web page. Its
README's "Run your own" section sets it up in four steps, ending with the URL and token to put into
this app's settings. Any other server that implements the endpoint above works too.

## An AI coach

Your notes can reach an assistant that coaches you. Say "coach" first, or use "Talk to coach" in
[Coach Glance](../coach-glance), and a [voice-notes](https://github.com/OliverKrr/voice-notes) server with a coach
inbox files the transcript into a folder an agent such as Claude Code reads.
[coachctl](https://github.com/OliverKrr/coachctl) gives that agent the training record, and Coach Glance
shows its answer on the watch ([setup guide for the assistant](../coach-glance/COACH_SETUP.md)).

## Testing in the simulator

Debug builds (`just build`, `just dev voice-notes`) add two MENU items the beta leaves out: "Test
note" queues a 40 KB test note (zeros after an `OggS` header, since the VM has no microphone), and
"Upload via LTE" uploads forcing the LTE route. The simulator opens apps with a glance in glance
mode; switch Settings, Glance Launch Mode to normal to reach the app. Point the app at a server by putting its URL and token into the VM's copy of
`resources/settings/properties.xml`, never into the repo. In the simulator the phone counts as
connected; forced LTE reports status 2 (unavailable). START records silence when the simulator's
microphone access is declined, which still exercises the whole path.

## Open questions

Whether `makeWebRequest` really goes over LTE without a phone, and whether a background service
may enable LTE, is unconfirmed (Garmin's docs name only Wi-Fi and the phone). If it does not, notes
wait on the watch and upload once the phone is back. The status line shows what happened.
A first test (2026-11-03, phone Bluetooth off): LTE switched on (`enableConnection` reported
connected), but the request ended in `-1004` (connection dropped) and never reached the server.
LTE upload is therefore switched off: `Features.LTE` in `source/Features.mc` is false, which
hides the setting on the watch and skips the route; the phone setting is commented out in
`resources/settings/settings.xml`. To offer it again, set the constant to true and restore that
entry. Debug builds still offer MENU, "Upload via LTE" to test the route.

## More apps

- [Run Cockpit](../run-cockpit): a full-screen running page with pace, heart rate and power by zone
- [Sauna Cockpit](../sauna-cockpit): sauna rounds with a countdown, heart rate and heat alerts
- [Coach Glance](../coach-glance): your coach's daily note and the load numbers from Intervals.icu

Questions, bugs or a feature you miss? [Open an issue](https://github.com/OliverKrr/garmin-connectiq/issues),
or write a review on the app's Store page. For setup and settings, your AI assistant can help too: give it
the link to this page.
