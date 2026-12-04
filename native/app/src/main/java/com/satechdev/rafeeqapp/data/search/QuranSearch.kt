package com.satechdev.rafeeqapp.data.search

import android.content.Context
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
        val folded: Map<Field, Array<String>> = original.mapValues { (_, lines) -> Array(lines.size) { SearchText.fold(lines[it]) } }
    }

    /** Ayahs whose [field] holds the query: the first few in Quran order, and how many in all. */
    class Found(val field: Field, val ayahs: List<Int>, val total: Int)

    @Volatile var texts: Texts? = null
        private set
    private val lock = Mutex()

    suspend fun load(context: Context, quran: QuranText) = lock.withLock {
        if (texts != null) return@withLock
        texts = withContext(Dispatchers.Default) {
            fun asset(name: String) = context.assets.open("search/$name.txt").bufferedReader().readLines().filter { it.isNotEmpty() }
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
            val hits = ArrayList<Int>()
            var total = 0
            for (i in lines.indices) {
                if (lines[i].contains(q)) {
                    total++
                    if (hits.size < keep) hits += i
                }
            }
            if (total == 0) null else Found(field, hits, total)
        }
    }
}
