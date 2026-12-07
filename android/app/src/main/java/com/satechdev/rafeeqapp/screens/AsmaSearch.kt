package com.satechdev.rafeeqapp.screens

/**
 * Forgiving search over the 99 names. A query finds a name by:
 * - its number ("56", "۵۶"),
 * - its transliteration however it is spelt ("Latif", "lateef", "al-latif"),
 *   with one or two letters off in longer words ("lateif", "rehman"),
 * - its Arabic, typed in Arabic or Urdu letters ("لطیف"),
 * - its meaning in English or Urdu ("merciful", "مہربان"), or a word of its explanation.
 * Best matches come first.
 */
object AsmaSearch {
    private val articles = setOf("al", "ar", "as", "ash", "at", "ad", "adh", "az", "an", "ath", "ul", "ur", "us", "ush", "ut", "ud", "un", "uz", "ut")

    fun search(names: List<AsmaName>, query: String): List<AsmaName> {
        val q = searchKey(query)
        if (q.isEmpty()) return names
        return names.map { it to score(it, q) }.filter { it.second > 0 }
            .sortedWith(compareByDescending<Pair<AsmaName, Int>> { it.second }.thenBy { it.first.number })
            .map { it.first }
    }

    /** How well [name] matches the search key [q]; 0 for not at all. */
    fun score(name: AsmaName, q: String): Int {
        q.toIntOrNull()?.let { return if (it == name.number) 1000 else 0 }
        val words = name.transliteration.split(' ', '-').map(::searchKey).filter { it.isNotEmpty() }
        val core = words.filter { it !in articles }
        val keys = (core + core.joinToString("") + words.joinToString("")).distinct()
        var best = 0
        fun hit(score: Int) { if (score > best) best = score }

        if (keys.any { it == q }) hit(950)
        if (keys.any { it.startsWith(q) }) hit(900)
        if (keys.any { it.contains(q) }) hit(800)
        if (searchKey(name.name).contains(q)) hit(850)
        // Typos: compare with each word, and with the start of each word while still typing.
        if (q.length >= 4) {
            val allowed = if (q.length >= 7) 2 else 1
            val d = keys.minOf { minOf(distance(q, it), distance(q, it.take(q.length))) }
            if (d <= allowed) hit(700 - d * 100)
        }

        val meanings = listOf(name.meaning, name.urduMeaning).map(::searchKey)
        if (meanings.any { it.contains(q) }) hit(600)
        if (q.length >= 5) {
            val meaningWords = (name.meaning.split(' ', '/', ',') + name.urduMeaning.split(' ')).map(::searchKey).filter { it.length >= 4 }
            if (meaningWords.any { distance(q, it) <= 1 }) hit(450)
        }
        if (q.length >= 4 && searchKey(name.desc).contains(q)) hit(200)
        return best
    }

    /** Levenshtein distance. */
    internal fun distance(a: String, b: String): Int {
        if (a == b) return 0
        var prev = IntArray(b.length + 1) { it }
        for (i in 1..a.length) {
            val cur = IntArray(b.length + 1)
            cur[0] = i
            for (j in 1..b.length) {
                cur[j] = minOf(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + if (a[i - 1] == b[j - 1]) 0 else 1)
            }
            prev = cur
        }
        return prev[b.length]
    }
}
