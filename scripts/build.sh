#!/bin/bash
# Full pipeline: frames -> mp4 -> soundtrack -> final video.
# usage: build.sh studio.html totalSec outroSec dropSec mood cues.json out.mp4 [music.mp3]
#   If music.mp3 is given (must be the user's own/licensed file) it is used instead of the generated track.
set -eo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
STUDIO="$1"; TOTAL="$2"; OUTRO="$3"; DROP="$4"; MOOD="$5"; CUES="$6"; OUT="$7"; MUSIC="$8"
WORK="$(mktemp -d)"
echo "work dir: $WORK"
node "$HERE/render.mjs" "$STUDIO" "$WORK/frames" "$TOTAL"
if command -v ffmpeg >/dev/null; then
  if [ -z "$MUSIC" ]; then
    [ "$(uname)" = Darwin ] || { echo "Generated soundtrack needs macOS (Swift). Pass your own music file as the 8th argument."; exit 1; }
    swiftc -O "$HERE/synth.swift" -o "$WORK/synth" 2>/dev/null || { echo "synth compile failed"; exit 1; }; "$WORK/synth" "$WORK/track.wav" "$TOTAL" "$OUTRO" "$DROP" "$MOOD" "$CUES"; MUSIC="$WORK/track.wav"
  fi
  ffmpeg -y -loglevel error -framerate 30 -i "$WORK/frames/f%05d.jpg" -i "$MUSIC" -map 0:v -map 1:a -c:v libx264 -pix_fmt yuv420p -crf 18 -c:a aac -b:a 192k \
    -af "afade=t=in:d=0.08,afade=t=out:st=$(echo "$TOTAL-1.2" | bc):d=1.2" -shortest -movflags +faststart "$OUT"
else
  [ "$(uname)" = Darwin ] || { echo "Install ffmpeg (or run on macOS)."; exit 1; }
  swiftc -O "$HERE/enc.swift" -o "$WORK/enc" 2>/dev/null; swiftc -O "$HERE/mux.swift" -o "$WORK/mux" 2>/dev/null
  "$WORK/enc" "$WORK/frames" "$WORK/silent.mp4"
  if [ -z "$MUSIC" ]; then swiftc -O "$HERE/synth.swift" -o "$WORK/synth" 2>/dev/null || { echo "synth compile failed"; exit 1; }; "$WORK/synth" "$WORK/track.wav" "$TOTAL" "$OUTRO" "$DROP" "$MOOD" "$CUES"; MUSIC="$WORK/track.wav"; fi
  case "$MUSIC" in *.wav) afconvert -f m4af -d aac -b 192000 "$MUSIC" "$WORK/track.m4a"; MUSIC="$WORK/track.m4a";; esac
  "$WORK/mux" "$WORK/silent.mp4" "$MUSIC" 0 1.2 "$OUT" | grep -q ok || { echo "mux failed"; exit 1; }
fi
echo "video: $OUT"
