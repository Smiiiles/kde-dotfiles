#!/bin/bash
DIR=/tmp/brightness-osd
mkdir -p "$DIR"
STAMP="$DIR/stamp"
NOW=$(date +%s%N)
echo "$NOW" > "$STAMP"

OUT=$(brightnessctl -n1 -m set "$1")
PERCENT=$(echo "$OUT" | cut -d, -f4 | tr -d '%')

(
  sleep 0.12
  LATEST=$(cat "$STAMP" 2>/dev/null)
  if [ "$LATEST" = "$NOW" ]; then
    qdbus org.kde.plasmashell /org/kde/osdService org.kde.osdService.brightnessChanged "$PERCENT"
  fi
) &
