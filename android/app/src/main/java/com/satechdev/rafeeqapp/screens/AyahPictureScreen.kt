package com.satechdev.rafeeqapp.screens

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import com.satechdev.rafeeqapp.ui.AppMotion
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import androidx.core.content.FileProvider
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.ShareKind
import com.satechdev.rafeeqapp.data.shareCounted
import com.satechdev.rafeeqapp.data.quran.Ayah
import com.satechdev.rafeeqapp.data.quran.Edition
import com.satechdev.rafeeqapp.data.quran.Editions
import com.satechdev.rafeeqapp.data.quran.QuranStore
import com.satechdev.rafeeqapp.data.quran.SurahNames
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.CalligraphyMark
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Spinner
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localDigits
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.quranArabicStyle
import com.satechdev.rafeeqapp.ui.quranText
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

/** Choices made in the picture maker's pickers, read back when it shows again (Flutter pops a result). */
object PicturePick {
    var surah by mutableStateOf<Int?>(null)
    var ayah by mutableStateOf<Int?>(null)
    var edition by mutableStateOf<String?>(null)

    /** The ones the pickers mark as chosen. */
    var current by mutableStateOf(Triple(1, 1, ""))
}

private val SHARE_TEXT = if (BuildConfig.QURAN) "Shared From Quran: Qibla & Prayer Times.\n\nYou Can Also Install The App: ${Links.PLAY_STORE}"
else "Shared From Rafeeq - Muslim Companion, Islamic App For Muslims.\n\n" +
    "You Can Also Install The App: https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp"

/**
 * Makes a picture of an ayah, or of one of the names, to share: the picture held in the top
 * part, so every change shows as it is made, and under it, scrolling on their own, its style,
 * shape, what it shows and which ayah and translation. Share is in the app bar. The picture is
 * laid out the way its translation reads (right to left for Urdu and the like).
 */
