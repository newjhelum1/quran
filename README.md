<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/readme/calligraphy-dark.svg">
    <img src=".github/readme/calligraphy-light.svg" alt="Rafeeq" width="220">
  </picture>

  <h3>Your Islamic Companion</h3>

  <p>
    <strong>Rafeeq</strong> is a free, open-source Islamic companion app that supports
    Muslims in their daily spiritual practice. No ads, in English and Urdu.
  </p>
  <p>
    <a href="https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp">
      <img src=".github/readme/google-play.svg" alt="Get Rafeeq on Google Play" width="220" height="72">
    </a>
  </p>
  <p>
    <a href="https://rafeeq.teamsazen.com">rafeeq.teamsazen.com</a>
  </p>
</div>

---

## Features

- **Quran** – Read every surah with English or Urdu translation, search, bookmark and share ayahs
- **16 Line IndoPak Quran** – The mushaf as printed in Pakistan and India; tap any ayah to hear it, highlighted as it plays
- **Recitations** – A choice of reciters, a mini-player, and playback that keeps going with the screen off
- **Prayer Times** – Location-based times with adhan notifications, forbidden times, Suhoor and Iftar
- **Qibla** – A live compass pointing towards the Kaaba, with gentle haptics
- **Hijri & Ramadan Calendars** – With adjustable Hijri date correction
- **Namaz & Wudu Guide** – Every step of salah with its meaning, plus daily duas
- **Asma ul Husna** – The 99 Names of Allah with meanings
- **Ayah Picture Maker** – Turn an ayah into a picture to save or send
- **English & Urdu** – Full localization with Urdu in Nastaleeq, plus light and dark themes

---

## Screenshots

From our [Google Play listing](https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp). Select any screenshot to view it full size.

<p align="center">
  <a href=".github/readme/screenshots/01-home.jpg"><img src=".github/readme/screenshots/01-home.jpg" alt="Home screen with the next prayer" width="180"></a>
  <a href=".github/readme/screenshots/02-quran.jpg"><img src=".github/readme/screenshots/02-quran.jpg" alt="Quran reader with translation and recitation" width="180"></a>
  <a href=".github/readme/screenshots/03-prayer.jpg"><img src=".github/readme/screenshots/03-prayer.jpg" alt="Prayer times and reminders" width="180"></a>
  <a href=".github/readme/screenshots/04-mushaf.jpg"><img src=".github/readme/screenshots/04-mushaf.jpg" alt="16 Line IndoPak Quran" width="180"></a>
</p>

<details>
  <summary>More screenshots</summary>

<p align="center">
  <a href=".github/readme/screenshots/05-qibla.jpg"><img src=".github/readme/screenshots/05-qibla.jpg" alt="Qibla compass" width="180"></a>
  <a href=".github/readme/screenshots/06-ayah.jpg"><img src=".github/readme/screenshots/06-ayah.jpg" alt="Ayah picture maker" width="180"></a>
  <a href=".github/readme/screenshots/07-namaz.jpg"><img src=".github/readme/screenshots/07-namaz.jpg" alt="Step-by-step Namaz and Wudu guide" width="180"></a>
  <a href=".github/readme/screenshots/08-theme.jpg"><img src=".github/readme/screenshots/08-theme.jpg" alt="Dark theme" width="180"></a>
</p>

</details>

---

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for recorded Android build notes, and [`native/release-notes/`](native/release-notes) for the Play Store notes of each 2.x release.

---

## Tech Stack

Rafeeq 2.0 and later is a native Android app in [`native/`](native). The original Flutter app (1.x) is no longer in the tree; it is in the git history up to commit `fb1b0b1`.

**Android app (`native/`, on Google Play)**

- **Language & UI:** Kotlin, Jetpack Compose (no Material; the app draws its own controls)
- **Audio:** Media3 ExoPlayer and MediaSession, for recitation in the background and on the lock screen
- **Location:** Google Play services location
- **Monitoring:** Firebase Analytics and Crashlytics (release builds only)
- **Updates:** Google Play in-app updates

The Quran text, fonts and legal pages are in [`native/app/src/main/assets/`](native/app/src/main/assets), shared by the app and the website.

---

## Getting Started

### Fonts

The 16 Line Quran is drawn with QuranWBW's IndoPak font, AlQuran Neo v5.x. Rafeeq has their written permission to use it, but not to share it, so it is not in this repository. Any font at its path lets the app build; the Quran text only shows correctly with the real one, which you can request from QuranWBW (quranwbw@gmail.com) for your own project:

```bash
cp native/app/src/main/assets/fonts/NotoNastaliqUrdu.ttf native/app/src/main/assets/fonts/AlQuranNeo5x3-Arabic.ttf
```

### Android app (native)

Firebase is used only for Analytics and Crashlytics, and only in release builds, so debug builds run without any config. For a release build, create your own Firebase project, register `com.satechdev.rafeeqapp` and place its `google-services.json` at `native/app/src/release/google-services.json` (not committed).

```bash
cd native
./gradlew installDebug   # build and install on a connected device
./gradlew test           # unit tests
```

Signed Play builds come from GitHub Actions: raising `versionCode` in `native/app/build.gradle.kts` on `main` (or running **Android release build** by hand) builds the AAB, APK and R8 mapping, saved to Google Play as a production draft (notes from `native/release-notes/<version>-whats-new.md`). The artifact is deleted once Play has the build, and kept if the upload fails. Rolling the draft out is done by hand in Play Console.

---

## Website

The landing page at [rafeeq.teamsazen.com](https://rafeeq.teamsazen.com) lives in [`website/`](website). It is a static [Astro](https://astro.build) site hosted on Cloudflare Pages, and every push to `main` that changes `website/` deploys it through GitHub Actions.

```bash
cd website
npm install
npm run dev      # local preview at http://localhost:4321
npm run images   # rebuild the page's screenshots from website/screens/
```

---

## License & Branding

The source code is licensed under [MIT](LICENSE): use, modify, and share all or part of it, including commercially, while keeping the required copyright and license notices.

The **Rafeeq name, logos, app icons, and branded artwork are not licensed for reuse as your own app branding**. Published forks should use their own identity unless permission is granted. See the [branding policy](BRANDING.md); third-party content retains its own terms.

Rafeeq is fully free. To improve the official app under the Rafeeq name, contributions here are always welcome.

---

## Contributing

Contributions are welcome. Open an issue to discuss bigger changes first, then send a pull request from a feature branch. The maintainers review every pull request before it is merged.

---

<div align="center">
  <p>Made with ❤️ for the Ummah</p>
  <p>Powered by <a href="https://github.com/teamsazen"><ins>Sazen</ins></a></p>
</div>
