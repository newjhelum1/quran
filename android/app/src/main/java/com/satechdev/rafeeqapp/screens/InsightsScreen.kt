package com.satechdev.rafeeqapp.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.InsightMetric
import com.satechdev.rafeeqapp.data.Insights
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.launch
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.Locale
import kotlin.math.abs

private val InsightMetric.title get() = when (this) {
    InsightMetric.App -> R.string.insightsApp
    InsightMetric.Listening -> R.string.insightsListening
    InsightMetric.Reading -> R.string.insightsReading
}

private val InsightMetric.glyph get() = when (this) {
    InsightMetric.App -> Glyph.Smartphone
    InsightMetric.Listening -> Glyph.Headphones
    InsightMetric.Reading -> Glyph.AutoStories
}

/**
 * Insights: time in the app, listening and reading, chosen in the tabs or swiped between as
 * pages; each with today against yesterday and the last seven days as bars, the last week and
 * month against the ones before, the daily, weekly and monthly averages and the total; then the
 * azans that played, shares, pictures, bookmarks, the day streak and when the person joined.
 * All of it is kept on the device.
 */
@Composable
fun InsightsScreen() {
    val nav = LocalNavigator.current
    val p = palette
    val metrics = InsightMetric.entries
    val pager = rememberPagerState { metrics.size }
    val scope = rememberCoroutineScope()
    Column(Modifier.fillMaxSize().background(p.background)) {
        AppBar(tr(R.string.insights), onBack = nav::pop, divider = false)
        Tabs(metrics.map { tr(it.title) }, pager.currentPage) { scope.launch { pager.animateScrollToPage(it) } }
        HorizontalPager(pager, Modifier.fillMaxSize(), beyondViewportPageCount = 1) { page ->
            val metric = metrics[page]
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
                LazyColumn(
                    Modifier.widthIn(max = 760.dp).fillMaxSize(),
                    contentPadding = PaddingValues(start = 12.dp, top = 12.dp, end = 12.dp, bottom = playerAwareBottom),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    today(metric)
                    compared(metric)
                    averages(metric)
                    activity()
                }
            }
        }
    }
}

/** Seconds as "1h 24m" or "12m", in the app's language and digits. */
@Composable
private fun duration(seconds: Int): String {
    val minutes = seconds / 60
    val hours = minutes / 60
    return if (hours > 0) tr(R.string.durationHM, localNumber(hours), localNumber(minutes % 60)) else tr(R.string.durationM, localNumber(minutes))
}

@Composable
private fun longDate(millis: Long): String {
    val locale = Locale.forLanguageTag(Settings.language.code)
    val date = Instant.ofEpochMilli(millis).atZone(ZoneId.systemDefault()).toLocalDate()
    return "${localNumber(date.dayOfMonth)} ${date.format(DateTimeFormatter.ofPattern("LLLL", locale))} ${localNumber(date.year)}"
}

private fun LazyListScope.title(key: String, text: @Composable () -> String) {
    item(key = key) { Box(Modifier.padding(start = 4.dp, top = 8.dp)) { SectionTitle(text()) } }
}

private fun LazyListScope.note(key: String, text: @Composable () -> String) {
    item(key = key) { Txt(text(), style(13.sp, palette.subtitle, lineHeight = 1.35f), Modifier.padding(horizontal = 4.dp)) }
}

/** Today's time, large, how it stands against yesterday, and the last seven days as bars. */
private fun LazyListScope.today(metric: InsightMetric) {
    title("todayTitle") { tr(R.string.insightsToday) }
    item(key = "today") {
        val p = palette
        val today = Insights.seconds(metric, LocalDate.now())
        val yesterday = Insights.seconds(metric, 1, daysAgo = 1)
        Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card).padding(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                AppIcon(metric.glyph, p.subtitle, 18.dp)
                Spacer(Modifier.width(6.dp))
                Txt(tr(metric.title), style(14.sp, p.subtitle))
            }
            Spacer(Modifier.height(4.dp))
            Txt(duration(today), style(34.sp, p.title, FontWeight.Bold))
            Spacer(Modifier.height(4.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Change(today, yesterday)
                Spacer(Modifier.width(6.dp))
                Txt(tr(R.string.insightsVsYesterday), style(13.sp, p.subtitle))
            }
            Spacer(Modifier.height(16.dp))
            WeekBars(metric)
        }
    }
    note("todayNote") { tr(R.string.insightsSince, longDate(Insights.started)) }
}

/** The last seven days as bars, oldest first, today last and in full colour, with the most minutes marked. */
@Composable
private fun WeekBars(metric: InsightMetric) {
    val label = tr(R.string.insightsLast7)
    val p = palette
    val locale = Locale.forLanguageTag(Settings.language.code)
    val start = LocalDate.now()
    val days = (6 downTo 0).map { back ->
        val day = start.minusDays(back.toLong())
        day.dayOfWeek.getDisplayName(TextStyle.SHORT, locale) to Insights.seconds(metric, day) / 60
    }
    val most = days.maxOf { it.second }.coerceAtLeast(1)
    Column(Modifier.semantics { contentDescription = label }) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.weight(1f).height(1.dp).background(p.divider))
            Spacer(Modifier.width(6.dp))
            Txt(localNumber(most), style(11.sp, p.subtitle))
        }
        Canvas(Modifier.fillMaxWidth().height(120.dp)) {
            val slot = size.width / days.size
            val bar = slot * .5f
            days.forEachIndexed { i, (_, minutes) ->
                val h = (minutes.toFloat() / most * size.height).coerceAtLeast(if (minutes > 0) 3.dp.toPx() else 0f)
                drawRoundRect(
                    if (i == days.lastIndex) p.accent else p.accent.copy(alpha = .35f),
                    Offset(i * slot + (slot - bar) / 2, size.height - h),
                    Size(bar, h),
                    CornerRadius(4.dp.toPx()),
                )
            }
            drawLine(p.divider, Offset(0f, size.height), Offset(size.width, size.height), 1.dp.toPx())
        }
        Spacer(Modifier.height(4.dp))
        Row(Modifier.fillMaxWidth()) {
            days.forEach { (label, _) ->
                Txt(label, style(11.sp, p.subtitle, align = TextAlign.Center), Modifier.weight(1f), maxLines = 1)
            }
        }
    }
}

