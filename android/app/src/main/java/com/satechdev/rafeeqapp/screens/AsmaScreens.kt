package com.satechdev.rafeeqapp.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.input.ImeAction
import android.content.Context
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.hero
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Reveal
import com.satechdev.rafeeqapp.ui.Spinner
import com.satechdev.rafeeqapp.ui.Swap
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.quranStyle
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import kotlin.math.absoluteValue

/** One of Allah's 99 names, or one of the Prophet's ﷺ ([nabi]). */
data class AsmaName(
    val number: Int,
    val name: String,
    val transliteration: String,
    val meaning: String,
    val desc: String,
    val urduMeaning: String,
    val nabi: Boolean = false,
) {
    /** Favourites and routes refer to a name by this: "a12", "n5". */
    val ref get() = ref(nabi, number)

    fun meaning(urdu: Boolean) = if (urdu && urduMeaning.isNotEmpty()) urduMeaning else meaning

    /** Flutter's asmaUlHusnaUrduDescription in Urdu, the English description otherwise. */
    fun description(urdu: Boolean) = when {
        !urdu -> desc
        nabi || urduMeaning.isEmpty() -> ""
        else -> "یہ اللہ تعالیٰ کا صفاتی نام ہے۔ اللہ تعالیٰ $urduMeaning ہے۔"
    }

    companion object {
        fun ref(nabi: Boolean, number: Int) = (if (nabi) "n" else "a") + number
    }
}

/**
 * res/raw/asma_ul_husna.json (scripts/asma_to_native.py) and res/raw/asma_un_nabi.json,
 * each read once.
 */
object AsmaStore {
    @Volatile private var allah: List<AsmaName>? = null
    @Volatile private var nabi: List<AsmaName>? = null

    fun cached(nabi: Boolean) = if (nabi) this.nabi else allah

    suspend fun get(context: Context, nabi: Boolean = false): List<AsmaName> = cached(nabi) ?: withContext(Dispatchers.IO) {
        val raw = if (nabi) R.raw.asma_un_nabi else R.raw.asma_ul_husna
        val json = JSONArray(context.resources.openRawResource(raw).bufferedReader().use { it.readText() })
        List(json.length()) { i ->
            json.getJSONObject(i).run {
                AsmaName(getInt("number"), getString("name"), getString("transliteration"), getString("meaning"), getString("desc"), getString("urduMeaning"), nabi)
            }
        }
    }.also { if (nabi) this.nabi = it else allah = it }

    /** The name a ref ("a12", "n5") points to, once both lists are read. */
    fun find(ref: String): AsmaName? {
        val list = cached(ref.startsWith("n")) ?: return null
        return ref.drop(1).toIntOrNull()?.let { list.getOrNull(it - 1) }
    }
}

/** Both lists, Allah's first; null until read. */
@Composable
private fun rememberAllNames(): Pair<List<AsmaName>, List<AsmaName>>? {
    val context = LocalContext.current
    fun now() = AsmaStore.cached(false)?.let { a -> AsmaStore.cached(true)?.let { n -> a to n } }
    var names by remember { mutableStateOf(now()) }
    LaunchedEffect(Unit) { if (names == null) names = AsmaStore.get(context, false) to AsmaStore.get(context, true) }
    return names
}

// ---------- List ----------

/**
 * Allah's 99 names or the Prophet's ﷺ ([nabi]): the grid of names, and their
 * favourites in a second tab (after the 99 Names app). The cards rise in one
 * after another the first time they appear, and a name flies into its page.
 */
