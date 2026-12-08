# Play Store listing

Eight 1620×2880 screenshots and the 1024×500 feature graphic, made the same way as the
99 Names listing: real-phone screenshots inside a photo phone frame. Only the first shot
has a hand; no other people. The app screens are in light mode; the last shot pairs a
dark one with a light Urdu one.

1. **Capture** on the Pixel 4 XL, set to the 99 Names phone's size so the shots fit the
   frames: `adb shell wm size 1080x2400 && adb shell wm density 480`. Install with
   `cd android && ./gradlew :app:installDebug`, open each screen and
   `adb exec-out screencap -p > device/<name>.png`. Afterwards:
   `adb shell wm size reset && adb shell wm density reset`.
   Use a big city for the location (Lahore), not your own.
2. **Clean the status bar** (09:41, wifi, signal, battery 100; the app moves 28 px down
   under a band of its own colour, captures stay untouched in `device/`):
   `python3 tool/cleanbar.py device/<name>.png ready/<name>.png`
3. **Put it in a frame**: `python3 tool/composite.py composed/<out>.png frames/<frame>.png ready/<shot>.png [ready/<back-shot>.png]`
   Frames: `hand-phone` (first shot), `phone-tilt-left`, `phone-tilt-right`, `phone-front`, `phone-pair` (two screens: front first).

   | Shot | Frame | Capture |
   |---|---|---|
   | hero | hand-phone | home-light |
   | prayer | phone-tilt-left | prayer-light |
   | quran | phone-tilt-right | quran-light |
   | mushaf | phone-front | mushaf-light |
   | qibla | phone-tilt-left | qibla-light |
   | namaz | phone-tilt-right | namaz-light |
   | search | phone-tilt-left | search-light |
   | modes | phone-pair | home-dark + home-urdu-light |
   | fg | phone-tilt-left | home-light |
4. **Render**: `./render.sh` → `out/`, then copy to `../playstore/` (`feature-graphic.png` → `feature_graphic.png`)
   and run `./readme-images.sh` for the README copies in `.github/readme/`.

The Python tools need `numpy opencv-python-headless pillow`; the rest needs Google Chrome
and ImageMagick.
