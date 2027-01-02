# Coach Glance

![Coach Glance — your coach's note and your training load on a Garmin watch](store/hero.png)

Screens, buttons and every setting with pictures: [oliverkrr.de/projects/coach-glance](https://oliverkrr.de/projects/coach-glance/)

Why the note holds a range, in pictures: [Floor, plan, ceiling: a training note that fits on a watch](https://oliverkrr.de/posts/floor-plan-ceiling/)

A watch app with a glance for runners coached through [Intervals.icu](https://intervals.icu): the
numbers Garmin does not show (Intervals' fitness, fatigue and form, HRV against its baseline), plus
the note your coach left for today: a headline, a go/caution/back-off status, a workout range from
floor to ceiling and a few lines of why. The coach can be a person or an agent; anything that can
write an Intervals.icu calendar note can drive it.

You sign in with your Intervals.icu account. The app only reads there and has no server of its own; the access stays on your watch. See the [privacy notice](PRIVACY.md). A note to the coach
goes through the [Voice Notes](../voice-notes) app (see "Talk to coach").

![A coach writes a note into the Intervals.icu calendar, and the watch shows it](store/flow.svg)

## Set up

1. **Data.** Your watch's activities, HRV and resting HR have to reach
   [Intervals.icu](https://intervals.icu) (free): connect Garmin Connect in its Settings.
2. **App.** Install [Coach Glance from the Connect IQ Store](https://apps.garmin.com/apps/89c26703-facc-46fc-81ab-c012d02f5a10).
3. **Sign in.** Open the app on the watch and press START twice. A notification on the phone opens Intervals.icu's
   sign-in; allow activities, wellness and calendar. The week and the stats then fill by themselves. To look around
   first, hold UP (MENU; on a watch with two buttons press and hold the screen) and choose Sample data. Version 1.0.1 and older have no sign-in: update the app.
4. **A coach (optional).** The week and the stats need none. For the daily note, any person with
   access to your calendar can write it, or your AI assistant can. Paste this into Claude (chat or
   Claude Code), or another assistant that can open links:

   ```text
   Read https://raw.githubusercontent.com/OliverKrr/garmin-connectiq/main/apps/coach-glance/COACH_SETUP.md
   and help me set up the daily watch note for my Coach Glance app.
   ```

   [COACH_SETUP.md](COACH_SETUP.md) tells the assistant how to reach your calendar (Intervals.icu's
   own connector, a third-party one, the [coachctl](https://github.com/OliverKrr/coachctl) command
   line or the API), how to write the note, and which rules to keep for the next day.

For a coach that also remembers your goals and training, see
[coachctl](https://github.com/OliverKrr/coachctl) (Claude Code, on your own computer) and
[coaching-mcp](https://github.com/OliverKrr/coaching-mcp) (chat apps, on a server you host).

## Screens

**The week** is the start screen: six weeks of fitness (blue) and fatigue (purple), today's
fitness, fatigue and form, ramp rate, HRV 7-day mean (28-day mean) and resting HR, and the coming
seven days as a strip of bars. A bar's height is the day's planned training load and its colour
the sport of its biggest workout (teal run, blue bike, lilac strength, grey other); a rest day is a
flat stub. The dot above is the coach note's status (green go, amber caution, red back off),
hollow for a note without status, absent for no note. UP and DOWN or swipes (up, down, left,
right; a swipe right on the first day leaves, as BACK does) move the frame from day to day and, before today and after the last day, to the chart; a tap anywhere in a day's column picks it, and the chosen
day's headline shows below. From 18:00 the frame starts on tomorrow.

**A day** opens with START, or a tap on the chosen day or below the strip: the status, the
headline, FLOOR, PLAN and CEILING, the alternatives ("or ..."), then the note's text, or the planned workout when there is no
note. Each line is wrapped to the width the round screen has at its height, and the text comes in
whole screens: UP, DOWN, swipes, START or a tap turn a screen, and past the last screen comes the
next day. A swipe left jumps straight to the next day. BACK or a swipe right returns to the week.

**Stats** opens with START on the framed chart, a tap on the chart or the numbers above the strip, or from the menu. UP,
DOWN or swipes turn its four pages, and a tap or START zooms the page out: 6 weeks → 3 months →
6 months → 1 year. Each page keeps its own range. BACK or a swipe right returns to the week.

- *Fitness*: fitness and fatigue, with form under them in Intervals.icu's zones (transition, fresh,
  grey zone, optimal, high risk), and how much fitness changed. Daily values for 6 weeks, weekly
  means beyond.
- *Load*: the training load per week; this week's bar is white, with the load still planned from
  tomorrow on as an outline above it. The amber line is the average of the 4 weeks before, drawn
  as a curve from 6 months on.
- *Volume*: hours per week, stacked by sport in the week strip's colours (run, bike, gym, other),
  this week and last, and each sport's average per week over the range. Moving time counts, or
  elapsed time where an activity has none. Activities that reached Intervals.icu through Strava
  are missing, because Strava does not let Intervals.icu pass them on.
- *HRV and resting HR*: daily values thin and the 7-day mean thick for 6 weeks, weekly means beyond.
  The band is your normal range now (mean ± 1 SD of the last 6 weeks) at every zoom, so a longer
  range shows how the past compares. The 7-day mean turns amber below the band (HRV) or above it
  (resting HR).

The year comes from small Intervals.icu requests (`/totals`, summed per week on the server,
and `/activities` in four pieces with only date, sport and time) that run only while the app is
open. The whole year of activities is read once a week, in between only the last five weeks (two requests
instead of five): the week screen loads it after its own refresh when the stored copy is from an earlier day or
older than 3 hours, so the stats show at once. MENU or a long press on the stats screen loads the whole year again.

MENU (hold UP, or press and hold the screen, the way on watches with two buttons such as the Venu 4) opens **Talk to coach** (only when Voice Notes is installed), **Stats**,
**Refresh** and **Sign out**; without a sign-in **Sign in** and **Sample data**. Everything works with the buttons alone,
on a watch without a touch screen or with touch switched off.

The glance in the widget loop shows a status dot, form in its zone colour, a 14-day sparkline and
today's headline, from 18:00 tomorrow's. It reads a small summary stored with each refresh, not
the whole week, so it draws without delay. The app also publishes form as a complication ("Form")
for watch faces that show one.

## Settings (phone app)

| Setting | Default | What it does |
| --- | --- | --- |
| Check for a new coach note, minutes | 30 | How often the background looks for today's note in the morning, 15 to 240 |
| Notify on new coach note | on | A notification when today's or tomorrow's note changes |

Everything on screen comes from the watch's storage, so it shows at once and without a phone. The app asks
Intervals.icu only when something can have changed:

- **In the background, everything** (three requests: wellness for 42 days, the coming week's notes, its planned
  workouts without their text) at the start of a day, soon after an activity, hourly in the morning until today's
  HRV is there, and otherwise every four hours.
- **In the background, only the notes** (one request) at the interval above from 5:00 to 11:00 until today's note is
  there, then every two hours. So a note changed later in the day can take up to two hours to buzz.
- **At night**, from 23:00 to 5:00, nothing.
- **When you open the app**, the notes if they are older than ten minutes, and everything if it is older than an
  hour. MENU, Refresh loads everything at once.

That is about 25 to 35 background requests a day. When Intervals.icu answers that there were too many, the app
waits an hour. The first refresh after installing records the notes without notifying.

## The coach note

The coach writes one Intervals.icu calendar event per day in the **NOTE** category. Its name is the
headline. A note may sit on any of the coming seven days, so a coach can sketch the week ahead
and refine each day as it comes. Its description may start with key lines, followed by free text:

```
status: amber
floor: 30' easy Z2
plan: 5x1 km @ 4:05, 2' jog
ceiling: +2 reps, only if RHR < 46
option: 60' bike Z2 instead
option: gym 30', upper body
HRV slightly under your average, resting HR normal. Run the session;
if your legs feel heavy after the warm-up, take the floor.
```

- `status` is `green`, `amber` or `red` (also `yellow` and the German `grün`, `gelb`, `rot`);
  without it there is no pill and the day's status dot is hollow.
- `floor`, `plan`, `ceiling` are the day's range for the planned session, from the least that
  still counts to the most a good day allows. Without them the day shows the planned workout from
  the calendar.
- `option` is an alternative to the plan: another sport or another kind of session. Up to three
  `option` lines, each cut at 60 characters, show under the range as "or ...".
- Every key is optional; a note with none is headline plus text. Text is cut at 420 characters,
  key lines at 120, the headline at 80.
- With several notes on a day, the app takes the one whose external id starts with `coach-watch-`,
  then one with key lines, then the first. A coach that upserts by an external id such as
  `coach-watch-2026-12-14` keeps exactly one per day.

## Talk to coach

MENU, Talk to coach opens Voice Notes (the watch asks to confirm) addressed to the coach: it starts
recording at once, shows "for coach", and uploads the note with `target=coach`. A
[voice-notes](https://github.com/OliverKrr/voice-notes) server passes such a note to the coach without
needing a keyword: into the journal of a [coaching-mcp](https://github.com/OliverKrr/coaching-mcp) server, or
into a folder an agent reads. The coach can then answer, for instance by rewriting today's note.
[How to set it up](https://github.com/OliverKrr/voice-notes#talk-to-an-ai-coach).

## Screenshots

From the simulator (fēnix 9 Pro 51 mm) with the sample data (MENU, Sample data):

<img src="store/screenshots/01-week.png" width="180" alt="The week: fitness and form, HRV, and seven days as bars">
<img src="store/screenshots/02-today.png" width="180" alt="Today: status, headline, floor, plan and ceiling">
<img src="store/screenshots/03-fitness-year.png" width="180" alt="Fitness, fatigue and form over a year">
<img src="store/screenshots/04-load.png" width="180" alt="Training load per week">
<img src="store/screenshots/05-volume.png" width="180" alt="Hours per week by sport">

## Devices

69 round watches with Connect IQ 5.0 or newer:

- **fēnix, epix, Enduro, tactix, quatix:** fēnix 7, 7 Pro, 8, 8 Pro, 9, 9 Pro and E in every size, epix
  (Gen 2) and epix Pro, Enduro 3 and 4, and the tactix and quatix models built on them
- **Forerunner:** 70, 165, 170, 255, 265, 570, 955, 965, 970, with their S and Music versions
- **Venu and vívoactive:** Venu 2, 2 Plus, 2S, 3, 3S and 4, vívoactive 5 and 6
- **Others:** Instinct 3 AMOLED, MARQ (Gen 2 and 3), Descent G2 and Mk3, D2 Mach 1, Mach 2 and
  Air X10, Approach S50, S70 and S72

The Venu 2 family and the D2 Air X10 (API 5.0) show no notification when the coach's note changes; everything else works
the same. Not supported: rectangular screens (Venu X1, Venu Sq 2, Edge), the Instincts with a
cut-out in the screen, the Instinct Crossover with its hands over the text, and older
watches such as the fēnix 6 or Forerunner 245, most of which give background work too little memory.

## Development

`just build coach-glance`, `just test coach-glance` (the note parser and feed tests),
`just screenshot coach-glance`. MENU, Sample data shows the feed from
`source/Demo.mc`, which is how the screenshots are made.

## More apps

- [Run Cockpit](../run-cockpit): a full-screen running page with pace, heart rate and power by zone
- [Sauna Cockpit](../sauna-cockpit): sauna rounds with a countdown, heart rate and heat alerts
- [Voice Notes](../voice-notes): speak a note into the watch, read it later on your own server

Questions, bugs or a feature you miss? [Open an issue](https://github.com/OliverKrr/garmin-connectiq/issues),
or write a review on the app's Store page. For setup and settings, your AI assistant can help too: give it
the link to this page.