@Composable
fun AsmaListScreen(nabi: Boolean) {
    val nav = LocalNavigator.current
    val p = palette
    val scope = rememberCoroutineScope()
    val names = rememberAllNames()
    var startTab by rememberSaveable { mutableStateOf(0) }
    val pager = rememberPagerState(startTab) { 2 }
    LaunchedEffect(pager.currentPage) { startTab = pager.currentPage }
    val prefix = AsmaName.ref(nabi, 0).take(1)
    val favourites = Settings.asmaFavourites.filter { it.startsWith(prefix) }
    var searching by rememberSaveable { mutableStateOf(false) }
    var query by rememberSaveable { mutableStateOf("") }
    val focus = LocalFocusManager.current
    fun closeSearch() { searching = false; query = ""; focus.clearFocus() }
    // Back leaves the search first, then the screen.
    BackHandler(searching) { closeSearch() }

    Column(Modifier.fillMaxSize().background(p.background)) {
        SearchAppBar(
            title = if (nabi) tr(R.string.asmaunnabi) else tr(R.string.asmaulhusna) + " ﷻ",
            searching = searching,
            query = query,
            onQuery = { query = it },
            onBack = { if (searching) closeSearch() else nav.pop() },
            onToggle = { if (searching) closeSearch() else searching = true },
        )
        CountdownStrip()
        Tabs(
            listOf(
                tr(R.string.asmaTitle),
                tr(R.string.asmaTabFavourites) + if (favourites.isEmpty()) "" else "  ${localNumber(favourites.size)}",
            ),
            pager.currentPage,
        ) { scope.launch { pager.animateScrollToPage(it) } }
        Box(Modifier.fillMaxWidth().height(1.dp).background(p.divider))
        if (names == null) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Spinner(p.accent, 36.dp, 3.dp) }
            return@Column
        }
        HorizontalPager(pager, Modifier.fillMaxSize(), beyondViewportPageCount = 1) { page ->
            val all = if (page == 0) (if (nabi) names.second else names.first) else favourites.mapNotNull(AsmaStore::find)
            val list = remember(all, query) { AsmaSearch.search(all, query) }
            when {
                list.isNotEmpty() -> NameGrid(list, if (page == 0) "all" else "fav")
                query.isNotBlank() -> EmptyState(search = true)
                else -> EmptyState(search = false)
            }
        }
    }
}

/**
 * Title with back and search; search turns the title into a field (sliding in
 * from the search icon's side) and the icon into a cross that closes it.
 */