@Composable
fun AyahPictureScreen(route: Route.AyahPicture) {
    val nav = LocalNavigator.current
    val context = LocalContext.current
    val p = palette
    val scope = rememberCoroutineScope()
    val asmaNumber = route.asma
    var surah by rememberSaveable { mutableStateOf(route.surah ?: 1) }
    var ayahNumber by rememberSaveable { mutableStateOf(route.ayah ?: 1) }
    var showArabic by rememberSaveable { mutableStateOf(true) }
    var showTranslation by rememberSaveable { mutableStateOf(true) }
    var editionId by rememberSaveable { mutableStateOf<String?>(null) }
    var sharing by remember { mutableStateOf(false) }
    var style by remember { mutableStateOf(PictureStyle.of(Settings.string(PICTURE_STYLE))) }
    var ratio by remember { mutableStateOf(PictureRatio.of(Settings.string(PICTURE_RATIO))) }

    // Picks made while away.
    LaunchedEffect(PicturePick.surah, PicturePick.ayah, PicturePick.edition) {
        PicturePick.surah?.let { surah = it; ayahNumber = 1 }
        PicturePick.ayah?.let { ayahNumber = it }
        PicturePick.edition?.let { editionId = it }
        PicturePick.surah = null; PicturePick.ayah = null; PicturePick.edition = null
    }

    var quran by remember { mutableStateOf(QuranStore.cached) }
    var names by remember { mutableStateOf(AsmaStore.cached(route.nabi)) }
    var editions by remember { mutableStateOf<List<Edition>?>(null) }
    LaunchedEffect(Unit) {
        if (asmaNumber != null) {
            if (names == null) names = AsmaStore.get(context, route.nabi)
        } else {
            if (quran == null) quran = QuranStore.get(context)
            editions = runCatching { Editions.list() }.getOrNull()
        }
    }
    val edition = editionId ?: Settings.quranView.translationEditionId

    val asma = asmaNumber?.let { n -> names?.firstOrNull { it.number == n } }
    val text = quran
    val ayah: Ayah? = text?.surah(surah.coerceIn(1, 114))?.ayahs?.let { a -> a.firstOrNull { it.numberInSurah == ayahNumber } ?: a.first() }
    var translation by remember { mutableStateOf<Map<Int, String>?>(null) }
    var loadingTranslation by remember { mutableStateOf(false) }
    LaunchedEffect(surah, edition, asmaNumber) {
        if (asmaNumber != null) return@LaunchedEffect
        loadingTranslation = true
        translation = runCatching { Editions.surah(context, surah, edition) }.getOrNull()
        loadingTranslation = false
    }
    SideEffect { PicturePick.current = Triple(surah, ayahNumber, edition) }

    val layer = rememberGraphicsLayer()
    fun share() {
        sharing = true
        scope.launch {
            runCatching {
                val bitmap = layer.toImageBitmap().asAndroidBitmap()
                sharePicture(context, bitmap)
            }
            sharing = false
        }
    }

    Column(Modifier.fillMaxSize().background(p.background)) {
        AppBar(tr(if (asmaNumber == null) R.string.homeAyahPicture else if (route.nabi) R.string.asmaunnabiPicture else R.string.asmaPicture), onBack = nav::pop) {
            Box(Modifier.size(48.dp).pressable(if (sharing) null else ::share, scale = .85f), contentAlignment = Alignment.Center) {
                if (sharing) Spinner(p.accent, 20.dp, 2.dp) else AppIcon(Glyph.CupertinoShare, p.accent, 24.dp)
            }
        }
        val ready = if (asmaNumber != null) asma != null else ayah != null
        if (!ready) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Spinner(p.accent, 36.dp, 3.dp) }
            return@Column
        }
        BoxWithConstraints(Modifier.fillMaxSize()) {
            val (w, h) = ratio.fit((maxWidth.value - 48).coerceIn(120f, 520f), (maxHeight.value * .46f).coerceAtLeast(120f))
            val width by animateDpAsState(w.dp, tween(AppMotion.PAGE), label = "width")
            val height by animateDpAsState(h.dp, tween(AppMotion.PAGE), label = "height")
            Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
                // A torn sheet is drawn on nothing, with its own shadow; the rest are cards.
                val shape = RoundedCornerShape(if (style.transparent) 0.dp else 20.dp)
                Box(
                    Modifier.padding(top = 8.dp, bottom = 14.dp).size(width, height)
                        .shadow(if (style.transparent) 0.dp else 10.dp, shape, clip = false)
                        .clip(shape),
                ) {
                    Box(
                        Modifier.fillMaxSize().drawWithContent {
                            layer.record { this@drawWithContent.drawContent() }
                            drawLayer(layer)
                        },
                    ) {
                        if (asma != null) {
                            // A name's meaning is in the app's language.
                            val urdu = Settings.language.rtl
                            PictureCard(
                                arabic = asma.name,
                                translation = listOf(asma.meaning(urdu), asma.description(urdu)).filter { it.isNotBlank() }.joinToString("\n\n"),
                                translationRtl = urdu,
                                reference = if (urdu) "${if (asma.nabi) "اسماء النبی ﷺ" else "اسماء الحسنیٰ"} ${localDigits(asma.number.toString(), com.satechdev.rafeeqapp.data.AppLanguage.Urdu)}" else "${if (asma.nabi) "Asma un Nabi ﷺ" else "Asma'ul Husna"} ${asma.number}",
                                showArabic = showArabic,
                                showTranslation = showTranslation,
                                loading = false,
                                style = style,
                                key = asma.ref,
                            )
                        } else if (ayah != null) {
                            val ref = "${ayah.surahNumber}:${ayah.numberInSurah}"
                            // An ayah's picture is laid out the way its translation reads.
                            val rtl = edition.substringBefore('.').lowercase() in rtlLanguages
                            PictureCard(
                                arabic = quranText(ayah),
                                translation = translation?.get(ayah.number),
                                translationRtl = rtl,
                                reference = if (rtl) "القرآن ${localDigits(ref, com.satechdev.rafeeqapp.data.AppLanguage.Urdu)}" else "Qur'an $ref",
                                showArabic = showArabic,
                                showTranslation = showTranslation,
                                loading = showTranslation && loadingTranslation,
                                style = style,
                                key = "ayah-${ayah.number}-$edition",
                            )
                        }
                    }
                }
                // The options run under a soft edge rather than a hard cut below the picture.
                LazyColumn(
                    Modifier.widthIn(max = 760.dp).fillMaxWidth().weight(1f)
                        .graphicsLayer { compositingStrategy = CompositingStrategy.Offscreen }
                        .drawWithContent {
                            drawContent()
                            drawRect(Brush.verticalGradient(0f to Color.Transparent, 1f to Color.Black, endY = 14.dp.toPx()), blendMode = BlendMode.DstIn)
                        },
                    contentPadding = PaddingValues(start = 12.dp, top = 4.dp, end = 12.dp, bottom = playerAwareBottom),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    item(key = "styleTitle") { PictureSectionTitle(tr(R.string.pictureStyle)) }
                    item(key = "styles") {
                        PictureStylePicker(style) { style = it; Settings.setString(PICTURE_STYLE, it.name) }
                    }
                    item(key = "sizeTitle") { PictureSectionTitle(tr(R.string.pictureSize)) }
                    item(key = "sizes") {
                        PictureRatioPicker(ratio) { ratio = it; Settings.setString(PICTURE_RATIO, it.name) }
                    }
                    item(key = "showTitle") { PictureSectionTitle(tr(R.string.pictureShow)) }
                    // One of Arabic and translation always stays on.
                    item(key = "arabic") {
                        SettingsCard(Glyph.TextFields, tr(R.string.showArabic), tr(if (asma != null) R.string.includeArabicName else R.string.includeArabicAyah), switch = showArabic) {
                            if (!showArabic || showTranslation) showArabic = !showArabic
                        }
                    }
                    item(key = "translation") {
                        SettingsCard(
                            Glyph.TranslateRounded,
                            tr(if (asma != null) R.string.showMeaning else R.string.showTranslation),
                            tr(if (asma != null) R.string.includeNameMeaning else R.string.includeTranslation),
                            switch = showTranslation,
                        ) { if (!showTranslation || showArabic) showTranslation = !showTranslation }
                    }
                    if (asma == null && ayah != null && (showArabic || showTranslation)) {
                        item(key = "ayahTitle") { PictureSectionTitle(tr(R.string.pictureAyahSection)) }
                        if (showArabic) {
                            item(key = "surah") {
                                val title = if (Settings.language.rtl) "${localNumber(surah)} - ${SurahNames.urdu[surah]}" else "$surah - ${text.surah(surah).englishName}"
                                PickerTile(title, selected = false, subtitle = tr(R.string.chooseSurah)) { nav.push(Route.PictureSurahPicker) }
                            }
                            item(key = "ayah") {
                                PickerTile(tr(R.string.ayahNumber, localNumber(ayah.numberInSurah)), selected = false, subtitle = tr(R.string.jumpToAyah)) { nav.push(Route.PictureAyahPicker) }
                            }
                        }
                        if (showTranslation) {
                            item(key = "edition") {
                                val e = editions?.firstOrNull { it.identifier == edition }
                                val name = e?.let { if (Settings.language.rtl) it.name else it.englishName } ?: edition
                                PickerTile(name, selected = false, subtitle = tr(R.string.translationEdition)) { nav.push(Route.TranslationPicker(forPicture = true)) }
                            }
                        }
                    }
                }
            }
        }
    }
}

