# garmin-connectiq build/dev recipes
set shell := ["bash", "-uc"]

# Active SDK dir (override with CIQ_SDK_HOME); falls back to the SDK Manager's current-sdk.cfg,
# under ~/Library/Application Support/Garmin on macOS and ~/.Garmin on Linux
ciq_home := `d="$HOME/Library/Application Support/Garmin/ConnectIQ"; [ -d "$d" ] || d="$HOME/.Garmin/ConnectIQ"; echo "$d"`
ciq_cfg := env_var_or_default("CIQ_SDK_HOME", `d="$HOME/Library/Application Support/Garmin/ConnectIQ"; [ -d "$d" ] || d="$HOME/.Garmin/ConnectIQ"; cat "$d/current-sdk.cfg" 2>/dev/null || true`)
sdk_bin := ciq_cfg / "bin"
devices := env_var_or_default("CIQ_DEVICES_DIR", ciq_home / "Devices")
device  := env_var_or_default("CIQ_DEVICE", "fenix9pro51mm")
# Signing key: the release key the Store listings were first signed with (restore it, never
# regenerate it). CIQ_KEY points at another key, e.g. a throwaway key inside the simulator VM.
key     := env_var_or_default("CIQ_KEY", "developer_key.der")
# Every app recipe takes the app's directory name under apps/ and defaults to run-cockpit.
# Each app keeps its Store files in apps/<app>/store/ and its changelog in apps/<app>/CHANGELOG.md.
# Listing app ids: the public one is the id in apps/<app>/manifest.xml, the beta one is
# apps/<app>/store/beta-app-id. A Store/dashboard URL id is NOT an app id (see RELEASING.md).

# List recipes
default:
    @just --list

# Check that the toolchain is ready
doctor:
    @echo "SDK dir : {{ciq_cfg}}"
    @test -x "{{sdk_bin}}/monkeyc" && echo "monkeyc: ok" || { echo "monkeyc: MISSING — install the Connect IQ SDK"; exit 1; }
    @test -d "{{devices}}/{{device}}" && echo "device {{device}}: installed" || echo "device {{device}}: NOT installed — download it in the SDK Manager"
    @test -f {{key}} && echo "developer key: ok" || echo "developer key: missing — restore the release key from its backup (see CLAUDE.md); 'just key' only for a new app"

# Generate a new signing key for a new app or contributor (gitignored; Store updates need the existing key)
key:
    @if [ -f {{key}} ]; then echo "{{key}} already exists"; else \
        openssl genrsa -out developer_key.pem 4096 && \
        openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out {{key}} -nocrypt && \
        echo "generated {{key}}"; fi

# Compile an app (dir under apps/, default run-cockpit) to bin/<app>.prg for the target device
build app="run-cockpit":
    mkdir -p bin
    "{{sdk_bin}}/monkeyc" -d {{device}} -f apps/{{app}}/monkey.jungle -o bin/{{app}}.prg -y {{key}} -w

# The simulator recipes (test, dev, screenshot, shoot, record) run in a local macOS VM, so no
# simulator window or scripted keystroke reaches this desktop (docs/simulator-vm.md). The *-local
# recipes use this Mac's own simulator instead: opt in only on a desktop nobody is working at.

# Build an app with unit tests and run them in the VM's simulator
test app="run-cockpit":
    tools/ciq-vm.sh test {{app}}

# Build an app and load it into the VM's simulator (re-run to reload); watch it with `just vm screen`
dev app="run-cockpit":
    tools/ciq-vm.sh dev {{app}}

# Load an app into the VM's simulator and save its screen to bin/vm/<app>.png
screenshot app="run-cockpit":
    tools/ciq-vm.sh screenshot {{app}}

# Run Cockpit's Store screenshot choreography in the VM, fake patches included; PNGs land in bin/vm/
shoot:
    tools/ciq-vm.sh shoot

# Record a 4.5-min activity with a data field in the VM to bin/vm/<app>-activity.fit, then check its developer fields
record app="run-cockpit":
    tools/ciq-vm.sh record {{app}}
    uv run --script tools/fit_fields.py bin/vm/{{app}}-activity.fit --expect bin/vm/{{app}}-fit_contributions.json

# The VM itself, e.g. `just vm start|stop|screen|peek|ssh|check` (tools/ciq-vm.sh)
[positional-arguments]
vm *args:
    tools/ciq-vm.sh "$@"

