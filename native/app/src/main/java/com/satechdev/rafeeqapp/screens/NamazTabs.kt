package com.satechdev.rafeeqapp.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.ui.Spinner
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.quranStyle
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.launch

/*
 * The Namaz section in four tabs: the daily prayers, Janaza, and the two Eid
 * prayers. Janaza and Eid follow the Hanafi method taught in Pakistan, as the
 * rest of the guide does. Like NamazScreens.kt, the words are written here in
 * both languages. This content needs a scholar's review before release.
 */

/** Text in English and Urdu. */
private class Bi(val en: String, val ur: String) {
    @Composable fun get() = if (Settings.language.rtl) ur else en
}

/** One step: a title, an optional Arabic text and its meaning or instruction. */
private class PrayerStep(val title: Bi, val arabic: String? = null, val text: Bi, val repeat: Int? = null)

// ---------- Shared Arabic ----------

private const val TAKBEER = "اللّٰهُ أَكْبَرُ"

/** Sana for Janaza, with "wa jalla thana'uk". */
private const val SANA_JANAZA = "سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ وَجَلَّ ثَنَاؤُكَ وَلَا إِلٰهَ غَيْرُكَ"
private const val SANA = "سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ وَلَا إِلٰهَ غَيْرُكَ"
private const val SALAM = "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللّٰهِ"

/** Takbeer-e-Tashreeq, also said on the way to the Eid prayer. */
private const val TASHREEQ = "اللّٰهُ أَكْبَرُ اللّٰهُ أَكْبَرُ لَا إِلٰهَ إِلَّا اللّٰهُ وَاللّٰهُ أَكْبَرُ اللّٰهُ أَكْبَرُ وَلِلّٰهِ الْحَمْدُ"

// ---------- The tabs ----------

/** The Namaz section: daily prayers, Janaza, Eid ul-Fitr and Eid ul-Adha. */
@Composable
fun NamazScreen(tab: Int = 0) {
    val nav = LocalNavigator.current
    val p = palette
    val urdu = Settings.language.rtl
    val pager = rememberPagerState(initialPage = tab.coerceIn(0, 3)) { 4 }
    val scope = rememberCoroutineScope()
    Column(Modifier.fillMaxSize().background(p.background)) {
        AppBar(if (urdu) "نماز" else "Namaz", onBack = nav::pop)
        if (!rememberNamaz()) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Spinner(p.accent, 36.dp, 3.dp) }
            return@Column
        }
        Tabs(
            if (urdu) listOf("نماز", "جنازہ", "عید الفطر", "عید الاضحیٰ") else listOf("Namaz", "Janaza", "Eid ul-Fitr", "Eid ul-Adha"),
            pager.currentPage,
        ) { scope.launch { pager.animateScrollToPage(it) } }
        HorizontalPager(pager, Modifier.fillMaxSize(), beyondViewportPageCount = 1) { page ->
            when (page) {
                0 -> Page { dailyPrayers(nav::push) }
                1 -> Page { janaza() }
                else -> Page { eid(adha = page == 3) }
            }
        }
    }
}

@Composable
private fun Page(content: LazyListScope.() -> Unit) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        LazyColumn(
            Modifier.widthIn(max = 760.dp).fillMaxSize(),
            contentPadding = PaddingValues(start = 12.dp, top = 12.dp, end = 12.dp, bottom = playerAwareBottom),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            content = content,
        )
    }
}

// ---------- Namaz ----------

private fun LazyListScope.dailyPrayers(push: (Route) -> Unit) {
    item(key = "guide") {
        val urdu = Settings.language.rtl
        LinkCard(
            if (urdu) "مکمل نماز گائیڈ" else "Complete Namaz Guide",
            if (urdu) "وضو، اذکار، دعائیں اور نماز کا طریقہ" else "Wudu, recitations, duas and prayer method",
            Modifier.riseIn(0),
        ) { push(Route.NamazGuide) }
    }
    val prayers = NamazStore.prayers.orEmpty()
    itemsIndexed(prayers, key = { _, it -> it.id }) { i, prayer -> PrayerTile(prayer, Modifier.riseIn(i + 1)) }
}

// ---------- Janaza ----------

