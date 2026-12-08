#!/usr/bin/env python3
"""Makes the iOS app's English and Urdu strings from the Android app's, by the same keys.

Run from the repository root after changing android/app/src/main/res/values*/: python3 ios/scripts/strings.py
"""
import re
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "android/app/src/main/res"
OUT = ROOT / "ios/Rafeeq/Strings"


def text(node):
    # Android escapes: \' \" \n \t \@ \?; inner markup is kept as plain text.
    raw = "".join(node.itertext())
    raw = re.sub(r"\\(['\"@?])", r"\1", raw)
    return raw


def swift_format(s):
    # %1$s → %1$@, %s → %@ (Foundation's object format).
    return re.sub(r"%(\d+\$)?s", lambda m: "%" + (m.group(1) or "") + "@", s)


def escape(s):
    s = s.replace("\\n", "\n").replace("\\t", "\t")
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


# Strings only the iOS app has, added over the Android ones.
IOS_ONLY = {
    "en": {"onboardingTagline": "Quran, Qiblah & Accurate Prayer Times",
           "reportMistakeSubtitle": "Something wrong in the Quran, a translation or the times? Email us",
           "sleepEndOfSurah": "End of this surah",
           "sleepEndOfJuz": "End of this juz",
           "sleepTimerOff": "Turn off",
           "sleepStopsIn": "Stops in %@",
           "sleepStopsAtEnd": "Stops at the end",
           "reciterTapToChange": "Tap to change the reciter",
           "ayahOf": "Ayah %@ of %@"},
    "ur": {"onboardingTagline": "قرآن، قبلہ اور نماز کے درست اوقات",
           "reportMistakeSubtitle": "قرآن، ترجمے یا اوقات میں کوئی غلطی؟ ہمیں ای میل کریں",
           "sleepEndOfSurah": "اس سورت کے آخر پر",
           "sleepEndOfJuz": "اس پارے کے آخر پر",
           "sleepTimerOff": "بند کریں",
           "sleepStopsIn": "%@ میں رک جائے گی",
           "sleepStopsAtEnd": "آخر پر رک جائے گی",
           "reciterTapToChange": "قاری بدلنے کے لیے ٹیپ کریں",
           "ayahOf": "آیت %@ از %@"},
}

for folder, lang in (("values", "en"), ("values-ur", "ur")):
    strings = {}
    for name in ("strings.xml", "native_strings.xml"):
        root = ET.parse(RES / folder / name).getroot()
        for node in root.iter("string"):
            strings[node.get("name")] = swift_format(text(node))
        # Plurals become one key per quantity: name_one, name_other.
        for node in root.iter("plurals"):
            for item in node.iter("item"):
                strings[f"{node.get('name')}_{item.get('quantity')}"] = swift_format(text(item))
    strings.update(IOS_ONLY[lang])
    target = OUT / f"{lang}.lproj"
    target.mkdir(parents=True, exist_ok=True)
    lines = ["/* Made by ios/scripts/strings.py from the Android app's strings; do not edit by hand. */", ""]
    lines += [f'"{k}" = "{escape(v)}";' for k, v in sorted(strings.items())]
    (target / "Localizable.strings").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(lang, len(strings))
