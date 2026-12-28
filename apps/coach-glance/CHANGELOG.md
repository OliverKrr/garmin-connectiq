# Changelog

Coach Glance, versioned by [SemVer](https://semver.org/). Released through a private beta listing
first. `just package-beta coach-glance` regenerates the beta listing's What's New
(`store/whats-new.txt`) from the released history below, so keep entries short and plain ASCII.

## [Unreleased]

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
- Stats: a new page with the hours per week by sport (run, bike, gym, other) and each sport's weekly average.
- Every stats page zooms with a tap or START: 6 weeks, 3 months, 6 months, 1 year. Swipes, UP and DOWN turn the pages.
- Fixed: from the clock change in March to the one in October, the stats before March would have stayed empty.
- Titles and hints on the stats pages are no longer cut off by the round screen.
- New icon in the look all our apps share.

## [0.4.0] - 2026-12-19
- Stats screen: tap the chart on the week (or MENU, Stats). Fitness and fatigue over 6 weeks, 3 months, 6 months or a year (tap to zoom), with form in its zones; training load per week for 12 weeks with this week's planned rest and the 4-week average; HRV and resting HR against their normal range.
- The year comes from Intervals.icu in one small request when the app is open, never in the background; it is kept on the watch, so the screen shows at once and refreshes while you look.

## [0.3.0] - 2026-12-19
- Coach notes can offer alternatives: up to three option lines, shown on the day as "or ...".
- The week is a strip of bars: height = planned training load, colour = sport (run, bike, strength), the dot above = the coach's status (hollow when the note has none).
- Touch works: a tap on a day picks it (before, every tap opened the day already chosen), a tap on the picked day opens it. Swipe left and right step through the days; on a day, a swipe left jumps to the next one.
- Faster redraws after a swipe or tap: the week is kept in memory instead of being read again each time.

## [0.2.0] - 2026-12-15
- New start screen: the load chart and numbers with the coming week as dots coloured by each day's coach note. UP and DOWN pick a day; from 18:00 it starts on tomorrow.
- One screen per day: status, headline, floor, plan, ceiling and the note's text, wrapped to the round screen and turned a whole screen per swipe, button or tap. A tap no longer closes the text by accident.
- Notes and planned workouts for seven days instead of two.
- The glance reads a small summary instead of the whole feed, so it shows sooner in the widget loop; from 18:00 it shows tomorrow's headline.

## [0.1.0] - 2026-12-13
- First beta: Today, Workout range, Tomorrow and Load pages, a reader for the whole note, a glance and a Form complication.
- Reads Intervals.icu with your API key: fitness, fatigue, form, ramp, HRV, resting HR, and the day's NOTE event with status, floor, plan and ceiling.
- Background refresh every 30 minutes (a setting) and a notification when the coach's note changes.
- Talk to coach: opens Voice Notes recording a note addressed to the coach.
- API key demo shows sample data.
