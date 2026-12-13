#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
bin="build/Neo Play.app/Contents/MacOS/NeoPlay"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/config.json"; rmdir "$tmp"' EXIT
check() { "$bin" --check "$1"; }
base=$(check config.example.json)
for flag in '--display-mode windowed --absolute-mouse --capture-system-keys never' '--video-codec H.264' '--no-background-gamepad' '--no-audio-on-host' '--1080 --fps 60'; do
  printf '%s\n' "$base" | grep -Fq -- "$flag"
done
printf '%s\n' '{"host":"test.invalid","target":"Game With Spaces","codec":"HEVC","wiredXbox":true,"backgroundGamepad":true,"audioOnHost":true,"muteWhenInactive":true}' > "$tmp/config.json"
out=$(check "$tmp/config.json")
for flag in '--video-codec HEVC' '--background-gamepad' '--audio-on-host' '--mute-on-focus-loss' 'Wired Xbox overrides: true'; do
  printf '%s\n' "$out" | grep -Fq -- "$flag"
done
for bad in '{}' '{"host":"-option","target":"Desktop"}' '{"host":"test.invalid","target":"--help"}' '{"host":"test.invalid","target":"Desktop","bitrateKbps":0}' '{"host":"test.invalid","target":"Desktop","codec":"bad"}'; do
  printf '%s\n' "$bad" > "$tmp/config.json"
  if check "$tmp/config.json" 2>/dev/null; then exit 1; fi
done
echo 'PASS: offline configuration checks (2 valid, 5 rejected)'
private=$(printf '%s.%s.%s.%s' 10 0 0 1)
printf '{"host":"%s","target":"Desktop","resolution":"1440","fps":120,"audio":"5.1-surround","fill":true,"privateOnly":true,"stats":true,"smooth":true,"reverseScroll":true,"swapButtons":true}\n' "$private" > "$tmp/config.json"
opts=$("$bin" --check "$tmp/config.json" --roundtrip)
for flag in '--1440 --fps 120' '--audio-config 5.1-surround' '--vsync --frame-pacing' '--performance-overlay' '--display-mode windowed --absolute-mouse --capture-system-keys never' '--reverse-scroll-direction' '--swap-gamepad-buttons'; do
  printf '%s\n' "$opts" | grep -Fq -- "$flag"
done
for bad in '{"host":"test.invalid","target":"Desktop","privateOnly":true}' '{"host":"test.invalid","target":"Desktop","resolution":"fullscreen"}' '{"host":"test.invalid","target":"Desktop","audio":"unsupported"}' '{"host":"test.invalid","target":"Desktop","fps":-1}'; do
  printf '%s\n' "$bad" > "$tmp/config.json"
  if check "$tmp/config.json" 2>/dev/null; then exit 1; fi
done
echo 'PASS: private address policy, display and audio controls, safe pointer flags, local settings roundtrip and permissions'
