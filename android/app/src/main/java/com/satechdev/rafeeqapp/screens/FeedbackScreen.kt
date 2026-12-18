package com.satechdev.rafeeqapp.screens

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.graphics.drawable.toBitmap
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Toast
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.style

/** What a message is about; its English subject goes on the email, whatever the app's language. */
enum class FeedbackKind(val label: Int, val subject: String) {
    Ayah(R.string.feedbackTypeAyah, "Mistake in an ayah"),
    Translation(R.string.feedbackTypeTranslation, "Mistake in a translation"),
    Prayer(R.string.feedbackTypePrayer, "Wrong prayer time"),
    Qibla(R.string.feedbackTypeQibla, "Qibla direction"),
    Bug(R.string.feedbackTypeBug, "Something is not working"),
    Feature(R.string.feedbackTypeFeature, "Feature request"),
    Other(R.string.feedbackTypeOther, "Feedback"),
}

/** The phone and app, sent along so a report can be looked into. */
object DeviceInfo {
    val appVersion get() = "${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})"
    val system get() = "${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})"

    /** "Google Pixel 4 XL"; the model alone when it already starts with the maker. */
    val model: String
        get() {
            val maker = Build.MANUFACTURER.replaceFirstChar { it.uppercase() }
            return if (Build.MODEL.startsWith(maker, ignoreCase = true)) Build.MODEL else "$maker ${Build.MODEL}"
        }

    fun block(language: String) = "App version: $appVersion\nAndroid version: $system\nDevice: $model\nLanguage: $language"
}

/** An app on the phone that can write an email, with its own name and icon. */
class MailApp(val pkg: String, val label: String, val icon: ImageBitmap)