# Launch this Mac's simulator (a GUI window on this desktop)
sim-local:
    "{{sdk_bin}}/connectiq" &

# Build an app, then push it to this Mac's running simulator
run-local app="run-cockpit": (build app)
    "{{sdk_bin}}/monkeydo" bin/{{app}}.prg {{device}}

# Build an app, launch this Mac's simulator if needed and load it; re-run to reload
dev-local app="run-cockpit": (build app)
    ps -Ao comm | grep -qiE '(^|/)simulator$' || { "{{sdk_bin}}/connectiq" & sleep 9; }
    "{{sdk_bin}}/monkeydo" bin/{{app}}.prg {{device}}

# Clear crashed/stale simulator + monkeydo instances on this Mac (they make the *-local recipes hang)
kill-local:
    pkill -f monkeydo || true
    pkill -f "ConnectIQ.app/Contents" || true
    @echo "cleared stale simulator + monkeydo instances"

# monkeydo -t always exits 1; the recipe greps the output for PASSED to set the real exit code.
# Build an app with unit tests and run them in this Mac's simulator (start it with `just sim-local`)
test-local app="run-cockpit":
    mkdir -p bin
    "{{sdk_bin}}/monkeyc" -d {{device}} -f apps/{{app}}/monkey.jungle -o bin/{{app}}-test.prg -y {{key}} --unit-test -w
    "{{sdk_bin}}/monkeydo" bin/{{app}}-test.prg {{device}} -t | tee /dev/stderr | grep -q "^PASSED"

# Generate bin/run-sim.fit test data (pace sweeps zones, HR+cadence ramp); load via Simulation -> Activity Data. Needs: pip install fit-tool
sim-fit:
    mkdir -p bin
    python3 tools/gen_sim_fit.py

# Score GapModel against Garmin's lap GAP in real FIT files (Export Original); --fit re-tunes A/B
gap-check +args:
    uv run --script tools/gap_check.py {{args}}

# Copy an app's built .prg to a USB-mounted watch, e.g. `just sideload sauna-cockpit`
sideload app="run-cockpit" watch="/Volumes/GARMIN": (build app)
    test -d "{{watch}}/GARMIN/APPS" || { echo "No GARMIN/APPS at {{watch}} — MTP watches (e.g. Enduro 3, fenix 9) don't mount on macOS: copy bin/{{app}}.prg with OpenMTP (see README, Sideloading on macOS)"; exit 1; }
    cp bin/{{app}}.prg "{{watch}}/GARMIN/APPS/"
    @echo "Copied to {{watch}}/GARMIN/APPS/ — eject and restart the watch"

# Remove build output
clean:
    rm -rf bin

# Regenerate an app's Store listing images (cover 500x500, hero 1440x720) from apps/<app>/store/*.svg
store-images app="run-cockpit":
    rsvg-convert -w 500 -h 500 apps/{{app}}/store/cover.svg -o apps/{{app}}/store/cover.png
    rsvg-convert -w 1440 -h 720 apps/{{app}}/store/hero.svg -o apps/{{app}}/store/hero.png
    @echo "apps/{{app}}/store/{cover,hero}.png regenerated"

# description.txt and whats-new-public.txt are checked as-is (authored); whats-new.txt is
# regenerated from the app's CHANGELOG.md. All must stay within the Store's 4000-char
# plain-ASCII limit (no < or >). Without an app it checks every app with a store/ dir.
# Compare the Store listings with the repo: version, texts, images (betas need the JSON, see RELEASING.md "Listing check")
check-listings betas="":
    python3 tools/check_listings.py {{betas}}

# Validate Store text and regenerate whats-new.txt, e.g. `just validate-store-text sauna-cockpit`
validate-store-text app="":
    python3 tools/validate_store_text.py {{app}}

# Build both signed .iq of an app (beta, and public once it has whats-new-public.txt) at one version
package app="run-cockpit": (package-beta app)
    @if [ -f apps/{{app}}/store/whats-new-public.txt ]; then just package-public {{app}}; else echo "no public listing for {{app}}: beta .iq only"; fi

