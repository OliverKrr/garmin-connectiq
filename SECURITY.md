# Security

The apps here run on Garmin watches. Voice Notes keeps an upload address and token in its settings
and sends recordings to a server you run.

## Reporting a vulnerability

Report it privately through GitHub: the repo's **Security** tab, **Report a vulnerability**. Please
do not open a public issue for it. Include the app and version, what an attacker can do, and the
conditions (watch model, settings, network).

## Scope

In scope: the apps' source under `apps/`, their settings and how they handle tokens and uploads,
and the tooling under `tools/`.

Out of scope: the Connect IQ platform, the Garmin Connect app and the Connect IQ Store (report
those to Garmin), and the [voice-notes](https://github.com/OliverKrr/voice-notes) server, which has
its own repo.
