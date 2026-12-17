# Rafeeq iOS: App Store privacy and permissions

What to answer in App Store Connect for Rafeeq (iPhone, iPad, Mac and Apple Watch, one app record).
It must match the app's privacy manifest, `ios/Rafeeq/PrivacyInfo.xcprivacy`.

## App Privacy ("Data Used to Track You" / "Data Not Linked to You")

Tracking: **No.** The app has no ads and no tracking SDKs, and it does not use the advertising identifier.

Data collected, all **not linked** to the user and **not used for tracking**:

| Category | Data type | Purpose | Source |
| --- | --- | --- | --- |
| Usage Data | Product Interaction | Analytics | Firebase Analytics (Release builds) |
| Identifiers | Device ID | Analytics | Firebase Analytics app instance ID |
| Location | Coarse Location | Analytics | Firebase Analytics, from the IP address |
| Diagnostics | Crash Data | App Functionality | Firebase Crashlytics |
| Diagnostics | Other Diagnostic Data | App Functionality | Firebase Crashlytics |

Not collected: the precise location. The app reads it to work out prayer times and the Qibla, and the
location never leaves the device. Apple's geocoder turns it into a city name, which counts as Apple's
service, not data the app collects. The country and city lists are downloaded without anything about
the user.

Feedback is sent by the user's own mail app, so the app collects nothing from it.

## Permissions the app asks for

Every prompt explains itself in English and Urdu (`InfoPlist.strings`, made by `ios/scripts/strings.py`).

| Permission | Why | Where |
| --- | --- | --- |
| Location (When In Use) | Prayer times and the Qibla where the user is | iPhone, iPad, Mac, Watch |
| Notifications (time sensitive) | Azan and prayer reminders | iPhone, iPad, Mac |
| Photos (add only) | The share sheet's **Save Image** for ayah and name pictures | iPhone, iPad, Mac |

Background modes: **audio** (the Quran keeps playing with the screen off) and **fetch** (it tops up the
prayer reminders). App Review may ask for both: a recitation playing on the lock screen, and the
reminders keeping up across days.

The Mac app is sandboxed with outgoing network and location only (`ios/Rafeeq/RafeeqMac.entitlements`).

## Export compliance

`ITSAppUsesNonExemptEncryption` is `NO`: the app only uses HTTPS through the system.

## Platforms on the first upload

- **iPhone and iPad:** one build (TARGETED_DEVICE_FAMILY 1,2). The iPad gets the sidebar layout and turns every way.
- **Apple Watch:** inside the iPhone build (`Watch/RafeeqWatch.app`). Watch screenshots are needed in the listing.
- **Mac:** Mac Catalyst, same bundle ID, so one App Store app across all of them. In Xcode, archive with
  the destination **My Mac (Mac Catalyst)** and upload that build too. In App Store Connect, add the macOS
  platform to the app record and give it Mac screenshots.
