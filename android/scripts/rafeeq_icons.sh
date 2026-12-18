#!/bin/zsh
# Renders Rafeeq's launcher icon, the Star Tile (store/icons/rafeeq-star.html, the iOS app's icon),
# with Chrome and writes every size the Android app needs (android/app/src/main/res): the launcher
# icon and its adaptive layers at every density, the logo in Onboarding and dialogs, and the Play
# Store's 512px icon (store/listing/out/play-icon.png). Run again after changing rafeeq-star.html.
set -euo pipefail
root=${0:A:h:h:h}
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for mode in day night fg bg mono; do
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --default-background-color=00000000 \
    --allow-file-access-from-files --virtual-time-budget=3000 --window-size=1024,1024 --screenshot="$tmp/$mode.png" "file://$root/store/icons/rafeeq-star.html#$mode" 2>/dev/null
done

res=$root/android/app/src/main/res
# The launcher icon at every density: legacy (before Android 8, 48dp) and the adaptive layers (108dp).
for d in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  dir=$res/mipmap-${d%%:*}; k=${d#*:}
  mkdir -p $dir
  magick $tmp/day.png -resize $((48 * k))x$((48 * k)) $dir/ic_launcher.png
  magick $tmp/fg.png -resize $((108 * k))x$((108 * k)) $dir/ic_launcher_foreground.png
  magick $tmp/bg.png -resize $((108 * k))x$((108 * k)) $dir/ic_launcher_background.png
  magick $tmp/mono.png -resize $((108 * k))x$((108 * k)) $dir/ic_launcher_monochrome.png
done
# The logo in Onboarding and dialogs: the light icon on light screens, the dark one on dark.
for name in logo_light logo_ramadan_light; do magick $tmp/day.png -resize 256x256 -quality 90 $res/drawable-nodpi/$name.webp; done
for name in logo logo_ramadan; do magick $tmp/night.png -resize 256x256 -quality 90 $res/drawable-nodpi/$name.webp; done
# Google Play's icon: 512px, opaque.
mkdir -p $root/store/listing/out
magick $tmp/day.png -background '#16766F' -alpha remove -alpha off -resize 512x512 $root/store/listing/out/play-icon.png
echo "Icons written."
