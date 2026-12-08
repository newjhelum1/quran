# Contributing to Rafeeq

Thank you for wanting to help. Rafeeq is a free app for prayer times and the
Quran, so every change is checked carefully. Please read this page before you
open an issue or a pull request.

## Contribute when you have something that makes the app better

Please contribute when you bring something real, for example:

- **A correction to the content**: a prayer step, a dua, a translation or a
  meaning, **with a reliable source**: a book, a hadith collection or a
  published translation, with the page or reference
- **A bug you found and fixed**: wrong prayer times, a crash or a broken
  screen, on a phone you can name
- **Accessibility**: screen readers, large text, contrast
- **A clear improvement to how the app feels or works**, which you can show
  before and after

Please do **not** send:

- Changes only for the sake of change: renaming, reformatting or rewriting code
  that already works
- Content without a source, or machine-translated text
- New libraries or SDKs, ads, trackers or anything that needs an account
- Changes to the name, logo, icon or branding (see [BRANDING.md](BRANDING.md))

Not sure? [Open an issue](https://github.com/teamsazen/Rafeeq/issues) first
and ask. That saves your time and ours.

## Building the app

The Android app is in [`android/`](android) (Kotlin, Jetpack Compose). The
iOS app is in [`ios/`](ios) (Swift, SwiftUI) and is being ported from it; it
uses the Quran text, fonts and sounds in the Android app's assets.

The 16 Line Quran is drawn with QuranWBW's IndoPak font, AlQuran Neo v5.x.
Rafeeq has their written permission to use it, but not to share it, so it is
not in this repository. Any font at its path lets the app build; the Quran text
only shows correctly with the real one, which you can request from QuranWBW
(quranwbw@gmail.com) for your own project:

```bash
cp android/app/src/main/assets/fonts/NotoNastaliqUrdu.ttf android/app/src/main/assets/fonts/AlQuranNeo5x3-Arabic.ttf
cd android
./gradlew installDebug        # build and install on a connected phone
./gradlew testDebugUnitTest   # unit tests
```

For iOS, open `ios/Rafeeq.xcodeproj` in Xcode (the font above is needed there
too). The project is made from `ios/project.yml`: after adding or removing files,
run `xcodegen` in `ios/` ([XcodeGen](https://github.com/yonaskolb/XcodeGen)).
The app's logic (prayer times, Hijri, the Quran text, search, settings) is the
Swift package `ios/RafeeqCore`; its tests run on the Mac:
`cd ios/RafeeqCore && swift test`.

Debug builds need no Firebase config. The landing page
([rafeeq.teamsazen.com](https://rafeeq.teamsazen.com)) is in
[`website/`](website): `npm install && npm run dev`.

## Rules for a pull request

1. **It must not bring new problems.** No crashes, no broken screens, no lost
   bookmarks or settings, no new warnings. A pull request that fixes one thing
   and breaks another is not accepted.
2. **It must be tested by you**, on a real phone or an emulator, before you send it:
   - `cd android && ./gradlew testDebugUnitTest :app:assembleDebug` passes
   - you used the change in the app yourself
   - every screen you touched looks right in **both light and dark**, and in
     **English and Urdu**
3. **Keep these as they are:**
   - the Quran text and its order
   - the way settings and bookmarks are saved, so updates keep each user's data
   - colours from the app's palette and the app's own fonts
4. **Added a feature or a setting?** Add it to the app-wide search too.
5. **One change per pull request**, small and focused.

## What to write in your pull request

A pull request without these details will not be reviewed. The pull request
form asks for them:

- **What** you changed, in a few lines
- **Why**: the problem it solves or what it improves
- **Source** for any content change (book, hadith number, translation, page)
- **How you tested it**: phone or emulator, Android version, light and dark,
  English and Urdu
- **Screenshots** (before and after) for anything you can see
- **Issue** it fixes, if there is one

## Reporting a problem

Open an [issue](https://github.com/teamsazen/Rafeeq/issues) with what
happened, what you expected, the steps to make it happen again, your phone and
Android version, your city if prayer times are wrong, and a screenshot if you
can.

Thank you, and may Allah reward you for helping others.
