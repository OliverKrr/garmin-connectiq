# Changelog

Voice Notes, versioned by [SemVer](https://semver.org/). Released through a private beta listing,
and from 1.0.0 also a public one. `just package-beta voice-notes` regenerates the beta listing's What's New
(`store/whats-new.txt`) from the released history below, so keep entries short and plain ASCII.

## [Unreleased]
- BACK leaves the app while a note is paused and keeps the note; it used to ask to discard. The red X now sits by DOWN (lower left) while paused.
- Fixed: a recording continued after a pause could end the app when the watch handed over much audio at once.
- Fixed: after closing "Discard recording?" with BACK, BACK and the red X did nothing and the saved note uploaded late.

## [1.3.0] - 2026-12-29
- A paused note stays paused when you leave the app: open it again to resume, save or discard it. Before, leaving saved and uploaded it. The glance shows "paused note".
- Fixed: leaving the app while recording could hold back uploads in the background for up to an hour.

## [1.2.1] - 2026-12-29
- Less work while recording: the app no longer writes to the watch's storage every second.
- A privacy notice, linked from the description.

## [1.2.0] - 2026-12-28
- Pause and resume: UP (swipe down on two-button watches) or a tap on the orange button pauses a recording and continues the same note. The microphone is off while paused, and nothing uploads until you save.
- New icon in the look all our apps share.

## [1.1.2] - 2026-12-19
- A tap on the red X while recording asks to discard again, as documented; it used to stop and save the note. A tap on the green check saves.

## [1.1.1] - 2026-12-15
- The glance reads two stored counts instead of the whole list of notes, so it shows sooner in the widget loop.

## [1.1.0] - 2026-12-13
- Another app can open Voice Notes addressed to someone (Coach Glance's Talk to coach): it starts recording at once, shows "for coach", and uploads the note with a target the server files it under.
- The glance no longer shows notes as waiting after the background has uploaded them: it now redraws when the upload finishes.

## [1.0.0] - 2026-11-30
- First public release.
- Uploads go through the phone only. Upload over LTE is switched off, and its setting hidden,
  until it works: LTE connected, but requests never reached the server.

## [0.4.0] - 2026-11-07
- 23 watches with a microphone: fenix 8 and 9 (all sizes, Pro and Solar), Forerunner 570 and 970,
  Venu 4, Venu X1, D2 Air X15, MARQ Gen 3, D2 Mach 2 and 2 Pro, Approach S72.
- Two-button watches (Venu 4, Venu X1, Approach S72): swipe up and down step through notes, a long
  press or a swipe left opens the menu; the screen says how.
- The save and discard cues sit next to START and BACK on every screen size and shape.

## [0.3.1] - 2026-11-07
- A recording can be discarded: BACK, DOWN or a tap on the red X asks "Discard recording?"; yes
  deletes it from the watch so it never uploads, no keeps recording. START or the green check saves.
- While recording, a green check by START and a red X by BACK show what the buttons do.

## [0.3.0] - 2026-11-07
- MENU, Settings on the watch: keep uploaded notes (days, watch space), retry interval, upload
  over LTE, longest note. They change the same settings as the phone app.
- New setting: retry waiting notes every 5 to 60 minutes (default 15).

## [0.2.1] - 2026-11-03
- Upload results name their route (phone or LTE) and keep the error code; a dropped connection is retried twice at once.
- Playback errors show their code.

## [0.2.0] - 2026-11-03
- Past notes on the watch: DOWN and UP step through them, START plays one through the speaker, MENU deletes it.
- Uploaded notes stay for playback for 7 days and within 1 MB (both settings). Notes not uploaded yet are never deleted automatically.
- Glance in the widget loop: how many notes wait.

## [0.1.1] - 2026-11-02
- Fix: 0.1.0 crashed when an upload started. If the app stops during an upload, the next start shows where.
- Spaces or line breaks pasted into the URL or token settings are ignored.

## [0.1.0] - 2026-11-02
- First beta: START records a note, which uploads in pieces to the server in the settings and stays on the watch until the server confirms all of it.
- Waiting notes retry in the background every 15 minutes and after each activity.
