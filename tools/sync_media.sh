#!/bin/sh
# Copies the Android app's bundled library into the iOS app. iOS cannot play Ogg Vorbis
# through AVAudioPlayer, so audio is transcoded to AAC (.m4a) with afconvert.
set -e
HERE="$(cd "$(dirname "$0")/.." && pwd)"
RES="$HERE/../app/src/main/res"
OUT="$HERE/OmChanter/Media"
mkdir -p "$OUT/Audio" "$OUT/Images"

for f in "$RES"/raw/*.ogg; do
    name="$(basename "$f" .ogg)"
    dst="$OUT/Audio/$name.m4a"
    [ "$dst" -nt "$f" ] && continue
    echo "audio  $name"
    afconvert -f m4af -d aac -s 3 -q 127 "$f" "$dst" || { rm -f "$dst"; exit 1; }
done

for f in "$RES"/drawable-nodpi/*.jpg; do
    cp -p "$f" "$OUT/Images/"
done

cp -p "$HERE/../app/src/main/assets/credits.json" "$OUT/credits.json"
echo "done"
