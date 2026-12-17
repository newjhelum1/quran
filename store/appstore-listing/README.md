# App Store listing

The App Store screenshots and a banner for Rafeeq, made from the real app. Every screen in
`assets/` is a capture of Rafeeq itself; the frames, headlines and backgrounds are drawn in
`iphone.html` (iPhone) and `index.html` (iPad, Mac, banner) around them. A part of a screen
shown larger (the Ramadan countdown on the first iPad shot) is the capture's own pixels, never
redrawn.

The iPhone shots follow the Play listing: one big headline that says what the user gets, and
the real capture in a photographed phone from `../listing/frames/`.

| Folder in `../appstore/` | Size | Shots |
|---|---|---|
| `iphone/` | 1320×2868 (6.9") | 9 |
| `ipad/` | 2752×2064 (13", landscape) | 6 |
| `mac/` | 2880×1800 | 6 |
| `watch/` | 416×496 (Series 10/11, 46mm) | 3, the watch's own screen, no frame or words |
| `banner.png` | 2400×1260 | iPhone, Mac and Watch together, for the website and press |

1. **iPhone** (`assets/iphone/`): taken on the real iPhone by a UI test that launches the
   Debug app with `ShotLaunch` arguments (`ios/Rafeeq/App/ShotLaunch.swift`: `-shotLahore`,
   `-shotTheme`, `-shotLang`, `-shotTab`, `-shotRoute`, `-shotPage`) and keeps
   `XCUIScreen.main.screenshot()`. The status bar is the iPhone's own, as captured. Look at each
   one for a notification banner and take it again if one came in (Do Not Disturb helps).
2. **iPad** (`assets/ipad/`): the Debug app built for the Mac in its iPad mode
   (`TARGETED_DEVICE_FAMILY=1,2`), its window set to 1376×1032 iPad points and drawn at 2×
   by the Debug `DevDriver` (`snap <name> 2`), with the iPad status bar drawn in the empty
   strip at the top.
3. **Mac** (`assets/mac/`): the Debug Mac app at 1440×900, drawn at 2× (`snap`), with the
   window's own title bar and toolbar (`snapw`) laid over it. `front` brings the window
   forward first so its buttons and the sidebar show their colours.
4. **Watch** (`assets/watch/`): the watchOS Simulator, the Debug watch app launched with
   `-locate -page <n>`.
5. **iPhone frames**: `../listing/tool/composite.py` warps each capture, as it is (no notch
   drawn on), into a frame's screen and writes `composed/` (needs `numpy opencv-python-headless
   pillow`). The first shot uses `hand-phone.png`, the rest `phone-front.png`, e.g.
   `python ../listing/tool/composite.py composed/qibla.png ../listing/frames/phone-front.png assets/iphone/qibla.png`.
   The headlines are SF Pro Rounded.
   The first shot has the app's icon beside its headline, with a faint shadow, and rows of features from the onboarding's
   (`OnboardingMarquee`), their icons the same SF Symbols drawn to `assets/symbols/`.
6. **Render**: `./render.sh` → `out/`, then copy `out/` to `../appstore/`.

Needs Google Chrome and ImageMagick. The fonts are the Mac's own (SF Pro) and Noto Nastaliq
Urdu from `../listing/fonts/`.