# Validates the Store text, writes apps/<app>/manifest-beta.xml from manifest.xml with the beta
# listing's app id (apps/<app>/store/beta-app-id) and the "(Beta)" name, and compiles for every
# product in the manifest. Local only; the upload is a step in Garmin's web dashboard.
# Build the signed beta .iq of an app with Store files in apps/<app>/store/, e.g. `just package-beta sauna-cockpit`
package-beta app="run-cockpit":
    python3 tools/validate_store_text.py {{app}}
    mkdir -p bin
    python3 -c "import re; d='apps/{{app}}'; s=open(d+'/manifest.xml').read(); bid=open(d+'/store/beta-app-id').read().strip(); s=re.sub(r'(<iq:application[^>]* id=\")[0-9a-f]+(\")', r'\g<1>'+bid+r'\g<2>', s, count=1); s=s.replace('name=\"@Strings.AppName\"','name=\"@Strings.AppNameBeta\"'); open(d+'/manifest-beta.xml','w').write(s)"
    "{{sdk_bin}}/monkeyc" -e -r -o bin/{{app}}-beta.iq -f apps/{{app}}/monkey-beta.jungle -y {{key}}
    @echo "Beta .iq -> bin/{{app}}-beta.iq (app id $(cat apps/{{app}}/store/beta-app-id), version $(grep -oE '<iq:application[^>]*' apps/{{app}}/manifest.xml | grep -oE '[[:space:]]version="[0-9.]+"' | grep -oE '[0-9.]+'))"
    @echo "Paste: apps/{{app}}/store/description.txt + apps/{{app}}/store/whats-new.txt. Upload: https://apps-developer.garmin.com"

# Compiles apps/<app>/manifest.xml as it is: its app id is the public listing's, its name the plain
# one. Needs apps/<app>/store/whats-new-public.txt (authored, one folded entry per public milestone).
# Build the signed public .iq of an app with Store files in apps/<app>/store/, e.g. `just package-public sauna-cockpit`
package-public app="run-cockpit":
    test -f apps/{{app}}/store/whats-new-public.txt || { echo "apps/{{app}}/store/whats-new-public.txt missing: author the public milestone entry first"; exit 1; }
    python3 tools/validate_store_text.py {{app}}
    mkdir -p bin
    "{{sdk_bin}}/monkeyc" -e -r -o bin/{{app}}.iq -f apps/{{app}}/monkey.jungle -y {{key}}
    @echo "Public .iq -> bin/{{app}}.iq (app id $(grep -oE '<iq:application[^>]*' apps/{{app}}/manifest.xml | grep -oE ' id="[0-9a-f]+"' | grep -oE '[0-9a-f]{32}'), version $(grep -oE '<iq:application[^>]*' apps/{{app}}/manifest.xml | grep -oE '[[:space:]]version="[0-9.]+"' | grep -oE '[0-9.]+'))"
    @echo "Paste: apps/{{app}}/store/description.txt + apps/{{app}}/store/whats-new-public.txt. Upload: https://apps-developer.garmin.com"

# Set an app's version (semver), e.g. `just bump 0.2.0` or `just bump 0.2.0 sauna-cockpit`
bump VERSION app="run-cockpit":
    python3 -c "import re; p='apps/{{app}}/manifest.xml'; s=open(p).read(); s=re.sub(r'(<iq:application[^>]* version=\")[0-9.]+(\")', r'\g<1>{{VERSION}}\g<2>', s); open(p,'w').write(s)"
    @grep -oE '<iq:application[^>]* version="[0-9.]+"' apps/{{app}}/manifest.xml

# Prepare the Store upload in the dashboard: print version, paste files, checklist, dashboard URL.
# Does NOT upload or open a browser — see RELEASING.md, "An upload run by Claude".
# Print the Store upload checklist for an app, e.g. `just publish-assist sauna-cockpit`
publish-assist app="run-cockpit": (validate-store-text app)
    @echo "=== {{app}} — Connect IQ Store upload (in the dashboard) ==="
    @grep -oE '<iq:application[^>]*' apps/{{app}}/manifest.xml | grep -oE '[[:space:]]version="[0-9.]+"'
    @echo "--- Paste files (select all + copy + paste) ---"
    @echo "Description (both) : apps/{{app}}/store/description.txt"
    @echo "What's New / Beta  : apps/{{app}}/store/whats-new.txt (regenerated from apps/{{app}}/CHANGELOG.md just now)"
    @test -f apps/{{app}}/store/whats-new-public.txt && echo "What's New / Public: apps/{{app}}/store/whats-new-public.txt (authored, folded per milestone)" || true
    @echo "--- Checklist ---"
    @echo "Beta   : upload bin/{{app}}-beta.iq -> beta listing; paste description + whats-new.txt"
    @test -f apps/{{app}}/store/whats-new-public.txt && echo "Public : upload bin/{{app}}.iq      -> public listing; paste description + whats-new-public.txt" || true
    @echo "After  : once the upload is accepted -> just tag {{app}} -> git push origin the tag"
    @echo "         public milestone only        -> just github-release <version> {{app}}"
    @echo "Then   : replace changed images under Edit Details (beta AND public), then: just check-listings"
    @echo "Upload here (open in a browser): https://apps-developer.garmin.com"

