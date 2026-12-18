package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.data.shareCounted

import androidx.compose.runtime.setValue
import androidx.compose.runtime.getValue
import androidx.compose.foundation.text.input.clearText
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.animation.togetherWith
import androidx.compose.ui.focus.focusRequester
import com.satechdev.rafeeqapp.data.prayer.DayTime

import com.satechdev.rafeeqapp.Toast
import com.satechdev.rafeeqapp.data.HomeLayout
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.style
import com.satechdev.rafeeqapp.LocalThemeReveal
import androidx.compose.runtime.rememberCoroutineScope
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.ui.pressable

import com.satechdev.rafeeqapp.ui.AppIcon

import androidx.compose.ui.Alignment
import androidx.annotation.DrawableRes
import com.satechdev.rafeeqapp.data.audio.QuranAudio

import androidx.compose.foundation.layout.size

import androidx.compose.foundation.layout.Box

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.ThemeMode
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.palette

/** Where Settings and search send people. */
object Links {
    /** The Quran app's Play listing (build.gradle.kts, productFlavors). */
    private const val QURAN_STORE = "https://play.google.com/store/apps/details?id=com.bvoir.quran.qibla.prayer.times.indopak.hijri.calendar.namaz"
    val PLAY_STORE = if (BuildConfig.QURAN) QURAN_STORE else "https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp"
    /** Rafeeq's alone: the Quran app shows no Contribute. */
    const val REPOSITORY = "https://github.com/teamsazen/Rafeeq"
    /** The brand's own site: rafeeq.teamsazen.com, or quran.bvoir.com for the Quran app. */
    private val SITE = if (BuildConfig.QURAN) "https://quran.bvoir.com" else "https://rafeeq.teamsazen.com"
    val PRIVACY = "$SITE/privacy"
    val TERMS = "$SITE/terms"
    /** The page that sends each phone to its store; what Share this app shares. The Quran app has its Play listing. */
    val DOWNLOAD = if (BuildConfig.QURAN) QURAN_STORE else "https://rafeeq.teamsazen.com/download"
    val SUPPORT_EMAIL = "support@teamsazen.com"
    /** Where feedback goes: the Quran app's to bVoir and to us. */
    val FEEDBACK_EMAILS = if (BuildConfig.QURAN) listOf("infoBvoir@gmail.com", SUPPORT_EMAIL) else listOf(SUPPORT_EMAIL)
}

private class Row(val icon: Glyph, val title: String, val subtitle: String?, @DrawableRes val mark: Int? = null, val markColors: Boolean = false, val markTint: Color? = null, val switch: Boolean? = null, val onClick: () -> Unit)

