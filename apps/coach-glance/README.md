# Coach Glance

A watch app with a glance for runners coached through [Intervals.icu](https://intervals.icu): the
numbers Garmin does not show (Intervals' fitness, fatigue and form, HRV against its baseline), plus
the note your coach left for today: a headline, a go/caution/back-off status, a workout range from
floor to ceiling and a few lines of why. The coach can be a person or an agent; anything that can
write an Intervals.icu calendar note can drive it.

It reads Intervals.icu only, with your own API key, and writes nothing there. A note to the coach
goes through the [Voice Notes](../voice-notes) app (see "Talk to coach").

## Pages

UP and DOWN (or swipes) step through the pages; the dots on the right say where you are.

| Page | Shows |
| --- | --- |
| Today | The note's status pill, headline and text. When it does not fit, the footer says `START: read all` |
| Workout range | FLOOR, PLAN and CEILING, each with a dose bar, under the planned workout's name and length |
| Tomorrow | Tomorrow's note, only when there is one or a workout is planned |
| Load | Six weeks of fitness (blue) and fatigue (purple), form as bars below, today's values, ramp rate, HRV 7-day mean (28-day mean) and resting HR |

START or a tap on Today, Workout range or Tomorrow opens the whole note in a reader that scrolls
with UP and DOWN; BACK or START returns. On Load, START opens the menu. MENU (hold UP) always
opens it: **Talk to coach** (only when Voice Notes is installed) and **Refresh**.

The glance in the widget loop shows a status dot, form in its zone colour, a 14-day form sparkline
and today's headline. The app also publishes form as a complication ("Form") for watch faces that
show one.

## Settings (phone app)

| Setting | Default | What it does |
| --- | --- | --- |
| Intervals.icu API key | empty | From Intervals.icu, Settings, Developer Settings. `demo` shows sample data without an account |
| Athlete id | `0` | `0` means the key's own athlete |
| Refresh every N minutes | 30 | Background refresh, 15 to 240 |
| Notify on new coach note | on | A notification when today's or tomorrow's note changes |

The app refreshes in the background at that interval and whenever it opens on data older than
ten minutes. Each refresh makes two requests (wellness for 42 days, events for today and tomorrow),
far below Intervals.icu's limits. The first refresh after installing records the notes without
notifying.

## The coach note

The coach writes one Intervals.icu calendar event per day in the **NOTE** category. Its name is the
headline. Its description may start with key lines, followed by free text:

```
status: amber
floor: 30' easy Z2
plan: 5x1 km @ 4:05, 2' jog
ceiling: +2 reps, only if RHR < 46
HRV slightly under your average, resting HR normal. Run the session;
if your legs feel heavy after the warm-up, take the floor.
```

- `status` is `green`, `amber` or `red` (also `go`, `caution`, `stop`, and the German `grün`,
  `gelb`, `rot`); without it the pill reads NOTE.
- `floor`, `plan`, `ceiling` fill the Workout range page. Without `plan` it shows the planned
  workout from the calendar.
- Every key is optional; a note with none is headline plus text. Text is cut at 420 characters,
  key lines at 120, the headline at 80.
- With several notes on a day, the app takes the one whose external id starts with `coach-watch-`,
  then one with key lines, then the first. A coach that upserts by an external id such as
  `coach-watch-2026-12-14` keeps exactly one per day.

## Talk to coach

MENU, Talk to coach opens Voice Notes (the watch asks to confirm) addressed to the coach: it starts
recording at once, shows "for coach", and uploads the note with `target=coach`. A
[voice-notes](https://github.com/OliverKrr/voice-notes) server files such a note into the coach's
inbox without needing a keyword, where an agent can pick it up and answer, for instance by
rewriting today's note.

## Devices

fēnix 8 (43, 47 mm, Pro, Solar), fēnix 9 (43, 47 mm, Pro, Pro Solar), Forerunner 965 and 970,
MARQ Gen 3. It needs API 5.1 for notifications.

## Development

`just build coach-glance`, `just test coach-glance` (the note parser and feed tests),
`just screenshot coach-glance`. With the API key `demo` the app shows the sample feed from
`source/Demo.mc`, which is how the screenshots are made.