@Composable
private fun SearchAppBar(title: String, searching: Boolean, query: String, onQuery: (String) -> Unit, onBack: () -> Unit, onToggle: () -> Unit) {
    val p = palette
    val mirror = if (LocalLayoutDirection.current == LayoutDirection.Rtl) -1f else 1f
    Row(Modifier.fillMaxWidth().background(p.background).statusBarsPadding().height(56.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(56.dp).pressable(onBack, scale = .9f), contentAlignment = Alignment.Center) {
            AppIcon(Glyph.ArrowBack, p.title, 24.dp, Modifier.graphicsLayer { scaleX = mirror })
        }
        AnimatedContent(
            searching,
            Modifier.weight(1f),
            transitionSpec = {
                if (targetState) {
                    (fadeIn(tween(AppMotion.FAST)) + slideInHorizontally(tween(AppMotion.PAGE, easing = AppMotion.easeOut)) { it / 3 }) togetherWith
                        (fadeOut(tween(120)) + slideOutHorizontally(tween(AppMotion.FAST)) { -it / 6 })
                } else {
                    (fadeIn(tween(AppMotion.FAST)) + slideInHorizontally(tween(AppMotion.PAGE, easing = AppMotion.easeOut)) { -it / 6 }) togetherWith
                        (fadeOut(tween(120)) + slideOutHorizontally(tween(AppMotion.FAST)) { it / 3 })
                }
            },
            contentAlignment = Alignment.CenterStart,
            label = "asma-search",
        ) { on ->
            if (!on) {
                Txt(title, style(18.sp, p.title, FontWeight.SemiBold), maxLines = 1)
            } else {
                val focus = remember { FocusRequester() }
                val keyboard = LocalSoftwareKeyboardController.current
                LaunchedEffect(Unit) { focus.requestFocus(); keyboard?.show() }
                Row(
                    Modifier.fillMaxWidth().height(42.dp).clip(RoundedCornerShape(50)).background(p.card).padding(horizontal = 14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    AppIcon(Glyph.Search, p.subtitle, 18.dp)
                    Spacer(Modifier.width(8.dp))
                    Box(Modifier.weight(1f), contentAlignment = Alignment.CenterStart) {
                        if (query.isEmpty()) Txt(tr(R.string.asmaSearchHint), style(15.sp, p.subtitle), maxLines = 1)
                        BasicTextField(
                            query, onQuery,
                            Modifier.fillMaxWidth().focusRequester(focus),
                            textStyle = style(16.sp, p.title, FontWeight.Medium),
                            singleLine = true,
                            cursorBrush = SolidColor(p.accent),
                            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                            keyboardActions = KeyboardActions(onSearch = { keyboard?.hide() }),
                        )
                    }
                }
            }
        }
        // Search turns into a cross with a quarter turn.
        Box(Modifier.size(52.dp).pressable(onToggle, scale = .85f), contentAlignment = Alignment.Center) {
            AnimatedContent(
                searching,
                transitionSpec = {
                    (fadeIn(tween(AppMotion.FAST)) + scaleIn(tween(AppMotion.FAST, easing = AppMotion.easeOut), initialScale = .5f)) togetherWith
                        (fadeOut(tween(120)) + scaleOut(tween(120), targetScale = .5f))
                },
                label = "asma-search-icon",
            ) { on ->
                val turn = remember { Animatable(if (on) -90f else 0f) }
                LaunchedEffect(Unit) { turn.animateTo(0f, tween(AppMotion.PAGE, easing = AppMotion.easeOut)) }
                AppIcon(if (on) Glyph.Close else Glyph.Search, p.title, 23.dp, Modifier.graphicsLayer { rotationZ = turn.value })
            }
        }
        Spacer(Modifier.width(4.dp))
    }
}

/** [hero] keeps each tab's flying names apart, as a name can show in two tabs. */
@Composable
private fun NameGrid(list: List<AsmaName>, hero: String) {
    val nav = LocalNavigator.current
    val refs = remember(list) { list.map { it.ref } }
    // Only the first screenful plays the entrance, once; scrolling back never replays it.
    val played = remember { mutableSetOf<String>() }
    val state = rememberLazyGridState()
    // Coming back from a name that was swiped to: bring its card into view, so it is
    // the one that flies home.
    LaunchedEffect(AsmaFocus.ref, list) {
        val index = list.indexOfFirst { it.ref == AsmaFocus.ref }
        if (index >= 0 && state.layoutInfo.visibleItemsInfo.none { it.index == index && it.offset.y >= 0 }) state.scrollToItem(index)
    }
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        LazyVerticalGrid(
            GridCells.Adaptive(150.dp),
            Modifier.widthIn(max = 760.dp).fillMaxSize(),
            state,
            contentPadding = PaddingValues(start = 12.dp, top = 12.dp, end = 12.dp, bottom = playerAwareBottom),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            itemsIndexed(list, key = { _, n -> n.ref }) { index, name ->
                val first = remember(name.ref) { index < 10 && played.add(name.ref) }
                val card = @Composable {
                    NameCard(name, "$hero-${name.ref}") {
                        AsmaFocus.ref = name.ref
                        nav.push(Route.AsmaDetail(refs, index, hero))
                    }
                }
                Box(Modifier.animateItem()) { if (first) Reveal(60 + index * 40, offset = 24.dp) { card() } else card() }
            }
        }
    }
}

