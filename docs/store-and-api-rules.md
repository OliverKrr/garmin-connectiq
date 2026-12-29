# Rules our apps follow

What Garmin's and Intervals.icu's terms ask of the apps here, as a working checklist. It paraphrases;
the linked pages decide. Read 2026-12-28. Read a page again before a first public listing, before
adding a service, and when its date has changed. The Garmin pages only show their text in a browser.

| Source | Version read |
|---|---|
| [App Review Guidelines](https://developer.garmin.com/connect-iq/app-review-guidelines/) (GL) | 13 October 2021 |
| [Connect IQ Developer Agreement](https://developer.garmin.com/downloads/connect-iq/sdks/agreement.html) (DA) | 6 August 2024 |
| [Connect IQ brand guidelines](https://developer.garmin.com/brand-guidelines/connect-iq/) (BG) | 2026-12-28 |
| [Intervals.icu API terms](https://www.intervals.icu/api-terms/) (API) | effective 31 December 2026 |
| [Intervals.icu API limits](https://forum.intervals.icu/t/api-access-to-intervals-icu/609) | 2026-12-28 |

## Every app

- **Battery and speed** (GL 2a). An app must not shorten the watch's expected battery life or slow other apps.
  Wake up, ask the network, read the sensor history and write to Storage only when the result can have
  changed. A per-second callback does none of the last three.
- **Background** ([docs](https://developer.garmin.com/connect-iq/core-topics/backgrounding/)). At most one
  timed wake-up every 5 minutes, 30 seconds per run, and 32 or 64 KB of memory depending on the watch. Exit
  early when nothing is due.
- **Tested and complete** (GL 2a, DA II.a.4). No broken link, no unfinished function, and nothing hidden from the review.
- **Description** (GL 4a, 4b). Name every feature, limit and dependency (an account, a server, a phone, a
  microphone), and list only watches the app runs on.
- **Data** (GL 3c, DA Exhibit A). Collect as little as possible and keep it no longer than needed. An app that
  sends user data anywhere has a `PRIVACY.md`, linked from its README and Store description: what, what for, where to,
  how long, how to stop, how to reach us. It must not point to Garmin's policy instead. Location only
  after the user turned it on. Notifications can be switched off and never advertise.
- **Health** (GL 1c). Information and training guidance only. No text claims to diagnose, treat or prevent
  anything.
- **Harm to the watch** (GL 2a). Do not encourage use that can damage it. Sauna Cockpit keeps its warning about
  Garmin's temperature range at the top of its description, and its temperature alerts on by default.
- **Names and logos** (GL 3a, DA VIII.a, BG). No Garmin branding in an app's name or icon. Device names only to
  say what an app runs on. Never suggest that Garmin or another service made or approved the app. Ship only
  images, fonts and code we may use.
- **Reviews** (GL 4c). Never rate our own apps, and never offer anything for a review.
- **Money** (DA II.c, GL 4d). Asking for tips or donations already counts as monetizing. Our descriptions carry one
  line with a voluntary tip link, near the end, saying that it unlocks nothing; the apps themselves never ask. Garmin's
  sources disagree on whether that needs the monetization answer "Yes", which shows a "Payment" label instead of "Free":
  the [developer FAQ](https://forums.garmin.com/developer/connect-iq/w/wiki/4/new-developer-faq) and a
  [rejection in 2024](https://forums.garmin.com/developer/connect-iq/f/discussion/362127/can-t-we-have-a-donation-link-in-the-app-description-any-more)
  say yes, a [Garmin employee](https://forums.garmin.com/developer/connect-iq/i/bug-reports/connect-iq-store-product-page-misleading-information-on-monetization-status)
  says no for an otherwise free app. In the Store, 407 of 416 such listings updated since July 2026 show "Free" (public
  search, sorted by keywords, 2026-12-29). The form itself says "Select Yes if: Your app asks for tips or donations"
  (read 2026-12-29). Oliver has read that and decided on "No", as most such listings do: the apps are free, never ask,
  and a tip unlocks nothing. So keep "No" at each upload; ask again only if the form's wording changes. If a review
  rejects the line, take it out of all four descriptions and resubmit.
- **SDK** (DA I.b). No SDK or device files in this repo.
- **A leak** (DA Exhibit A II). Tell Garmin at once if the developer account or the signing key may be in other hands.

## An app that uses Intervals.icu

- **Sign-in** (API 3.1). An app for several people uses OAuth. It does not collect personal API keys.
- **Secrets** (API 3.3, 8.2). No key, token or client secret in the repo or in the app. Public client with PKCE.
- **Only what is needed** (API 5.2). Ask for read scopes the screens use, and say before the sign-in what is read and why.
- **Requests** (API 9.1, 9.2). Cache, and never poll for something that has not changed. An OAuth app shares
  one daily limit among all its users (100 per user and day, with a minimum for small apps), so aim for **under
  40 a day per user** in the background. After a 429, stop: a watch app cannot read `Retry-After`, so it waits an
  hour. Never use a second key to get around a limit.
- **Leaving** (API 5.4, 16.2). Signing out revokes the token. When access is gone, stop asking.
- **Origin of the data** (API 7, 11.2). Say that values may come from Garmin devices, and follow new limits on
  Garmin or Strava data. A screen without data says so and does not fail.
- **Name** (API 11.1 to 11.3). "Not affiliated with Intervals.icu" in the description, no official look.
- **AI** (API 10.4). If an app ever sends data to an AI service, its privacy notice says so.
- **A leak** (API 8.3). Report suspected access to user data or credentials to Intervals.icu within 24 hours.

Another service gets its own section here, from its own terms, before the first request is written.

## Requests per app

| App | When it uses the network |
|---|---|
| Run Cockpit, Sauna Cockpit | Never |
| Voice Notes | Only while notes wait, to the user's own server: when a note is saved, when the app opens, every 15 minutes (a setting) and after an activity |
| Coach Glance | `apps/coach-glance/source/Due.mc` decides; `tests/DueTest.mc` counts a whole day and fails above the target |

Keep this table true: a change to when an app asks updates its row.
