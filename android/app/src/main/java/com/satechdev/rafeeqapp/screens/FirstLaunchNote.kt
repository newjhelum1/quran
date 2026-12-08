package com.satechdev.rafeeqapp.screens

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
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
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Toast
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.AppSheet
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Reveal
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.delay

/** Where people report mistakes in the content. */
private const val REPORT_EMAIL = "teamsazen@gmail.com"

private const val SEEN = "firstNoteSeen.v1"

/**
 * The one-time note from the Urdu Audio Quran app: the content was prepared
 * with care, any mistake was never intended, and here is how to report one.
 * Shown once, a moment after Home first appears (new installs and updates
 * alike); only its buttons close it, and it never comes back after that.
 */
@Composable
fun FirstLaunchNote(onHome: Boolean) {
    var seen by remember { mutableStateOf(Settings.flag(SEEN)) }
    var visible by remember { mutableStateOf(false) }
    LaunchedEffect(onHome, seen) {
        if (onHome && !seen) {
            delay(700) // let Home settle first
            visible = true
        }
    }
    val context = LocalContext.current
    fun close() {
        Settings.setFlag(SEEN)
        seen = true
        visible = false
    }
    AppSheet(visible, onDismiss = ::close, dismissible = false) {
        NoteContent(
            onBegin = { Analytics.event("first_note_begin"); close() },
            onReport = { Analytics.event("first_note_report_mistake"); close(); context.reportMistake() },
        )
    }
}

@Composable
private fun NoteContent(onBegin: () -> Unit, onReport: () -> Unit) {
    val p = palette
    val urdu = Settings.language.rtl
    Logo()
    Spacer(Modifier.height(18.dp))
    Reveal(160) {
        Txt(tr(R.string.firstNoteTitle), style(22.sp, p.title, FontWeight.Bold, lineHeight = if (urdu) 1.6f else 1.25f, align = TextAlign.Center), Modifier.fillMaxWidth())
    }
    Spacer(Modifier.height(10.dp))
    Reveal(240) {
        Txt(tr(R.string.firstNoteMessage), style(16.sp, p.subtitle, lineHeight = if (urdu) 1.9f else 1.45f, align = TextAlign.Center), Modifier.fillMaxWidth())
    }
    Spacer(Modifier.height(16.dp))
    Reveal(320) {
        Column(
            Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(p.accent.copy(alpha = .1f)).padding(horizontal = 18.dp, vertical = 14.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Txt(
                tr(R.string.firstNoteDua),
                style(20.sp, p.title, family = AppFonts.urdu, lineHeight = 1.9f, align = TextAlign.Center).copy(textDirection = TextDirection.Rtl),
                Modifier.fillMaxWidth(),
            )
            if (!urdu) {
                Spacer(Modifier.height(4.dp))
                Txt(
                    tr(R.string.firstNoteDuaEnglish),
                    style(13.sp, p.subtitle, lineHeight = 1.4f, align = TextAlign.Center).copy(fontStyle = FontStyle.Italic),
                    Modifier.fillMaxWidth(),
                )
            }
        }
    }
    Spacer(Modifier.height(24.dp))
    Reveal(400) { Pill(tr(R.string.firstNoteBegin), filled = true, onClick = onBegin) }
    Spacer(Modifier.height(10.dp))
    Reveal(460) { Pill(tr(R.string.reportMistake), filled = false, icon = Glyph.Mail, onClick = onReport) }
}

/** The app's logo, springing in with a soft ring behind it. */
@Composable
private fun Logo() {
    val p = palette
    val still = reducedMotion()
    val t = remember { Animatable(if (still) 1f else 0f) }
    val ring = remember { Animatable(if (still) 1f else 0f) }
    LaunchedEffect(Unit) {
        delay(120)
        t.animateTo(1f, spring(dampingRatio = .55f, stiffness = Spring.StiffnessLow))
    }
    LaunchedEffect(Unit) {
        delay(260)
        ring.animateTo(1f, tween(900, easing = com.satechdev.rafeeqapp.ui.AppMotion.easeOut))
    }
    Box(Modifier.size(112.dp), contentAlignment = Alignment.Center) {
        Box(
            Modifier.size(112.dp).graphicsLayer {
                val s = .7f + .3f * ring.value
                scaleX = s; scaleY = s
                alpha = ring.value
            }.clip(CircleShape).background(p.accent.copy(alpha = .1f)),
        )
        Image(
            painterResource(R.drawable.logo), null,
            Modifier.size(84.dp).graphicsLayer {
                val s = .6f + .4f * t.value
                scaleX = s; scaleY = s
                alpha = t.value.coerceIn(0f, 1f)
            }.clip(CircleShape),
            contentScale = ContentScale.Crop,
        )
    }
}

@Composable
private fun Pill(label: String, filled: Boolean, icon: Glyph? = null, onClick: () -> Unit) {
    val p = palette
    val fg = if (filled) p.checkForeground else p.accent
    Row(
        Modifier.fillMaxWidth().height(52.dp).pressable(onClick, scale = .97f).clip(RoundedCornerShape(50))
            .background(if (filled) p.accent else p.accent.copy(alpha = .1f)).padding(horizontal = 20.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Center,
    ) {
        if (icon != null) { AppIcon(icon, fg, 22.dp); Spacer(Modifier.width(8.dp)) }
        Txt(label, style(16.sp, fg, FontWeight.SemiBold), maxLines = 1)
    }
}

/** Opens an email draft to report a mistake. */
fun Context.reportMistake() {
    val subject = "Rafeeq: mistake report"
    val body = "Where in the app (e.g. Surah and ayah, or the screen):\n\nWhat is wrong:\n\n\nApp version: ${BuildConfig.VERSION_NAME}\n"
    val uri = Uri.parse("mailto:$REPORT_EMAIL?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}")
    try {
        startActivity(Intent(Intent.ACTION_SENDTO, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    } catch (_: ActivityNotFoundException) {
        Toast.show(REPORT_EMAIL)
    }
}
