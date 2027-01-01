# Run Cockpit

![Run Cockpit — a full-screen running data field for Garmin](store/hero.png)

Screens, buttons and every setting with pictures: [oliverkrr.de/projects/run-cockpit](https://oliverkrr.de/projects/run-cockpit/)

**Run Cockpit** is a full-screen [Garmin Connect IQ](https://developer.garmin.com/connect-iq/)
**data field** for running. One glanceable page shows current / lap / average **pace or power** —
coloured by training zone — **heart rate** with a fractional zone number, a live **time-in-zone**
bar chart, plus distance, duration, average power, and the clock. On climbs it switches from pace to
power - or to grade-adjusted pace (GAP) - automatically, and back on the flat.

**[Get it on the Connect IQ Store](https://apps.garmin.com/apps/6eef6c69-8051-43f7-b2e2-db88d8d5d76c)** · **[Settings & full feature docs](store/description.txt)** · **[Changelog](CHANGELOG.md)**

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

Full setup and per-setting documentation: [store/description.txt](store/description.txt). Build, test and release with the [repository README](../../README.md) and [RELEASING.md](../../RELEASING.md).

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

From the simulator (fēnix 9 Pro 51 mm) with a made-up run, on dark and light backgrounds:

<img src="store/screenshots/01-steady-dark.png" width="220" alt="Steady running: pace in zone 3, heart rate in zone 4">
<img src="store/screenshots/02-climb-gap.png" width="220" alt="A climb: the current and lap cells show grade-adjusted pace">
<img src="store/screenshots/03-descent-dark.png" width="220" alt="A fast descent: back to pace">
<img src="store/screenshots/04-steady-light.png" width="220" alt="Steady running on a light background">

## An AI running coach

Claude or another assistant can plan with your training data and put a daily note on the watch: what
to run today, from the least that counts to the most a good day allows. Start with
[Coach Glance](../coach-glance) and its [setup guide for the assistant](../coach-glance/COACH_SETUP.md).

## More apps

- [Sauna Cockpit](../sauna-cockpit): sauna rounds with a countdown, heart rate and heat alerts
- [Voice Notes](../voice-notes): speak a note into the watch, read it later on your own server
- [Coach Glance](../coach-glance): your coach's daily note and the load numbers from Intervals.icu

Questions, bugs or a feature you miss? [Open an issue](https://github.com/OliverKrr/garmin-connectiq/issues),
or write a review on the app's Store page. For setup and settings, your AI assistant can help too: give it
the link to this page.
