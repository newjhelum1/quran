package com.satechdev.rafeeqapp

import android.app.Activity
import android.content.res.Configuration
import android.content.res.Resources
import androidx.activity.compose.BackHandler
import androidx.annotation.StringRes
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.AnimatedVisibilityScope
import androidx.compose.animation.ExperimentalSharedTransitionApi
import androidx.compose.animation.SharedTransitionLayout
import androidx.compose.animation.SharedTransitionScope
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.selection.LocalTextSelectionColors
import androidx.compose.foundation.text.selection.TextSelectionColors
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import com.satechdev.rafeeqapp.screens.HomeIntro
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.saveable.rememberSaveable
import com.satechdev.rafeeqapp.screens.SearchOverlay
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.view.WindowCompat
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.ThemeMode
import com.satechdev.rafeeqapp.data.prayer.NotifKey
import com.satechdev.rafeeqapp.screens.AppShell
import com.satechdev.rafeeqapp.screens.NotificationEditorScreen
import com.satechdev.rafeeqapp.screens.NotificationSettingsScreen
import com.satechdev.rafeeqapp.screens.NotificationSoundScreen
import com.satechdev.rafeeqapp.screens.PrayerTimesScreen
import com.satechdev.rafeeqapp.screens.QuranAyahPickerScreen
import com.satechdev.rafeeqapp.screens.QuranSettingsScreen
import com.satechdev.rafeeqapp.screens.TranslationPickerScreen
import com.satechdev.rafeeqapp.screens.QuranSectionPickerScreen
import com.satechdev.rafeeqapp.screens.ReaderScreen
import com.satechdev.rafeeqapp.screens.AyahFocusScreen
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.screens.UpdateReadyDialog
import com.satechdev.rafeeqapp.screens.DeveloperPanelScreen
import com.satechdev.rafeeqapp.screens.DeveloperPrefsScreen
import com.satechdev.rafeeqapp.screens.LicenceDetailScreen
import com.satechdev.rafeeqapp.screens.LicencesScreen
import com.satechdev.rafeeqapp.screens.AsmaDetailScreen
import com.satechdev.rafeeqapp.screens.VersionScreen
import com.satechdev.rafeeqapp.screens.PrayerAdvancedScreen
import com.satechdev.rafeeqapp.screens.CustomizeHomeScreen
import com.satechdev.rafeeqapp.screens.FeedbackScreen
import com.satechdev.rafeeqapp.screens.AyahPictureScreen
import com.satechdev.rafeeqapp.screens.PictureAyahPickerScreen
import com.satechdev.rafeeqapp.screens.PictureSurahPickerScreen
import com.satechdev.rafeeqapp.screens.AsmaListScreen
import com.satechdev.rafeeqapp.screens.ChooseReciterScreen
import com.satechdev.rafeeqapp.screens.HijriCalendarScreen
import com.satechdev.rafeeqapp.screens.NamazGuideScreen
import com.satechdev.rafeeqapp.screens.NamazScreen
import com.satechdev.rafeeqapp.screens.WuduScreen
import com.satechdev.rafeeqapp.screens.MiniPlayerSlot
import com.satechdev.rafeeqapp.screens.PlayerPlace
import com.satechdev.rafeeqapp.screens.SixteenLineIndexScreen
import com.satechdev.rafeeqapp.screens.SixteenLineScreen
import com.satechdev.rafeeqapp.screens.OnboardingScreen
import com.satechdev.rafeeqapp.screens.FirstLaunchNote
import com.satechdev.rafeeqapp.screens.CalculationMethodScreen
import com.satechdev.rafeeqapp.screens.CityPickerScreen
import com.satechdev.rafeeqapp.screens.CountryPickerScreen
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.SheetHost
import com.satechdev.rafeeqapp.ui.SheetBlur.sheetBlur
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.LocalPalette
import com.satechdev.rafeeqapp.ui.LocalUiFont
import com.satechdev.rafeeqapp.ui.Palette
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.util.Locale
import kotlin.math.hypot
import kotlin.math.max

// ---------- Routes ----------

/** Set when onboarding is finished (lib/main.dart). */
const val ONBOARDING_DONE = "onboarding_completed_v2"

sealed interface Route {
    val key: String
    data object Shell : Route { override val key = "shell" }
    data object Onboarding : Route { override val key = "onboarding" }
    data object CalculationMethod : Route { override val key = "calculation-method" }
    data object CountryPicker : Route { override val key = "country-picker" }
    data object CityPicker : Route { override val key = "city-picker" }

