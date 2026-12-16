package com.satechdev.rafeeqapp.screens

import androidx.compose.ui.graphics.lerp
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.formatCountdown
import com.satechdev.rafeeqapp.data.prayer.local
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import com.satechdev.rafeeqapp.data.quran.QuranStore
import com.satechdev.rafeeqapp.data.quran.SurahNames
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.style
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** Home's first moments after the app opens: whether the sun's walk has played. */
object HomeIntro {
    /** Once per start of the app, not on coming back to the tab. */
    var played = false
}

// ---------- The ayah of the day ----------

/**
 * The ayah of the day: its meaning in the app's language (no Arabic), where it is in the
 * Quran, and a tap into the reader at it. [glow] shades it for a moment when the notification led here.
 */
@Composable
internal fun DailyAyahCard(date: LocalDate, glow: Float) {
    val p = palette
    val nav = LocalNavigator.current
    val context = LocalContext.current
    val language = Settings.language
    val urdu = language == AppLanguage.Urdu
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val pick = remember(date) { DailyAyah.of(date) }
    var text by remember(pick, language) { mutableStateOf<String?>(null) }
    var surah by remember(pick, language) { mutableStateOf<String?>(null) }
    LaunchedEffect(pick, language) {
        text = DailyAyah.text(context, pick, language)
        surah = if (urdu) SurahNames.urdu.getOrNull(pick.surah) else runCatching { QuranStore.get(context).surah(pick.surah).englishName }.getOrNull()
    }
    val reference = tr(R.string.quranReference, "${localNumber(pick.surah)}:${localNumber(pick.ayah)}")
    val shape = RoundedCornerShape(16.dp)
    Column(
        Modifier
            .fillMaxWidth()
            .pressable({ nav.push(Route.QuranReader(surah = pick.surah, ayah = pick.ayah)) })
            .clip(shape)
            .background(lerp(p.card, p.title, .12f * glow))
            .drawBehind {
                // A soft light in the top corner, and a faint ring like an ayah's end mark.
                val corner = Offset(if (rtl) 0f else size.width, 0f)
                drawCircle(Brush.radialGradient(listOf(p.accent.copy(alpha = .12f), Color.Transparent), corner, 160.dp.toPx()), 160.dp.toPx(), corner)
                val ring = Offset(if (rtl) 34.dp.toPx() else size.width - 34.dp.toPx(), 34.dp.toPx())
                drawCircle(p.accent.copy(alpha = .10f), 44.dp.toPx(), ring, style = androidx.compose.ui.graphics.drawscope.Stroke(1.5.dp.toPx()))
                drawCircle(p.accent.copy(alpha = .07f), 36.dp.toPx(), ring, style = androidx.compose.ui.graphics.drawscope.Stroke(1.dp.toPx()))
            }
            .padding(16.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            AppIcon(Glyph.QuranSolid, p.accent, 18.dp)
            Spacer(Modifier.width(8.dp))
            Txt(reference, style(14.sp, p.accent, FontWeight.SemiBold), maxLines = 1)
            surah?.let {
                Txt(" · $it", style(14.sp, p.subtitle, FontWeight.Medium), Modifier.weight(1f, fill = false), maxLines = 1)
            }
        }
        Spacer(Modifier.height(12.dp))
        AnimatedContent(text, transitionSpec = { fadeIn(tween(AppMotion.PAGE)) togetherWith fadeOut(tween(AppMotion.FAST)) }, label = "ayah") { shown ->
            Txt(
                shown.orEmpty(),
                style(
                    if (urdu) 18.sp else 16.sp, p.title,
                    family = if (urdu) AppFonts.urdu else AppFonts.sans,
                    lineHeight = if (urdu) 1.9f else 1.55f,
                ),
                Modifier.fillMaxWidth().heightIn(min = 48.dp),
            )
        }
        Spacer(Modifier.height(14.dp))
        Box(Modifier.fillMaxWidth().height(1.dp).background(p.divider))
        Spacer(Modifier.height(10.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Txt(tr(R.string.dailyAyahRead), style(14.sp, p.accent, FontWeight.SemiBold), maxLines = 1)
            Spacer(Modifier.width(4.dp))
            AppIcon(Glyph.CupertinoChevronForward, p.accent, 14.dp, Modifier.graphicsLayer { scaleX = if (rtl) -1f else 1f })
        }
    }
}
