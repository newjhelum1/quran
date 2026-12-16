package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.audio.QuranAudio
import androidx.compose.foundation.layout.isImeVisible
import androidx.compose.foundation.layout.WindowInsets
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import android.content.Context
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.LocalThemeReveal
import com.satechdev.rafeeqapp.Navigator
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.data.Features
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.ThemeMode
import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.formatTime
import com.satechdev.rafeeqapp.data.prayer.local
import com.satechdev.rafeeqapp.data.quran.JuzNames
import com.satechdev.rafeeqapp.data.quran.QuranStore
import com.satechdev.rafeeqapp.data.quran.QuranText
import com.satechdev.rafeeqapp.data.quran.Surah
import com.satechdev.rafeeqapp.data.quran.SurahNames
import com.satechdev.rafeeqapp.data.search.Fuzzy
import com.satechdev.rafeeqapp.data.search.QuranNumberQuery
import com.satechdev.rafeeqapp.data.search.QuranSearch
import com.satechdev.rafeeqapp.data.search.SearchText
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Sheets
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.quranStyle
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate
import java.time.LocalDateTime

/*
 * The app-wide search. A floating button on Home grows, like a drop of
 * liquid, into the search screen, which finds everything the app holds:
 * screens, tabs and settings, prayer times, surahs, juz and ayah numbers,
 * Allah's and the Prophet's names, and ayahs by their Arabic, English, Urdu
 * or transliteration.
 *
 * Every new feature, screen, tab or setting must be added to [appEntries].
 */

/** Text in English and Urdu. */
private class Both(val en: String, val ur: String) {
    fun get(urdu: Boolean) = if (urdu) ur else en
}

/** What an entry's action can use. */
class SearchGo(
    val nav: Navigator,
    val scope: CoroutineScope,
    val switchTheme: (ThemeMode) -> Unit,
    val context: Context,
    /** From the app-wide search: back from a result opens it again. Not from the Settings tab's own search. */
    private val overlay: Boolean = true,
    val leave: () -> Unit,
) {
    /** Opens [route]; back from it comes back to search. */
    fun push(route: Route) { if (overlay) SearchUi.away = nav.stack.size to nav.tab; leave(); nav.push(route) }
    /** Opens a tab; back from it (which goes Home) comes back to search. */
    fun tab(index: Int) { if (overlay) SearchUi.away = nav.stack.size to 0; leave(); nav.tab = index }
}

/** A screen, tab, setting or action of the app that search can open. */
private class AppEntry(val title: Both, val where: Both, val icon: Glyph, val keys: String, val go: SearchGo.() -> Unit)