    /** The reader at a surah or juz, optionally scrolled to an ayah of the surah. */
    data class QuranReader(val surah: Int? = null, val juz: Int? = null, val ayah: Int? = null) : Route {
        override val key = "reader-${surah ?: "j$juz"}"
    }
    /** [audio]: the choice is played, from Ayah Focus, rather than opened in the reader. */
    data class QuranSectionPicker(val juz: Boolean, val audio: Boolean = false) : Route { override val key = "section-picker-$juz-$audio" }
    data class QuranAyahPicker(val audio: Boolean = false) : Route { override val key = "ayah-picker-$audio" }
    data object QuranSettings : Route { override val key = "quran-settings" }
    data object AyahFocus : Route { override val key = "ayah-focus" }
    data object HijriCalendar : Route { override val key = "hijri-calendar" }
    data class AsmaList(val nabi: Boolean) : Route { override val key = "asma-list-$nabi" }
    // Each tab its own key, so opening Eid from search is not restored to the last tab seen.
    data class Namaz(val tab: Int = 0) : Route { override val key = "namaz-$tab" }
    data object Licences : Route { override val key = "licences" }
    data class LicenceDetail(val index: Int) : Route { override val key = "licence-$index" }
    data object DeveloperPanel : Route { override val key = "developer" }
    data object DeveloperPrefs : Route { override val key = "developer-prefs" }
    data object Version : Route { override val key = "version" }
    data object PrayerAdvanced : Route { override val key = "prayer-advanced" }
    data object CustomizeHome : Route { override val key = "customize-home" }
    data object CustomizeToday : Route { override val key = "customize-today" }
    data object Feedback : Route { override val key = "feedback" }
    data object Insights : Route { override val key = "insights" }
    data object NamazGuide : Route { override val key = "namaz-guide" }
    data object Wudu : Route { override val key = "wudu" }
    /** [refs] are AsmaName.ref, the list to swipe through; [hero] the tab it was opened from. */
    data class AsmaDetail(val refs: List<String>, val index: Int, val hero: String) : Route { override val key = "asma-$hero-${refs.getOrNull(index)}" }
    data object ChooseReciter : Route { override val key = "choose-reciter" }
    /** [forPicture]: the choice is for the Ayah Picture, not the reader's setting. */
    data class TranslationPicker(val forPicture: Boolean = false) : Route { override val key = "translation-picker-$forPicture" }
    data class AyahPicture(val surah: Int? = null, val ayah: Int? = null, val asma: Int? = null, val nabi: Boolean = false) : Route { override val key = "ayah-picture-$surah-$ayah-$asma-$nabi" }
    data object PictureSurahPicker : Route { override val key = "picture-surah" }
    data object PictureAyahPicker : Route { override val key = "picture-ayah" }
    data object SixteenLine : Route { override val key = "sixteen-line" }
    data class SixteenLineIndex(val page: Int) : Route { override val key = "sixteen-line-index" }
    data object PrayerTimes : Route { override val key = "prayer-times" }
    data object NotificationSettings : Route { override val key = "notification-settings" }
    data class NotificationEditor(val notifKey: NotifKey) : Route { override val key = "notification-${notifKey.stored}" }
    data class NotificationSound(val notifKey: NotifKey) : Route { override val key = "notification-sound-${notifKey.stored}" }

    /** A screen that is still Flutter only; it arrives in a later phase. */
}

/** A tiny back stack: push goes deeper, back pops. No navigation library needed (from 99 Names). */
class Navigator(start: Route) {
    val stack = mutableStateListOf(start)
    var forward by mutableStateOf(true); private set

    /** The bottom bar's tab while [Route.Shell] is showing. */
    var tab by mutableIntStateOf(0)

    fun push(route: Route) { forward = true; stack.add(route) }
    fun pop() { if (stack.size > 1) { forward = false; stack.removeAt(stack.lastIndex) } }

    /** Starts over at [route], with nothing to go back to (onboarding into the app). */
    fun reset(route: Route) { forward = true; stack.clear(); stack.add(route) }
}

val LocalNavigator = compositionLocalOf<Navigator> { error("No navigator") }

// ---------- Strings in the app's language ----------