/** Number ring, a heart when kept, the name in Arabic, its transliteration and meaning. */
@Composable
private fun NameCard(item: AsmaName, heroKey: String, onOpen: () -> Unit) {
    val p = palette
    val urdu = Settings.language.rtl
    val favourite = Settings.isAsmaFavourite(item.ref)
    val heart by animateFloatAsState(if (favourite) 1f else 0f, spring(dampingRatio = .45f, stiffness = 500f), label = "fav")
    Column(
        Modifier.fillMaxWidth().height(196.dp).pressable(onOpen, scale = .96f).clip(RoundedCornerShape(16.dp)).background(p.card)
            .padding(start = 12.dp, end = 12.dp, top = 12.dp, bottom = 14.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            NumberRing(item.number, 30.dp)
            Spacer(Modifier.weight(1f))
            HeartIcon(p.accent, 16.dp, filled = true, modifier = Modifier.graphicsLayer {
                alpha = heart.coerceIn(0f, 1f); scaleX = heart; scaleY = heart
            })
        }
        Box(Modifier.weight(1f).fillMaxWidth().drawBehind { glow(p.accent, .1f) }, contentAlignment = Alignment.Center) {
            FitArabic(item.name, 40.sp, Modifier.hero(heroKey))
        }
        Txt(item.transliteration, style(15.sp, p.title, FontWeight.Bold, family = AppFonts.sans, align = TextAlign.Center), Modifier.fillMaxWidth(), maxLines = 1)
        Spacer(Modifier.height(2.dp))
        Txt(item.meaning(urdu), style(if (urdu) 15.sp else 12.5.sp, p.subtitle, align = TextAlign.Center), Modifier.fillMaxWidth(), maxLines = 1)
    }
}

@Composable
private fun EmptyState(search: Boolean) {
    val p = palette
    Reveal {
        Column(
            Modifier.fillMaxWidth().padding(start = 32.dp, end = 32.dp, top = 64.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Box(Modifier.size(64.dp).clip(CircleShape).background(p.accent.copy(alpha = .14f)), contentAlignment = Alignment.Center) {
                if (search) AppIcon(Glyph.Search, p.accent, 28.dp) else HeartIcon(p.accent, 28.dp, filled = false)
            }
            Spacer(Modifier.height(14.dp))
            Txt(tr(if (search) R.string.asmaNoResults else R.string.asmaFavouritesEmpty), style(17.sp, p.title, FontWeight.Bold, align = TextAlign.Center))
            if (!search) {
                Spacer(Modifier.height(6.dp))
                Txt(tr(R.string.asmaFavouritesHint), style(14.sp, p.subtitle, lineHeight = 1.45f, align = TextAlign.Center))
            }
        }
    }
}

/** The name last open, so the grid can show its card when coming back. */
object AsmaFocus {
    var ref by mutableStateOf<String?>(null)
}

// ---------- Detail ----------

/** One name per page; swipe through the list it was opened from. */
@Composable
fun AsmaDetailScreen(route: Route.AsmaDetail) {
    val nav = LocalNavigator.current
    val p = palette
    val haptics = LocalHapticFeedback.current
    val scope = rememberCoroutineScope()
    val names = rememberAllNames() ?: return
    // Favourites keep their order even if one is removed while open.
    val list = remember(names) { route.refs.mapNotNull(AsmaStore::find) }
    if (list.isEmpty()) return
    val pager = rememberPagerState(route.index.coerceIn(0, list.lastIndex)) { list.size }
    val name = list[pager.currentPage]
    val last = list.lastIndex

    LaunchedEffect(pager) {
        snapshotFlow { pager.currentPage }.drop(1).collect { haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove) }
    }
    LaunchedEffect(pager.settledPage) { AsmaFocus.ref = list[pager.settledPage].ref }
    fun go(delta: Int) = scope.launch {
        pager.animateScrollToPage(pager.currentPage + delta, animationSpec = tween(AppMotion.PAGE, easing = AppMotion.drawer))
    }

    Column(Modifier.fillMaxSize().background(p.background)) {
        // Back, the progress centred, then share and keep.
        Row(Modifier.fillMaxWidth().statusBarsPadding().height(56.dp), verticalAlignment = Alignment.CenterVertically) {
            val mirror = if (LocalLayoutDirection.current == LayoutDirection.Rtl) -1f else 1f
            Box(Modifier.size(56.dp).pressable(nav::pop, scale = .9f), contentAlignment = Alignment.Center) {
                AppIcon(Glyph.ArrowBack, p.title, 24.dp, Modifier.graphicsLayer { scaleX = mirror })
            }
            Spacer(Modifier.width(40.dp))
            Box(Modifier.weight(1f), contentAlignment = Alignment.Center) { Progress(pager.currentPage + 1, list.size) }
            Box(
                Modifier.size(44.dp).pressable({ nav.push(Route.AyahPicture(asma = name.number, nabi = name.nabi)) }, scale = .85f),
                contentAlignment = Alignment.Center,
            ) { AppIcon(Glyph.CupertinoShare, p.title, 22.dp) }
            HeartButton(Settings.isAsmaFavourite(name.ref)) { Settings.toggleAsmaFavourite(name.ref) }
            Spacer(Modifier.width(12.dp))
        }
        HorizontalPager(pager, Modifier.weight(1f).fillMaxWidth(), key = { list[it].ref }) { index ->
            // Pages ease in as they settle: a little smaller and fainter while off to the side.
            val shift = ((pager.currentPage - index) + pager.currentPageOffsetFraction).absoluteValue.coerceIn(0f, 1f)
            Box(
                Modifier.fillMaxSize().graphicsLayer {
                    val s = 1f - .06f * shift
                    scaleX = s; scaleY = s
                    alpha = 1f - .4f * shift
                },
                contentAlignment = Alignment.TopCenter,
            ) {
                // Only the page in view flies, so leaving never moves a neighbour's name.
                AsmaPage(list[index], "${route.hero}-${list[index].ref}".takeIf { index == pager.settledPage })
            }
        }
        val extra = (playerAwareBottom - ScreenBottomPadding).coerceAtLeast(0.dp)
        Row(
            Modifier.widthIn(max = 760.dp).fillMaxWidth().align(Alignment.CenterHorizontally).navigationBarsPadding()
                .padding(start = 12.dp, end = 12.dp, top = 8.dp, bottom = 10.dp + extra),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            val page = pager.currentPage
            PillButton(
                if (page > 0) list[page - 1].transliteration else tr(R.string.previous),
                if (page > 0) ({ go(-1) }) else null,
                Modifier.weight(1f), forward = false,
            )
            PillButton(
                if (page < last) list[page + 1].transliteration else tr(R.string.next),
                if (page < last) ({ go(1) }) else null,
                Modifier.weight(1f), forward = true, filled = true,
            )
        }
    }
}