/** Everything in the app a person might look for. Add every new feature here. */
private fun appEntries(): List<AppEntry> = listOfNotNull(
    // Tabs
    AppEntry(Both("Home", "ہوم"), Both("Tab", "ٹیب"), Glyph.Mosque, "home rafeeq countdown ramadan eid main ہوم") { tab(0) },
    AppEntry(Both("Qur'an", "قرآن"), Both("Tab", "ٹیب"), Glyph.QuranSolid, "quran koran surah juz para read tilawat قرآن سورت پارہ") { tab(1) },
    AppEntry(Both("Qibla", "قبلہ"), Both("Tab", "ٹیب"), Glyph.KaabaSolid, "qibla kaaba kabah direction compass قبلہ کعبہ") { tab(2) },
    AppEntry(Both("How to use the compass", "کمپاس کیسے استعمال کریں"), Both("Qibla", "قبلہ"), Glyph.KaabaSolid, "compass calibrate calibration figure 8 eight accuracy wrong direction qibla guide help info کمپاس درست سمت قبلہ رہنمائی") { tab(2); showQiblaGuide() },
    AppEntry(Both("Compass style", "کمپاس کا انداز"), Both("Qibla", "قبلہ"), Glyph.KaabaSolid, "compass style look design horizon halo dial theme کمپاس انداز افق ہالہ") { tab(2); showQiblaStyleSheet() },
    AppEntry(Both("Settings", "ترتیبات"), Both("Tab", "ٹیب"), Glyph.Settings, "settings options preferences ترتیبات") { tab(3) },
    AppEntry(Both("Insights", "جائزہ"), Both("Home", "ہوم"), Glyph.Insights, "insights stats statistics time spent listening reading azan streak usage pictures shared جائزہ اعداد") { push(Route.Insights) },
    // Explore
    AppEntry(Both("Namaz", "نماز"), Both("Namaz", "نماز"), Glyph.MenuBookRounded, "namaz salah salat prayer rakat rakaat نماز") { push(Route.Namaz(0)) },
    AppEntry(Both("Janaza", "جنازہ"), Both("Namaz", "نماز"), Glyph.MenuBookRounded, "namaz salah janaza janazah funeral dua mayyit نماز جنازہ میت") { push(Route.Namaz(1)) },
    AppEntry(Both("Eid ul-Fitr", "عید الفطر"), Both("Namaz", "نماز"), Glyph.MenuBookRounded, "namaz salah eid ul fitr choti eid sadqa fitr نماز عید الفطر") { push(Route.Namaz(2)) },
    AppEntry(Both("Eid ul-Adha", "عید الاضحیٰ"), Both("Namaz", "نماز"), Glyph.MenuBookRounded, "namaz salah eid ul adha bakra eid qurbani tashreeq نماز عید الاضحی قربانی") { push(Route.Namaz(3)) },
    AppEntry(Both("Complete Namaz Guide", "مکمل نماز گائیڈ"), Both("Namaz", "نماز"), Glyph.MenuBook, "namaz guide how to pray method tashahhud darood sana نماز کا طریقہ") { push(Route.NamazGuide) },
    AppEntry(Both("Wudu", "وضو"), Both("Namaz", "نماز"), Glyph.MenuBook, "wudu wuzu ablution وضو") { push(Route.Wudu) },
    AppEntry(Both("Islamic calendar", "اسلامی کیلنڈر"), Both("Explore", "دریافت کریں"), Glyph.IslamicCalendar, "calendar hijri islamic date month کیلنڈر ہجری") { push(Route.HijriCalendar) },
    AppEntry(Both("Asma ul Husna", "اسماء الحسنیٰ"), Both("99 names of Allah ﷻ", "اللہ ﷻ کے 99 نام"), Glyph.AllahSolid, "asma ul husna asmaul allah names 99 اسماء الحسنی اللہ") { push(Route.AsmaList(nabi = false)) },
    if (Features.asmaUnNabi) AppEntry(Both("Asma un Nabi", "اسماء النبی"), Both("99 names of the Prophet ﷺ", "نبی ﷺ کے 99 نام"), Glyph.MuhammadSolid, "asma un nabi asmaul prophet muhammad names 99 اسماء النبی نبی") { push(Route.AsmaList(nabi = true)) } else null,
    AppEntry(Both("Ayah picture", "آیت کی تصویر"), Both("Explore", "دریافت کریں"), Glyph.PhotoOnRectangle, "ayah picture image photo share wallpaper quran verse card آیت تصویر قرآن") { push(Route.AyahPicture()) },
    AppEntry(Both("16 Line Quran", "16 سطری قرآن"), Both("Explore", "دریافت کریں"), Glyph.QuranBookSolid, "16 line quran hafizi mushaf page sixteen سطری") { push(Route.SixteenLine) },
    AppEntry(Both("Prayer Times & More", "نماز کے اوقات اور مزید"), Both("Prayer", "نماز"), Glyph.AccessTime, "prayer times timings schedule namaz waqt sunrise noon sunset tahajjud suhoor iftar اوقات") { push(Route.PrayerTimes) },
    // Settings
    AppEntry(Both("Language", "زبان"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Translate, "language english urdu زبان اردو") { showLanguageSheet(scope) },
    AppEntry(Both("Location", "مقام"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Location, "location city country gps مقام شہر") { showLocationSheet(nav) },
    AppEntry(Both("App theme", "ایپ تھیم"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Palette, "theme dark light mode night تھیم") { showThemeSheet(scope, switchTheme) },
    AppEntry(Both("Bottom bar", "نیچے کی پٹی"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Apps, "bottom bar tab bar tabs icons names labels navigation نیچے ٹیب") { showTabBarSheet(scope) },
    AppEntry(Both("Haptics", "ہیپٹکس"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Vibration, "haptics haptic vibration vibrate feedback tap buzz ہیپٹکس تھرتھراہٹ وائبریشن") { tab(3) },
    AppEntry(Both("Search button", "تلاش کا بٹن"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Search, "search button floating top bar search bar where place تلاش بٹن") { showSearchPlaceSheet(scope) },
    AppEntry(Both("Customize Home", "ہوم اپنی مرضی کا"), Both("Settings › General", "ترتیبات › عمومی"), Glyph.Tune, "customize home layout countdown explore cards hide show ترتیب") { push(Route.CustomizeHome) },
    AppEntry(Both("Customize Today", "آج کو ترتیب دیں"), Both("Home › Today", "ہوم › آج"), Glyph.Tune, "customize today times sunrise noon sunset tahajjud suhoor sehri iftar show hide آج طلوع غروب تہجد سحری افطار") { push(Route.CustomizeToday) },
    AppEntry(Both("Calculation method", "حساب کا طریقہ"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Clock, "calculation method karachi isna mwl umm al qura حساب") { push(Route.CalculationMethod) },
    AppEntry(Both("Juristic method", "فقہی طریقہ"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Layers, "juristic method hanafi shafi asr fiqh فقہی حنفی") { showJuristicSheet(scope) },
    AppEntry(Both("High latitude rule", "اعلی عرض البلد کا قاعدہ"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Public, "high latitude rule angle seventh night") { showHighLatitudeSheet(scope) },
    AppEntry(Both("Hijri correction", "ہجری کورکشن"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Calendar, "hijri correction date adjust moon ہجری") { showHijriCorrectionSheet(scope) },
    AppEntry(Both("Notification time", "اطلاع کا وقت"), Both("Settings › Notifications", "ترتیبات › اطلاعات"), Glyph.Schedule, "notification time early before minutes reminder timing اطلاع وقت پہلے منٹ") { showNotificationTimingSheet(scope) },
    AppEntry(Both("Time format", "وقت کا فارمیٹ"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Schedule, "time format 12 24 hour clock وقت") { showTimeFormatSheet(scope) },
    AppEntry(Both("Advanced options", "ایڈوانس آپشنز"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Tune, "advanced options prayer calculation juristic high latitude ایڈوانس") { push(Route.PrayerAdvanced) },
    AppEntry(Both("Notifications", "اطلاعات"), Both("Settings › Prayer", "ترتیبات › نماز"), Glyph.Notifications, "notification azan adhan alarm reminder sound اذان اطلاع") { push(Route.NotificationSettings) },
    AppEntry(Both("Ayah of the Day", "آج کی آیت"), Both("Home", "ہوم"), Glyph.QuranSolid, "daily ayah verse of the day random quote translation روزانہ آیت ترجمہ") { tab(0); DailyAyah.request() },
    AppEntry(Both("Ayah of the Day notification", "آج کی آیت کی اطلاع"), Both("Settings › Notifications", "ترتیبات › اطلاعات"), Glyph.Notifications, "daily ayah notification 9 am morning reminder verse روزانہ آیت اطلاع صبح") { push(Route.NotificationSettings) },
    AppEntry(Both("Quran view settings", "قرآن کی ترتیبات"), Both("Settings › Qur'an", "ترتیبات › قرآن"), Glyph.FormatSize, "quran settings font size arabic translation transliteration view") { push(Route.QuranSettings) },
    AppEntry(Both("Quran reader (ayah by ayah)", "قرآن ریڈر (آیت بہ آیت)"), Both("Qur'an", "قرآن"), Glyph.QuranSolid, "quran read reader ayah by ayah detail view translation tilawat open surah fatiha قرآن پڑھیں آیت ترجمہ") { push(Route.QuranReader(surah = 1)) },
    AppEntry(Both("Surah list", "سورتوں کی فہرست"), Both("Qur'an", "قرآن"), Glyph.QuranSolid, "quran surah list surahs index chapters all 114 قرآن سورتیں فہرست") { tab(1); QuranTabPage.requested = 0 },
    AppEntry(Both("Juz (para) list", "پاروں کی فہرست"), Both("Qur'an", "قرآن"), Glyph.QuranBookSolid, "quran juz para sipara list index all 30 قرآن پارے سپارہ فہرست") { tab(1); QuranTabPage.requested = 1 },
    AppEntry(Both("Bookmarks", "بک مارکس"), Both("Qur'an", "قرآن"), Glyph.Bookmark, "quran bookmarks bookmark saved ayahs favourite favorite قرآن بک مارک محفوظ") { tab(1); QuranTabPage.requested = 2 },
    AppEntry(Both("Listen to a surah", "سورت سنیں"), Both("Qur'an", "قرآن"), Glyph.RecordVoice, "quran listen audio recitation play surah tilawat qari قرآن سنیں تلاوت") { push(Route.QuranSectionPicker(juz = false, audio = true)) },
    AppEntry(Both("Now playing", "اب چل رہا ہے"), Both("Qur'an", "قرآن"), Glyph.RecordVoice, "quran player now playing recitation audio ayah focus listening قرآن تلاوت پلیئر") { push(Route.AyahFocus) },
    AppEntry(Both("Choose reciter", "قاری منتخب کریں"), Both("Settings › Qur'an", "ترتیبات › قرآن"), Glyph.RecordVoice, "reciter qari audio recitation sudais alafasy قاری تلاوت") { push(Route.ChooseReciter) },
    AppEntry(Both("Sleep timer", "سلیپ ٹائمر"), Both("Settings › Qur'an", "ترتیبات › قرآن"), Glyph.Bedtime, "sleep timer stop recitation player audio end of surah juz نیند ٹائمر") { push(Route.AyahFocus) },
    AppEntry(Both("Translation", "ترجمہ"), Both("Settings › Qur'an", "ترتیبات › قرآن"), Glyph.TranslateRounded, "translation tarjuma asad jalandhari ترجمہ") { push(Route.TranslationPicker()) },
    AppEntry(Both("Feedback", "فیڈبیک"), Both("Settings › Support", "ترتیبات › مدد"), Glyph.ChatBubble, "feedback suggestion contact report mistake error wrong ghalti feature request bug issue email support تبصرہ غلطی فیچر") { push(Route.Feedback) },
    AppEntry(Both("Rate this app", "ایپ کو ریٹ کریں"), Both("Settings › Support", "ترتیبات › مدد"), Glyph.StarBorder, "rate review stars play store ریٹ") { context.openLink(Links.PLAY_STORE, "") },
    AppEntry(Both("Share this app", "ایپ شیئر کریں"), Both("Settings › Support", "ترتیبات › مدد"), Glyph.Share, "share app friends family download link شیئر") { context.shareText(Links.DOWNLOAD) },
    if (BuildConfig.QURAN) null else AppEntry(Both("Contribute", "تعاون کریں"), Both("Settings › Support", "ترتیبات › مدد"), Glyph.Code, "contribute github code open source") { context.openLink(Links.REPOSITORY, "") },
    AppEntry(Both("Privacy policy", "رازداری کی پالیسی"), Both("Settings › App info", "ترتیبات › ایپ"), Glyph.PrivacyTip, "privacy policy data رازداری") { context.openLink(Links.PRIVACY, "") },
    AppEntry(Both("Terms and conditions", "شرائط و ضوابط"), Both("Settings › App info", "ترتیبات › ایپ"), Glyph.Gavel, "terms conditions شرائط") { context.openLink(Links.TERMS, "") },
    AppEntry(Both("Licences", "لائسنس"), Both("Settings › App info", "ترتیبات › ایپ"), Glyph.Description, "licence license open source credits لائسنس") { push(Route.Licences) },
    AppEntry(Both("Website", "ویب سائٹ"), Both("Settings › App info", "ترتیبات › ایپ"), Glyph.Public, if (BuildConfig.QURAN) "website official site bvoir about ویب سائٹ" else "website official site sazen other apps games about ویب سائٹ") { context.openLink(MAKER_WEBSITE, "") },
    AppEntry(Both("Version", "ورژن"), Both("Settings › App info", "ترتیبات › ایپ"), Glyph.Tag, "version what's new update ورژن") { push(Route.Version) },
)

/** The day's times that search can show. */
private enum class PrayerKind(val title: Both, val keys: String, val icon: Glyph) {
    Fajr(Both("Fajr", "فجر"), "fajr fajar subh morning فجر صبح", Glyph.Twilight),
    Sunrise(Both("Sunrise", "طلوعِ آفتاب"), "sunrise tulu ishraq shuruq طلوع اشراق", Glyph.Sunny),
    Noon(Both("Noon", "نصف النہار"), "noon zawal zenith midday nisf nahar زوال نصف النہار دوپہر", Glyph.Sunny),
    Dhuhr(Both("Dhuhr", "ظہر"), "dhuhr zuhr zohar duhr jumma ظہر", Glyph.Sunny),
    Asr(Both("Asr", "عصر"), "asr asar afternoon عصر", Glyph.Sunny),
    Sunset(Both("Sunset", "غروب آفتاب"), "sunset ghuroob ghurub sundown غروب", Glyph.Twilight),
    Maghrib(Both("Maghrib", "مغرب"), "maghrib magrib مغرب", Glyph.Twilight),
    Isha(Both("Isha", "عشاء"), "isha esha night عشاء", Glyph.Nightlight),
    Sehri(Both("Sehri ends", "سحری کا اختتام"), "sehri suhoor suhur sahur fast roza سحری", Glyph.Twilight),
    Iftar(Both("Iftar", "افطار"), "iftar iftari roza fast افطار", Glyph.Sunny),
    Tahajjud(Both("Tahajjud", "تہجد"), "tahajjud qiyam night prayer تہجد", Glyph.Nightlight),
}

private sealed interface Hit {
    class Feature(val entry: AppEntry) : Hit
    class Prayer(val kind: PrayerKind) : Hit
    class SurahHit(val surah: Surah, val why: Both?) : Hit
    class Juz(val number: Int) : Hit
    /** An ayah found by its numbers (index into the Quran), and where its card says it is. */
    class QuranAyah(val index: Int, val place: AyahPlace) : Hit
    class Name(val name: AsmaName) : Hit
    class Verse(val index: Int, val field: QuranSearch.Field) : Hit
}

/** Where an ayah found by its numbers is, as its card says it. */
private sealed interface AyahPlace {
    /** Its surah and its number there. */
    data object InSurah : AyahPlace
    /** The [index]th ayah of juz [juz]. */
    data class InJuz(val juz: Int, val index: Int) : AyahPlace
    /** The [number]th ayah of the whole Quran. */
    data class InQuran(val number: Int) : AyahPlace
}

private class ResultSection(val title: Both, val hits: List<Hit>, val total: Int = hits.size)

/** Open search, and where its floating button sits (it grows from there). */
/** Opens search, fresh, grown from [SearchUi.origin]; the first time also ends the floating button's "new" note. */
fun openAppSearch() {
    Settings.setFlag("appSearchDiscovered")
    Analytics.event("search_opened")
    SearchUi.away = null
    SearchUi.query = ""
    SearchUi.open = true
}

/** Search as an icon in Home's top bar. */
@Composable
fun SearchBarIcon(ink: Color) {
    Box(
        Modifier
            .size(44.dp)
            .onGloballyPositioned { SearchUi.origin = it.boundsInRoot() }
            .pressable(::openAppSearch, scale = .9f)
            .semantics { contentDescription = if (Settings.language.rtl) "تلاش" else "Search" },
        contentAlignment = Alignment.Center,
    ) { AppIcon(Glyph.Search, ink, 23.dp) }
}

/** Search as a bar at the top of Home: a tap opens the search screen (and only then the keyboard). */
@Composable
fun HomeSearchField(modifier: Modifier = Modifier) {
    val p = palette
    val urdu = Settings.language.rtl
    Row(
        modifier
            .fillMaxWidth()
            .height(48.dp)
            .onGloballyPositioned { SearchUi.origin = it.boundsInRoot() }
            .pressable(::openAppSearch, scale = .98f)
            .semantics { contentDescription = if (urdu) "تلاش" else "Search" }
            .clip(RoundedCornerShape(24.dp))
            .background(p.card)
            .padding(horizontal = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        AppIcon(Glyph.Search, p.subtitle, 20.dp)
        Spacer(Modifier.width(10.dp))
        Txt(if (urdu) "قرآن، سورت، نماز، ترتیبات…" else "Quran, surah, prayer, settings…", style(15.sp, p.subtitle), maxLines = 1)
    }
}

object SearchUi {
    var open by mutableStateOf(false)
    var origin by mutableStateOf(Rect.Zero)

    /** What was searched; kept while a result is open, so back finds it again. */
    var query by mutableStateOf("")

    /** The screen depth and tab search was on when a result took the person away. */
    internal var away: Pair<Int, Int>? = null

    /** Show or hide at once (going to a result and coming back), without the grow. */
    internal var instant = false

    fun close() {
        away = null
        query = ""
        open = false
    }
}

/** The floating search button on Home. */
@Composable
fun SearchFab(modifier: Modifier = Modifier) {
    val p = palette
    val urdu = Settings.language.rtl
    val still = reducedMotion()
    var discovered by remember { mutableStateOf(Settings.flag("appSearchDiscovered")) }
    val intro = remember { Animatable(0f) }
    var characters by remember { mutableStateOf(0) }
    val message = when {
        BuildConfig.QURAN -> if (urdu) "ایپ میں کچھ بھی تلاش کریں" else "Find anything in the app"
        else -> if (urdu) "رفیق میں کچھ بھی تلاش کریں" else "Find anything in Rafeeq"
    }
    LaunchedEffect(discovered, message, still) {
        intro.snapTo(0f)
        characters = 0
        if (!discovered) {
            delay(1000)
            if (still) {
                characters = message.length
                intro.snapTo(1f)
            } else {
                intro.animateTo(1f, tween(260, easing = AppMotion.easeOut))
                // Reveal whole Urdu words to preserve the connected letter forms.
                for (end in 1..message.length) {
                    if (!urdu || end == message.length || message[end] == ' ') {
                        characters = end
                        delay(if (urdu) 140 else 35)
                    }
                }
            }
        }
    }
    val openSearch = {
        discovered = true
        openAppSearch()
    }
    Column(modifier, horizontalAlignment = Alignment.End) {
        if (!discovered && intro.value > 0f && !SearchUi.open) {
            Column(
                Modifier.widthIn(max = 280.dp)
                    .graphicsLayer {
                        alpha = intro.value
                        scaleX = if (still) 1f else .95f + .05f * intro.value
                        scaleY = scaleX
                        translationY = if (still) 0f else (1f - intro.value) * 8.dp.toPx()
                    }
                    .pressable(openSearch)
                    .semantics(mergeDescendants = true) { contentDescription = message },
                horizontalAlignment = Alignment.End,
            ) {
                Column(
                    Modifier.shadow(8.dp, RoundedCornerShape(16.dp))
                        .clip(RoundedCornerShape(16.dp)).background(p.card)
                        .padding(horizontal = 16.dp, vertical = 14.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Txt(if (BuildConfig.QURAN) (if (urdu) "نیا" else "NEW") else if (urdu) "رفیق میں نیا" else "NEW IN RAFEEQ", style(11.sp, p.accent, FontWeight.SemiBold))
                    Box(Modifier.clearAndSetSemantics { }) {
                        // Reserve the final text size so typing never moves the bubble.
                        Txt(message, style(15.sp, Color.Transparent))
                        Txt(message.take(characters), style(15.sp, p.title))
                    }
                }
                Box(Modifier.padding(end = 22.dp).size(12.dp)
                    .graphicsLayer { translationY = -6.dp.toPx() }
                    .rotate(45f).background(p.card))
                Spacer(Modifier.height(2.dp))
            }
        }
        Box(
            Modifier
                .size(58.dp)
                .onGloballyPositioned { SearchUi.origin = it.boundsInRoot() }
                .graphicsLayer { alpha = if (SearchUi.open) 0f else 1f }
                .pressable(openSearch, scale = .9f)
                .semantics { contentDescription = if (urdu) "تلاش" else "Search" }
                .clip(RoundedCornerShape(20.dp))
                .background(p.accent),
            contentAlignment = Alignment.Center,
        ) { AppIcon(Glyph.Search, p.checkForeground, 26.dp) }
    }
}

/**
 * The search, grown from the floating button: its rounded square stretches
 * to the whole screen on a soft spring, its corners melt away, its colour
 * turns into the page, and the search field and results fade in. Closing
 * shrinks it back into the button.
 */
@Composable
fun SearchOverlay() {
    val p = palette
    val still = reducedMotion()
    val nav = LocalNavigator.current
    val grow = remember { Animatable(0f) }
    LaunchedEffect(SearchUi.open) {
        if (SearchUi.instant) {
            SearchUi.instant = false
            grow.snapTo(if (SearchUi.open) 1f else 0f)
        } else if (SearchUi.open) grow.animateTo(1f, if (still) tween(200) else spring(dampingRatio = .78f, stiffness = 320f))
        else grow.animateTo(0f, tween(if (still) 150 else 320, easing = AppMotion.easeOut))
    }
    // Back from a result lands where search was: open it again, as it was.
    LaunchedEffect(nav.stack.size, nav.tab) {
        val away = SearchUi.away ?: return@LaunchedEffect
        if (!SearchUi.open && nav.stack.size == away.first && nav.tab == away.second) {
            SearchUi.away = null
            SearchUi.instant = true
            SearchUi.open = true
        }
    }
    if (!SearchUi.open && grow.value == 0f) return
    BackHandler(SearchUi.open) { SearchUi.close() }

    Box(Modifier.fillMaxSize()) {
        val t = grow.value
        val o = SearchUi.origin.takeIf { it != Rect.Zero }
        Box(
            Modifier
                .fillMaxSize()
                .clickable(remember { MutableInteractionSource() }, indication = null) {}
                .graphicsLayer {
                    // From the button's square to the screen.
                    val from = o ?: Rect(size.width / 2 - 1, size.height - 200f, size.width / 2 + 1, size.height - 198f)
                    val left = from.left * (1 - t)
                    val top = from.top * (1 - t)
                    val right = from.right + (size.width - from.right) * t
                    val bottom = from.bottom + (size.height - from.bottom) * t
                    translationX = left
                    translationY = top
                    scaleX = ((right - left) / size.width).coerceAtLeast(.001f)
                    scaleY = ((bottom - top) / size.height).coerceAtLeast(.001f)
                    transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0f, 0f)
                    shape = RoundedCornerShape(20.dp.toPx() * (1 - t).coerceIn(0f, 1f) / scaleX.coerceAtLeast(.05f))
                    clip = true
                }
                .background(lerp(p.accent, p.background, (t * 1.8f).coerceIn(0f, 1f))),
        )
        val shown = ((t - .45f) / .45f).coerceIn(0f, 1f)
        if (shown > 0f) {
            Box(Modifier.fillMaxSize().graphicsLayer { alpha = shown; translationY = (1 - shown) * 40f }) {
                SearchContent(onClose = { SearchUi.close() })
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun SearchContent(onClose: () -> Unit) {
    val p = palette
    val urdu = Settings.language.rtl
    val context = LocalContext.current
    val nav = LocalNavigator.current
    val scope = rememberCoroutineScope()
    val switchTheme = LocalThemeReveal.current
    val keyboard = LocalSoftwareKeyboardController.current
    val focus = remember { FocusRequester() }
    var query by SearchUi::query
    var quran by remember { mutableStateOf(QuranStore.cached) }
    var texts by remember { mutableStateOf(QuranSearch.texts) }
    var allah by remember { mutableStateOf(AsmaStore.cached(false)) }
    var nabi by remember { mutableStateOf(AsmaStore.cached(true)) }
    var sections by remember { mutableStateOf<List<ResultSection>>(emptyList()) }
    /** The query [sections] belong to; until the new ones arrive the old ones stay. */
    var resultsFor by remember { mutableStateOf<String?>(null) }
    val go = remember { SearchGo(nav, scope, switchTheme, context) { keyboard?.hide(); SearchUi.instant = true; SearchUi.open = false } }
    val entries = remember(Features.asmaUnNabi) { appEntries() }

    LaunchedEffect(Unit) {
        delay(120)
        // A fresh search types straight away; one come back to shows its results.
        if (query.isEmpty()) {
            runCatching { focus.requestFocus() }
            keyboard?.show()
        }
        if (allah == null) allah = AsmaStore.get(context, false)
        if (nabi == null && Features.asmaUnNabi) nabi = AsmaStore.get(context, true)
        val q = quran ?: QuranStore.get(context).also { quran = it }
        if (texts == null) {
            QuranSearch.load(context, q)
            texts = QuranSearch.texts
        }
    }
    LaunchedEffect(query, quran, texts, allah, nabi) {
        if (query.isBlank()) { sections = emptyList(); resultsFor = null; return@LaunchedEffect }
        if (resultsFor != null) delay(60)
        sections = withContext(Dispatchers.Default) { search(query, entries, quran, texts, allah.orEmpty(), if (Features.asmaUnNabi) nabi.orEmpty() else emptyList()) }
        resultsFor = query
    }
    // A sheet (theme, language…) opened from a result closes the keyboard.
    LaunchedEffect(Sheets.content) { if (Sheets.content != null) keyboard?.hide() }
    // Back by the arrow: the keyboard goes down first, then search closes at once.
    val imeOpen = WindowInsets.isImeVisible
    val back: () -> Unit = {
        if (imeOpen) {
            keyboard?.hide()
            scope.launch { delay(140); onClose() }
        } else onClose()
    }

    Column(Modifier.fillMaxSize().statusBarsPadding().imePadding()) {
        // The field.
        Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(48.dp).pressable(back, scale = .9f), contentAlignment = Alignment.Center) {
                AppIcon(Glyph.ArrowBack, p.title, 24.dp, Modifier.graphicsLayer { scaleX = if (urdu) -1f else 1f })
            }
            Row(
                Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(24.dp)).background(p.card).padding(start = 16.dp, end = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                AppIcon(Glyph.Search, p.subtitle, 20.dp)
                Spacer(Modifier.width(10.dp))
                Box(Modifier.weight(1f), contentAlignment = if (urdu) Alignment.CenterEnd else Alignment.CenterStart) {
                    if (query.isEmpty()) {
                        Txt(if (urdu) "قرآن، سورت، نماز، ترتیبات…" else "Quran, surah, prayer, settings…", style(15.sp, p.subtitle), maxLines = 1)
                    }
                    BasicTextField(
                        query,
                        { query = it },
                        Modifier.fillMaxWidth().focusRequester(focus),
                        textStyle = style(16.sp, p.title).copy(textDirection = TextDirection.Content),
                        singleLine = true,
                        cursorBrush = SolidColor(p.accent),
                        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                    )
                }
                if (query.isNotEmpty()) {
                    Box(Modifier.size(36.dp).pressable({ query = "" }, scale = .9f), contentAlignment = Alignment.Center) {
                        AppIcon(Glyph.Close, p.subtitle, 18.dp)
                    }
                }
            }
        }

        val list = rememberLazyListState()
        LazyColumn(
            Modifier.fillMaxSize().widthIn(max = 760.dp).align(Alignment.CenterHorizontally),
            state = list,
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 4.dp, bottom = 32.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            if (query.isBlank()) {
                item(key = "try") {
                    Column {
                        Heading(if (urdu) "تلاش کر کے دیکھیں" else "Try searching")
                        Spacer(Modifier.height(10.dp))
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            listOf("Fajr", "Mulk", "114", "الرحمن", "Janaza", "Theme", "99", "Mercy").forEach { s ->
                                Txt(
                                    s,
                                    style(14.sp, p.accent, FontWeight.SemiBold, family = if (SearchText.hasArabic(s)) AppFonts.quran else AppFonts.sans),
                                    Modifier.clip(RoundedCornerShape(50)).pressable({ query = s }).background(p.accent.copy(alpha = .1f)).padding(horizontal = 14.dp, vertical = 8.dp),
                                )
                            }
                        }
                        Spacer(Modifier.height(18.dp))
                        Heading(if (urdu) "فوری رسائی" else "Quick access")
                        Spacer(Modifier.height(4.dp))
                    }
                }
                items(entries.take(16), key = { "quick-" + it.title.en }) { FeatureRow(it, go) }
            } else if (sections.isEmpty() && resultsFor == query) {
                item(key = "none") {
                    Txt(
                        if (urdu) "\"$query\" کے لیے کچھ نہیں ملا" else "Nothing found for \"$query\"",
                        style(15.sp, p.subtitle, align = TextAlign.Center),
                        Modifier.fillMaxWidth().padding(top = 48.dp),
                    )
                }
            } else {
                val starts = sections.runningFold(0) { at, section -> at + section.hits.size }
                sections.forEachIndexed { si, section ->
                    item(key = "h-" + section.title.en) {
                        Heading(section.title.get(urdu), localNumber(section.total))
                    }
                    itemsIndexed(section.hits, key = { _, hit -> hitKey(section, hit) }) { i, hit ->
                        Rise(resultsFor.orEmpty(), starts[si] + i) { HitRow(hit, resultsFor ?: query, quran, texts, go) }
                    }
                }
            }
        }
        LaunchedEffect(sections) { if (list.firstVisibleItemIndex > 0) list.scrollToItem(0) }
    }
}

private fun hitKey(section: ResultSection, hit: Hit): String = section.title.en + ":" + when (hit) {
    is Hit.Feature -> hit.entry.title.en
    is Hit.Prayer -> hit.kind.name
    is Hit.SurahHit -> "s${hit.surah.number}"
    is Hit.Juz -> "j${hit.number}"
    is Hit.QuranAyah -> "q${hit.index}-${hit.place}"
    is Hit.Name -> hit.name.ref
    is Hit.Verse -> "v${hit.index}"
}

/** Each new result rises in a moment after the one before it. */
@Composable
private fun Rise(query: String, order: Int, content: @Composable () -> Unit) {
    val still = reducedMotion()
    val t = remember(query) { Animatable(if (still || order > 10) 1f else 0f) }
    LaunchedEffect(query) { if (t.value < 1f) { delay(28L * order); t.animateTo(1f, tween(280, easing = AppMotion.easeOut)) } }
    Box(Modifier.graphicsLayer { alpha = t.value; translationY = (1 - t.value) * 18.dp.toPx() }) { content() }
}

@Composable
private fun Heading(text: String, count: String? = null) {
    val p = palette
    Row(Modifier.fillMaxWidth().padding(top = 10.dp, bottom = 2.dp, start = 4.dp, end = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Txt(text, style(13.sp, p.subtitle, FontWeight.SemiBold).copy(letterSpacing = .4.sp), Modifier.weight(1f), maxLines = 1)
        if (count != null) {
            Spacer(Modifier.width(12.dp))
            Txt(count, style(13.sp, p.accent, FontWeight.SemiBold, family = AppFonts.sans), Modifier.clip(RoundedCornerShape(50)).background(p.accent.copy(alpha = .1f)).padding(horizontal = 10.dp, vertical = 2.dp))
        }
    }
}

// ---------- Finding ----------

private fun search(query: String, entries: List<AppEntry>, quran: QuranText?, texts: QuranSearch.Texts?, allah: List<AsmaName>, nabi: List<AsmaName>): List<ResultSection> {
    val q = query.trim()
    val numbers = QuranNumberQuery.parse(q) ?: surahNameAndAyah(q, quran)
    val number = numbers?.takeIf { it.second == null && it.kind == QuranNumberQuery.Kind.Any }?.first
    val out = mutableListOf<ResultSection>()

    // Prayer times.
    if (numbers == null) {
        val prayers = PrayerKind.entries.map { it to Fuzzy.score(q, it.title.en, it.title.ur, it.keys) }.filter { it.second >= 64 }.sortedByDescending { it.second }
        if (prayers.isNotEmpty()) out += ResultSection(Both("Prayer times today", "آج کے اوقاتِ نماز"), prayers.map { Hit.Prayer(it.first) })
    }

    // The app's screens and settings.
    val features = entries.map { it to Fuzzy.score(q, it.title.en, it.title.ur, it.keys) }.filter { it.second >= 64 }.sortedByDescending { it.second }.take(12)
    val featureSection = features.takeIf { it.isNotEmpty() }?.let { ResultSection(Both("Screens and settings", "اسکرینز اور ترتیبات"), it.map { f -> Hit.Feature(f.first) }) }

    if (quran != null && numbers != null) {
        // A place in the Quran by its numbers: what it can be, most exact first.
        out += quranNumberSections(numbers, quran)
    } else if (quran != null) {
        // Surahs by name and meaning in any spelling.
        val surahs = quran.surahs.map { it to Fuzzy.score(q, it.englishName, it.englishNameTranslation, SurahNames.urdu[it.number], it.name, "surah ${it.englishName}") }
            .filter { it.second >= 64 }.sortedByDescending { it.second }.take(8)
            .map { Hit.SurahHit(it.first, null) }
        if (surahs.isNotEmpty()) out += ResultSection(Both("Surahs", "سورتیں"), surahs)

        // Juz by name.
        val juz = (1..30).filter { j -> Fuzzy.score(q, JuzNames.urdu[j - 1], JuzNames.english.getOrElse(j - 1) { "" }) >= 75 }.take(4)
        if (juz.isNotEmpty()) out += ResultSection(Both("Juz (para)", "پارے"), juz.map { Hit.Juz(it) })
    }

    // Allah's and the Prophet's names (by name, meaning or a lone number).
    if (q.isNotBlank() && (numbers == null || number != null)) {
        AsmaSearch.search(allah, q).let { if (it.isNotEmpty()) out += ResultSection(Both("Asma ul Husna ﷻ", "اسماء الحسنیٰ ﷻ"), it.take(6).map { n -> Hit.Name(n) }, it.size) }
        AsmaSearch.search(nabi, q).let { if (it.isNotEmpty()) out += ResultSection(Both("Asma un Nabi ﷺ", "اسماء النبی ﷺ"), it.take(6).map { n -> Hit.Name(n) }, it.size) }
    }

    if (featureSection != null) {
        // A feature that matches well leads; a loose one, or any after numbers, follows the Quran.
        if (features.first().second >= 82 && numbers == null) out.add(minOf(out.size, if (out.firstOrNull()?.title?.en == "Prayer times today") 1 else 0), featureSection) else out += featureSection
    }

    // Ayahs by their words.
    if (texts != null) {
        QuranSearch.find(texts, q).forEach { found ->
            val title = when (found.field) {
                QuranSearch.Field.Arabic -> Both("Ayahs with these Arabic words", "یہ عربی الفاظ والی آیات")
                QuranSearch.Field.Urdu -> Both("Ayahs whose Urdu translation says this", "اردو ترجمے میں ملنے والی آیات")
                QuranSearch.Field.English -> Both("Ayahs whose English translation says this", "انگریزی ترجمے میں ملنے والی آیات")
                QuranSearch.Field.Transliteration -> Both("Ayahs that sound like this (transliteration)", "رومن عربی (تلفظ) میں ملنے والی آیات")
            }
            out += ResultSection(title, found.ayahs.map { Hit.Verse(it, found.field) }, found.total)
        }
    }
    return out
}

/** "yasin 12", "al baqarah 255", "kahf:10": a surah by its name and an ayah in it. */
private fun surahNameAndAyah(q: String, quran: QuranText?): QuranNumberQuery? {
    if (quran == null) return null
    val digits = q.takeLastWhile { Character.isDigit(it) }
    val ayah = digits.map { Character.getNumericValue(it) }.joinToString("").take(6).toIntOrNull() ?: return null
    val words = q.dropLast(digits.length).trim(' ', ':', '.', '-', ',')
    if (ayah <= 0 || words.length < 3 || words.any { Character.isDigit(it) }) return null
    val best = quran.surahs.maxByOrNull { Fuzzy.score(words, it.englishName, SurahNames.urdu[it.number], it.name, "surah ${it.englishName}") } ?: return null
    if (Fuzzy.score(words, best.englishName, SurahNames.urdu[best.number], best.name, "surah ${best.englishName}") < 82 || ayah > best.ayahs.size) return null
    return QuranNumberQuery(QuranNumberQuery.Kind.Surah, best.number, ayah)
}

/** The sections a search by numbers finds, most exact first. */
private fun quranNumberSections(query: QuranNumberQuery, quran: QuranText): List<ResultSection> {
    val ur = com.satechdev.rafeeqapp.data.AppLanguage.Urdu
    fun u(n: Int) = localNumber(n, ur)
    // Each juz's ayahs, as indexes into the Quran.
    val byJuz = List(31) { mutableListOf<Int>() }
    quran.ayahs.forEachIndexed { i, a -> if (a.juz in 1..30) byJuz[a.juz] += i }
    fun index(surah: Int, ayah: Int): Int? = quran.surahs.getOrNull(surah - 1)?.ayahs?.getOrNull(ayah - 1)?.let { it.number - 1 }
    val n = query.first
    val out = mutableListOf<ResultSection>()
    val b = query.second
    if (b != null) {
        if (query.kind != QuranNumberQuery.Kind.Juz) index(n, b)?.let {
            out += ResultSection(Both("Surah $n, Ayah $b", "سورت ${u(n)}، آیت ${u(b)}"), listOf(Hit.QuranAyah(it, AyahPlace.InSurah)))
        }
        if (query.kind != QuranNumberQuery.Kind.Surah && n in 1..30 && b <= byJuz[n].size) {
            out += ResultSection(Both("Juz $n, Ayah $b", "پارہ ${u(n)}، آیت ${u(b)}"), listOf(Hit.QuranAyah(byJuz[n][b - 1], AyahPlace.InJuz(n, b))))
        }
        return out
    }
    val all = query.kind == QuranNumberQuery.Kind.Any
    if ((all || query.kind == QuranNumberQuery.Kind.Surah) && n in 1..quran.surahs.size) {
        out += ResultSection(Both("Surah $n", "سورت ${u(n)}"), listOf(Hit.SurahHit(quran.surah(n), null)))
    }
    if ((all || query.kind == QuranNumberQuery.Kind.Juz) && n in 1..30) {
        out += ResultSection(Both("Juz $n", "پارہ ${u(n)}"), listOf(Hit.Juz(n)))
    }
    if (!all && query.kind != QuranNumberQuery.Kind.Ayah) return out
    if (n <= quran.ayahs.size) {
        out += ResultSection(Both("Ayah $n of the whole Quran", "پورے قرآن کی آیت ${u(n)}"), listOf(Hit.QuranAyah(n - 1, AyahPlace.InQuran(n))))
    }
    val surahs = quran.surahs.filter { it.ayahs.size >= n }
    if (surahs.isNotEmpty()) {
        out += ResultSection(Both("Ayah $n in each surah", "ہر سورت کی آیت ${u(n)}"), surahs.map { Hit.QuranAyah(it.ayahs[n - 1].number - 1, AyahPlace.InSurah) })
    }
    val juz = (1..30).filter { byJuz[it].size >= n }
    if (juz.isNotEmpty()) {
        out += ResultSection(Both("Ayah $n in each juz", "ہر پارے کی آیت ${u(n)}"), juz.map { Hit.QuranAyah(byJuz[it][n - 1], AyahPlace.InJuz(it, n)) })
    }
    if (all) {
        val sized = quran.surahs.filter { it.ayahs.size == n }
        if (sized.isNotEmpty()) out += ResultSection(Both("Surahs with $n ayahs", "${u(n)} آیات والی سورتیں"), sized.map { Hit.SurahHit(it, null) })
    }
    return out
}

// ---------- Rows ----------

@Composable
private fun Card(onClick: () -> Unit, content: @Composable () -> Unit) {
    Box(Modifier.fillMaxWidth().pressable(onClick, scale = .98f).clip(RoundedCornerShape(14.dp)).background(palette.card).padding(14.dp)) { content() }
}

@Composable
private fun IconRow(icon: Glyph, title: String, subtitle: String?, trailing: String? = null, onClick: () -> Unit) {
    val p = palette
    Card(onClick) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(40.dp).clip(CircleShape).background(p.accent.copy(alpha = .1f)), contentAlignment = Alignment.Center) { AppIcon(icon, p.accent, 22.dp) }
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Txt(title, style(15.sp, p.title, FontWeight.SemiBold), maxLines = 1)
                if (!subtitle.isNullOrEmpty()) Txt(subtitle, style(13.sp, p.subtitle), maxLines = 1)
            }
            if (trailing != null) {
                Spacer(Modifier.width(8.dp))
                Txt(trailing, style(17.sp, p.accent, FontWeight.SemiBold, family = AppFonts.sans))
            }
        }
    }
}

@Composable
private fun FeatureRow(entry: AppEntry, go: SearchGo) {
    val urdu = Settings.language.rtl
    IconRow(entry.icon, entry.title.get(urdu), entry.where.get(urdu)) { Analytics.event("search_feature_opened", "feature" to entry.title.en); entry.go(go) }
}

@Composable
private fun HitRow(hit: Hit, query: String, quran: QuranText?, texts: QuranSearch.Texts?, go: SearchGo) {
    val urdu = Settings.language.rtl
    when (hit) {
        is Hit.Feature -> FeatureRow(hit.entry, go)
        is Hit.Prayer -> PrayerRow(hit.kind, go)
        is Hit.SurahHit -> {
            val s = hit.surah
            IconRow(
                Glyph.QuranSolid,
                "${localNumber(s.number)}. ${if (urdu) SurahNames.urdu[s.number] else s.englishName}",
                listOfNotNull(hit.why?.get(urdu), if (urdu) null else s.englishNameTranslation, "${localNumber(s.ayahs.size)} ${if (urdu) "آیات" else "ayahs"}").joinToString("  ·  "),
            ) { go.push(Route.QuranReader(surah = s.number)) }
        }
        is Hit.Juz -> IconRow(
            Glyph.QuranBookSolid,
            "${if (urdu) "پارہ" else "Juz"} ${localNumber(hit.number)}",
            if (urdu) JuzNames.urdu[hit.number - 1] else JuzNames.english.getOrElse(hit.number - 1) { "" },
        ) { go.push(Route.QuranReader(juz = hit.number)) }
        is Hit.QuranAyah -> {
            val ayah = quran?.ayahs?.getOrNull(hit.index) ?: return
            val surah = quran.surah(ayah.surahNumber)
            val name = if (urdu) SurahNames.urdu[surah.number] else surah.englishName
            val ref = "$name ${localNumber(surah.number)}:${localNumber(ayah.numberInSurah)}"
            // The card says what the numbers found: which surah, juz or place in the Quran.
            val where = when (val place = hit.place) {
                AyahPlace.InSurah -> if (urdu) "$name · سورت ${localNumber(surah.number)}، آیت ${localNumber(ayah.numberInSurah)}" else "$name · Surah ${surah.number}, Ayah ${ayah.numberInSurah}"
                is AyahPlace.InJuz -> if (urdu) "پارہ ${localNumber(place.juz)}، آیت ${localNumber(place.index)} · $ref" else "Juz ${place.juz}, Ayah ${place.index} · $ref"
                is AyahPlace.InQuran -> if (urdu) "قرآن کی آیت ${localNumber(place.number)} · $ref" else "Ayah ${place.number} of the Quran · $ref"
            }
            val field = if (urdu) QuranSearch.Field.Urdu else QuranSearch.Field.English
            val translation = texts?.original?.get(field)?.getOrNull(hit.index)
            VerseCard(where, ayah.text, "", translation?.let { Translation(it, rtl = urdu, transliteration = false) }) {
                go.push(Route.QuranReader(surah = surah.number, ayah = ayah.numberInSurah))
            }
        }
        is Hit.Name -> {
            val n = hit.name
            IconRow(if (n.nabi) Glyph.MuhammadSolid else Glyph.AllahSolid, n.transliteration, n.meaning(urdu), localNumber(n.number)) {
                AsmaFocus.ref = n.ref
                go.push(Route.AsmaDetail(listOf(n.ref), 0, "search-${n.ref}"))
            }
        }
        is Hit.Verse -> {
            val ayah = quran?.ayahs?.getOrNull(hit.index) ?: return
            val surah = quran.surah(ayah.surahNumber)
            // An Arabic match shows the translation in the app's language for context.
            val shownField = if (hit.field == QuranSearch.Field.Arabic) (if (urdu) QuranSearch.Field.Urdu else QuranSearch.Field.English) else hit.field
            val other = texts?.original?.get(shownField)?.getOrNull(hit.index)
            VerseCard(
                "${if (urdu) SurahNames.urdu[surah.number] else surah.englishName} ${localNumber(surah.number)}:${localNumber(ayah.numberInSurah)}",
                ayah.text,
                if (hit.field == QuranSearch.Field.Arabic) query else "",
                other?.let { Translation(it, rtl = shownField == QuranSearch.Field.Urdu, transliteration = shownField == QuranSearch.Field.Transliteration) },
                query,
            ) { go.push(Route.QuranReader(surah = surah.number, ayah = ayah.numberInSurah)) }
        }
    }
}

@Composable
private fun PrayerRow(kind: PrayerKind, go: SearchGo) {
    val urdu = Settings.language.rtl
    val location = Settings.location
    val time = remember(kind, location, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude, Settings.timeFormat) {
        location?.let {
            val day = PrayerDay.of(it, LocalDate.now(), Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
            val t = day.today
            val at: LocalDateTime? = when (kind) {
                PrayerKind.Fajr -> t.fajr.local()
                PrayerKind.Sunrise -> t.sunrise.local()
                PrayerKind.Noon -> t.dhuhr.local().minusMinutes(10)
                PrayerKind.Dhuhr -> t.dhuhr.local()
                PrayerKind.Asr -> t.asr.local()
                PrayerKind.Sunset -> t.maghrib.local().minusMinutes(15)
                PrayerKind.Maghrib, PrayerKind.Iftar -> t.maghrib.local()
                PrayerKind.Isha -> t.isha.local()
                PrayerKind.Sehri -> t.fajr.local().minusMinutes(1)
                PrayerKind.Tahajjud -> day.tahajjudStart
            }
            formatTime(at, Settings.timeFormat, Settings.language)
        }
    }
    IconRow(kind.icon, kind.title.get(urdu), if (location == null) (if (urdu) "مقام منتخب کریں" else "Set your location to see the time") else (if (urdu) "آج" else "Today"), time) {
        if (location == null) showLocationSheet(go.nav) else go.push(Route.PrayerTimes)
    }
}

/** An ayah: where it is, its Arabic (match highlighted), and a translation (match highlighted). */
private class Translation(val text: String, val rtl: Boolean, val transliteration: Boolean)

@Composable
private fun VerseCard(where: String, arabic: String, arabicQuery: String, translation: Translation?, query: String = "", onClick: () -> Unit) {
    val p = palette
    val mark = SpanStyle(color = p.accent, background = p.accent.copy(alpha = .16f), fontWeight = FontWeight.Bold)
    Card(onClick) {
        Column {
            Txt(where, style(12.sp, p.accent, FontWeight.SemiBold), maxLines = 1)
            Spacer(Modifier.height(8.dp))
            BasicTextLine(
                marked(arabic, SearchText.fold(arabicQuery), mark),
                quranStyle(22.sp, p.title, TextAlign.Right).copy(lineHeight = 1.8.em, textDirection = TextDirection.Rtl),
                maxLines = 3,
            )
            if (translation != null) {
                val text = translation.text
                val rtl = translation.rtl
                Spacer(Modifier.height(6.dp))
                BasicTextLine(
                    if (translation.transliteration) marked(text, SearchText.translitRanges(text, SearchText.translitKey(query)), mark)
                    else marked(text, SearchText.fold(query), mark),
                    (if (rtl) style(16.sp, p.subtitle, family = AppFonts.urdu, lineHeight = 1.9f, align = TextAlign.Right) else style(14.sp, p.subtitle, family = AppFonts.sans, lineHeight = 1.4f))
                        .copy(textDirection = if (rtl) TextDirection.Rtl else TextDirection.Ltr),
                    maxLines = 4,
                )
            }
        }
    }
}

@Composable
private fun BasicTextLine(text: AnnotatedString, textStyle: androidx.compose.ui.text.TextStyle, maxLines: Int) {
    androidx.compose.foundation.text.BasicText(text, Modifier.fillMaxWidth(), textStyle, maxLines = maxLines, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
}

/** [text] with every match of the folded [query] highlighted: the phrase, or else each of its words. */
private fun marked(text: String, query: String, mark: SpanStyle): AnnotatedString {
    if (query.isBlank()) return AnnotatedString(text)
    val phrase = SearchText.ranges(text, query)
    val ranges = phrase.ifEmpty {
        query.split(' ').filter { it.length >= 2 }.flatMap { SearchText.ranges(text, it) }.sortedBy { it.first }
    }
    return marked(text, ranges, mark)
}

private fun marked(text: String, ranges: List<IntRange>, mark: SpanStyle): AnnotatedString {
    if (ranges.isEmpty()) return AnnotatedString(text)
    return buildAnnotatedString {
        var at = 0
        for (r in ranges) {
            if (r.first < at) continue
            append(text.substring(at, r.first))
            withStyle(mark) { append(text.substring(r.first, r.last + 1)) }
            at = r.last + 1
        }
        append(text.substring(at))
    }
}

// ---------- The Settings tab's search ----------

/**
 * The Settings tab's search: its settings only, found in loose spellings ("notifcation",
 * "langauge"); when the words together find nothing, what each finds on its own. As the iOS app's.
 */
@Composable
fun SettingsSearchResults(query: String, leave: () -> Unit) {
    val p = palette
    val nav = LocalNavigator.current
    val scope = rememberCoroutineScope()
    val switchTheme = LocalThemeReveal.current
    val context = LocalContext.current
    val go = remember(nav) { SearchGo(nav, scope, switchTheme, context, overlay = false, leave = leave) }
    val entries = appEntries().filter { it.where.en.startsWith("Settings") }
    fun scored(q: String) = entries.map { it to Fuzzy.score(q, it.title.en, it.title.ur, it.keys) }.filter { it.second >= 64 }
    var hits = scored(query)
    val words = query.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
    if (hits.isEmpty() && words.size > 1) {
        val more = mutableListOf<Pair<AppEntry, Int>>()
        for (word in words) for (hit in scored(word)) if (more.none { it.first.title.en == hit.first.title.en }) more += hit
        hits = more
    }
    val found = hits.sortedByDescending { it.second }.map { it.first }
    CenteredList(bottom = TabBottomPadding + if (QuranAudio.state.isVisible) MiniPlayerHeight else 0.dp) {
        if (found.isEmpty()) item(key = "none") {
            Box(Modifier.fillMaxWidth().padding(top = 48.dp), contentAlignment = Alignment.Center) {
                Txt(tr(R.string.noResultsFound), style(15.sp, p.subtitle, align = TextAlign.Center))
            }
        }
        found.forEachIndexed { i, entry ->
            item(key = "hit-${entry.title.en}") {
                if (i > 0) Spacer(Modifier.height(8.dp))
                FeatureRow(entry, go)
            }
        }
    }
}