/** The Settings tab, laid out as lib/ui/app_home/home/settings_screen.dart. */
@Composable
fun SettingsScreen(onBack: () -> Unit) {
    val nav = LocalNavigator.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val switchTheme = LocalThemeReveal.current

    val sections = listOf(
        tr(R.string.general) to listOf(
            Row(Glyph.Translate, tr(R.string.language), languageLabel(Settings.language)) { Analytics.event("settings_language_screen_opened"); showLanguageSheet(scope) },
            Row(Glyph.Explore, tr(R.string.location), locationLabel()) { Analytics.event("settings_location_screen_opened"); showLocationSheet(nav) },
            Row(Glyph.Palette, tr(R.string.appTheme), themeLabel(Settings.themeMode)) { Analytics.event("settings_theme_screen_opened"); showThemeSheet(scope, switchTheme) },
            Row(Glyph.Apps, tr(R.string.tabBarStyle), tr(if (HomeLayout.tabIconsOnly) R.string.tabBarIconsOnly else R.string.tabBarLabels)) { showTabBarSheet(scope) },
            Row(Glyph.Search, tr(R.string.searchPlace), tr(searchPlaceLabel(HomeLayout.searchPlace))) { showSearchPlaceSheet(scope) },
            Row(Glyph.Tune, tr(R.string.customizeHome), tr(R.string.customizeHomeSubtitle)) { nav.push(Route.CustomizeHome) },
            Row(Glyph.Vibration, tr(R.string.haptics), tr(R.string.hapticsSubtitle), switch = com.satechdev.rafeeqapp.data.Haptics.on) {
                com.satechdev.rafeeqapp.data.Haptics.set(!com.satechdev.rafeeqapp.data.Haptics.on)
            },
        ),
        tr(R.string.settingsSectionPrayer) to listOf(
            Row(Glyph.Calendar, tr(R.string.hijriCorrection), tr(Settings.hijriCorrection.label)) { Analytics.event("settings_hijri_correction_screen_opened"); showHijriCorrectionSheet(scope) },
            Row(Glyph.Schedule, tr(R.string.timeFormat), tr(Settings.timeFormat.label)) { showTimeFormatSheet(scope) },
            Row(Glyph.Notifications, tr(R.string.notification), tr(R.string.settingsNotificationSubtitle)) { nav.push(Route.NotificationSettings) },
            Row(Glyph.Tune, tr(R.string.advancedOptions), tr(R.string.advancedOptionsSubtitle)) { nav.push(Route.PrayerAdvanced) },
        ),
        tr(R.string.settingsSectionSupport) to listOf(
            Row(Glyph.ChatBubble, tr(R.string.feedback), tr(R.string.feedbackRowSubtitle)) { Analytics.event("settings_feedback_tapped"); nav.push(Route.Feedback) },
            Row(Glyph.StarBorder, tr(R.string.rateThisApp), tr(R.string.rateThisAppSubtitle)) { Analytics.event("settings_rate_app_tapped"); context.open(Links.PLAY_STORE) },
            Row(Glyph.Share, tr(R.string.shareThisApp), tr(R.string.shareThisAppSubtitle)) { Analytics.event("settings_share_app_tapped"); context.shareText(Links.DOWNLOAD) },
            Row(Glyph.Code, tr(R.string.contribute), tr(R.string.contributeSubtitle), mark = R.drawable.brand_github) { context.open(Links.REPOSITORY) },
        ).filter { !BuildConfig.QURAN || it.mark != R.drawable.brand_github },
        tr(R.string.settingsSectionAppInfo) to listOf(
            Row(Glyph.PrivacyTip, tr(R.string.privacyPolicy), tr(R.string.privacyPolicySubtitle)) { Analytics.event("settings_privacy_opened"); context.open(Links.PRIVACY) },
            Row(Glyph.Gavel, tr(R.string.termsAndConditions), tr(R.string.termsAndConditionsSubtitle)) { Analytics.event("settings_terms_opened"); context.open(Links.TERMS) },
            Row(Glyph.Description, tr(R.string.licenses), tr(R.string.licensesSubtitle)) { nav.push(Route.Licences) },
            // The maker's website: Sazen's for Rafeeq, bVoir's (its V in its own blues) for the Quran app.
            Row(Glyph.Public, tr(R.string.website), tr(R.string.websiteSubtitle), mark = if (BuildConfig.QURAN) R.drawable.brand_bvoir else R.drawable.brand_sazen, markColors = BuildConfig.QURAN, markTint = if (palette.dark) Color.White else Color.Black) { Analytics.event("settings_website_opened"); context.open(MAKER_WEBSITE) },
            Row(Glyph.Tag, tr(R.string.version), "${tr(R.string.versionSubtitle)}  •  ${BuildConfig.VERSION_NAME}") { nav.push(Route.Version) },
        ),
    )

    // The tab's own search, over the settings only, as the Qur'an tab's.
    var searching by androidx.compose.runtime.saveable.rememberSaveable { androidx.compose.runtime.mutableStateOf(false) }
    val search = androidx.compose.foundation.text.input.rememberTextFieldState()
    val keyboard = androidx.compose.ui.platform.LocalSoftwareKeyboardController.current
    fun closeSearch() { keyboard?.hide(); searching = false; search.clearText() }
    androidx.activity.compose.BackHandler(searching) { closeSearch() }
    val p = palette
    Column(Modifier.fillMaxSize().background(palette.background)) {
        Column(Modifier.fillMaxWidth().background(p.background).statusBarsPadding()) {
            androidx.compose.foundation.layout.Row(Modifier.fillMaxWidth().height(56.dp), verticalAlignment = Alignment.CenterVertically) {
                BackArrow { if (searching) closeSearch() else onBack() }
                androidx.compose.animation.AnimatedContent(
                    searching,
                    Modifier.weight(1f),
                    transitionSpec = { androidx.compose.animation.fadeIn(androidx.compose.animation.core.tween(150)) togetherWith androidx.compose.animation.fadeOut(androidx.compose.animation.core.tween(150)) },
                    label = "title",
                ) { on ->
                    if (on) {
                        val focus = androidx.compose.runtime.remember { androidx.compose.ui.focus.FocusRequester() }
                        androidx.compose.runtime.LaunchedEffect(Unit) { focus.requestFocus() }
                        androidx.compose.foundation.text.BasicTextField(
                            search,
                            Modifier.fillMaxWidth().focusRequester(focus),
                            textStyle = style(16.sp, p.title, FontWeight.Medium),
                            lineLimits = androidx.compose.foundation.text.input.TextFieldLineLimits.SingleLine,
                            cursorBrush = androidx.compose.ui.graphics.SolidColor(p.accent),
                            keyboardOptions = androidx.compose.foundation.text.KeyboardOptions(imeAction = androidx.compose.ui.text.input.ImeAction.Search),
                            decorator = { field ->
                                Box(Modifier.padding(vertical = 10.dp)) {
                                    if (search.text.isEmpty()) Txt(tr(R.string.settingsSearchHint), style(15.sp, p.subtitle), maxLines = 1)
                                    field()
                                }
                            },
                        )
                    } else {
                        Txt(tr(R.string.settings), style(18.sp, p.title, FontWeight.SemiBold), maxLines = 1)
                    }
                }
                // Debug builds only, as Flutter's kDebugMode action.
                if (BuildConfig.DEBUG && !searching) {
                    Box(Modifier.size(48.dp).pressable({ nav.push(Route.DeveloperPanel) }, scale = .85f), contentAlignment = Alignment.Center) {
                        AppIcon(Glyph.DeveloperMode, palette.title, 24.dp)
                    }
                }
                Box(Modifier.size(48.dp).pressable({ if (searching) closeSearch() else searching = true }, scale = .9f), contentAlignment = Alignment.Center) {
                    AppIcon(if (searching) Glyph.Close else Glyph.Search, p.title, 23.dp)
                }
                Spacer(Modifier.width(2.dp))
            }
            Box(Modifier.fillMaxWidth().height(1.dp).background(p.divider))
        }
        if (searching && search.text.isNotBlank()) {
            SettingsSearchResults(search.text.toString()) { keyboard?.hide() }
            return@Column
        }
        CenteredList(bottom = TabBottomPadding + if (QuranAudio.state.isVisible) MiniPlayerHeight else 0.dp) {
            sections.forEachIndexed { index, (title, rows) ->
                item(key = "title-$index") {
                    if (index > 0) Spacer(Modifier.height(24.dp))
                    SectionTitle(title)
                    Spacer(Modifier.height(12.dp))
                }
                rows.forEachIndexed { rowIndex, row ->
                    item(key = "$index-$rowIndex") {
                        if (rowIndex > 0) Spacer(Modifier.height(8.dp))
                        SettingsCard(row.icon, row.title, row.subtitle, switch = row.switch, mark = row.mark, markColors = row.markColors, markTint = row.markTint, onClick = row.onClick)
                    }
                }
            }
            if (!BuildConfig.QURAN) item(key = "more-apps") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.moreFromSazen))
                Spacer(Modifier.height(12.dp))
                MoreApps()
            }
        }
    }
}

