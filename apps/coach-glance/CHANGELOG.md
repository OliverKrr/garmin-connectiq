# Changelog

Coach Glance, versioned by [SemVer](https://semver.org/). Released through a private beta listing
first. `just package-beta coach-glance` regenerates the beta listing's What's New
(`store/whats-new.txt`) from the released history below, so keep entries short and plain ASCII.

## [Unreleased]

## [1.2.1] - 2027-01-01
- Watches with two buttons (Venu 4, vivoactive 6, Approach S72): press and hold the screen to open the menu, for Talk to coach, Refresh, Sample data and Sign out. This works on every watch with touch.

## [1.2.0] - 2027-01-01
- Everything works with the buttons alone: on the week, UP and DOWN now also reach the chart, and START opens the stats there.
- The API key and the athlete id are gone from the settings. If you still used a key, press START once to sign in.
- Sample data without an account: MENU, Sample data (before: demo as the API key).

## [1.1.0] - 2027-01-01
- Sign in with your Intervals.icu account instead of an API key: press START, then open the notification on your phone. The app gets read access to activities, wellness and calendar only, straight from Intervals.icu, with no server in between.
- An API key entered before keeps working until you sign in (MENU, Sign in); it is then deleted from the settings.
- MENU, Sign out ends the access at Intervals.icu and deletes the loaded values from the watch.
- When the access was ended in Intervals.icu, the watch stops asking in the background and says so.

## [1.0.1] - 2026-12-29
- Fixed: a notification showed only "Coach, today" and never the headline. Now it starts with the headline, and opening it shows the plan and the reason.
- Far fewer requests: about 30 a day in the background instead of 144, and none at night. Load and HRV are fetched when they can have changed (new day, after an activity, in the morning until HRV is there), and in between only the coach's notes. Everything still shows at once from the watch.
- A coach note changed after 11:00 can take up to two hours to notify; opening the app loads it.
- Stats load with two requests instead of five on most days.
- When Intervals.icu limits the requests, the app waits an hour instead of asking again.

## [1.0.0] - 2026-12-28
- First public release; the same app as 0.6.0.

## [0.6.0] - 2026-12-28
- 54 more supported watches (69 in total): every round watch with Connect IQ 5.0 or newer, among them fenix 7 and E, epix Gen 2, Forerunner 70 to 970, Venu 2 to 4, vivoactive 5 and 6, Instinct 3 AMOLED, Enduro 3 and 4, MARQ, Descent, D2 and Approach.
- Small screens: the numbers on the week no longer run into the HRV line, and a day's title is never cut off.

## [0.5.0] - 2026-12-28
- Stats: a new page with the hours per week by sport, and every page zooms from 6 weeks to a year with a tap or START.
- Fixed: after a clock change the older stats would have stayed empty.
- Titles and hints are no longer cut off by the round screen. New icon.

## [0.4.0] - 2026-12-19
- Stats screen: tap the chart on the week (or MENU, Stats) for fitness, fatigue and form, training load per week, HRV and resting HR against their normal range. Loaded in one small request, only while the app is open.

## [0.3.0] - 2026-12-19
- Coach notes can offer alternatives, shown on the day as "or ...".
- The week is a strip of bars: height = planned load, colour = sport, the dot above = the coach's status.
- Touch: a tap picks a day, a second tap opens it, swipes step through the days. Faster redraws.

## [0.2.0] - 2026-12-15
- New start screen with the coming week; UP and DOWN pick a day, from 18:00 it starts on tomorrow.
- One screen per day: status, headline, floor, plan, ceiling and the note's text, turned a whole screen at a time.
- Notes and planned workouts for seven days instead of two. The glance shows sooner.

## [0.1.0] - 2026-12-13
- First beta: the day's coach note from Intervals.icu with status, floor, plan and ceiling, the load numbers, a glance, a Form complication, a notification when the note changes, and Talk to coach.