private val janazaAbout = Bi(
    "Namaz-e-Janaza is Fard-e-Kifayah: if some Muslims offer it, the rest are freed of it. It is prayed standing, with four takbeers, without ruku or sajdah, and without Azan or Iqamah. The hands are raised only at the first takbeer.",
    "نمازِ جنازہ فرضِ کفایہ ہے: کچھ مسلمان ادا کر لیں تو باقی سب سے ذمہ داری ختم ہو جاتی ہے۔ یہ کھڑے ہو کر چار تکبیروں کے ساتھ پڑھی جاتی ہے، اس میں رکوع، سجدہ، اذان اور اقامت نہیں۔ ہاتھ صرف پہلی تکبیر پر اٹھائے جاتے ہیں۔",
)

private val janazaSteps = listOf(
    PrayerStep(
        Bi("Niyyat (intention)", "نیت"),
        text = Bi(
            "Intend in the heart: \"I am offering the Janaza prayer with four takbeers, for Allah, as a dua for this deceased, behind this imam, facing the Qibla.\"",
            "دل میں نیت کریں: \"میں نمازِ جنازہ ادا کرتا ہوں چار تکبیروں کے ساتھ، واسطے اللہ تعالیٰ کے، دعا اس میت کے لیے، پیچھے اس امام کے، منہ کعبہ شریف کی طرف۔\"",
        ),
    ),
    PrayerStep(
        Bi("1st takbeer, then Sana", "پہلی تکبیر، پھر ثناء"),
        SANA_JANAZA,
        Bi(
            "Raise the hands to the ears, say Allahu Akbar and fold them. Then read Sana: Glory and praise be to You, O Allah. Blessed is Your name, exalted is Your majesty, sublime is Your praise, and there is no deity besides You.",
            "کانوں تک ہاتھ اٹھا کر اللہ اکبر کہیں اور ہاتھ باندھ لیں۔ پھر ثناء پڑھیں: اے اللہ! تو پاک ہے اور تیری ہی تعریف ہے، تیرا نام بابرکت ہے، تیری شان بلند ہے، تیری ثنا بڑی ہے، اور تیرے سوا کوئی معبود نہیں۔",
        ),
    ),
    // The Durood comes from the daily prayer's own step (namaz_prayers.json).
    PrayerStep(
        Bi("2nd takbeer, then Durood Ibrahimi", "دوسری تکبیر، پھر درودِ ابراہیمی"),
        null,
        Bi(
            "Say Allahu Akbar without raising the hands, then read the Durood Ibrahimi, the same as in the daily prayer.",
            "ہاتھ اٹھائے بغیر اللہ اکبر کہیں، پھر وہی درودِ ابراہیمی پڑھیں جو نماز میں پڑھتے ہیں۔",
        ),
    ),
)

private val janazaEnd = listOf(
    PrayerStep(
        Bi("4th takbeer, then Salam", "چوتھی تکبیر، پھر سلام"),
        SALAM,
        Bi(
            "Say Allahu Akbar, then turn the face to the right and to the left, saying Assalamu alaikum wa rahmatullah each time. The prayer is complete.",
            "اللہ اکبر کہیں، پھر دائیں اور بائیں جانب منہ پھیرتے ہوئے ہر بار السلام علیکم ورحمۃ اللہ کہیں۔ نماز مکمل ہو گئی۔",
        ),
    ),
)

/** Who the prayer is for; adult men and women share one dua. */
private enum class Deceased(val label: Bi) {
    Man(Bi("Man", "مرد")),
    Woman(Bi("Woman", "عورت")),
    Boy(Bi("Boy", "لڑکا")),
    Girl(Bi("Girl", "لڑکی")),
}

