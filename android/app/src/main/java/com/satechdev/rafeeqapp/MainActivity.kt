package com.satechdev.rafeeqapp

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.lifecycle.lifecycleScope
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.data.Features
import com.satechdev.rafeeqapp.data.HomeLayout
import com.satechdev.rafeeqapp.data.Insights
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import com.satechdev.rafeeqapp.data.prayer.Reminders
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import com.satechdev.rafeeqapp.ui.AppFonts

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.auto(android.graphics.Color.TRANSPARENT, android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.auto(android.graphics.Color.TRANSPARENT, android.graphics.Color.TRANSPARENT),
        )
        super.onCreate(savedInstanceState)
        Settings.load(this)
        Analytics.init(this)
        Features.init(this)
        HomeLayout.init(this)
        DailyAyah.init(this)
        Insights.init(this)
        opened(intent)
        AppFonts.init(assets)
        setContent { AppRoot() }
        // Tops up the reminders if anything changed since they were last scheduled (Flutter does this on start too).
        lifecycleScope.launch(Dispatchers.Default) { Reminders.schedule(applicationContext) }
    }

    // Insights counts time in the app while it is on screen.
    override fun onResume() {
        super.onResume()
        Insights.setActive(true)
    }

    override fun onPause() {
        super.onPause()
        Insights.setActive(false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        opened(intent)
    }

    /** The ayah of the day's notification opens the app at Home's ayah. */
    private fun opened(intent: Intent?) {
        if (intent?.getStringExtra(DailyAyah.OPEN_EXTRA) == DailyAyah.OPEN_VALUE) {
            intent.removeExtra(DailyAyah.OPEN_EXTRA)
            DailyAyah.request()
        }
    }
}
