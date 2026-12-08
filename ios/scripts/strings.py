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
           "timeUntilPrayer": "Time until %@",
           "advancedOptions": "Advanced Options",
           "advancedOptionsSubtitle": "Calculation method, juristic method and high latitude rule",
           "website": "Website",
           "websiteSubtitle": "Our official website",
           "feedbackRowSubtitle": "Report a mistake or request a feature",
           "feedbackAbout": "What is it about?",
           "feedbackMessage": "Your message",
           "feedbackPlaceholder": "Tell us what you found, or what you would like to see in Rafeeq",
           "feedbackDevice": "Device details",
           "feedbackDeviceNote": "Sent with your message, so we can look into it",
           "feedbackAppVersion": "App version",
           "feedbackSystem": "iOS version",
           "feedbackDeviceModel": "Device",
           "feedbackSend": "Send",
           "feedbackSendWith": "Send with",
           "feedbackSendWithSubtitle": "Your email opens ready to send to %@",
           "feedbackNoMailApp": "No mail app found. Write to us at %@",
           "feedbackThanks": "Thank you, your message has been sent",
           "feedbackTypeAyah": "Mistake in an ayah",
           "feedbackTypeTranslation": "Mistake in a translation",
           "feedbackTypePrayer": "Wrong prayer time",
           "feedbackTypeQibla": "Qibla direction",
           "feedbackTypeBug": "Something is not working",
           "feedbackTypeFeature": "Feature request",
           "feedbackTypeOther": "Something else",
           "rateThisAppSubtitleAppStore": "Love the app? Let us know on the App Store",
           "rabiulAwwal12": "12 Rabi ul Awwal",
           "shabeBarat": "Shab-e-Barat",
           "calendarUpcoming": "Upcoming",
           "islamicNewYear": "Islamic New Year",
           "ashura": "Ashura",
           "ramadanBegins": "Ramadan begins",
           "calendarTomorrow": "Tomorrow",
           "calendarInDays": "In %@ days",
           "countdownTipTitle": "Big countdown or a slim bar?",
           "countdownTipBody": "Home can show the Ramadan and Eid countdown big, or as a slim bar under the title. Pick one. You can change it, and the rest of Home, in Customize Home.",
           "countdownTipBig": "Big",
           "countdownTipSlim": "Slim bar",
           "customizeHome": "Customize Home",
           "customizeHomeSubtitle": "Choose what Home shows",
           "homeLayoutCountdown": "Ramadan & Eid countdown",
           "homeBigCountdown": "Big countdown",
           "homeBigCountdownSubtitle": "At the top of Home. Off: a slim bar under the title instead",
           "homeLayoutCards": "Cards",
           "homePrayerCard": "Prayer card",
           "homePrayerCardSubtitle": "Time until the next prayer, with today's five prayers",
           "homeTodaySubtitle": "Suhoor, Iftar and Tahajjud",
           "homeForbiddenSubtitle": "Sunrise, noon and sunset",
           "homeShareSubtitle": "A card to share Rafeeq with others",
           "homeExploreMin": "Keep at least 3 in Explore",
           "versionEarlier": "Earlier versions",
           "openInStore": "Open in the App Store",
           "sleepStopsIn": "Stops in %@",
           "sleepStopsAtEnd": "Stops at the end",
           "ayahOf": "Ayah %@ of %@"},
    "ur": {"onboardingTagline": "قرآن، قبلہ اور نماز کے درست اوقات",
           "reportMistakeSubtitle": "قرآن، ترجمے یا اوقات میں کوئی غلطی؟ ہمیں ای میل کریں",
           "sleepEndOfSurah": "اس سورت کے آخر پر",
           "sleepEndOfJuz": "اس پارے کے آخر پر",
           "sleepTimerOff": "بند کریں",
           "timeUntilPrayer": "%@ تک باقی وقت",
           "advancedOptions": "ایڈوانس آپشنز",
           "advancedOptionsSubtitle": "حساب کا طریقہ، فقہی طریقہ اور اعلی عرض البلد کا قاعدہ",
           "website": "ویب سائٹ",
           "websiteSubtitle": "ہماری آفیشل ویب سائٹ",
           "feedbackRowSubtitle": "غلطی کی نشاندہی کریں یا کوئی فیچر تجویز کریں",
           "feedbackAbout": "یہ کس بارے میں ہے؟",
           "feedbackMessage": "آپ کا پیغام",
           "feedbackPlaceholder": "بتائیں آپ کو کیا غلطی ملی، یا آپ رفیق میں کیا دیکھنا چاہتے ہیں",
           "feedbackDevice": "ڈیوائس کی تفصیل",
           "feedbackDeviceNote": "یہ تفصیل آپ کے پیغام کے ساتھ جائے گی تاکہ ہم بہتر جانچ سکیں",
           "feedbackAppVersion": "ایپ ورژن",
           "feedbackSystem": "iOS ورژن",
           "feedbackDeviceModel": "ڈیوائس",
           "feedbackSend": "بھیجیں",
           "feedbackSendWith": "کس سے بھیجیں",
           "feedbackSendWithSubtitle": "آپ کی ای میل %@ کے لیے تیار کھلے گی",
           "feedbackNoMailApp": "کوئی میل ایپ نہیں ملی۔ ہمیں %@ پر لکھیں",
           "feedbackThanks": "شکریہ، آپ کا پیغام بھیج دیا گیا",
           "feedbackTypeAyah": "آیت میں غلطی",
           "feedbackTypeTranslation": "ترجمے میں غلطی",
           "feedbackTypePrayer": "نماز کا غلط وقت",
           "feedbackTypeQibla": "قبلہ کی سمت",
           "feedbackTypeBug": "کچھ ٹھیک کام نہیں کر رہا",
           "feedbackTypeFeature": "فیچر کی درخواست",
           "feedbackTypeOther": "کچھ اور",
           "rateThisAppSubtitleAppStore": "ایپ پسند آئی؟ ایپ اسٹور پر ہمیں بتائیں",
           "rabiulAwwal12": "12 ربیع الاول",
           "shabeBarat": "شبِ برات",
           "calendarUpcoming": "آنے والے دن",
           "islamicNewYear": "اسلامی نیا سال",
           "ashura": "عاشورہ",
           "ramadanBegins": "آغازِ رمضان",
           "calendarTomorrow": "کل",
           "calendarInDays": "%@ دن میں",
           "countdownTipTitle": "بڑی الٹی گنتی یا پتلی پٹی؟",
           "countdownTipBody": "ہوم پر رمضان اور عید کی الٹی گنتی بڑی دکھ سکتی ہے، یا عنوان کے نیچے پتلی پٹی بن کر۔ ایک چن لیں۔ اسے اور ہوم کی باقی چیزیں \"ہوم اپنی مرضی کا\" میں بدل سکتے ہیں۔",
           "countdownTipBig": "بڑی",
           "countdownTipSlim": "پتلی پٹی",
           "customizeHome": "ہوم اپنی مرضی کا",
           "customizeHomeSubtitle": "ہوم پر کیا دکھے، خود چنیں",
           "homeLayoutCountdown": "رمضان اور عید کی الٹی گنتی",
           "homeBigCountdown": "بڑی الٹی گنتی",
           "homeBigCountdownSubtitle": "ہوم کے اوپر۔ بند ہو تو عنوان کے نیچے پتلی پٹی",
           "homeLayoutCards": "کارڈز",
           "homePrayerCard": "نماز کارڈ",
           "homePrayerCardSubtitle": "اگلی نماز تک وقت، آج کی پانچوں نمازوں کے ساتھ",
           "homeTodaySubtitle": "سحری، افطار اور تہجد",
           "homeForbiddenSubtitle": "طلوع، زوال اور غروب",
           "homeShareSubtitle": "رفیق دوسروں سے شیئر کرنے کا کارڈ",
           "homeExploreMin": "دریافت میں کم از کم 3 رکھیں",
           "versionEarlier": "پچھلے ورژن",
           "openInStore": "ایپ اسٹور میں کھولیں",
           "sleepStopsIn": "%@ میں رک جائے گی",
           "sleepStopsAtEnd": "آخر پر رک جائے گی",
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