private const val DUA_ADULT = "اللّٰهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا وَشَاهِدِنَا وَغَائِبِنَا وَصَغِيرِنَا وَكَبِيرِنَا وَذَكَرِنَا وَأُنْثَانَا، اللّٰهُمَّ مَنْ أَحْيَيْتَهُ مِنَّا فَأَحْيِهِ عَلَى الْإِسْلَامِ، وَمَنْ تَوَفَّيْتَهُ مِنَّا فَتَوَفَّهُ عَلَى الْإِيمَانِ"
private const val DUA_BOY = "اللّٰهُمَّ اجْعَلْهُ لَنَا فَرَطًا وَاجْعَلْهُ لَنَا أَجْرًا وَذُخْرًا وَاجْعَلْهُ لَنَا شَافِعًا وَمُشَفَّعًا"
private const val DUA_GIRL = "اللّٰهُمَّ اجْعَلْهَا لَنَا فَرَطًا وَاجْعَلْهَا لَنَا أَجْرًا وَذُخْرًا وَاجْعَلْهَا لَنَا شَافِعَةً وَمُشَفَّعَةً"

private val adultMeaning = Bi(
    "O Allah, forgive our living and our dead, those present and those absent, our young and our old, our men and our women. O Allah, whoever of us You keep alive, keep alive upon Islam, and whoever of us You take, take upon faith.",
    "اے اللہ! ہمارے زندوں اور مُردوں کو، حاضر اور غائب کو، چھوٹوں اور بڑوں کو، مردوں اور عورتوں کو بخش دے۔ اے اللہ! ہم میں سے جسے تو زندہ رکھے اسے اسلام پر زندہ رکھ، اور جسے موت دے اسے ایمان پر موت دے۔",
)
private val adultNote = Bi(
    "For an adult, man or woman, the same dua is read.",
    "بالغ مرد اور بالغ عورت دونوں کے لیے یہی دعا پڑھی جاتی ہے۔",
)
private val boyMeaning = Bi(
    "O Allah, make him a forerunner for us, make him a reward and a treasure for us, and make him one who intercedes for us and whose intercession is accepted.",
    "اے اللہ! اس بچے کو ہمارے لیے آگے جا کر سامان کرنے والا بنا، اسے ہمارے لیے اجر اور ذخیرہ بنا، اور اسے ہماری سفارش کرنے والا اور مقبول سفارش والا بنا۔",
)
private val girlMeaning = Bi(
    "O Allah, make her a forerunner for us, make her a reward and a treasure for us, and make her one who intercedes for us and whose intercession is accepted.",
    "اے اللہ! اس بچی کو ہمارے لیے آگے جا کر سامان کرنے والی بنا، اسے ہمارے لیے اجر اور ذخیرہ بنا، اور اسے ہماری سفارش کرنے والی اور مقبول سفارش والی بنا۔",
)
private val childNote = Bi(
    "For a child who had not reached puberty.",
    "نابالغ بچے کے لیے۔",
)

private fun LazyListScope.janaza() {
    item(key = "about") { Note(janazaAbout.get(), Modifier.riseIn(0)) }
    val darood = NamazStore.prayers?.firstOrNull()?.steps?.firstOrNull { it.id == "darood" }?.arabic
    itemsIndexed(janazaSteps) { i, step ->
        StepCard(
            "${localNumber(i + 1)}- ${step.title.get()}", step.repeat,
            arabic = step.arabic ?: darood.takeIf { i == 2 }, arabicSize = 26.sp,
            explanation = step.text.get(), modifier = Modifier.riseIn(i + 1), arabicFirst = false,
        )
    }
    item(key = "dua") { DuaCard(janazaSteps.size + 1, Modifier.riseIn(janazaSteps.size + 1)) }
    itemsIndexed(janazaEnd) { i, step ->
        val n = janazaSteps.size + 2 + i
        StepCard("${localNumber(n)}- ${step.title.get()}", step.repeat, step.arabic, 26.sp, step.text.get(), Modifier.riseIn(n), arabicFirst = false)
    }
}