/** The app's resources in its own language, which can differ from the phone's. */
val LocalStrings = staticCompositionLocalOf<Resources> { error("No strings") }

@Composable
@ReadOnlyComposable
fun tr(@StringRes id: Int): String = LocalStrings.current.getString(id)

@Composable
@ReadOnlyComposable
fun tr(@StringRes id: Int, vararg args: Any): String = LocalStrings.current.getString(id, *args)

// ---------- Hero (shared element) scopes ----------

@OptIn(ExperimentalSharedTransitionApi::class)
val LocalSharedScope = compositionLocalOf<SharedTransitionScope?> { null }
val LocalAnimScope = compositionLocalOf<AnimatedVisibilityScope?> { null }

/** Lets an element fly between the screen it was tapped on and the next one. */
@OptIn(ExperimentalSharedTransitionApi::class)
@Composable
fun Modifier.hero(key: String): Modifier {
    val shared = LocalSharedScope.current ?: return this
    val anim = LocalAnimScope.current ?: return this
    return with(shared) {
        this@hero.sharedBounds(
            rememberSharedContentState(key),
            anim,
            enter = fadeIn(tween(AppMotion.PAGE)),
            exit = fadeOut(tween(AppMotion.PAGE)),
            boundsTransform = { _, _ -> tween(AppMotion.PAGE, easing = AppMotion.drawer) },
            resizeMode = SharedTransitionScope.ResizeMode.scaleToBounds(ContentScale.Fit, Alignment.Center),
        )
    }
}

// ---------- Theme reveal ----------

/**
 * Animates a light/dark switch: a snapshot of the old theme sits on top while
 * a circle of the new theme grows out from where the user last tapped (from 99 Names).
 */
class ThemeReveal {
    var snapshot by mutableStateOf<ImageBitmap?>(null)
    var origin = Offset.Zero
    val progress = Animatable(0f)
}

val LocalThemeReveal = compositionLocalOf<(ThemeMode) -> Unit> { { Settings.setThemeMode(it) } }

// ---------- Toast ----------

/** True while a screen paints a dark night sky under the status bar (Home's countdown). */
object StatusBar {
    /** True while a dark sky (Home's countdown at night) is behind the status bar. */
    var night by mutableStateOf(false)

    /** True while Home's countdown sky is behind the status bar, night or dawn. */
    var sky by mutableStateOf(false)

}

object Toast {
    var message by mutableStateOf<String?>(null); private set
    var id by mutableIntStateOf(0); private set
    fun show(text: String) { message = text; id++ }
    fun clear() { message = null }
}

/** Status and navigation bar icons that read on the current theme. */
@Composable
private fun SystemBarIcons(dark: Boolean) {
    val view = LocalView.current
    val night = StatusBar.night
    SideEffect {
        val window = (view.context as? Activity)?.window ?: return@SideEffect
        WindowCompat.getInsetsController(window, view).apply {
            isAppearanceLightStatusBars = !dark && !night
            isAppearanceLightNavigationBars = !dark
        }
    }
}

