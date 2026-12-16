#!/bin/zsh
# Renders Rafeeq's iOS icon (store/icons/rafeeq-star.html) with Chrome: the 1024px app icon for
# the phone's light and dark mode, and the logo shown in onboarding and dialogs.
set -euo pipefail
root=${0:A:h:h:h}
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for mode in day night; do
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --default-background-color=00000000 \
    --allow-file-access-from-files --virtual-time-budget=3000 --window-size=1024,1024 --screenshot="$tmp/$mode.png" "file://$root/store/icons/rafeeq-star.html#$mode" 2>/dev/null
done
assets=$root/ios/Rafeeq/Assets.xcassets
magick $tmp/day.png -background '#16766F' -alpha remove -alpha off $assets/AppIcon.appiconset/AppIcon.png
magick $tmp/night.png -background '#0B4A47' -alpha remove -alpha off $assets/AppIcon.appiconset/AppIconDark.png
magick $tmp/day.png -resize 256x256 $assets/RafeeqLogoLight.imageset/RafeeqLogoLight.png
magick $tmp/night.png -resize 256x256 $assets/RafeeqLogo.imageset/RafeeqLogo.png
echo "Icons written."
