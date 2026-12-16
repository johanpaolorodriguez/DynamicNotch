#!/bin/zsh
# Screenshots of DynamicNotch's live activities, for design review.
#
#   scripts/notch-shots/notch-shots.sh all                    # every built-in scenario
#   scripts/notch-shots/notch-shots.sh agents capture hud     # some of them
#   scripts/notch-shots/notch-shots.sh send <name> <activity|alert> key=value ...   # your own payload
#   scripts/notch-shots/notch-shots.sh shot <name>            # just capture what's showing now
#
# Needs the app running (build_and_install_app.sh). The notch must be on the main display.
# It moves the mouse: a click on the island expands an activity, and a click on a blank spot
# (NOTCH_SHOTS_AWAY, default near the bottom-right corner) collapses it again. The pointer is put back.
# Output: $NOTCH_SHOTS_DIR (default /tmp/notch-shots), <name>-compact.png and <name>-expanded.png.
# Payload keys are documented in DynamicNotch/Features/External/Services/ExternalActivityService.swift.

set -euo pipefail
HERE=${0:A:h}
OUT=${NOTCH_SHOTS_DIR:-/tmp/notch-shots}
BIN=${TMPDIR:-/tmp}/notch-shots-mouse
mkdir -p "$OUT"

# Build the mouse helper once (rebuilt when the source changes).
if [[ ! -x $BIN || $HERE/mouse.swift -nt $BIN ]]; then
  swiftc -O "$HERE/mouse.swift" -o "$BIN" 2>/dev/null
fi

read W H S <<< "$($BIN geometry)"
CX=$(( W / 2 ))                       # island centre
CY=${NOTCH_SHOTS_ISLAND_Y:-15}
if [[ -n ${NOTCH_SHOTS_AWAY:-} ]]; then
  AWAY=(${=NOTCH_SHOTS_AWAY})
else
  AWAY=($(( W - 170 )) $(( H - 130 )))
fi
CROP_W=${NOTCH_SHOTS_CROP_W:-1000}; CROP_H=${NOTCH_SHOTS_CROP_H:-520}  # pixels, top centre
CROP_X=$(( (W * S - CROP_W) / 2 ))
SETTLE=${NOTCH_SHOTS_SETTLE:-1.6}

shot() {
  local full=$OUT/_full.png
  screencapture -x -D 1 "$full"
  sips -c $CROP_H $CROP_W --cropOffset 0 $CROP_X "$full" --out "$OUT/$1.png" >/dev/null
  echo "$OUT/$1.png"
}

# send.py builds the dynamicnotch:// URL with proper percent-encoding.
post() { python3 "$HERE/send.py" "$@"; }

# send <name> <activity|alert> key=value ... : show it, capture, expand (activities), capture, end.
send() {
  local name=$1 action=$2; shift 2
  post $action id=notch-shots-$name priority=20 "$@"
  sleep $SETTLE
  if [[ $action == activity ]]; then
    shot $name-compact
    $BIN click $CX $CY; sleep $SETTLE
    shot $name-expanded
    $BIN click $AWAY; sleep 0.8
  else
    shot $name-expanded
  fi
  post end id=notch-shots-$name
  sleep 1
}

T3APP=${NOTCH_SHOTS_APP:-"/Applications/T3 Code (Nightly).app"}
items() { python3 -c 'import json,sys,time; n=time.time(); print(json.dumps([dict(r, since=int(n-r.pop("ago")), **({"until": int(n-r.pop("ended"))} if "ended" in r else {})) for r in json.loads(sys.argv[1])]))' "$1"; }

scenario() {
  case $1 in
    agents) send agents activity app="$T3APP" title="DynamicNotch audit" detail="Opus 5.5 · 2 subagents" compact="124k" \
              value="62%" progress=0.62 tint=yellow "satellites=running|running|done" \
              items="$(items '[{"title":"Audit expanded layouts","detail":"grep sizes","status":"running","ago":93},{"title":"Draft hook","status":"running","ago":43},{"title":"Read HIG","status":"done","ago":300,"ended":200}]')" ;;
    capture) send capture activity icon=camera.viewfinder title="Capture flows" tint=green progress=0.5 compact="3/6" value="50%" \
              items="$(items '[{"title":"Onboarding","status":"running","ago":71},{"title":"Checkout","detail":"step 4","status":"running","ago":35},{"title":"Paywall","status":"done","ago":400,"ended":330},{"title":"Settings","status":"done","ago":300,"ended":250}]')" ;;
    timemachine) send timemachine activity icon=clock.arrow.circlepath title="Time Machine" detail="Backing up 2.1 of 6.4 GB" value="33%" progress=0.33 tint=teal ;;
    build) send build activity icon=hammer.fill title="Build" detail="Compiling DynamicNotch" value="42%" progress=0.42 tint=blue ;;
    failed) send failed alert icon=xmark.octagon.fill title="Nightly export failed" detail="exit 1 · just now" value="exit 1" \
              button=Retry buttonOpen=/tmp open=/tmp tint=red duration=6 ;;
    finish) send finish alert app="$T3APP" title="Audit finished" detail="DynamicNotch · 6m 12s" value="6m 12s" compact=Done open=/tmp tint=green duration=6 ;;
    cache) send cache alert icon=externaldrive.fill title="Prompt cache expiring" detail="DynamicNotch session" value="2m" button=Pin buttonOpen=/tmp tint=orange duration=6 ;;
    split)  # the context monitor leads, a second activity becomes the bubble beside it
          post activity id=notch-shots-split-a priority=19 app="$T3APP" title="DynamicNotch audit" detail="Opus 5.5" \
               compact="124k" value="62%" progress=0.62 tint=yellow
          post activity id=notch-shots-split-b priority=1 icon=hammer.fill title="Build" detail="Compiling" value="42%" progress=0.42 tint=blue
          sleep $SETTLE; shot split-compact
          post activity id=notch-shots-split-b priority=20 icon=hammer.fill title="Build" detail="Compiling" value="42%" progress=0.42 tint=blue
          sleep $SETTLE; shot split-swapped-compact
          post end id=notch-shots-split-a; post end id=notch-shots-split-b; sleep 1 ;;
    hud)  # nudge the volume by 6 and put it back
          local v; v=$(osascript -e 'output volume of (get volume settings)')
          osascript -e "set volume output volume $(( v > 90 ? v - 6 : v + 6 ))"; sleep 0.5
          shot hud-compact
          osascript -e "set volume output volume $v" ;;
    *) echo "unknown scenario: $1" >&2; return 1 ;;
  esac
}

ALL=(agents capture timemachine build failed finish cache split hud)
[[ $# -eq 0 ]] && { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

POINTER=($($BIN where))
trap '$BIN hover $POINTER' EXIT

case $1 in
  all)  for s in $ALL; do scenario $s; done ;;
  send) shift; send "$@" ;;
  shot) shot $2 ;;
  *)    for s in "$@"; do scenario $s; done ;;
esac
echo "Screenshots in $OUT"
