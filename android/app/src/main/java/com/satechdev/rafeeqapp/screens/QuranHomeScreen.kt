package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.data.search.SearchText
import com.satechdev.rafeeqapp.data.search.Fuzzy
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.horizontalScroll
import com.satechdev.rafeeqapp.data.audio.QuranAudio
import com.satechdev.rafeeqapp.data.audio.PlaybackScope
import androidx.compose.animation.scaleOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.absoluteOffset
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.AbsoluteAlignment
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.foundation.text.BasicText
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.quran.Ayah
import com.satechdev.rafeeqapp.data.quran.JuzNames
import com.satechdev.rafeeqapp.data.quran.Surah
import com.satechdev.rafeeqapp.data.quran.QuranStore
import com.satechdev.rafeeqapp.data.quran.QuranText
import com.satechdev.rafeeqapp.data.quran.SurahNames
import com.satechdev.rafeeqapp.data.quran.withoutBismillah
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Spinner
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.quranStyle
import com.satechdev.rafeeqapp.ui.style
import com.satechdev.rafeeqapp.hero
import kotlinx.coroutines.launch

private val tabular = TextStyle(fontFeatureSettings = "tnum")

/** The page search asked the Qur'an tab to open on (0 surahs, 1 juz, 2 bookmarks); null once it has. */
object QuranTabPage {
    var requested by mutableStateOf<Int?>(null)
}

/** The Qur'an tab, as lib/ui/quran/read_quran_home_screen.dart: surahs, juz and bookmarks. */
@Composable
fun QuranHomeScreen(onBack: () -> Unit) {
    val p = palette
    val context = LocalContext.current
    var quran by remember { mutableStateOf(QuranStore.cached) }
    var failed by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        if (quran == null) quran = runCatching { QuranStore.get(context) }.onFailure { failed = true }.getOrNull()
    }
    var searching by remember { mutableStateOf(false) }
    val search = rememberTextFieldState()
    val pager = rememberPagerState { 3 }
    val scope = rememberCoroutineScope()
    // Search can open the tab on surahs, juz or bookmarks.
    LaunchedEffect(QuranTabPage.requested) {
        QuranTabPage.requested?.let { pager.scrollToPage(it); QuranTabPage.requested = null }
    }

    Column(Modifier.fillMaxSize().background(p.background)) {
        // App bar: the title, or the search field while searching.
        Column(Modifier.fillMaxWidth().background(p.background).statusBarsPadding()) {
            Row(Modifier.fillMaxWidth().height(56.dp), verticalAlignment = Alignment.CenterVertically) {
                BackArrow(onBack)
                AnimatedContent(searching, Modifier.weight(1f), transitionSpec = { fadeIn(tween(150)) togetherWith fadeOut(tween(150)) }, label = "title") { on ->
                    if (on) {
                        val focus = remember { FocusRequester() }
                        LaunchedEffect(Unit) { focus.requestFocus() }
                        BasicTextField(
                            search,
                            Modifier.fillMaxWidth().focusRequester(focus),
                            textStyle = style(16.sp, p.title, FontWeight.Medium),
                            lineLimits = TextFieldLineLimits.SingleLine,
                            cursorBrush = SolidColor(p.accent),
                            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                            decorator = { field ->
                                Box(Modifier.padding(vertical = 10.dp)) {
                                    if (search.text.isEmpty()) Txt(tr(R.string.quranTabSearchHint), style(15.sp, p.subtitle), maxLines = 1)
                                    field()
                                }
                            },
                        )
                    } else {
                        Txt(tr(R.string.quran), style(18.sp, p.title, FontWeight.SemiBold), maxLines = 1)
                    }
                }
                Box(
                    Modifier.size(48.dp).pressable({
                        searching = !searching
                        if (!searching) search.edit { replace(0, length, "") }
                    }, scale = .9f),
                    contentAlignment = Alignment.Center,
                ) { AppIcon(if (searching) Glyph.Close else Glyph.Search, p.title, 23.dp) }
                Spacer(Modifier.width(2.dp))
            }
            if (!searching) {
                Tabs(listOf(tr(R.string.surah), tr(R.string.juz), tr(R.string.bookmarks)), pager.currentPage) {
                    scope.launch { pager.animateScrollToPage(it) }
                }
            }
            Box(Modifier.fillMaxWidth().height(1.dp).background(p.divider))
            CountdownStrip()
        }

        val text = quran
        when {
            text == null && failed -> Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Txt(tr(R.string.errorLoadingQuranData), style(14.sp, p.title))
            }
            text == null -> Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Spinner(p.accent, 36.dp, 3.dp) }
            searching -> QuranTabResults(text, search.text.toString())
            else -> HorizontalPager(pager, Modifier.fillMaxSize(), beyondViewportPageCount = 1) { page ->
                when (page) {
                    0 -> SurahList(text, "")
                    1 -> JuzList()
                    else -> BookmarksList(text)
                }
            }
        }
    }
}