/** "12 / 99" over a thin accent bar; the number rolls as you swipe. */
@Composable
private fun Progress(number: Int, total: Int) {
    val p = palette
    val frac by animateFloatAsState(number / total.toFloat(), tween(AppMotion.PAGE, easing = AppMotion.easeOut), label = "progress")
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Swap(number) {
            Txt("${localNumber(it)} / ${localNumber(total)}", style(14.sp, p.title, FontWeight.SemiBold, family = AppFonts.sans))
        }
        Spacer(Modifier.height(6.dp))
        Box(Modifier.width(72.dp).height(3.dp).clip(RoundedCornerShape(50)).background(p.divider)) {
            Box(Modifier.fillMaxHeight().fillMaxWidth(frac).clip(RoundedCornerShape(50)).background(p.accent))
        }
    }
}

@Composable
private fun AsmaPage(item: AsmaName, heroKey: String?) {
    val p = palette
    val urdu = Settings.language.rtl
    val description = item.description(urdu)
    Column(
        Modifier.widthIn(max = 760.dp).fillMaxSize().verticalScroll(rememberScrollState())
            .padding(start = 12.dp, top = 12.dp, end = 12.dp, bottom = 12.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Column(
            Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(p.card).padding(start = 16.dp, end = 16.dp, top = 18.dp, bottom = 26.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Txt(
                tr(if (item.nabi) R.string.asmaunnabi else R.string.asmaulhusna) + "  ·  " + localNumber(item.number),
                style(12.5.sp, p.accent, FontWeight.Bold),
            )
            // A soft light behind the name, breathing in once as the page opens.
            val still = reducedMotion()
            val light = remember { Animatable(if (still) 1f else 0f) }
            LaunchedEffect(Unit) { light.animateTo(1f, tween(900, easing = AppMotion.easeOut)) }
            Box(
                Modifier.fillMaxWidth().height(210.dp).drawBehind {
                    glow(p.accent, .22f * light.value, scale = .6f + .4f * light.value)
                },
                contentAlignment = Alignment.Center,
            ) {
                FitArabic(item.name, 84.sp, if (heroKey != null) Modifier.hero(heroKey) else Modifier, min = 30.sp)
            }
            Reveal(120) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Txt(item.transliteration, style(26.sp, p.title, FontWeight.Bold, family = AppFonts.sans, align = TextAlign.Center))
                    Spacer(Modifier.height(4.dp))
                    Txt(item.meaning(urdu), style(if (urdu) 20.sp else 16.sp, p.subtitle, FontWeight.Medium, align = TextAlign.Center))
                }
            }
        }
        Reveal(220) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                // The other language's meaning, so both are always a glance away.
                val other = if (urdu) item.meaning else item.urduMeaning
                if (other.isNotEmpty()) {
                    Section(tr(R.string.asmaulhusnaMeaning)) {
                        Txt(
                            other,
                            if (urdu) style(18.sp, p.title, FontWeight.SemiBold, family = AppFonts.sans)
                            else style(24.sp, p.title, family = AppFonts.urdu, lineHeight = 1.8f, align = TextAlign.Right)
                                .copy(textDirection = TextDirection.Rtl),
                            Modifier.fillMaxWidth(),
                        )
                    }
                }
                if (description.isNotEmpty()) {
                    Section(tr(R.string.asmaulhusnaExplanation)) {
                        Txt(description, style(16.sp, p.title, lineHeight = 1.6f))
                    }
                }
            }
        }
    }
}