/** The third takbeer's dua, with a switch for who the prayer is for. */
@Composable
private fun DuaCard(number: Int, modifier: Modifier) {
    val p = palette
    val urdu = Settings.language.rtl
    var who by rememberSaveable { mutableIntStateOf(0) }
    val deceased = Deceased.entries[who]
    Column(modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card).padding(12.dp)) {
        Txt(
            "${localNumber(number)}- ${Bi("3rd takbeer, then the dua for the deceased", "تیسری تکبیر، پھر میت کے لیے دعا").get()}",
            local(15.sp, p.title, FontWeight.Bold, 1.5f, 1.25f),
        )
        Spacer(Modifier.height(6.dp))
        Txt(
            Bi("Say Allahu Akbar without raising the hands, then read the dua:", "ہاتھ اٹھائے بغیر اللہ اکبر کہیں، پھر یہ دعا پڑھیں:").get(),
            local(if (urdu) 18.sp else 15.sp, p.subtitle, urduHeight = 1.55f, englishHeight = 1.4f),
        )
        Spacer(Modifier.height(12.dp))
        // Who the prayer is for.
        Row(
            Modifier.fillMaxWidth().clip(RoundedCornerShape(50)).background(p.background).padding(4.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Deceased.entries.forEachIndexed { i, d ->
                val on = i == who
                val fill by animateColorAsState(if (on) p.accent else p.background, tween(220), label = "who-fill")
                val ink by animateColorAsState(if (on) p.checkForeground else p.title, tween(220), label = "who-ink")
                Box(
                    Modifier.weight(1f).pressable({ who = i }, scale = .95f).clip(RoundedCornerShape(50)).background(fill).padding(vertical = 8.dp),
                    contentAlignment = Alignment.Center,
                ) { Txt(d.label.get(), local(14.sp, ink, FontWeight.SemiBold, 1.4f, 1.2f), maxLines = 1) }
            }
        }
        // The dua rolls over when the choice changes; man and woman share it, so it stays.
        AnimatedContent(
            if (deceased == Deceased.Woman) Deceased.Man else deceased,
            transitionSpec = {
                (slideInVertically(tween(320)) { it / 6 } + fadeIn(tween(320))) togetherWith fadeOut(tween(160))
            },
            label = "dua",
        ) { d ->
            val (arabic, meaning, note) = when (d) {
                Deceased.Boy -> Triple(DUA_BOY, boyMeaning, childNote)
                Deceased.Girl -> Triple(DUA_GIRL, girlMeaning, childNote)
                else -> Triple(DUA_ADULT, adultMeaning, adultNote)
            }
            Column {
                Spacer(Modifier.height(14.dp))
                Txt(arabic, quranStyle(26.sp, p.title, TextAlign.Right).copy(lineHeight = 1.9.em, textDirection = TextDirection.Rtl), Modifier.fillMaxWidth())
                Spacer(Modifier.height(10.dp))
                Txt(
                    meaning.get(),
                    local(if (urdu) 19.sp else 16.sp, p.subtitle, urduHeight = 1.6f, englishHeight = 1.45f).copy(textAlign = if (urdu) TextAlign.Right else TextAlign.Left),
                    Modifier.fillMaxWidth(),
                )
                Spacer(Modifier.height(10.dp))
                Txt(note.get(), local(13.sp, p.accent, FontWeight.SemiBold, 1.5f, 1.3f), Modifier.fillMaxWidth())
            }
        }
    }
}

// ---------- Eid ----------

private val eidAbout = Bi(
    "The Eid prayer is two rak'at, Wajib, prayed in congregation with six extra takbeers: three in the first rak'ah and three in the second. There is no Azan or Iqamah. Its time is from about 20 minutes after sunrise until just before Zawal, and the khutbah comes after the prayer.",
    "عید کی نماز دو رکعت واجب ہے، جو جماعت کے ساتھ چھ زائد تکبیروں کے ساتھ پڑھی جاتی ہے: تین پہلی رکعت میں اور تین دوسری میں۔ اس کے لیے اذان اور اقامت نہیں۔ اس کا وقت طلوعِ آفتاب کے تقریباً بیس منٹ بعد سے زوال سے پہلے تک ہے، اور خطبہ نماز کے بعد ہوتا ہے۔",
)

