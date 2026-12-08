# Website phone screenshots

Real captures of the current app, framed like the Urdu Audio Quran and 99 Names sites.

1. **Capture** each screen (a Pixel in demo mode for a clean status bar; any size near 1:2.15) into `device/` (Android: `adb exec-out screencap -p > device/<name>.png`).
   Light and dark of a screen are `<name>-light.png` and `<name>-dark.png`; a screen with one capture is just `<name>.png`.
2. **No status bar** (as on the Urdu Audio Quran and 99 Names sites): the icons and the gesture handle are painted away.
   `uv run --with numpy --with pillow --with opencv-python-headless python scripts/cleanbar.py --bare shots/device/<name>.png shots/ready/<name>.png`
3. **Phone frame:**
   `uv run --with numpy --with opencv-python-headless python scripts/frame.py shots/framed/<name>.png scripts/frames/phone-front.png shots/ready/<name>.png`
4. **Web images:** `npm run images` → `public/img/phones/`.