@OptIn(ExperimentalSharedTransitionApi::class)
@Composable
fun AppRoot() {
    val systemDark = isSystemInDarkTheme()
    fun isDark(mode: ThemeMode) = when (mode) {
        ThemeMode.System -> systemDark
        ThemeMode.Light -> false
        ThemeMode.Dark -> true
    }
    val dark = isDark(Settings.themeMode)
    val p = if (dark) Palette.Dark else Palette.Light
    val language = Settings.language
    // The Flutter app's flag, so people who finished onboarding there skip it.
    val nav = remember { Navigator(if (Settings.flag(ONBOARDING_DONE)) Route.Shell else Route.Onboarding) }
    val holder = rememberSaveableStateHolder()
    val reveal = remember { ThemeReveal() }
    val layer = rememberGraphicsLayer()
    val scope = rememberCoroutineScope()
    val reduce = reducedMotion()

    val context = LocalContext.current
    val configuration = LocalConfiguration.current
    val strings = remember(language, configuration) {
        val config = Configuration(configuration).apply { setLocale(Locale.forLanguageTag(language.code)) }
        context.createConfigurationContext(config).resources
    }

    val switchTheme: (ThemeMode) -> Unit = { mode ->
        if (isDark(mode) == dark || reveal.snapshot != null) {
            Settings.setThemeMode(mode)
        } else {
            scope.launch {
                reveal.snapshot = runCatching { layer.toImageBitmap() }.getOrNull()
                Settings.setThemeMode(mode)
                reveal.progress.snapTo(0f)
                reveal.progress.animateTo(1f, tween(if (reduce) 250 else 620, easing = AppMotion.easeOut))
                reveal.snapshot = null
            }
        }
    }

    SystemBarIcons(dark)
    BackHandler(nav.stack.size > 1) { nav.pop() }

    CompositionLocalProvider(
        LocalPalette provides p,
        LocalNavigator provides nav,
        LocalStrings provides strings,
        LocalUiFont provides if (language == AppLanguage.Urdu) AppFonts.urdu else AppFonts.sans,
        LocalLayoutDirection provides if (language.rtl) LayoutDirection.Rtl else LayoutDirection.Ltr,
        LocalThemeReveal provides switchTheme,
        // Haptics are off on Android unless turned on in Settings.
        androidx.compose.ui.platform.LocalHapticFeedback provides
            if (com.satechdev.rafeeqapp.data.Haptics.on) androidx.compose.ui.platform.LocalHapticFeedback.current else com.satechdev.rafeeqapp.data.Haptics.Silent,
        LocalTextSelectionColors provides TextSelectionColors(p.accent, p.accent.copy(alpha = .3f)),
    ) {
        Box(
            Modifier
                .fillMaxSize()
                .background(p.background)
                .pointerInput(Unit) {
                    awaitPointerEventScope {
                        while (true) {
                            val e = awaitPointerEvent(PointerEventPass.Initial)
                            e.changes.firstOrNull()?.let { if (it.pressed) reveal.origin = it.position }
                        }
                    }
                },
        ) {
            Box(
                Modifier.fillMaxSize().sheetBlur().drawWithContent {
                    layer.record { this@drawWithContent.drawContent() }
                    drawLayer(layer)
                },
            ) {
                // Each screen (or tab) shown, under its Flutter analytics name.
        val shown = screenName(nav.stack.last(), nav.tab)
        LaunchedEffect(shown) { Analytics.screen(shown) }
        SharedTransitionLayout {
                    AnimatedContent(
                        nav.stack.last(),
                        transitionSpec = {
                            val dur = AppMotion.PAGE
                            // Pages come in from the reading end: the right in English, the left in Urdu.
                            val sign = if (language.rtl) -1 else 1
                            if (nav.forward) {
                                slideInHorizontally(tween(dur, easing = AppMotion.drawer)) { it * sign } togetherWith
                                    slideOutHorizontally(tween(dur, easing = AppMotion.drawer)) { -it * sign / 3 } +
                                    fadeOut(tween(dur), .6f)
                            } else {
                                slideInHorizontally(tween(dur, easing = AppMotion.drawer)) { -it * sign / 3 } +
                                    fadeIn(tween(dur), .6f) togetherWith
                                    slideOutHorizontally(tween(dur, easing = AppMotion.drawer)) { it * sign }
                            }.apply { targetContentZIndex = if (nav.forward) 1f else -1f }
                        },
                        contentKey = { it.key },
                        label = "nav",
                    ) { route ->
                        CompositionLocalProvider(
                            LocalSharedScope provides this@SharedTransitionLayout,
                            LocalAnimScope provides this,
                        ) {
                            holder.SaveableStateProvider(route.key) {
                                Box(Modifier.fillMaxSize().background(palette.background)) {
                                    when (route) {
                                        Route.Shell -> AppShell()
                                        Route.Onboarding -> OnboardingScreen()
                                        Route.CalculationMethod -> CalculationMethodScreen()
                                        Route.CountryPicker -> CountryPickerScreen()
                                        Route.CityPicker -> CityPickerScreen()
                                        is Route.QuranReader -> ReaderScreen(route)
                                        is Route.QuranSectionPicker -> QuranSectionPickerScreen(route.juz, route.audio)
                                        is Route.QuranAyahPicker -> QuranAyahPickerScreen(route.audio)
                                        Route.QuranSettings -> QuranSettingsScreen()
                                        Route.AyahFocus -> AyahFocusScreen()
                                        Route.HijriCalendar -> HijriCalendarScreen()
                                        is Route.AsmaList -> AsmaListScreen(route.nabi)
                                        is Route.Namaz -> NamazScreen(route.tab)
                                        Route.Licences -> LicencesScreen()
                                        is Route.LicenceDetail -> LicenceDetailScreen(route.index)
                                        Route.DeveloperPanel -> DeveloperPanelScreen()
                                        Route.DeveloperPrefs -> DeveloperPrefsScreen()
                                        Route.Version -> VersionScreen()
                                        Route.PrayerAdvanced -> PrayerAdvancedScreen()
                                        Route.CustomizeHome -> CustomizeHomeScreen()
                                        Route.CustomizeToday -> com.satechdev.rafeeqapp.screens.CustomizeTodayScreen()
                                        Route.Feedback -> FeedbackScreen()
                                        Route.Insights -> com.satechdev.rafeeqapp.screens.InsightsScreen()
                                        Route.NamazGuide -> NamazGuideScreen()
                                        Route.Wudu -> WuduScreen()
                                        is Route.AsmaDetail -> AsmaDetailScreen(route)
                                        Route.ChooseReciter -> ChooseReciterScreen()
                                        is Route.TranslationPicker -> TranslationPickerScreen(route.forPicture)
                                        is Route.AyahPicture -> AyahPictureScreen(route)
                                        Route.PictureSurahPicker -> PictureSurahPickerScreen()
                                        Route.PictureAyahPicker -> PictureAyahPickerScreen()
                                        Route.SixteenLine -> SixteenLineScreen()
                                        is Route.SixteenLineIndex -> SixteenLineIndexScreen(route.page)
                                        Route.PrayerTimes -> PrayerTimesScreen()
                                        Route.NotificationSettings -> NotificationSettingsScreen()
                                        is Route.NotificationEditor -> NotificationEditorScreen(route.notifKey)
                                        is Route.NotificationSound -> NotificationSoundScreen(route.notifKey)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // The old theme, with a growing circular hole showing the new one.
            reveal.snapshot?.let { image ->
                Canvas(Modifier.fillMaxSize()) {
                    val t = reveal.progress.value
                    val o = reveal.origin
                    val far = listOf(Offset.Zero, Offset(size.width, 0f), Offset(0f, size.height), Offset(size.width, size.height))
                        .maxOf { hypot(it.x - o.x, it.y - o.y) }
                    val hole = Path().apply {
                        fillType = PathFillType.EvenOdd
                        addRect(Rect(Offset.Zero, size))
                        addOval(Rect(o, max(far * t, .01f)))
                    }
                    if (reduce) {
                        drawImage(image, alpha = 1 - t)
                    } else {
                        clipPath(hole) { drawImage(image) }
                    }
                }
            }

            // The player floats over pushed screens; the tabs and the reader place it themselves.
            val top = nav.stack.last()
            val ownSlot = top == Route.Shell || top is Route.QuranReader || top == Route.AyahFocus || top == Route.Onboarding || top == Route.SixteenLine || top is Route.SixteenLineIndex
            MiniPlayerSlot(PlayerPlace.Elsewhere, Modifier.align(Alignment.BottomCenter).sheetBlur(), overlay = true, show = !ownSlot)

            FirstLaunchNote(onHome = top == Route.Shell)
            SearchOverlay()
            SheetHost()

            // The ayah of the day's notification: back to Home, which scrolls to the ayah.
            LaunchedEffect(DailyAyah.requests) {
                if (DailyAyah.requests > 0 && nav.stack.first() == Route.Shell) {
                    nav.reset(Route.Shell)
                    nav.tab = 0
                }
            }

            UpdateReadyDialog()
            ToastHost(Modifier.align(Alignment.BottomCenter))
        }
    }
}

@Composable
private fun ToastHost(modifier: Modifier) {
    val p = palette
    val text = Toast.message
    LaunchedEffect(Toast.id) {
        if (text != null) { delay(2200); Toast.clear() }
    }
    AnimatedVisibility(
        text != null,
        modifier.navigationBarsPadding().padding(bottom = 96.dp, start = 24.dp, end = 24.dp),
        enter = slideInVertically(tween(260, easing = AppMotion.easeOut)) { it } + fadeIn(),
        exit = slideOutVertically(tween(180)) { it / 2 } + fadeOut(tween(180)),
    ) {
        Box(Modifier.background(p.title, RoundedCornerShape(50)).padding(horizontal = 20.dp, vertical = 12.dp)) {
            Txt(text ?: "", style(14.sp, p.background, FontWeight.Medium))
        }
    }
}