private fun eidSteps(adha: Boolean) = listOf(
    PrayerStep(
        Bi("Niyyat (intention)", "نیت"),
        text = if (adha) Bi(
            "Intend in the heart: \"I am offering two rak'at Wajib of Eid ul-Adha with six extra takbeers, for Allah, behind this imam, facing the Qibla.\"",
            "دل میں نیت کریں: \"میں دو رکعت نمازِ عید الاضحیٰ واجب، چھ زائد تکبیروں کے ساتھ، واسطے اللہ تعالیٰ کے، پیچھے اس امام کے، منہ کعبہ شریف کی طرف ادا کرتا ہوں۔\"",
        ) else Bi(
            "Intend in the heart: \"I am offering two rak'at Wajib of Eid ul-Fitr with six extra takbeers, for Allah, behind this imam, facing the Qibla.\"",
            "دل میں نیت کریں: \"میں دو رکعت نمازِ عید الفطر واجب، چھ زائد تکبیروں کے ساتھ، واسطے اللہ تعالیٰ کے، پیچھے اس امام کے، منہ کعبہ شریف کی طرف ادا کرتا ہوں۔\"",
        ),
    ),
    PrayerStep(
        Bi("Takbeer-e-Tahreema, then Sana", "تکبیرِ تحریمہ، پھر ثناء"),
        SANA,
        Bi("Raise the hands to the ears, say Allahu Akbar, fold them and read Sana.", "کانوں تک ہاتھ اٹھا کر اللہ اکبر کہیں، ہاتھ باندھیں اور ثناء پڑھیں۔"),
    ),
    PrayerStep(
        Bi("Three extra takbeers", "تین زائد تکبیریں"),
        TAKBEER,
        Bi(
            "With the imam, say Allahu Akbar three times, raising the hands to the ears each time. After the first and second, let the hands hang at the sides; after the third, fold them.",
            "امام کے ساتھ تین بار اللہ اکبر کہیں اور ہر بار کانوں تک ہاتھ اٹھائیں۔ پہلی اور دوسری کے بعد ہاتھ چھوڑ دیں، تیسری کے بعد باندھ لیں۔",
        ),
        repeat = 3,
    ),
    PrayerStep(
        Bi("First rak'ah", "پہلی رکعت"),
        text = Bi(
            "Listen quietly as the imam recites Al-Fatiha and a surah, then do ruku and both sajdahs as in any prayer.",
            "امام سورۃ الفاتحہ اور کوئی سورت پڑھے گا، خاموشی سے سنیں، پھر عام نماز کی طرح رکوع اور دونوں سجدے کریں۔",
        ),
    ),
    PrayerStep(
        Bi("Second rak'ah: recitation, then three extra takbeers", "دوسری رکعت: قراءت، پھر تین زائد تکبیریں"),
        TAKBEER,
        Bi(
            "After the imam's recitation, say Allahu Akbar three times, raising the hands each time and letting them hang. At the fourth Allahu Akbar, go into ruku without raising the hands.",
            "امام کی قراءت کے بعد تین بار اللہ اکبر کہیں، ہر بار ہاتھ اٹھا کر چھوڑ دیں۔ چوتھی بار اللہ اکبر کہہ کر ہاتھ اٹھائے بغیر رکوع میں چلے جائیں۔",
        ),
        repeat = 3,
    ),
    PrayerStep(
        Bi("Complete the prayer", "نماز مکمل کریں"),
        SALAM,
        Bi(
            "Do both sajdahs, sit for Tashahhud, Durood and dua, and finish with salam to the right and to the left, as in any prayer.",
            "دونوں سجدے کریں، تشہد، درود اور دعا کے لیے بیٹھیں، اور عام نماز کی طرح دائیں اور بائیں سلام پھیر کر نماز مکمل کریں۔",
        ),
    ),
    PrayerStep(
        Bi("Khutbah", "خطبہ"),
        text = Bi(
            "After the prayer the imam gives the khutbah. Stay and listen to it in silence.",
            "نماز کے بعد امام خطبہ دیتا ہے۔ بیٹھے رہیں اور خاموشی سے سنیں۔",
        ),
    ),
)