@Composable
private fun Section(title: String, content: @Composable () -> Unit) {
    val p = palette
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(p.card).padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 16.dp)) {
        Txt(title, style(13.sp, p.accent, FontWeight.Bold))
        Spacer(Modifier.height(8.dp))
        content()
    }
}

// ---------- Pieces ----------

/** Arabic on one line, shrinking to fit (Flutter's FittedBox). */
@Composable
private fun FitArabic(text: String, size: androidx.compose.ui.unit.TextUnit, modifier: Modifier = Modifier, min: androidx.compose.ui.unit.TextUnit = 14.sp) {
    BasicText(
        text, modifier,
        quranStyle(size, palette.title, TextAlign.Center).copy(lineHeight = 1.6.em, textDirection = TextDirection.Rtl),
        maxLines = 1, softWrap = false,
        autoSize = TextAutoSize.StepBased(minFontSize = min, maxFontSize = size, stepSize = 1.sp),
    )
}

@Composable
private fun NumberRing(number: Int, size: Dp) {
    val p = palette
    Box(Modifier.size(size).border(1.dp, p.accent.copy(alpha = .45f), CircleShape), contentAlignment = Alignment.Center) {
        Txt(localNumber(number), style((size.value * if (number > 9) .36f else .4f).sp, p.accent, FontWeight.Bold, family = AppFonts.sans))
    }
}

/** A soft round light at the centre (from 99 Names): no pattern, just warmth. */
private fun androidx.compose.ui.graphics.drawscope.DrawScope.glow(color: Color, strength: Float, scale: Float = 1f) {
    val radius = size.minDimension / 2 * scale
    if (radius <= 0f) return
    drawCircle(Brush.radialGradient(listOf(color.copy(alpha = strength), color.copy(alpha = 0f)), center, radius), radius, center)
}

/** The icon fonts are cut to the glyphs in use and have no heart, so it is drawn. */
@Composable
private fun HeartIcon(color: Color, size: Dp, filled: Boolean, modifier: Modifier = Modifier) {
    Canvas(modifier.size(size)) {
        val path = heartPath(this.size)
        if (filled) drawPath(path, color, style = Fill) else drawPath(path, color, style = Stroke(this.size.width * .09f))
    }
}