private const val PICTURE_STYLE = "pictureStyle"
private const val PICTURE_RATIO = "pictureRatio"

@Composable
private fun PictureSectionTitle(text: String) {
    Box(Modifier.padding(start = 4.dp, top = 8.dp)) { SectionTitle(text) }
}

/** The styles as small tiles of themselves in a row that scrolls sideways, the chosen one ringed and ticked. */
@Composable
private fun PictureStylePicker(selected: PictureStyle, onPick: (PictureStyle) -> Unit) {
    val p = palette
    LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        items(PictureStyle.entries.size) { i ->
            val option = PictureStyle.entries[i]
            val chosen = option == selected
            val ring by animateColorAsState(if (chosen) p.accent else Color.Transparent, tween(AppMotion.FAST), label = "ring")
            Column(
                Modifier.width(64.dp).pressable({ onPick(option) }, scale = .94f)
                    .semantics { this.selected = chosen; role = Role.RadioButton },
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Box(Modifier.size(52.dp).border(2.dp, ring, RoundedCornerShape(14.dp)).padding(3.dp)) {
                    Box(Modifier.fillMaxSize().clip(RoundedCornerShape(11.dp)).background(p.card), contentAlignment = Alignment.Center) {
                        PictureBackdrop(option)
                        androidx.compose.animation.AnimatedVisibility(chosen, enter = scaleIn() + fadeIn(), exit = scaleOut() + fadeOut()) {
                            AppIcon(Glyph.CheckMark, option.ink, 16.dp)
                        }
                    }
                }
                Spacer(Modifier.height(6.dp))
                Txt(tr(option.title), style(12.sp, if (chosen) p.accent else p.subtitle, if (chosen) FontWeight.SemiBold else FontWeight.Normal), maxLines = 1)
            }
        }
    }
}