# Create an annotated, app-scoped git tag at the current manifest version (LOCAL only — push it
# yourself after the Store upload is accepted). The tag is the only durable link from a Store version
# to its exact source: CI cannot rebuild (Garmin MFA blocks headless SDK logins), so nothing else pins
# the shipped binary. Tag EVERY shipped version (beta and public).
# Create a local app-scoped git tag at the manifest version, e.g. `just tag` or `just tag sauna-cockpit`
tag app="run-cockpit":
    #!/usr/bin/env bash
    set -euo pipefail
    version=$(grep -oE 'iq:application[^>]* version="[0-9.]+"' apps/{{app}}/manifest.xml | grep -oE 'version="[0-9.]+"' | grep -oE '[0-9.]+')
    tag="{{app}}-v${version}"
    if git rev-parse -q --verify "refs/tags/${tag}" >/dev/null; then
        echo "tag ${tag} already exists — nothing to do"
        exit 0
    fi
    git tag -a "${tag}" -m "{{app}} ${version}"
    echo "created local tag ${tag}"
    echo "after the Store upload is accepted, push it:  git push origin ${tag}"

# Publish a GitHub Release for a PUBLIC version, as soon as its public Store page shows that version (no
# question needed) and before the next build of the app. Pushes the app-scoped tag, then creates the release with that version's
# folded public note (its section of whats-new-public.txt) and the built .iq attached. Betas get no
# GitHub Release. The .iq is the Store bundle (archival) — sideloaders build a per-device .prg instead.
# Push the tag and publish a GitHub Release for a public version that is live in the Store, e.g. `just github-release 1.0.0 sauna-cockpit`
github-release VERSION app="run-cockpit":
    #!/usr/bin/env bash
    set -euo pipefail
    tag="{{app}}-v{{VERSION}}"
    public=apps/{{app}}/store/whats-new-public.txt
    title=$(grep -oE '<string id="AppName">[^<]+' apps/{{app}}/resources/strings/strings.xml | sed 's/.*>//')
    test -f bin/{{app}}.iq || { echo "bin/{{app}}.iq missing — run 'just package-public {{app}}' first"; exit 1; }
    if ! git rev-parse -q --verify "refs/tags/${tag}" >/dev/null; then
        echo "local tag ${tag} missing — run 'just tag {{app}}' first"; exit 1
    fi
    notes=$(awk -v t="Version {{VERSION}} " 'index($0,t)==1{p=1;print;next} p&&/^Version /{p=0} p{print}' "${public}")
    if [ -z "${notes}" ]; then
        echo "no 'Version {{VERSION}}' section in ${public} — add the milestone entry first"; exit 1
    fi
    git push origin "${tag}"
    printf '%s\n' "${notes}" | gh release create "${tag}" bin/{{app}}.iq --title "${title} {{VERSION}}" --notes-file -
    echo "published GitHub Release ${tag}"

# Bump + package a release of an app, then print the steps that follow, e.g. `just release 0.2.0 sauna-cockpit`
release VERSION app="run-cockpit": (bump VERSION app) (package app)
    @echo "Next: add the {{VERSION}} section to apps/{{app}}/CHANGELOG.md (+ the folded note in apps/{{app}}/store/whats-new-public.txt for a public milestone), commit, then:"
    @echo "      just publish-assist {{app}}  ->  upload in the dashboard  ->  just tag {{app}}  ->  git push the tag"
    @echo "      public version only, once its Store page shows it:  just github-release {{VERSION}} {{app}}"
