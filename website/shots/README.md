# Website phone screenshots

Real captures of the current app, framed like the Urdu Audio Quran and 99 Names sites.

1. **Capture** each screen at 1080×2400 into `device/` (Android: `adb exec-out screencap -p > device/<name>.png`).
   Light and dark of a screen are `<name>-light.png` and `<name>-dark.png`; a screen with one capture is just `<name>.png`.
2. **Clean status bar** (09:41, wifi, full signal, battery 100):
   `uv run --with numpy --with pillow --with opencv-python-headless python scripts/cleanbar.py shots/device/<name>.png shots/ready/<name>.png`
3. **Phone frame:**
   `uv run --with numpy --with opencv-python-headless python scripts/frame.py shots/framed/<name>.png scripts/frames/phone-front.png shots/ready/<name>.png`
4. **Web images:** `npm run images` → `public/img/phones/`.
