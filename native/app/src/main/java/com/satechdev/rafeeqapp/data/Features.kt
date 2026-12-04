package com.satechdev.rafeeqapp.data

import android.content.Context
import android.content.pm.ApplicationInfo
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.google.firebase.FirebaseApp
import com.google.firebase.remoteconfig.ConfigUpdate
import com.google.firebase.remoteconfig.ConfigUpdateListener
import com.google.firebase.remoteconfig.FirebaseRemoteConfig
import com.google.firebase.remoteconfig.FirebaseRemoteConfigException
import com.google.firebase.remoteconfig.remoteConfigSettings

/**
 * Features switched on or off from Firebase Remote Config, without an update.
 *
 * Offline first: the last value we heard is kept on the phone and used straight
 * away at launch, so the screen never waits for the network or flickers. With no
 * internet nothing changes; the next time the phone is online the new value is
 * fetched and applied (live, if the app is open). A phone that has never been
 * online uses the default.
 *
 * Debug builds have no Firebase, so there everything is on for testing.
 */
object Features {
    /** Remote Config key: true shows the Prophet's ﷺ 99 names. */
    const val ASMA_UN_NABI = "asma_un_nabi_enabled"

    /** Remote Config key: JSON for the Home countdown to Ramadan and the Eids (data/Countdown.kt). */
    const val HOME_COUNTDOWN = "home_countdown"

    /** Remote Config key: true lists the Wedding Invitation Card Maker app, once it is live on Play. */
    const val WEDDING_APP_LIVE = "wedding_app_live"

    private const val PREFS = "features"

    /** Show the Prophet's ﷺ 99 names. On by default; set false in the console to hide them. */
    var asmaUnNabi by mutableStateOf(true); private set

    /** The countdown's settings; empty means every default (all on). */
    var homeCountdown by mutableStateOf(""); private set

    /** Show the Wedding Invitation app in "Our other apps" (hidden until it is live). */
    var weddingAppLive by mutableStateOf(false); private set

    fun init(context: Context) {
        val app = context.applicationContext
        val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val debug = (app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        asmaUnNabi = debug || prefs.getBoolean(ASMA_UN_NABI, true)
        homeCountdown = prefs.getString(HOME_COUNTDOWN, "") ?: ""
        weddingAppLive = prefs.getBoolean(WEDDING_APP_LIVE, false)
        if (debug || FirebaseApp.getApps(app).isEmpty()) return

        // Nothing here may ever stop the app: any failure keeps the last value.
        runCatching {
            val config = FirebaseRemoteConfig.getInstance()
            config.setConfigSettingsAsync(remoteConfigSettings { minimumFetchIntervalInSeconds = 3600 })
            config.setDefaultsAsync(mapOf(ASMA_UN_NABI to true, HOME_COUNTDOWN to "", WEDDING_APP_LIVE to false))
            fun apply() {
                runCatching {
                    val on = config.getBoolean(ASMA_UN_NABI)
                    val countdown = config.getString(HOME_COUNTDOWN)
                    val wedding = config.getBoolean(WEDDING_APP_LIVE)
                    asmaUnNabi = on
                    homeCountdown = countdown
                    weddingAppLive = wedding
                    prefs.edit().putBoolean(ASMA_UN_NABI, on).putString(HOME_COUNTDOWN, countdown).putBoolean(WEDDING_APP_LIVE, wedding).apply()
                }
            }
            // Only a successful fetch changes anything; offline, the stored value stays.
            config.fetchAndActivate().addOnSuccessListener { apply() }
            // Changes made in the console reach open apps without a restart.
            config.addOnConfigUpdateListener(object : ConfigUpdateListener {
                override fun onUpdate(update: ConfigUpdate) {
                    if (update.updatedKeys.any { it == ASMA_UN_NABI || it == HOME_COUNTDOWN || it == WEDDING_APP_LIVE }) config.activate().addOnSuccessListener { apply() }
                }
                override fun onError(error: FirebaseRemoteConfigException) = Unit
            })
        }
    }
}