/** How [now] stands against [before]: up or down by how much, in green or orange, or the same. */
@Composable
private fun Change(now: Int, before: Int) {
    val p = palette
    val difference = now - before
    val tint = when {
        difference > 0 -> Color(0xFF34A853)
        difference < 0 -> Color(0xFFF57C00)
        else -> p.subtitle
    }
    Row(verticalAlignment = Alignment.CenterVertically) {
        AppIcon(if (difference > 0) Glyph.NorthEast else if (difference < 0) Glyph.SouthEast else Glyph.DragHandle, tint, 14.dp)
        Spacer(Modifier.width(3.dp))
        Txt(if (difference == 0) tr(R.string.insightsSame) else duration(abs(difference)), style(13.sp, tint, FontWeight.Bold))
    }
}

/** Rows on one card, with hairlines between them. */
@Composable
private fun Rows(vararg rows: @Composable () -> Unit) {
    val p = palette
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card)) {
        rows.forEachIndexed { i, row ->
            if (i > 0) Box(Modifier.padding(start = 16.dp).fillMaxWidth().height(1.dp).background(p.divider))
            row()
        }
    }
}

/** A title with its value at the end and, when given, how it stands against the period before. */
@Composable
private fun ValueRow(title: String, value: String, icon: Glyph? = null, change: (@Composable () -> Unit)? = null) {
    val p = palette
    Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 13.dp), verticalAlignment = Alignment.CenterVertically) {
        if (icon != null) {
            AppIcon(icon, p.accent, 20.dp)
            Spacer(Modifier.width(12.dp))
        }
        Txt(title, style(15.sp, p.title), Modifier.weight(1f))
        Spacer(Modifier.width(8.dp))
        Column(horizontalAlignment = Alignment.End) {
            Txt(value, style(15.sp, p.title, FontWeight.SemiBold))
            if (change != null) {
                Spacer(Modifier.height(2.dp))
                change()
            }
        }
    }
}

/** The last seven and thirty days, each against the same stretch just before it. */
private fun LazyListScope.compared(metric: InsightMetric) {
    title("comparedTitle") { tr(R.string.insightsCompared) }
    item(key = "compared") {
        val week = Insights.seconds(metric, 7)
        val weekBefore = Insights.seconds(metric, 7, daysAgo = 7)
        val month = Insights.seconds(metric, 30)
        val monthBefore = Insights.seconds(metric, 30, daysAgo = 30)
        Rows(
            { ValueRow(tr(R.string.insightsLast7), duration(week)) { Change(week, weekBefore) } },
            { ValueRow(tr(R.string.insightsLast30), duration(month)) { Change(month, monthBefore) } },
        )
    }
    note("comparedNote") { tr(R.string.insightsComparedNote) }
}

/** The daily, weekly and monthly averages since the person joined, and the total. */
private fun LazyListScope.averages(metric: InsightMetric) {
    title("averagesTitle") { tr(R.string.insightsAverages) }
    item(key = "averages") {
        val total = Insights.total(metric)
        val days = Insights.daysSinceJoined
        Rows(
            { ValueRow(tr(R.string.insightsDaily), duration(total / days)) },
            { ValueRow(tr(R.string.insightsWeekly), duration(total / ((days + 6) / 7).coerceAtLeast(1))) },
            { ValueRow(tr(R.string.insightsMonthly), duration(total / ((days + 29) / 30).coerceAtLeast(1))) },
            { ValueRow(tr(R.string.insightsTotal), duration(total)) },
        )
    }
    if (metric != InsightMetric.App) note("averagesNote") { tr(R.string.insightsReadingNote) }
}

/** The counts: azans played, shares, pictures, bookmarks, the day streak and days active; when the person joined; and that all of it stays on the device. */
private fun LazyListScope.activity() {
    title("activityTitle") { tr(R.string.insightsActivity) }
    item(key = "activity") {
        Rows(
            { ValueRow(tr(R.string.insightsAzans), localNumber(Insights.azans), Glyph.VolumeUp) },
            { ValueRow(tr(R.string.insightsShares), localNumber(Insights.shares), Glyph.Share) },
            { ValueRow(tr(R.string.insightsPictures), localNumber(Insights.pictures), Glyph.Photo) },
            { ValueRow(tr(R.string.insightsBookmarks), localNumber(Settings.bookmarks.size), Glyph.BookmarkBorder) },
            { ValueRow(tr(R.string.insightsStreak), localNumber(Insights.streak), Glyph.Fire) },
            { ValueRow(tr(R.string.insightsDaysActive), localNumber(Insights.daysActive), Glyph.CalendarMonth) },
            { ValueRow(tr(R.string.insightsJoined), longDate(Insights.joined), Glyph.HowToReg) },
        )
    }
    item(key = "privacy") {
        val p = palette
        Row(Modifier.padding(horizontal = 4.dp), verticalAlignment = Alignment.Top) {
            AppIcon(Glyph.Lock, p.subtitle, 14.dp, Modifier.padding(top = 2.dp))
            Spacer(Modifier.width(6.dp))
            Txt(tr(R.string.insightsPrivacy), style(13.sp, p.subtitle, lineHeight = 1.35f))
        }
    }
}
