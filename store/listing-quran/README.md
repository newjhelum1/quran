# Quran: Qibla & Prayer Times, Google Play listing

The Quran app (applicationId `com.bvoir.quran.qibla.prayer.times.indopak.hijri.calendar.namaz`)
on bVoir's Play account. Its screenshots are made like Rafeeq's (`../listing/README.md`), from
the captures in `device/` (1080×2400 on the Pixel, location Lahore):

```sh
# each device/<shot>.png → ready/ (clean status bar) → composed/ (in a phone frame)
python ../listing/tool/cleanbar.py device/<shot>.png ready/<shot>.png
python ../listing/tool/composite.py composed/<out>.png ../listing/frames/<frame>.png ready/<shot>.png
./render.sh          # out/01.png … 08.png (1620×2880) and out/feature-graphic.png (1024×500)
```

The tools need numpy, pillow and opencv-python-headless. Frames: hero = hand-phone/home-light,
prayer and qibla and search = phone-tilt-left, quran and namaz = phone-tilt-right,
mushaf = phone-front, modes = phone-pair with home-dark and reader-dark, fg = phone-tilt-left/home-light.

## Store text

**App name** (30): Quran: Qibla & Prayer Times

**Short description** (80):
Quran with Urdu & English, 16 Line IndoPak, prayer times, Qibla & Hijri calendar

**Full description**:

Quran: Qibla & Prayer Times brings the Holy Qur’an, accurate prayer times and the Qibla together in one calm, free app, in English and Urdu. No ads and no account.

THE HOLY QUR’AN
• All 114 surahs in clear Arabic, with an English or Urdu translation under every ayah
• Listen to renowned reciters, ayah by ayah, and keep listening with the screen off
• The 16 Line IndoPak mushaf, page by page, just as it is printed in Pakistan and India
• Bookmarks, and the Qur’an opens where you stopped reading
• Turn any ayah into a clean picture to save or share

PRAYER TIMES
• Accurate times for your city, worked out on your phone
• The adhan or a gentle reminder for each prayer, set one by one
• Sunrise, the forbidden times, Suhoor and Iftar
• Choose the calculation method your mosque follows

QIBLA
• A live compass that points to the Kaaba and tells you how far to turn

AND MORE
• Hijri calendar with the Islamic dates and the days ahead
• Namaz guide: every position of the prayer, step by step, with Wudu and duas
• The 99 Names of Allah with their meanings
• One search for surahs, ayahs, settings and every screen
• Light and dark themes, in English or Urdu

Your location stays on your phone; a city can also be picked by hand.

Questions or feedback: infoBvoir@gmail.com or support@teamsazen.com
Website: https://quran.bvoir.com

## Policy answers

- Privacy policy: https://quran.bvoir.com/privacy
- Ads: no ads. App access: everything is open, no sign-in.
- Data safety: the same answers as Rafeeq's on Play (Firebase Analytics and Crashlytics; the
  location stays on the device).
- Target audience: 13 and over (not designed for children). Category: Books & Reference or
  Lifestyle; tags Islam, Quran, Prayer times.
