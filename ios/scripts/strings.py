#!/usr/bin/env python3
"""Makes the iOS app's English and Urdu strings from the Android app's, by the same keys.
The Quran app (ios/Brands/Quran/Strings) gets the same, with its brand's strings over them
(android/app/src/quran/res/values*/brand_strings.xml), as its Android flavor does.

Run from the repository root after changing android/app/src/main/res/values*/ or a brand's strings:
python3 ios/scripts/strings.py
"""
import re
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "android/app/src/main/res"
OUT = ROOT / "ios/Rafeeq/Strings"
BRAND_RES = ROOT / "android/app/src/quran/res"
BRAND_OUT = ROOT / "ios/Brands/Quran/Strings"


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
           "menuGo": "Go",
           "sixteenLineNextPage": "Next page",
           "sixteenLinePreviousPage": "Previous page",
           "watchNeedsLocation": "Open Rafeeq on your iPhone once, or use this watch's location, to see the prayer times here.",
           "watchUseLocation": "Use Watch Location",
           "watchToday": "Today",
           "watchNextPrayer": "Next Prayer",
           "watchComplicationDescription": "The next prayer, its time and how long until it.",
           "qiblaNoCompassHint": "This device has no compass. Face North, then turn towards the Kaaba on the dial.",
           "releaseIosIntro": "Rafeeq's first release on iPhone, iPad, Mac and Apple Watch: the Quran with Urdu translation and the 16 line Mushaf, prayer times with Azan, the Qibla, the Hijri calendar, the 99 Names and more, in one ad-free app.",
           "reportMistakeSubtitle": "Something wrong in the Quran, a translation or the times? Email us",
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
           "homeForbiddenSubtitle": "Sunrise, noon and sunset",
           "homeShareSubtitle": "A card to share Rafeeq with others",
           "homeExploreMin": "Keep at least 3 in Explore",
           "versionEarlier": "Earlier versions",
           "openInStore": "Open in the App Store",
           "ayahOf": "Ayah %@ of %@"},
    "ur": {"onboardingTagline": "قرآن، قبلہ اور نماز کے درست اوقات",
           "menuGo": "جائیں",
           "sixteenLineNextPage": "اگلا صفحہ",
           "sixteenLinePreviousPage": "پچھلا صفحہ",
           "watchNeedsLocation": "یہاں نماز کے اوقات دیکھنے کے لیے ایک بار آئی فون پر رفیق کھولیں، یا اس واچ کا مقام استعمال کریں۔",
           "watchUseLocation": "واچ کا مقام استعمال کریں",
           "watchToday": "آج",
           "watchNextPrayer": "اگلی نماز",
           "watchComplicationDescription": "اگلی نماز، اس کا وقت اور اس میں کتنا وقت باقی ہے۔",
           "qiblaNoCompassHint": "اس ڈیوائس میں کمپاس نہیں ہے۔ شمال کی طرف رخ کریں، پھر ڈائل پر کعبہ کی طرف مڑ جائیں۔",
           "releaseIosIntro": "آئی فون، آئی پیڈ، میک اور ایپل واچ پر رفیق کی پہلی ریلیز: اردو ترجمے کے ساتھ قرآن اور 16 سطری مصحف، اذان کے ساتھ نماز کے اوقات، قبلہ، ہجری کیلنڈر، اللہ کے 99 نام اور بہت کچھ، ایک ہی اشتہار سے پاک ایپ میں۔",
           "reportMistakeSubtitle": "قرآن، ترجمے یا اوقات میں کوئی غلطی؟ ہمیں ای میل کریں",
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
           "homeForbiddenSubtitle": "طلوع، زوال اور غروب",
           "homeShareSubtitle": "رفیق دوسروں سے شیئر کرنے کا کارڈ",
           "homeExploreMin": "دریافت میں کم از کم 3 رکھیں",
           "versionEarlier": "پچھلے ورژن",
           "openInStore": "ایپ اسٹور میں کھولیں",
           "ayahOf": "آیت %@ از %@"},
}

def read(path, strings):
    root = ET.parse(path).getroot()
    for node in root.iter("string"):
        strings[node.get("name")] = swift_format(text(node))
    # Plurals become one key per quantity: name_one, name_other.
    for node in root.iter("plurals"):
        for item in node.iter("item"):
            strings[f"{node.get('name')}_{item.get('quantity')}"] = swift_format(text(item))


def write(folder, lang, strings):
    target = folder / f"{lang}.lproj"
    target.mkdir(parents=True, exist_ok=True)
    lines = ["/* Made by ios/scripts/strings.py from the Android app's strings; do not edit by hand. */", ""]
    lines += [f'"{k}" = "{escape(v)}";' for k, v in sorted(strings.items())]
    (target / "Localizable.strings").write_text("\n".join(lines) + "\n", encoding="utf-8")


# Why the app asks for each permission, shown in the system's prompt (InfoPlist.strings),
# by the brand's name. App Review rejects an app whose prompts don't say what it is for.
PERMISSIONS = {
    "en": {
        "NSLocationWhenInUseUsageDescription": "{app} uses your location to work out the prayer times and the Qibla direction where you are. It is not sent to us or shared with anyone.",
        "NSLocationUsageDescription": "{app} uses your location to work out the prayer times and the Qibla direction where you are. It is not sent to us or shared with anyone.",
        "NSPhotoLibraryAddUsageDescription": "{app} saves the ayah and name pictures you make to your photos when you choose Save Image.",
    },
    "ur": {
        "NSLocationWhenInUseUsageDescription": "{app} آپ کے مقام سے وہاں کے نماز کے اوقات اور قبلہ کی سمت معلوم کرتی ہے۔ آپ کا مقام نہ ہمیں بھیجا جاتا ہے، نہ کسی سے شیئر کیا جاتا ہے۔",
        "NSLocationUsageDescription": "{app} آپ کے مقام سے وہاں کے نماز کے اوقات اور قبلہ کی سمت معلوم کرتی ہے۔ آپ کا مقام نہ ہمیں بھیجا جاتا ہے، نہ کسی سے شیئر کیا جاتا ہے۔",
        "NSPhotoLibraryAddUsageDescription": "جب آپ تصویر محفوظ کریں تو {app} آپ کی بنائی ہوئی آیت اور اسماء کی تصاویر آپ کی فوٹوز میں محفوظ کرتی ہے۔",
    },
}
APP_NAMES = {"en": {"Rafeeq": "Rafeeq", "Quran": "Quran"}, "ur": {"Rafeeq": "رفیق", "Quran": "قرآن ایپ"}}


def write_permissions(folder, lang, brand):
    target = folder / f"{lang}.lproj"
    target.mkdir(parents=True, exist_ok=True)
    lines = ["/* Made by ios/scripts/strings.py; do not edit by hand. */", ""]
    name = APP_NAMES[lang][brand]
    lines += [f'"{k}" = "{escape(v.format(app=name))}";' for k, v in sorted(PERMISSIONS[lang].items())]
    (target / "InfoPlist.strings").write_text("\n".join(lines) + "\n", encoding="utf-8")


for folder, lang in (("values", "en"), ("values-ur", "ur")):
    strings = {}
    for name in ("strings.xml", "native_strings.xml"):
        read(RES / folder / name, strings)
    strings.update(IOS_ONLY[lang])
    write(OUT, lang, strings)
    write_permissions(OUT, lang, "Rafeeq")
    write_permissions(BRAND_OUT, lang, "Quran")
    read(BRAND_RES / folder / "brand_strings.xml", strings)
    write(BRAND_OUT, lang, strings)
    print(lang, len(strings))