/** The shapes, side by side in one rounded bar; the chosen one filled. */
@Composable
private fun PictureRatioPicker(selected: PictureRatio, onPick: (PictureRatio) -> Unit) {
    val p = palette
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card).padding(4.dp)) {
        PictureRatio.entries.forEach { option ->
            val chosen = option == selected
            val fill by animateColorAsState(if (chosen) p.selectedCard else Color.Transparent, tween(AppMotion.FAST), label = "fill")
            Box(
                Modifier.weight(1f).height(36.dp).clip(RoundedCornerShape(9.dp)).background(fill)
                    .pressable({ onPick(option) }, scale = .96f)
                    .semantics { this.selected = chosen; role = Role.RadioButton },
                contentAlignment = Alignment.Center,
            ) {
                Txt(option.label, style(14.sp, if (chosen) p.selectedTitle else p.title, if (chosen) FontWeight.SemiBold else FontWeight.Medium))
            }
        }
    }
}

/**
 * The card, in its style: Arabic and translation sized to fit, the reference in a top corner
 * and the mark in the opposite bottom one, set the way the translation reads. A new ayah or
 * name crossfades in.
 */
@Composable
private fun PictureCard(
    arabic: String,
    translation: String?,
    translationRtl: Boolean,
    reference: String,
    showArabic: Boolean,
    showTranslation: Boolean,
    loading: Boolean,
    style: PictureStyle,
    key: String,
) {
    val hasArabic = showArabic && arabic.isNotBlank()
    val hasTranslation = showTranslation && !translation.isNullOrBlank()
    androidx.compose.runtime.CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        BoxWithConstraints(Modifier.fillMaxSize()) {
            // Sized by the card's area, so a tall or wide one reads as well as a square.
            val inner = kotlin.math.sqrt(maxWidth.value * maxHeight.value) - 80
            val edge = style.inset(minOf(maxWidth.value, maxHeight.value)).dp
            val arabicMax = (inner * .13f).coerceIn(22f, 42f)
            val translationMax = (inner * .065f).coerceIn(12f, 20f) + if (translationRtl) 3 else 0
            PictureBackdrop(style)
            AnimatedContent(
                Triple(key, hasArabic to hasTranslation, loading),
                transitionSpec = { fadeIn(tween(260)) togetherWith fadeOut(tween(160)) },
                label = "picture",
                modifier = Modifier.fillMaxSize().padding(edge).padding(start = 12.dp, top = 32.dp, end = 12.dp, bottom = 48.dp),
            ) { (_, shown, isLoading) ->
                val (a, t) = shown
                if (isLoading) {
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Spinner(style.ink, 24.dp, 2.dp) }
                    return@AnimatedContent
                }
                // Space shared by how much each has to say.
                val arabicLoad = arabic.length * 1.25f
                val translationLoad = translation?.length ?: 0
                val arabicFlex = if (a && t) ((arabicLoad / (arabicLoad + translationLoad)) * 10).let { Math.round(it) }.coerceIn(3, 7) else 1
                Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.Center) {
                    if (a) {
                        BasicText(
                            arabic,
                            Modifier.fillMaxWidth().weight(arabicFlex.toFloat(), fill = false),
                            quranArabicStyle(arabicMax.sp, style.ink, TextAlign.Center).copy(lineHeight = 1.9.em),
                            autoSize = TextAutoSize.StepBased(minFontSize = 4.sp, maxFontSize = arabicMax.sp, stepSize = .5.sp),
                        )
                    }
                    if (a && t) Spacer(Modifier.height(8.dp))
                    if (t) {
                        BasicText(
                            translation!!,
                            Modifier.fillMaxWidth().weight((if (a) 10 - arabicFlex else 1).toFloat(), fill = false),
                            style(
                                translationMax.sp, style.sub,
                                family = if (translationRtl) AppFonts.urdu else AppFonts.sans,
                                lineHeight = 1.45f, align = TextAlign.Center,
                            ).copy(textDirection = if (translationRtl) TextDirection.Rtl else TextDirection.Ltr),
                            autoSize = TextAutoSize.StepBased(minFontSize = 4.sp, maxFontSize = translationMax.sp, stepSize = .5.sp),
                        )
                    }
                }
            }
            Txt(
                reference,
                style(if (translationRtl) 15.sp else 12.sp, style.sub, FontWeight.SemiBold, family = if (translationRtl) AppFonts.urdu else AppFonts.sans),
                Modifier.align(if (translationRtl) Alignment.TopEnd else Alignment.TopStart).padding(edge).padding(12.dp),
            )
            CalligraphyMark(style.ink, Modifier.align(if (translationRtl) Alignment.BottomStart else Alignment.BottomEnd).padding(edge).padding(12.dp).size(24.dp))
        }
    }
}

