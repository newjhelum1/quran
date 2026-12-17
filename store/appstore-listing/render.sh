#!/bin/sh
# Renders iphone.html (iPhone) and index.html (the rest) into out/: the App Store screenshots for iPhone (6.9", 1320x2868),
# iPad (13", 2752x2064), Mac (2880x1800), the Watch's own captures, a 2400x1260 banner and
# the 3840x1646 product page header (header.html) and the 3840x2560 search results asset (search.html).
# Needs Google Chrome.
set -e
cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
mkdir -p out/iphone out/ipad out/mac out/watch
shoot() { # id width height file [page]
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
    --run-all-compositor-stages-before-draw --virtual-time-budget=5000 \
    --force-device-scale-factor=1 --window-size="$2,$3" \
    --screenshot="$PWD/out/$4" "file://$PWD/${5:-index.html}#$1" >/dev/null 2>&1
}
for i in ${ONLY:-1 2 3 4 5 6 7 8 9}; do shoot "p$i" 1320 2868 "iphone/0$i.png" iphone.html; done
[ -n "$ONLY" ] && exit 0
for i in 1 2 3 4 5 6; do shoot "t$i" 2752 2064 "ipad/0$i.png"; done
for i in 1 2 3 4 5 6; do shoot "m$i" 2880 1800 "mac/0$i.png"; done
shoot banner 2400 1260 banner.png
# The product page header: five phones in a row, 3840x1646.
shoot header 3840 1646 header.png header.html
# The search results asset: the same phones under the headline, 3840x2560.
shoot search 3840 2560 search.png search.html
# The Watch shots are the watch's own screen, as Apple asks: no frame, no words.
cp assets/watch/next.png out/watch/01.png
cp assets/watch/today.png out/watch/02.png
cp assets/watch/qibla.png out/watch/03.png
ls -R out