/** The phone's email apps (Gmail, Outlook, the maker's Mail), each once. */
fun Context.mailApps(): List<MailApp> {
    val pm = packageManager
    val found = pm.queryIntentActivities(Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")), PackageManager.MATCH_DEFAULT_ONLY)
    return found.distinctBy { it.activityInfo.packageName }.map {
        MailApp(it.activityInfo.packageName, it.loadLabel(pm).toString(), it.loadIcon(pm).toBitmap(144, 144).asImageBitmap())
    }.sortedBy { it.label }
}

/**
 * Feedback: a mistake in the content, a wrong time, something broken or a feature to ask
 * for. The person picks what it is about and writes; the phone's details are filled in and
 * cannot be changed; Send offers the phone's mail apps with it all ready for support.
 */
@Composable
fun FeedbackScreen() {
    val nav = LocalNavigator.current
    val context = LocalContext.current
    val focus = LocalFocusManager.current
    val scope = rememberCoroutineScope()
    val p = palette
    var kind by rememberSaveable { mutableStateOf(FeedbackKind.Ayah) }
    var message by rememberSaveable { mutableStateOf("") }
    val ready = message.isNotBlank()
    val language = languageLabel(Settings.language)

    fun send(app: MailApp?) {
        val subject = "${if (BuildConfig.QURAN) "Quran" else "Rafeeq"}: ${kind.subject}"
        val body = "${message.trim()}\n\n\n— ${DeviceInfo.block(if (Settings.language.rtl) "Urdu" else "English")}\n"
        val uri = Uri.parse("mailto:${Links.FEEDBACK_EMAILS.joinToString(",")}?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}")
        val intent = Intent(Intent.ACTION_SENDTO, uri)
            .putExtra(Intent.EXTRA_EMAIL, Links.FEEDBACK_EMAILS.toTypedArray())
            .putExtra(Intent.EXTRA_SUBJECT, subject)
            .putExtra(Intent.EXTRA_TEXT, body)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (app != null) intent.setPackage(app.pkg)
        Analytics.event("feedback_sent", "kind" to kind.name.lowercase(), "app" to (app?.pkg ?: "none"))
        try {
            context.startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            Toast.show(Links.FEEDBACK_EMAILS.joinToString(", "))
        }
    }

    Column(Modifier.fillMaxSize().background(p.background).imePadding()) {
        AppBar(tr(R.string.feedback), onBack = nav::pop)
        Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
            Column(
                Modifier.widthIn(max = 760.dp).fillMaxWidth().verticalScroll(rememberScrollState())
                    .padding(start = 12.dp, top = 16.dp, end = 12.dp, bottom = 24.dp),
            ) {
                SectionTitle(tr(R.string.feedbackAbout))
                Spacer(Modifier.height(10.dp))
                Row(
                    Modifier.fillMaxWidth().height(52.dp)
                        .pressable({ focus.clearFocus(); showFeedbackKindSheet(scope, kind) { kind = it } }, scale = .98f)
                        .clip(RoundedCornerShape(12.dp)).background(p.card).padding(horizontal = 14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Txt(tr(kind.label), style(15.sp, p.title, FontWeight.SemiBold), Modifier.weight(1f), maxLines = 1)
                    AppIcon(Glyph.ArrowDown, p.subtitle, 22.dp)
                }

                Spacer(Modifier.height(22.dp))
                SectionTitle(tr(R.string.feedbackMessage))
                Spacer(Modifier.height(10.dp))
                BasicTextField(
                    value = message,
                    onValueChange = { message = it },
                    textStyle = style(15.sp, p.title, lineHeight = 1.45f),
                    cursorBrush = SolidColor(p.accent),
                    modifier = Modifier.fillMaxWidth().heightIn(min = 150.dp)
                        .clip(RoundedCornerShape(12.dp)).background(p.card).padding(14.dp),
                    decorationBox = { field ->
                        Box {
                            if (message.isEmpty()) Txt(tr(R.string.feedbackPlaceholder), style(15.sp, p.subtitle.copy(alpha = .7f), lineHeight = 1.45f))
                            field()
                        }
                    },
                )

                Spacer(Modifier.height(22.dp))
                SectionTitle(tr(R.string.feedbackDevice))
                Spacer(Modifier.height(10.dp))
                Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card)) {
                    val rows = listOf(
                        tr(R.string.feedbackAppVersion) to DeviceInfo.appVersion,
                        tr(R.string.feedbackSystem) to DeviceInfo.system,
                        tr(R.string.feedbackDeviceModel) to DeviceInfo.model,
                        tr(R.string.language) to language,
                    )
                    rows.forEachIndexed { i, (label, value) ->
                        if (i > 0) Box(Modifier.fillMaxWidth().height(1.dp).background(p.divider))
                        DetailRow(label, value)
                    }
                }
                Spacer(Modifier.height(8.dp))
                Txt(tr(R.string.feedbackDeviceNote), style(13.sp, p.subtitle), Modifier.padding(horizontal = 4.dp))
            }
        }
        val button by animateColorAsState(if (ready) p.accent else p.card, label = "send")
        Box(Modifier.fillMaxWidth().navigationBarsPadding(), contentAlignment = Alignment.Center) {
            Box(
                Modifier.widthIn(max = 760.dp).fillMaxWidth().padding(start = 12.dp, top = 8.dp, end = 12.dp, bottom = 12.dp).height(52.dp)
                    .pressable({
                        if (ready) {
                            focus.clearFocus()
                            showSendWithSheet(context.mailApps(), Links.FEEDBACK_EMAILS.joinToString(", ")) { send(it) }
                        }
                    }, scale = .97f)
                    .clip(RoundedCornerShape(14.dp)).background(button),
                contentAlignment = Alignment.Center,
            ) {
                Txt(tr(R.string.feedbackSend), style(16.sp, if (ready) p.checkForeground else p.subtitle, FontWeight.SemiBold))
            }
        }
    }
}

/** One line of the phone's details: what it is, and its value. */
@Composable
private fun DetailRow(label: String, value: String) {
    val p = palette
    Row(Modifier.fillMaxWidth().height(46.dp).padding(horizontal = 14.dp), verticalAlignment = Alignment.CenterVertically) {
        Txt(label, style(14.sp, p.subtitle), maxLines = 1)
        Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
        Txt(value, style(14.sp, p.title, FontWeight.SemiBold), maxLines = 1)
    }
}