/** Saves the picture in the cache and hands it to the share sheet with the install line. */
private suspend fun sharePicture(context: Context, bitmap: Bitmap) {
    val file = withContext(Dispatchers.IO) {
        File(context.cacheDir, "shared").apply { mkdirs() }.resolve("rafeeq_ayah_picture.png").also { f ->
            f.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
    }
    val uri = FileProvider.getUriForFile(context, "${context.packageName}.files", file)
    val send = Intent(Intent.ACTION_SEND).apply {
        type = "image/png"
        putExtra(Intent.EXTRA_STREAM, uri)
        putExtra(Intent.EXTRA_TEXT, SHARE_TEXT)
        clipData = ClipData.newRawUri(null, uri)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    context.shareCounted(send, ShareKind.Picture)
}

/** The surah for the picture. */
@Composable
fun PictureSurahPickerScreen() {
    val nav = LocalNavigator.current
    val quran = QuranStore.cached
    val urdu = Settings.language.rtl
    PushedScreen(tr(R.string.chooseSurah)) {
        val surahs = quran?.surahs.orEmpty()
        items(surahs.size) { i ->
            val s = surahs[i]
            PickerTile(if (urdu) "${localNumber(s.number)} - ${SurahNames.urdu[s.number]}" else "${s.number} - ${s.englishName}", selected = s.number == PicturePick.current.first) {
                PicturePick.surah = s.number
                nav.pop()
            }
        }
    }
}

/** The ayah of the chosen surah for the picture. */
@Composable
fun PictureAyahPickerScreen() {
    val nav = LocalNavigator.current
    val ayahs = QuranStore.cached?.surah(PicturePick.current.first)?.ayahs.orEmpty()
    PushedScreen(tr(R.string.jumpToAyah)) {
        items(ayahs.size) { i ->
            val a = ayahs[i]
            PickerTile(tr(R.string.ayahNumber, localNumber(a.numberInSurah)), selected = a.numberInSurah == PicturePick.current.second) {
                PicturePick.ayah = a.numberInSurah
                nav.pop()
            }
        }
    }
}