/**
 * The team's other apps at the end of Settings: each one's icon, name and a line on what it
 * is for, so a glance tells what each is. A tap opens it on Google Play.
 */
@Composable
private fun MoreApps() {
    val context = LocalContext.current
    val p = palette
    val rtl = Settings.language.rtl
    val error = tr(R.string.aboutLinkOpenError)
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card)) {
        otherApps.forEachIndexed { i, app ->
            if (i > 0) Box(Modifier.padding(start = 76.dp, end = 12.dp).fillMaxWidth().height(1.dp).background(p.divider))
            androidx.compose.foundation.layout.Row(
                Modifier.fillMaxWidth().pressable({ Analytics.event("other_app_opened", "app" to app.pkg); context.openLink(app.playUrl, error) })
                    .padding(horizontal = 12.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                androidx.compose.foundation.Image(
                    androidx.compose.ui.res.painterResource(app.icon), null,
                    Modifier.size(52.dp).clip(RoundedCornerShape(13.dp)), contentScale = androidx.compose.ui.layout.ContentScale.Crop,
                )
                Spacer(Modifier.width(12.dp))
                Column(Modifier.weight(1f)) {
                    Txt(app.name, style(15.sp, p.title, FontWeight.SemiBold, family = AppFonts.sans), maxLines = 1)
                    Spacer(Modifier.height(3.dp))
                    Txt(if (rtl) app.taglineUr else app.tagline, style(13.sp, p.subtitle, lineHeight = if (rtl) 1.6f else 1.3f), maxLines = 2)
                }
                Spacer(Modifier.width(8.dp))
                AppIcon(Glyph.ChevronRight, p.subtitle, 20.dp, Modifier.graphicsLayer { scaleX = if (rtl) -1f else 1f })
            }
        }
    }
}

