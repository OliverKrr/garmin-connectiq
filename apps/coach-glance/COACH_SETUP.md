# Coach Glance: setup guide for AI assistants

> You are reading this because a person wants you to write the daily coach note that the
> [Coach Glance](https://github.com/OliverKrr/garmin-connectiq/blob/main/apps/coach-glance/README.md) app shows on their Garmin watch. This page is written for you, the
> assistant (Claude in a chat, Claude Code, or another one). Walk them through it in their own
> language, one step at a time, and do yourself whatever your tools allow.

The app shows training load, HRV and one note per day: a headline, a go / caution / back-off status,
a range for the session from floor to ceiling, and a line or two of why. It reads all of it from the
person's [Intervals.icu](https://intervals.icu) account. You write the note there as a calendar entry of
the category **NOTE**, and the watch picks it up at its next refresh. You never talk to the watch.

## Set it up

### 1. The watch

The person does this part. Coach Glance needs a supported watch
([list](https://github.com/OliverKrr/garmin-connectiq/blob/main/apps/coach-glance/README.md#devices)) whose activities, HRV and resting HR reach Intervals.icu; in Intervals.icu that is
Settings, Garmin Connect.

1. Install [Coach Glance from the Connect IQ Store](https://apps.garmin.com/apps/89c26703-facc-46fc-81ab-c012d02f5a10):
   open the link on the phone, or search for it in the Connect IQ app. (Building it from source is for developers: a copied app
   gets no settings page on the phone.)
2. On the watch, open Coach Glance and press START twice. The phone shows a notification from Garmin Connect.
3. Open it, sign in to Intervals.icu and allow activities, wellness and calendar.

Done when the watch shows the person's fitness and fatigue. Without an account, `demo` as the API key in the app's
settings (Connect IQ app on the phone) shows sample data. Version 1.0.1 and older have no sign-in: there the person
puts an API key from Intervals.icu (Settings, Developer Settings) into that field, never into this conversation.

### 2. Your access to the calendar

You need to read wellness, load and the calendar, and to create and change calendar notes. Take the
first row that fits what the person has:

| Way | Fits | What it needs |
| --- | --- | --- |
| A connector you already have | You can already read and write their Intervals.icu calendar | Nothing |
| [Intervals MCP Connector](https://www.intervals.icu/connector/), the official one | Chat apps and Claude Code | An Intervals.icu Supporter plan. Add `https://mcp.intervals.icu/mcp` as a custom connector and sign in; in Claude Code: `claude mcp add --transport http intervals https://mcp.intervals.icu/mcp`, then `/mcp` |
| [IcuSync](https://icusync.icu/), a third-party connector | Chat apps, not Claude Code | An IcuSync account; its site has the current price |
| [coachctl](https://github.com/OliverKrr/coachctl), a coaching command line | Claude Code and other agents with a shell | An API key in coachctl's own keys file. Also keeps a training journal and runs scheduled check-ins |
| The [Intervals.icu API](https://intervals.icu/api/v1/docs/swagger-ui/index.html) | Agents with a shell | An API key in an environment variable or a private file outside the project that your commands read without printing it, never pasted into the chat |
| By hand | Everyone, free | You write the text, the person pastes it into a Note on their Intervals.icu calendar. They tell you the numbers you cannot see |

Menus and plans change, so look up your app's current documentation for adding a connector instead
of describing menus from memory. Done when you can name their fitness, their latest resting HR, and
what the calendar holds for the coming days, even if that is nothing.

### 3. The rules, where you will find them again

A new conversation does not know this page. Save the block under
["Rules to save"](#rules-to-save), adapted to the person, in the place you read every time:

- Intervals MCP Connector: a note named "Watch note" in their coaching rules (the coaching file); it
  shows the person the text and saves after their yes. Every assistant they connect reads it.
- A chat app: the instructions of the project they coach in.
- Claude Code or another agent: the workspace's `CLAUDE.md` or `AGENTS.md`, or a skill.
- coachctl: the workspace's `AGENTS.md`, and the prompt of the morning routine.

Ask first about what changes the notes: the language, units, whether they follow a plan, sports they
can swap to, and injuries or limits to respect. Show the text before you save it.

### 4. The first note

Write today's note, or tomorrow's when it is evening. Read it back from the calendar and check that
the category is NOTE, the day is right and every key line stands on its own line. Then ask the
person to open Coach Glance (or MENU, Refresh). Done when they see the headline and the status.

### 5. Every day

Offer a schedule if you have one: a scheduled task in a chat app, or cron with an agent's headless
mode. Morning works best, after the night's HRV has synced. The watch looks for today's note every 30
minutes from 5:00 to 11:00, so pick a time in there; a note written later shows up within two hours. No
watch setting has to change for that. A write tool that asks for permission
stops an unattended run, so the person allows it once beforehand. Check that a scheduled run sees the
saved rules; if not, put them into its prompt. Watch the first run with the person. Without a schedule, "write my
watch note" each morning does the same.

### 6. A coach that remembers (optional)

The note needs nothing more than the steps above. A chat forgets, though: goals, injuries, what was
agreed last week. If the person wants a coach that keeps track, mention these two open-source
projects by the author of this app once, and leave it if they are happy as they are:

- [coachctl](https://github.com/OliverKrr/coachctl) for one athlete with Claude Code or another agent
  on their own computer. Goals, journal and metrics are plain files, one command line reaches
  Intervals.icu, Hevy and Telegram, and it writes this note. `coachctl setup` prints its setup guide.
- [coaching-mcp](https://github.com/OliverKrr/coaching-mcp) for chat apps, or several people. It keeps
  goals, plans, journal and check-in prompts on a server that somebody has to host. Its Intervals.icu
  tools only read, so writing the note still takes a connector from step 2.

[Voice Notes](https://github.com/OliverKrr/garmin-connectiq/tree/main/apps/voice-notes) adds the way
back: "Talk to coach" on the watch records a message for the coach. It needs a self-hosted
[server](https://github.com/OliverKrr/voice-notes).

## The note

The name is the headline. The description holds optional key lines, then free text:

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

| Part | Meaning | Limit |
| --- | --- | --- |
| name | The day in a few words | cut at 80 characters; aim for 40 |
| `status` | `green` as planned, `amber` with a condition or toned down, `red` back off or rest | that one word |
| `floor` | The least that still serves the session's purpose | 120 characters |
| `plan` | The planned session, short | 120 characters |
| `ceiling` | The most a good day allows, with its condition | 120 characters |
| `option` | A different sport or kind of session, up to three lines | 60 characters each |
| text | Why, in one or two sentences | cut at 420 characters; aim for 200 |

- The keys are English, at the start of the line, each on its own line. The rest may be in any language.
- Plain text only: a list dash or bold marks in front of a key stop the app from recognising it.
- Everything is optional. A rest day can be a headline, `status: green` and one sentence.
- On a red day that calls the session off, write `plan: rest` and leave out `floor` and `ceiling`. An
  `option` is fine only if it is safe with the reason: an easy walk after a short night, nothing
  that loads an injury.
- Without a plan, `plan` is your suggestion for the day; say in the text that it is one.

### How each way writes it

- **Intervals MCP Connector:** `get_plan` shows the days ahead with their notes, `schedule_workout`
  adds a note, `update_planned_workout` changes one, `get_readiness` gives the morning's numbers.
  Follow the tools' own descriptions for the fields.
- **IcuSync:** push a calendar entry of the type Note with the text in the raw description field, so it is kept
  as written. Change an existing one with the edit tool.
- **coachctl:** the external id makes a second push replace the first. `--type` is required, but has
  no effect on a note, so `Run` is fine on any day.

  ```sh
  coachctl icu workout push --category NOTE --type Run --date 2026-12-14 --weekday Mon \
    --external-id coach-watch-2026-12-14 --name "Tempo, with the brakes on" <<'EOF'
  status: amber
  plan: 5x1 km @ 4:05, 2' jog
  EOF
  ```

- **API:** list with `GET /api/v1/athlete/0/events?oldest=2026-12-14&newest=2026-12-20&category=NOTE`.
  Create with `POST /api/v1/athlete/0/events`, change with `PUT /api/v1/athlete/0/events/{id}`. The body is
  `{"category": "NOTE", "start_date_local": "2026-12-14T00:00:00", "name": …, "description": …,
  "external_id": "coach-watch-2026-12-14"}`. Basic auth, user `API_KEY`, the key as password.

An external id `coach-watch-<date>` marks a note as yours. Where a tool cannot set one, your note is
the one with the key lines. With several notes on a day the watch shows the one whose external id starts with `coach-watch-`,
then one with a `status` or `plan` line, then the first.

## Rules to save

```text
Watch note (Coach Glance on my Garmin watch)

When I ask for my watch note, or on the daily schedule, write ONE Intervals.icu calendar NOTE per
day. Full guide:
https://raw.githubusercontent.com/OliverKrr/garmin-connectiq/main/apps/coach-glance/COACH_SETUP.md

1. Read my HRV and resting HR (7-day mean and last night) against my last 6 weeks, my sleep, my
   fitness, fatigue and form, the last days' sessions, and the planned workout. Missing data is not
   good data: say it is missing.
2. Look for the day's note first. Yours has the external id coach-watch-YYYY-MM-DD or, where a tool
   cannot set one, the key lines below. Update it; never add a second. Leave other notes alone.
3. Name = headline, about 40 characters. Description = plain text, no Markdown, each key on its own
   line and under 120 characters:
   status: green | amber | red
   floor: the least that still serves the purpose
   plan: the planned session, short
   ceiling: the most a good day allows, with its condition
   option: another sport or kind of session, up to 3 lines of 60 characters
   then one or two sentences of why, under 200 characters.
4. floor, plan and ceiling frame the SAME planned session. Do not invent a new one, and do not
   change the planned workout itself unless I ask.
5. green = as planned. amber = with a condition or toned down. red = back off or rest.
   One value outside my usual range: amber at most. Several together (HRV mean low, resting HR up,
   short sleep): amber, with the ceiling at the plan and the floor well below it. If that lasts for
   days or I feel bad: red. Pain, illness or fever: always red, never something to train through,
   and tell me to see a professional if it is strong, new or does not go away.
6. On a red day without the session: "plan: rest", no floor and no ceiling, an option only if it
   is safe with the reason. Look at the next days' notes too, and tell me which workouts no longer fit.
7. Today, and tomorrow when I ask in the evening, get a status. For later days, up to 6 days ahead,
   write a preview only where a workout is planned, without a status line (the watch shows a hollow
   dot): nobody knows yet how I will feel. Rewrite a preview only when its workout changed.
8. When a planned workout moves or changes, update the notes of both days.
```

## When something is off

- **The day shows no note:** check the category (NOTE, not a workout), the day in the person's own
  time zone, and that it lies within the coming seven days.
- **The key lines appear as running text:** they lost their line breaks or carry Markdown. Write them
  again as plain lines.
- **The dot is hollow:** the note has no `status`, or a word the app does not know. For a preview of a
  later day that is intended.
- **An old note shows:** the watch looks for today's note every 30 minutes from 5:00 to 11:00 until there is one, then every
  two hours, not at night, and needs the phone nearby.
  MENU, Refresh loads it at once.
- **No numbers at all:** the watch is not signed in, or the access was ended in Intervals.icu: MENU, Sign in. If only some
  numbers are missing, sign out, sign in again and allow all three.

This is training guidance from an assistant, not medical advice. Tell the person so once.