@Composable
internal fun BackArrow(onBack: () -> Unit) {
    val mirror = if (Settings.language.rtl) -1f else 1f
    Box(Modifier.size(56.dp).pressable(onBack, scale = .9f), contentAlignment = Alignment.Center) {
        AppIcon(Glyph.ArrowBack, palette.title, 24.dp, Modifier.graphicsLayer { scaleX = mirror })
    }
}

/**
 * Start-aligned tabs whose underline slides to the chosen label on a spring
 * (Flutter's scrollable TabBar with a label-sized indicator). Positions are
 * absolute, so the underline follows the label in Urdu too.
 */
@Composable
internal fun Tabs(labels: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    val p = palette
    val density = LocalDensity.current
    var lefts by remember { mutableStateOf(List(labels.size) { 0f }) }
    var widths by remember { mutableStateOf(List(labels.size) { 0f }) }
    val motion = spring<Dp>(dampingRatio = .8f, stiffness = Spring.StiffnessMediumLow)
    val x by animateDpAsState(with(density) { lefts[selected].toDp() }, motion, label = "tab-x")
    val w by animateDpAsState(with(density) { widths[selected].toDp() }, motion, label = "tab-w")
    // Measured against the bar itself, so a screen still sliding in doesn't move
    // the line; whichever of the bar and a label is placed last does the sums.
    val bar = remember { arrayOfNulls<androidx.compose.ui.layout.LayoutCoordinates>(1) }
    val labelsAt = remember(labels.size) { arrayOfNulls<androidx.compose.ui.layout.LayoutCoordinates>(labels.size) }
    fun measure(index: Int) {
        val b = bar[0]?.takeIf { it.isAttached } ?: return
        val c = labelsAt[index]?.takeIf { it.isAttached } ?: return
        val left = b.localPositionOf(c, androidx.compose.ui.geometry.Offset.Zero).x
        if (lefts[index] != left || widths[index] != c.size.width.toFloat()) {
            lefts = lefts.toMutableList().also { it[index] = left }
            widths = widths.toMutableList().also { it[index] = c.size.width.toFloat() }
        }
    }
    Box(Modifier.fillMaxWidth().height(48.dp).onGloballyPositioned { bar[0] = it; labels.indices.forEach(::measure) }) {
        // Scrolls sideways when the labels are wider than the screen (Namaz has four).
        Row(Modifier.fillMaxHeight().horizontalScroll(rememberScrollState()).padding(horizontal = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            labels.forEachIndexed { index, label ->
                val color by animateColorAsState(if (index == selected) p.title else p.subtitle, tween(150), label = "tab-color")
                Box(
                    Modifier.fillMaxHeight().clickable(remember { MutableInteractionSource() }, null) { onSelect(index) }.padding(horizontal = 14.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Txt(
                        label,
                        style(15.sp, color, if (index == selected) FontWeight.SemiBold else FontWeight.Medium),
                        Modifier.onGloballyPositioned { c -> labelsAt[index] = c; measure(index) },
                        maxLines = 1,
                    )
                }
            }
        }
        Box(Modifier.align(AbsoluteAlignment.BottomLeft).absoluteOffset(x = x).width(w).height(2.dp).background(p.accent))
    }
}

/** Two digits, as _formatQuranIndex: "07", "۰۷". */
private fun index(n: Int) = (if (n < 10) localNumber(0) else "") + localNumber(n)

@Composable
private fun SurahList(quran: QuranText, @Suppress("UNUSED_PARAMETER") query: String) {
    IndexList(quran.surahs.size) { i -> SurahCard(quran.surahs[i]) }
}

/** A surah's row; in search it also gives the ayah count, so a match by count is plain to see. */
@Composable
private fun SurahCard(surah: Surah, ayahCount: Boolean = false) {
    val nav = LocalNavigator.current
    val context = LocalContext.current
    val urdu = Settings.language.rtl
    val meaning = if (urdu) SurahNames.urduMeanings[surah.number] else surah.englishNameTranslation
    IndexCard(
        heroKey = "surah-${surah.number}",
        index = index(surah.number),
        title = if (urdu) SurahNames.urdu[surah.number] else surah.englishName,
        subtitle = if (ayahCount) meaning + "  ·  " + tr(R.string.ayahsCount, localNumber(surah.ayahs.size)) else meaning,
        onClick = { nav.push(Route.QuranReader(surah = surah.number)) },
        playback = Playback(PlaybackScope.Surah, surah.number) {
            nav.push(Route.QuranReader(surah = surah.number))
            playAudio(context) { QuranAudio.playSurah(context, surah.number) }
        },
    )
}

@Composable
private fun JuzList() {
    IndexList(30) { i -> JuzCard(i + 1) }
}

@Composable
private fun JuzCard(juz: Int) {
    val nav = LocalNavigator.current
    val context = LocalContext.current
    val urdu = Settings.language.rtl
    val i = juz - 1
        IndexCard(
            heroKey = "juz-$juz",
            index = index(juz),
            title = if (urdu) JuzNames.urdu[i] else JuzNames.english[i],
            subtitle = if (urdu) JuzNames.urduOrdinal[i] else "Juz $juz",
            onClick = { nav.push(Route.QuranReader(juz = juz)) },
            playback = Playback(PlaybackScope.Juz, juz) {
                nav.push(Route.QuranReader(juz = juz))
                playAudio(context) { QuranAudio.playJuz(context, juz) }
            },
        )
}

@Composable
private fun IndexList(count: Int, item: @Composable (Int) -> Unit) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        LazyColumn(
            Modifier.widthIn(max = 760.dp).fillMaxSize(),
            contentPadding = PaddingValues(start = 12.dp, top = 12.dp, end = 12.dp, bottom = TabBottomPadding + if (QuranAudio.state.isVisible) MiniPlayerHeight else 0.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            items(count) { item(it) }
        }
    }
}

/** A row's surah or juz, and what its play button starts when it is not the one playing. */
private class Playback(val scope: PlaybackScope, val number: Int, val start: () -> Unit)

/** A surah or juz row: number, name, meaning, and the play button. The name flies into the reader. */
@Composable
private fun IndexCard(heroKey: String, index: String, title: String, subtitle: String, onClick: () -> Unit, playback: Playback) {
    val p = palette
    Row(
        Modifier.fillMaxWidth().pressable(onClick).clip(RoundedCornerShape(12.dp)).background(p.card).padding(horizontal = 12.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Txt(index, style(16.sp, p.accent, FontWeight.SemiBold).merge(tabular).copy(textDirection = TextDirection.Ltr), Modifier.width(32.dp))
        Spacer(Modifier.width(8.dp))
        Column(Modifier.weight(1f)) {
            Txt(title, style(16.sp, p.title, FontWeight.SemiBold), Modifier.hero(heroKey), maxLines = 1)
            Spacer(Modifier.height(3.dp))
            Txt(subtitle, style(14.sp, p.subtitle), maxLines = 1)
        }
        Spacer(Modifier.width(12.dp))
        PlayAction(playback)
    }
}


/** Bookmarked ayahs in mushaf order (lib/ui/quran/quran_bookmarks_tab.dart). */
@Composable
private fun BookmarksList(quran: QuranText) {
    val nav = LocalNavigator.current
    val p = palette
    val urdu = Settings.language.rtl
    val marks = bookmarkedAyahs(quran)
    if (marks.isEmpty()) {
        Column(Modifier.fillMaxSize().padding(32.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            AppIcon(Glyph.BookmarkBorder, p.subtitle.copy(alpha = .6f), 48.dp)
            Spacer(Modifier.height(16.dp))
            Txt(tr(R.string.noBookmarksYet), style(17.sp, p.title, FontWeight.SemiBold, align = TextAlign.Center))
            Spacer(Modifier.height(6.dp))
            Txt(tr(R.string.bookmarkAyahsPrompt), style(14.sp, p.subtitle, align = TextAlign.Center))
        }
        return
    }
    IndexList(marks.size) { i -> BookmarkCard(marks[i].first, marks[i].second) }
}

/** The ayahs bookmarked, in mushaf order. */
private fun bookmarkedAyahs(quran: QuranText): List<Pair<Surah, Ayah>> = Settings.bookmarks
    .mapNotNull { b -> quran.surahs.getOrNull(b.surah - 1)?.let { s -> s.ayahs.firstOrNull { it.numberInSurah == b.ayah }?.let { s to it } } }
    .sortedWith(compareBy({ it.first.number }, { it.second.numberInSurah }))

@Composable
private fun BookmarkCard(surah: Surah, ayah: Ayah) {
    val nav = LocalNavigator.current
    val p = palette
    val urdu = Settings.language.rtl
    run {
        val text = ayah.withoutBismillah()
        Column(
            Modifier.fillMaxWidth().pressable({ nav.push(Route.QuranReader(surah = surah.number, ayah = ayah.numberInSurah)) })
                .clip(RoundedCornerShape(12.dp)).background(p.card).padding(start = 12.dp, top = 6.dp, end = 4.dp, bottom = 12.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                BasicText(
                    buildAnnotatedString {
                        withStyle(SpanStyle(color = p.title, fontWeight = FontWeight.SemiBold)) {
                            append(if (urdu) SurahNames.urdu[surah.number] else surah.englishName)
                        }
                        withStyle(SpanStyle(color = p.subtitle)) { append("  ·  " + tr(R.string.ayahNumber, localNumber(ayah.numberInSurah))) }
                    },
                    Modifier.weight(1f),
                    style = style(15.sp, p.title),
                    maxLines = 1,
                )
                Box(Modifier.size(48.dp).pressable({ Settings.toggleBookmark(surah.number, ayah.numberInSurah) }, scale = .85f), contentAlignment = Alignment.Center) {
                    AppIcon(Glyph.Bookmark, p.accent, 22.dp)
                }
            }
            Txt(
                text,
                quranStyle(22.sp, p.title, TextAlign.Right).copy(textDirection = TextDirection.Rtl),
                Modifier.fillMaxWidth().padding(end = 8.dp),
                maxLines = 2,
            )
        }
    }
}

/**
 * The card's play button. On the surah or juz playing it pauses and resumes,
 * shows a wave while reciting, and offers the next one once it has ended.
 */
@Composable
private fun PlayAction(playback: Playback) {
    val p = palette
    val context = LocalContext.current
    val state = QuranAudio.state
    val active = state.isVisible && state.scope == playback.scope && state.scopeNumber == playback.number
    val showNext = active && state.isComplete && state.canPlayNextSelection
    val onPress = {
        when {
            !active -> playback.start()
            showNext -> playAudio(context) { QuranAudio.playAdjacent(context, 1) }
            else -> QuranAudio.togglePlayPause()
        }
    }
    val look = when {
        showNext -> 3
        active && (state.isLoading || state.isBuffering) -> 2
        active && state.isPlaying -> 1
        else -> 0
    }
    Box(Modifier.size(48.dp).pressable(onPress, scale = .85f), contentAlignment = Alignment.Center) {
        AnimatedContent(
            look,
            transitionSpec = { (scaleIn(spring(dampingRatio = .55f, stiffness = 500f), .5f) + fadeIn(tween(140))) togetherWith (scaleOut(tween(110), .5f) + fadeOut(tween(110))) },
            label = "play",
        ) {
            when (it) {
                3 -> Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    AppIcon(Glyph.SkipNext, p.title, 19.dp)
                    Txt("Next", style(10.sp, p.title, FontWeight.SemiBold), maxLines = 1)
                }
                2 -> Spinner(p.accent, 18.dp, 1.8.dp)
                1 -> PlayingWave(p.accent)
                else -> AppIcon(Glyph.Play, p.accent.copy(alpha = .75f), 26.dp)
            }
        }
    }
}

// ---------- Search ----------

/**
 * What the Qur'an tab's search found: surahs (by name in English, Urdu or Arabic, in loose
 * spellings, by meaning, number or ayah count), juz (by number or name), bookmarks, and an
 * ayah given as "2:255". As the iOS app's.
 */
private class QuranTabFound(
    var ayah: Pair<Surah, Int>? = null,
    val surahs: MutableList<Surah> = mutableListOf(),
    val juz: MutableList<Int> = mutableListOf(),
    val bookmarks: MutableList<Pair<Surah, Ayah>> = mutableListOf(),
) {
    val isEmpty get() = ayah == null && surahs.isEmpty() && juz.isEmpty() && bookmarks.isEmpty()
}

private val surahWords = setOf("surah", "surat", "sura", "surha", "soorah", "سورت", "سورہ", "سوره", "سورة")
private val juzWords = setOf("juz", "juzz", "para", "parah", "parha", "sipara", "siparah", "پارہ", "پاره", "سپارہ", "جز", "جزء")
private val ayahWords = setOf("ayah", "ayahs", "ayat", "ayaat", "ayats", "aayat", "verse", "verses", "آیات", "آیت", "ايات", "آيات")

private fun quranTabSearch(query: String, quran: QuranText): QuranTabFound {
    val words = SearchText.fold(query).split(" ").filter { it.isNotEmpty() }
    val found = QuranTabFound()
    if (words.isEmpty()) return found
    val surahOnly = words.any { it in surahWords }
    val juzOnly = words.any { it in juzWords }
    val byCount = words.any { it in ayahWords }
    val rest = words.filter { it !in surahWords && it !in juzWords && it !in ayahWords }
    val numbers = rest.mapNotNull { it.toIntOrNull() }
    val marks = bookmarkedAyahs(quran)

    // "2:255", "2 255": that ayah.
    if (numbers.size == 2 && rest.size == 2 && numbers[0] in 1..114) {
        val s = quran.surahs[numbers[0] - 1]
        if (numbers[1] in 1..s.ayahs.size) found.ayah = s to numbers[1]
        found.bookmarks += marks.filter { it.first.number == numbers[0] && it.second.numberInSurah == numbers[1] }
        return found
    }
    // A number: the surah and juz of that number, and surahs with that many ayahs.
    if (numbers.size == 1 && rest.size == 1) {
        val n = numbers[0]
        if (!juzOnly && !byCount && n in 1..114) found.surahs += quran.surahs[n - 1]
        if (!juzOnly) found.surahs += quran.surahs.filter { it.ayahs.size == n && it !in found.surahs }
        if (!surahOnly && !byCount && n in 1..30) found.juz += n
        if (!juzOnly && !byCount) found.bookmarks += marks.filter { it.first.number == n }
        return found
    }
    if (rest.isEmpty()) {
        // Only "surah", "para" or "ayat": all of that kind.
        if (juzOnly) found.juz += 1..30 else found.surahs += quran.surahs
        return found
    }

    fun names(text: String): QuranTabFound {
        val f = QuranTabFound()
        if (!juzOnly) {
            f.surahs += quran.surahs
                .map { s -> s to Fuzzy.score(text, s.englishName, s.englishNameTranslation, SurahNames.urdu[s.number], SurahNames.urduMeanings[s.number], s.name) }
                .filter { it.second >= 64 }
                .sortedByDescending { it.second }
                .map { it.first }
        }
        if (!surahOnly) {
            f.juz += (1..30).filter { j -> Fuzzy.score(text, JuzNames.urdu[j - 1], JuzNames.english.getOrElse(j - 1) { "" }) >= 75 }
        }
        if (!juzOnly) {
            // Bookmarks: by their surah's name, or the words of the ayah itself.
            val ids = f.surahs.map { it.number }.toSet()
            val folded = SearchText.fold(text)
            val arabic = SearchText.hasArabic(text)
            f.bookmarks += marks.filter { m -> m.first.number in ids || (arabic && folded.length >= 2 && SearchText.fold(m.second.text).contains(folded)) }
        }
        return f
    }
    val all = names(rest.joinToString(" "))
    if (!all.isEmpty || rest.size < 2) return all
    // Nothing for the words together: what each word finds on its own ("surat maida", "mulk tilawat").
    for (word in rest) {
        val f = names(word)
        found.surahs += f.surahs.filter { it !in found.surahs }
        found.juz += f.juz.filter { it !in found.juz }
        found.bookmarks += f.bookmarks.filter { b -> found.bookmarks.none { it.second.number == b.second.number } }
    }
    return found
}

/** The Qur'an tab's search results, by kind. */
@Composable
private fun QuranTabResults(quran: QuranText, query: String) {
    val nav = LocalNavigator.current
    val p = palette
    val urdu = Settings.language.rtl
    if (query.isBlank()) return SurahList(quran, "")
    val found = remember(query, quran, Settings.bookmarks) { quranTabSearch(query, quran) }
    if (found.isEmpty) {
        Box(Modifier.fillMaxSize().padding(top = 48.dp), contentAlignment = Alignment.TopCenter) {
            Txt(tr(R.string.noResultsFound), style(15.sp, p.subtitle, align = TextAlign.Center))
        }
        return
    }
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        LazyColumn(
            Modifier.widthIn(max = 760.dp).fillMaxSize(),
            contentPadding = PaddingValues(start = 12.dp, top = 12.dp, end = 12.dp, bottom = TabBottomPadding + if (QuranAudio.state.isVisible) MiniPlayerHeight else 0.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            found.ayah?.let { (surah, n) ->
                item(key = "ayah-head") { ResultHeading(tr(R.string.goToAyah)) }
                item(key = "ayah") {
                    Row(
                        Modifier.fillMaxWidth().pressable({ nav.push(Route.QuranReader(surah = surah.number, ayah = n)) })
                            .clip(RoundedCornerShape(12.dp)).background(p.card).padding(horizontal = 14.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        AppIcon(Glyph.MenuBook, p.accent, 22.dp)
                        Spacer(Modifier.width(12.dp))
                        Column(Modifier.weight(1f)) {
                            Txt((if (urdu) SurahNames.urdu[surah.number] else surah.englishName) + "  ·  " + tr(R.string.ayahNumber, localNumber(n)), style(16.sp, p.title, FontWeight.SemiBold), maxLines = 1)
                            Spacer(Modifier.height(3.dp))
                            Txt(localNumber(surah.number) + ":" + localNumber(n), style(14.sp, p.subtitle), maxLines = 1)
                        }
                    }
                }
            }
            if (found.surahs.isNotEmpty()) {
                item(key = "surah-head") { ResultHeading(tr(R.string.surah), found.surahs.size) }
                items(found.surahs.size, key = { "s-${found.surahs[it].number}" }) { SurahCard(found.surahs[it], ayahCount = true) }
            }
            if (found.juz.isNotEmpty()) {
                item(key = "juz-head") { ResultHeading(tr(R.string.juz), found.juz.size) }
                items(found.juz.size, key = { "j-${found.juz[it]}" }) { JuzCard(found.juz[it]) }
            }
            if (found.bookmarks.isNotEmpty()) {
                item(key = "mark-head") { ResultHeading(tr(R.string.bookmarks), found.bookmarks.size) }
                items(found.bookmarks.size, key = { "b-${found.bookmarks[it].second.number}" }) { BookmarkCard(found.bookmarks[it].first, found.bookmarks[it].second) }
            }
        }
    }
}

@Composable
private fun ResultHeading(text: String, count: Int? = null) {
    val p = palette
    Row(Modifier.fillMaxWidth().padding(start = 4.dp, end = 4.dp, top = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Txt(text, style(13.sp, p.subtitle, FontWeight.SemiBold), maxLines = 1)
        if (count != null) {
            Spacer(Modifier.width(8.dp))
            Txt(localNumber(count), style(13.sp, p.accent, FontWeight.SemiBold))
        }
    }
}