/** The prayer settings most people never change: calculation, juristic method, high latitudes. */
@Composable
fun PrayerAdvancedScreen() {
    val nav = LocalNavigator.current
    val scope = rememberCoroutineScope()
    PushedScreen(tr(R.string.advancedOptions)) {
        item { SettingsCard(Glyph.Clock, tr(R.string.calculationMethod), tr(Settings.calcMethod.label)) { Analytics.event("settings_calculation_screen_opened"); nav.push(Route.CalculationMethod) } }
        item { SettingsCard(Glyph.Layers, tr(R.string.juristicMethod), tr(Settings.asrMethod.label)) { Analytics.event("settings_juristic_screen_opened"); showJuristicSheet(scope) } }
        item { SettingsCard(Glyph.Public, tr(R.string.highLatitudeRule), tr(Settings.highLatitude.label)) { Analytics.event("settings_high_latitude_screen_opened"); showHighLatitudeSheet(scope) } }
    }
}

/** Settings › Customize Home: a switch for each part of Home. The dates at the top always show; Explore keeps at least three items. */
@Composable
fun CustomizeHomeScreen() {
    val explore = exploreCatalog()
    val ids = explore.map { it.id }
    val atLeast = tr(R.string.homeExploreMin)
    @Composable
    fun Heading(text: String, first: Boolean = false, note: String? = null) {
        Column {
            if (!first) Spacer(Modifier.height(16.dp))
            SectionTitle(text)
            if (note != null) {
                Spacer(Modifier.height(4.dp))
                Txt(note, style(13.sp, palette.subtitle))
            }
            Spacer(Modifier.height(4.dp))
        }
    }
    PushedScreen(tr(R.string.customizeHome)) {
        // Why some choices can't be changed.
        item(key = "note") {
            LockedNote(tr(R.string.customizeHomeNote))
            Spacer(Modifier.height(4.dp))
        }
        item(key = "countdown-title") { Heading(tr(R.string.homeLayoutCountdown), first = true) }
        item(key = "countdown") {
            // Shown or hidden here; big or slim from a tap on it on Home.
            SettingsCard(Glyph.Clock, tr(R.string.homeShowCountdown), tr(R.string.homeShowCountdownSubtitle), switch = HomeLayout.countdown) { HomeLayout.countdown = !HomeLayout.countdown }
        }
        item(key = "cards-title") { Heading(tr(R.string.homeLayoutCards)) }
        item(key = "prayer") { SettingsCard(Glyph.Mosque, tr(R.string.homePrayerCard), tr(R.string.homePrayerCardSubtitle), switch = HomeLayout.prayerCard) { HomeLayout.prayerCard = !HomeLayout.prayerCard } }
        item(key = "today") { SettingsCard(Glyph.Twilight, tr(R.string.homeToday), tr(R.string.homeTodaySubtitle), switch = HomeLayout.today) { HomeLayout.today = !HomeLayout.today } }
        item(key = "dailyAyah") { SettingsCard(Glyph.QuranSolid, tr(R.string.dailyAyah), tr(R.string.dailyAyahSubtitle), switch = HomeLayout.dailyAyah) { HomeLayout.dailyAyah = !HomeLayout.dailyAyah } }
        item(key = "share") { SettingsCard(Glyph.Share, tr(R.string.homeShareRafeeq), tr(R.string.homeShareSubtitle), switch = HomeLayout.share) { HomeLayout.share = !HomeLayout.share } }
        item(key = "explore-title") { Heading(tr(R.string.homeExplore), note = atLeast) }
        explore.forEach { entry ->
            item(key = "explore-${entry.id}") {
                val on = HomeLayout.shows(entry.id)
                SettingsCard(entry.icon, tr(entry.label), switch = on) {
                    if (!HomeLayout.setExplore(entry.id, !on, ids)) Toast.show(atLeast)
                }
            }
        }
    }
}

