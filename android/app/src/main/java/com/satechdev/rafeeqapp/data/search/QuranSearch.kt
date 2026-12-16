package com.satechdev.rafeeqapp.data.search

import android.content.Context
import com.satechdev.rafeeqapp.data.quran.Editions
import com.satechdev.rafeeqapp.data.quran.QuranText
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Finds ayahs by their Arabic text and by three translations that ship in
 * the app for this (assets/search: Asad's English, Jalandhari's Urdu and the
 * transliteration, one ayah a line), so it works offline for every ayah.
 */
object QuranSearch {
    enum class Field { Arabic, English, Urdu, Transliteration }

    /** Every text by ayah (0 to 6235), as written and folded. */
    class Texts(val original: Map<Field, List<String>>) {
        val folded: Map<Field, Array<String>> = original.mapValues { (field, lines) ->
            Array(lines.size) { if (field == Field.Transliteration) SearchText.translitKey(lines[it]) else SearchText.fold(lines[it]) }
        }
    }

    /** Ayahs whose [field] holds the query: the first few in Quran order, and how many in all. */
    class Found(val field: Field, val ayahs: List<Int>, val total: Int)

    @Volatile var texts: Texts? = null
        private set
    private val lock = Mutex()

    suspend fun load(context: Context, quran: QuranText) = lock.withLock {
        if (texts != null) return@withLock
        texts = withContext(Dispatchers.Default) {
            // The same copies the reader uses (Editions.BUNDLED), read once.
            suspend fun asset(name: String) = Editions.bundled(context, name).orEmpty()
            Texts(
                mapOf(
                    Field.Arabic to quran.ayahs.map { it.text },
                    Field.English to asset("en.asad"),
                    Field.Urdu to asset("ur.jalandhry"),
                    Field.Transliteration to asset("en.transliteration"),
                ),
            )
        }
    }

    /**
     * The ayahs matching [query]: Arabic and Urdu for Arabic-script queries,
     * English and transliteration for Latin ones. Short queries are skipped,
     * since they would match nearly everything.
     */
    fun find(texts: Texts, query: String, keep: Int = 40): List<Found> {
        val q = SearchText.fold(query)
        val arabic = SearchText.hasArabic(query)
        if (q.length < (if (arabic) 2 else 3) || q.all { it.isDigit() }) return emptyList()
        val fields = if (arabic) listOf(Field.Arabic, Field.Urdu) else listOf(Field.English, Field.Transliteration)
        return fields.mapNotNull { field ->
            val lines = texts.folded[field] ?: return@mapNotNull null
            // Transliteration ignores spaces, apostrophes and doubled letters.
            val key = if (field == Field.Transliteration) SearchText.translitKey(query) else q
            if (key.length < 3 && !arabic) return@mapNotNull null
            fun scan(test: (String) -> Boolean): Found? {
                val hits = ArrayList<Int>()
                var total = 0
                for (i in lines.indices) {
                    if (test(lines[i])) {
                        total++
                        if (hits.size < keep) hits += i
                    }
                }
                return if (total == 0) null else Found(field, hits, total)
            }
            // The phrase as typed; failing that, ayahs holding every word.
            scan { it.contains(key) } ?: run {
                val words = q.split(' ').filter { it.length >= (if (arabic) 2 else 3) }
                if (field == Field.Transliteration) {
                    // Its words anywhere in the ayah, each written as loosely as the phrase.
                    val parts = query.trim().split(Regex("\\s+")).map { SearchText.translitKey(it) }.filter { it.length >= 3 }
                    if (parts.size < 2) null else scan { line -> parts.all { line.contains(it) } }
                } else if (words.size < 2) null else scan { line -> words.all { line.contains(it) } }
            }
        }
    }
}
