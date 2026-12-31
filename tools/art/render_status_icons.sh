#!/usr/bin/env bash
# Original, high-contrast 64px UI symbols. ImageMagick, no external assets.
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=assets/dungeon/encounters
mkdir -p "$dir"
convert -size 64x64 xc:none -fill '#d93b32' -stroke '#f3a095' -strokewidth 2 -draw "path 'M 32,6 C 26,18 13,29 13,43 C 13,54 21,60 32,60 C 43,60 51,54 51,43 C 51,29 38,18 32,6 Z'" -fill '#ffe0d8' -stroke none -draw "ellipse 25,39 3,7 0,360" -depth 8 "PNG32:$dir/status_bleeding.png"
convert -size 64x64 xc:none -fill '#a7d866' -stroke '#e5f7b7' -strokewidth 2 -draw "path 'M 23,7 L 41,7 L 41,14 L 38,14 L 38,25 L 52,48 Q 55,56 46,58 L 18,58 Q 9,56 12,48 L 26,25 L 26,14 L 23,14 Z'" -fill '#39551b' -stroke none -draw "circle 25,42 28,42 circle 37,49 41,49" -depth 8 "PNG32:$dir/status_poisoned.png"
convert -size 64x64 xc:none -fill '#d9b24e' -stroke '#fff0a9' -strokewidth 1.5 -draw 'circle 32,32 32,13 circle 13,17 13,10 circle 52,16 52,10 circle 51,48 51,43 circle 14,49 14,42' -fill '#543d1c' -stroke none -draw 'circle 27,27 29,27 circle 38,33 41,33 circle 28,40 31,40' -depth 8 "PNG32:$dir/status_infection.png"
convert -size 64x64 xc:none -fill '#dd985f' -stroke '#ffe1ac' -strokewidth 2 -draw "path 'M 40,8 L 48,8 L 48,20 Q 63,29 55,43 Q 47,57 29,57 Q 10,56 10,41 Q 10,32 22,30 L 28,30 Q 38,29 38,20 Z'" -fill none -stroke '#794417' -strokewidth 3 -draw "path 'M 16,41 Q 32,46 49,39'" -depth 8 "PNG32:$dir/status_hunger.png"