/** A note on why a choice can't be changed, an info mark beside it. */
@Composable
fun LockedNote(text: String) {
    val p = palette
    androidx.compose.foundation.layout.Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.accent.copy(alpha = .08f)).padding(12.dp),
        verticalAlignment = Alignment.Top,
    ) {
        AppIcon(Glyph.InfoCircle, p.accent, 18.dp)
        Spacer(Modifier.width(10.dp))
        Txt(text, style(13.sp, p.subtitle, lineHeight = 1.4f), Modifier.weight(1f))
    }
}

/**
 * Customize Today (a long press on Home's Today, then Customize): which times Today lists.
 * The five prayers always show, their switches on and dimmed; sunrise, noon, sunset,
 * Tahajjud, and Suhoor and Iftar (in Ramadan only) can be turned on and off.
 */
@Composable
fun CustomizeTodayScreen() {
    PushedScreen(tr(R.string.customizeToday)) {
        item(key = "note") { LockedNote(tr(R.string.customizeTodayPrayersNote)) }
        item(key = "prayers-title") {
            Spacer(Modifier.height(16.dp))
            SectionTitle(tr(R.string.customizeTodayPrayers))
            Spacer(Modifier.height(4.dp))
        }
        DayTime.entries.filter { it.isPrayer }.forEach { time ->
            item(key = "prayer-${time.id}") { SettingsCard(time.icon, tr(time.label()), switch = true, locked = true) }
        }
        item(key = "more-title") {
            Spacer(Modifier.height(16.dp))
            SectionTitle(tr(R.string.customizeTodayMore))
            Spacer(Modifier.height(4.dp))
        }
        DayTime.entries.filter { !it.isPrayer }.forEach { time ->
            item(key = "more-${time.id}") {
                val on = HomeLayout.showsOnToday(time)
                SettingsCard(time.icon, tr(time.label()), time.subtitle?.let { tr(it) }, switch = on) { HomeLayout.setOnToday(time, !on) }
            }
        }
    }
}

// ---------- Labels, as the Flutter enums' getLabel ----------

@Composable
fun languageLabel(language: AppLanguage) = when (language) {
    AppLanguage.English -> tr(R.string.languageEnglish)
    AppLanguage.Urdu -> tr(R.string.languageUrdu)
}

@Composable
fun themeLabel(mode: ThemeMode) = when (mode) {
    ThemeMode.Light -> tr(R.string.themeModeLight)
    ThemeMode.System -> tr(R.string.themeModeSystem)
    ThemeMode.Dark -> tr(R.string.themeModeDark)
}

@Composable
fun locationLabel(): String {
    val parts = listOfNotNull(Settings.location?.city, Settings.location?.country)
    return if (parts.isEmpty()) tr(R.string.locationNotSet) else parts.joinToString(", ")
}

// ---------- Intents ----------

private fun Context.open(url: String) {
    try {
        startActivity(Intent(Intent.ACTION_VIEW, url.toUri()).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    } catch (_: ActivityNotFoundException) {
    }
}

fun Context.shareText(text: String) {
    val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
    shareCounted(send, com.satechdev.rafeeqapp.data.ShareKind.App, newTask = true)
}
