package com.satechdev.rafeeqapp.data

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** What a share was of, for Insights: the app itself, or an ayah's or a name's picture. */
enum class ShareKind { App, Picture }

/**
 * Opens the share sheet for [send], and counts the share in Insights once something is picked
 * from it (the sheet tells [ShareChosenReceiver]), not when the sheet is only opened and closed.
 */
fun Context.shareCounted(send: Intent, kind: ShareKind, newTask: Boolean = false) {
    val chosen = Intent(this, ShareChosenReceiver::class.java).putExtra(ShareChosenReceiver.KIND, kind.name)
    val callback = PendingIntent.getBroadcast(
        this, kind.ordinal, chosen,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
    )
    val chooser = Intent.createChooser(send, null, callback.intentSender)
    if (newTask) chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    startActivity(chooser)
}

/** Told by the share sheet that an app was picked from it. */
class ShareChosenReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.getStringExtra(KIND)) {
            ShareKind.Picture.name -> Insights.countPicture(context)
            else -> Insights.countShare(context)
        }
    }

    companion object {
        const val KIND = "kind"
    }
}