private fun heartPath(s: Size) = Path().apply {
    fun x(v: Float) = v * s.width
    fun y(v: Float) = v * s.height
    moveTo(x(.5f), y(.88f))
    cubicTo(x(.18f), y(.64f), x(.04f), y(.47f), x(.04f), y(.31f))
    cubicTo(x(.04f), y(.17f), x(.15f), y(.07f), x(.28f), y(.07f))
    cubicTo(x(.37f), y(.07f), x(.45f), y(.12f), x(.5f), y(.2f))
    cubicTo(x(.55f), y(.12f), x(.63f), y(.07f), x(.72f), y(.07f))
    cubicTo(x(.85f), y(.07f), x(.96f), y(.17f), x(.96f), y(.31f))
    cubicTo(x(.96f), y(.47f), x(.82f), y(.64f), x(.5f), y(.88f))
    close()
}

/** Fills with the accent and sends out a ring when a name is kept (from 99 Names). */
@Composable
private fun HeartButton(favourite: Boolean, onToggle: () -> Unit) {
    val p = palette
    val haptics = LocalHapticFeedback.current
    val still = reducedMotion()
    val burst = remember { Animatable(0f) }
    var go by remember { mutableStateOf(0) }
    LaunchedEffect(go) { if (go > 0) { burst.snapTo(0f); burst.animateTo(1f, tween(520)) } }
    val bg by animateColorAsState(if (favourite) p.accent else p.card, tween(AppMotion.FAST), label = "heart-bg")
    val pop by animateFloatAsState(if (favourite) 1f else 0f, spring(dampingRatio = .4f, stiffness = 600f), label = "heart-pop")
    Box(
        Modifier.size(40.dp).pressable({
            if (!favourite) {
                haptics.performHapticFeedback(HapticFeedbackType.LongPress)
                if (!still) go++
            } else {
                haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            }
            onToggle()
        }, scale = .88f),
        contentAlignment = Alignment.Center,
    ) {
        val t = burst.value
        if (t > 0f && t < 1f) {
            val e = AppMotion.easeOut.transform(t)
            Canvas(Modifier.requiredSize(60.dp)) {
                drawCircle(p.accent.copy(alpha = 1 - t), radius = (20.dp + 9.dp * e).toPx(), style = Stroke((2.5f * (1 - t) + .5f).dp.toPx()))
            }
        }
        Box(Modifier.size(40.dp).clip(CircleShape).background(bg), contentAlignment = Alignment.Center) {
            // The filled heart grows over the outline with a little overshoot.
            HeartIcon(p.title, 19.dp, filled = false, modifier = Modifier.alpha(1f - pop.coerceIn(0f, 1f)))
            HeartIcon(Color.White, 19.dp, filled = true, modifier = Modifier.graphicsLayer { scaleX = pop; scaleY = pop })
        }
    }
}

/** Rounded previous / next button; its label rolls to the neighbouring name. */
@Composable
private fun PillButton(label: String, onClick: (() -> Unit)?, modifier: Modifier, forward: Boolean, filled: Boolean = false) {
    val p = palette
    val fg = if (filled) Color.White else p.title
    val enabled by animateFloatAsState(if (onClick == null) .35f else 1f, tween(AppMotion.FAST), label = "pill")
    // Forward points the way the pages turn: right, or left in Urdu.
    val flip = if (forward != Settings.language.rtl) 1f else -1f
    val arrow = @Composable {
        AppIcon(Glyph.ChevronRight, if (filled) fg else p.accent, 20.dp, Modifier.graphicsLayer { scaleX = flip })
    }
    Row(
        modifier.height(48.dp).alpha(enabled).pressable(onClick, scale = .96f).clip(RoundedCornerShape(50))
            .background(if (filled) p.accent else p.card).padding(horizontal = 14.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Center,
    ) {
        if (!forward) { arrow(); Spacer(Modifier.width(6.dp)) }
        Swap(label, Modifier.weight(1f, fill = false)) {
            Txt(it, style(14.sp, fg, FontWeight.Bold, family = AppFonts.sans), maxLines = 1)
        }
        if (forward) { Spacer(Modifier.width(6.dp)); arrow() }
    }
}
