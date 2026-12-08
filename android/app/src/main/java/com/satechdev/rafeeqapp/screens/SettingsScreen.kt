package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.Toast
import com.satechdev.rafeeqapp.data.HomeLayout
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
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
    const val PLAY_STORE = "https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp"
    const val REPOSITORY = "https://github.com/teamsazen/Rafeeq"
    const val PRIVACY = "https://rafeeq.teamsazen.com/privacy"
    const val TERMS = "https://rafeeq.teamsazen.com/terms"
    /** The page that sends each phone to its store; what Share this app shares. */
    const val DOWNLOAD = "https://rafeeq.teamsazen.com/download"
    const val SUPPORT_EMAIL = "support@teamsazen.com"
}

private class Row(val icon: Glyph, val title: String, val subtitle: String?, @DrawableRes val mark: Int? = null, val onClick: () -> Unit)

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
            Row(Glyph.Explore, tr(R.string.location), locationLabel()) { Analytics.event("settings_location_screen_opened"); nav.push(Route.Location) },
            Row(Glyph.Palette, tr(R.string.appTheme), themeLabel(Settings.themeMode)) { Analytics.event("settings_theme_screen_opened"); showThemeSheet(scope, switchTheme) },
            Row(Glyph.Tune, tr(R.string.customizeHome), tr(R.string.customizeHomeSubtitle)) { nav.push(Route.CustomizeHome) },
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
        ),
        tr(R.string.settingsSectionAppInfo) to listOf(
            Row(Glyph.PrivacyTip, tr(R.string.privacyPolicy), tr(R.string.privacyPolicySubtitle)) { Analytics.event("settings_privacy_opened"); context.open(Links.PRIVACY) },
            Row(Glyph.Gavel, tr(R.string.termsAndConditions), tr(R.string.termsAndConditionsSubtitle)) { Analytics.event("settings_terms_opened"); context.open(Links.TERMS) },
            Row(Glyph.Description, tr(R.string.licenses), tr(R.string.licensesSubtitle)) { nav.push(Route.Licences) },
            Row(Glyph.Public, tr(R.string.website), tr(R.string.websiteSubtitle), mark = R.drawable.brand_sazen) { Analytics.event("settings_website_opened"); context.open(SAZEN_WEBSITE) },
            Row(Glyph.Tag, tr(R.string.version), "${tr(R.string.versionSubtitle)}  •  ${BuildConfig.VERSION_NAME}") { nav.push(Route.Version) },
        ),
    )

    Column(Modifier.fillMaxSize().background(palette.background)) {
        AppBar(tr(R.string.settings), onBack = onBack) {
            // Debug builds only, as Flutter's kDebugMode action.
            if (BuildConfig.DEBUG) {
                Box(Modifier.size(48.dp).pressable({ nav.push(Route.DeveloperPanel) }, scale = .85f), contentAlignment = Alignment.Center) {
                    AppIcon(Glyph.DeveloperMode, palette.title, 24.dp)
                }
            }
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
                        SettingsCard(row.icon, row.title, row.subtitle, mark = row.mark, onClick = row.onClick)
                    }
                }
            }
            item(key = "more-apps") {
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
        item(key = "countdown-title") { Heading(tr(R.string.homeLayoutCountdown), first = true) }
        item(key = "countdown") {
            SettingsCard(Glyph.Clock, tr(R.string.homeBigCountdown), tr(R.string.homeBigCountdownSubtitle), switch = HomeLayout.bigCountdown) { HomeLayout.bigCountdown = !HomeLayout.bigCountdown }
        }
        item(key = "cards-title") { Heading(tr(R.string.homeLayoutCards)) }
        item(key = "prayer") { SettingsCard(Glyph.Mosque, tr(R.string.homePrayerCard), tr(R.string.homePrayerCardSubtitle), switch = HomeLayout.prayerCard) { HomeLayout.prayerCard = !HomeLayout.prayerCard } }
        item(key = "today") { SettingsCard(Glyph.Twilight, tr(R.string.homeToday), tr(R.string.homeTodaySubtitle), switch = HomeLayout.today) { HomeLayout.today = !HomeLayout.today } }
        item(key = "forbidden") { SettingsCard(Glyph.Sunny, tr(R.string.homeForbiddenSalatTimes), tr(R.string.homeForbiddenSubtitle), switch = HomeLayout.forbidden) { HomeLayout.forbidden = !HomeLayout.forbidden } }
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
    startActivity(Intent.createChooser(send, null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
}