private fun eidSunnahs(adha: Boolean) = listOf(
    Bi("Take a bath (ghusl) and use miswak", "غسل کرنا اور مسواک کرنا"),
    Bi("Wear your best clean clothes and use perfume", "اپنے بہترین صاف کپڑے پہننا اور خوشبو لگانا"),
    if (adha) Bi("Eat nothing before the prayer; eat first from your qurbani", "نماز سے پہلے کچھ نہ کھانا، پہلے قربانی کا گوشت کھانا")
    else Bi("Eat something sweet, such as an odd number of dates, before leaving", "نماز کے لیے جانے سے پہلے کوئی میٹھی چیز، جیسے طاق کھجوریں، کھانا"),
    if (adha) Bi("Say the takbeer aloud on the way to the prayer", "عید گاہ جاتے ہوئے بلند آواز سے تکبیر کہنا")
    else Bi("Pay Sadaqat-ul-Fitr before the prayer", "نماز سے پہلے صدقۂ فطر ادا کرنا"),
    if (adha) Bi("Offer the qurbani after the Eid prayer", "عید کی نماز کے بعد قربانی کرنا")
    else Bi("Say the takbeer quietly on the way to the prayer", "عید گاہ جاتے ہوئے آہستہ آواز سے تکبیر کہنا"),
    Bi("Go early, and come back by a different way", "جلدی جانا اور واپسی پر دوسرا راستہ اختیار کرنا"),
)

private fun LazyListScope.eid(adha: Boolean) {
    item(key = "about") { Note(eidAbout.get(), Modifier.riseIn(0)) }
    val steps = eidSteps(adha)
    itemsIndexed(steps) { i, step ->
        StepCard("${localNumber(i + 1)}- ${step.title.get()}", step.repeat, step.arabic, 26.sp, step.text.get(), Modifier.riseIn(i + 1), arabicFirst = false)
    }
    item(key = "sunnahs") { Sunnahs(eidSunnahs(adha), Modifier.riseIn(steps.size + 1)) }
    item(key = "takbeer") {
        StepCard(
            if (adha) Bi("Takbeer-e-Tashreeq", "تکبیرِ تشریق").get() else Bi("Takbeer on the way", "راستے کی تکبیر").get(),
            null, TASHREEQ, 26.sp,
            if (adha) Bi(
                "Said once after every fard prayer, from Fajr on 9 Dhul Hijjah to Asr on 13 Dhul Hijjah: men aloud, women quietly. Allah is the Greatest, Allah is the Greatest; there is no deity but Allah; Allah is the Greatest, Allah is the Greatest, and to Allah belongs all praise.",
                "9 ذوالحجہ کی فجر سے 13 ذوالحجہ کی عصر تک ہر فرض نماز کے بعد ایک بار کہنا: مرد بلند آواز سے، عورتیں آہستہ۔ اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اللہ کے سوا کوئی معبود نہیں، اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اور تمام تعریفیں اللہ ہی کے لیے ہیں۔",
            ).get() else Bi(
                "Said quietly on the way to the Eid prayer: Allah is the Greatest, Allah is the Greatest; there is no deity but Allah; Allah is the Greatest, Allah is the Greatest, and to Allah belongs all praise.",
                "عید گاہ جاتے ہوئے آہستہ آواز سے کہیں: اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اللہ کے سوا کوئی معبود نہیں، اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اور تمام تعریفیں اللہ ہی کے لیے ہیں۔",
            ).get(),
            Modifier.riseIn(steps.size + 2), arabicFirst = false,
        )
    }
}

/** A highlighted note at the top of a tab. */
@Composable
private fun Note(text: String, modifier: Modifier) {
    val p = palette
    Txt(
        text,
        local(if (Settings.language.rtl) 17.sp else 14.sp, p.selectedTitle, urduHeight = 1.65f, englishHeight = 1.45f),
        modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.selectedCard).padding(16.dp),
    )
}

@Composable
private fun Sunnahs(items: List<Bi>, modifier: Modifier) {
    val p = palette
    val urdu = Settings.language.rtl
    Column(modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card).padding(12.dp)) {
        Txt(Bi("Sunnahs of Eid", "عید کی سنتیں").get(), local(15.sp, p.title, FontWeight.Bold, 1.5f, 1.25f))
        items.forEach {
            Spacer(Modifier.height(8.dp))
            Row(verticalAlignment = Alignment.Top) {
                Txt("•", style(16.sp, p.accent, FontWeight.Bold), Modifier.padding(end = 8.dp))
                Txt(it.get(), local(if (urdu) 18.sp else 15.sp, p.subtitle, urduHeight = 1.55f, englishHeight = 1.4f), Modifier.weight(1f))
            }
        }
    }
}
