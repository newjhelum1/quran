#!/bin/zsh
# Renders the Quran app's icon (store/icons/quran.html) with Chrome and writes
# every size both apps need: the Android launcher, logo and notification icons
# (android/app/src/quran/res) and the iOS app icon (ios/Brands/Quran).
# Run again after changing quran.html or a part.
set -euo pipefail
root=${0:A:h:h:h}
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for mode in full fg bg mono day night; do
  hash=""
  [[ $mode != full ]] && hash="#$mode"
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --default-background-color=00000000 \
    --allow-file-access-from-files --virtual-time-budget=3000 --window-size=1024,1024 --screenshot="$tmp/$mode.png" "file://$root/store/icons/quran.html$hash" 2>/dev/null
done

res=$root/android/app/src/quran/res
mkdir -p $res/mipmap-xxxhdpi $res/drawable-nodpi
# The launcher icon: legacy (before Android 8) and the adaptive layers, as Rafeeq's (xxxhdpi only).
magick $tmp/full.png -resize 192x192 $res/mipmap-xxxhdpi/ic_launcher.png
magick $tmp/fg.png -resize 432x432 $res/mipmap-xxxhdpi/ic_launcher_foreground.png
magick $tmp/bg.png -resize 432x432 $res/mipmap-xxxhdpi/ic_launcher_background.png
magick $tmp/mono.png -resize 432x432 $res/mipmap-xxxhdpi/ic_launcher_monochrome.png
# The logo in Onboarding and dialogs: one picture for light, dark and Ramadan.
for name in logo logo_light logo_ramadan logo_ramadan_light; do
  magick $tmp/full.png -resize 256x256 -quality 90 $res/drawable-nodpi/$name.webp
done
# The notification's small icon: the white silhouette, trimmed to fill it.
for d in mdpi:24 hdpi:36 xhdpi:48 xxhdpi:72 xxxhdpi:96; do
  size=${d#*:}
  mkdir -p $res/drawable-${d%%:*}
  magick $tmp/mono.png -trim +repage -resize $((size * 92 / 100))x$((size * 92 / 100)) \
    -background none -gravity center -extent ${size}x${size} $res/drawable-${d%%:*}/ic_stat_rafeeq.png
done

# iOS: the 1024px icon for the phone's light and dark mode, as Rafeeq's, opaque as the App Store requires.
ios=$root/ios/Brands/Quran/Assets.xcassets/AppIconQuran.appiconset
mkdir -p $ios
magick $tmp/day.png -background '#2D5BD0' -alpha remove -alpha off $ios/AppIcon.png
magick $tmp/night.png -background '#081A55' -alpha remove -alpha off $ios/AppIconDark.png
# The iOS logo in Onboarding and dialogs, as Android's.
for name in QuranLogo QuranLogoLight; do
  magick $tmp/full.png -resize 256x256 $root/ios/Brands/Quran/Assets.xcassets/$name.imageset/$name.png
done
echo "Icons written."
