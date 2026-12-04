package com.satechdev.rafeeqapp.data.search

import com.satechdev.rafeeqapp.screens.searchKey

/**
 * Text folding for the app-wide search.
 *
 * [fold] turns text into what is compared: Arabic and Urdu lose their vowel
 * marks and Quranic signs and share one form of each letter (so "الرحمن"
 * finds "ٱلرَّحْمَٰنِ"), Latin is lower-cased, and punctuation becomes single
 * spaces. [foldWithMap] also says where each folded character came from, so a
 * match can be highlighted in the original text.
 */
object SearchText {
    private fun isMark(c: Char) = c in 'ً'..'ٟ' || c == 'ٰ' || c in 'ۖ'..'ۭ' || c == 'ـ'

    private fun letter(c: Char): Char = when (c) {
        'أ', 'إ', 'آ', 'ٱ', 'ٲ', 'ٳ' -> 'ا'
        'ى', 'ی', 'ے', 'ې' -> 'ي'
        'ة', 'ۃ', 'ہ', 'ھ' -> 'ه'
        'ک' -> 'ك'
        'گ' -> 'ك'
        'ؤ' -> 'و'
        'ئ' -> 'ي'
        '٠', '۰' -> '0'; '١', '۱' -> '1'; '٢', '۲' -> '2'; '٣', '۳' -> '3'; '٤', '۴' -> '4'
        '٥', '۵' -> '5'; '٦', '۶' -> '6'; '٧', '۷' -> '7'; '٨', '۸' -> '8'; '٩', '۹' -> '9'
        else -> c.lowercaseChar()
    }

    fun fold(text: String): String = foldWithMap(text, null)

    /** Folds [text]; when [map] is given, map[i] is the index in [text] of folded char i. */
    fun foldWithMap(text: String, map: MutableList<Int>?): String {
        val out = StringBuilder(text.length)
        var space = true
        for ((i, raw) in text.withIndex()) {
            if (isMark(raw)) continue
            val c = letter(raw)
            if (c.isLetterOrDigit()) {
                out.append(c)
                map?.add(i)
                space = false
            } else if (!space) {
                out.append(' ')
                map?.add(i)
                space = true
            }
        }
        if (out.endsWith(' ')) {
            out.setLength(out.length - 1)
            map?.removeAt(map.lastIndex)
        }
        return out.toString()
    }

    /**
     * Transliteration as compared: letters only, each run of a letter once,
     * so "Wa qaalat", "wa'qa lat" and "waqalat" are all "waqalat".
     */
    fun translitKey(text: String, map: MutableList<Int>? = null): String {
        val out = StringBuilder(text.length)
        for ((i, raw) in text.withIndex()) {
            val c = raw.lowercaseChar()
            if (c !in 'a'..'z') continue
            if (out.isNotEmpty() && out.last() == c) continue
            out.append(c)
            map?.add(i)
        }
        return out.toString()
    }

    /** Where [key] (a [translitKey]) occurs in the transliteration [original]. */
    fun translitRanges(original: String, key: String, limit: Int = 6): List<IntRange> {
        if (key.isEmpty()) return emptyList()
        val map = mutableListOf<Int>()
        val folded = translitKey(original, map)
        val found = mutableListOf<IntRange>()
        var from = 0
        while (found.size < limit) {
            val at = folded.indexOf(key, from)
            if (at < 0) break
            var end = map[at + key.length - 1]
            // Take in the rest of a doubled letter ("aa").
            while (end + 1 < original.length && original[end + 1].lowercaseChar() == original[end].lowercaseChar()) end++
            found += map[at]..end
            from = at + key.length
        }
        return found
    }

    fun hasArabic(text: String) = text.any { it in '؀'..'ۿ' || it in 'ݐ'..'ݿ' }

    /**
     * Where [query] (already folded) occurs in [original], as ranges of the
     * original text. Each range runs on over the vowel marks that follow it.
     */
    fun ranges(original: String, query: String, limit: Int = 6): List<IntRange> {
        if (query.isBlank()) return emptyList()
        val map = mutableListOf<Int>()
        val folded = foldWithMap(original, map)
        val found = mutableListOf<IntRange>()
        var from = 0
        while (found.size < limit) {
            val at = folded.indexOf(query, from)
            if (at < 0) break
            val start = map[at]
            var end = map[at + query.length - 1]
            while (end + 1 < original.length && isMark(original[end + 1])) end++
            found += start..end
            from = at + query.length
        }
        return found
    }
}

/**
 * Forgiving matching of names (surahs, features, settings, prayers): how
 * well a query matches, 0 for not at all. It shares the Asma search's key
 * ([searchKey]: "ee" as "i", doubled letters once, Arabic letters as Urdu)
 * and adds the consonant skeleton, so "mlk", "molk" and "mulk" all find Mulk.
 */
object Fuzzy {
    private val articles = setOf("al", "an", "ar", "as", "ash", "at", "ad", "adh", "az", "ath", "ul", "un", "ur", "us", "ut", "e")

    private fun skeleton(key: String) = key.filterNot { it in "aeiouyw" }

    private fun keys(text: String): List<String> {
        val words = text.split(' ', '-', '\'', '’', '(', ')', ',', '/').map(::searchKey).filter { it.isNotEmpty() }
        val core = words.filter { it !in articles }
        // Names of up to four words are also matched written together ("asmaulhusna").
        val joined = if (words.size <= 4) listOf(core.joinToString(""), words.joinToString("")) else emptyList()
        return (words + core + joined).filter { it.isNotEmpty() }.distinct()
    }

    /**
     * How well [query] matches [texts]. A query of several words also
     * matches when every word matches on its own ("namaz janaza").
     */
    fun score(query: String, vararg texts: String): Int {
        val whole = scoreWhole(query, *texts)
        val words = query.trim().split(Regex("\\s+")).filter { searchKey(it).isNotEmpty() }
        if (words.size < 2) return whole
        val each = words.map { scoreWhole(it, *texts) }
        return if (each.all { it >= 64 }) maxOf(whole, each.min()) else whole
    }

    private fun scoreWhole(query: String, vararg texts: String): Int {
        val q = searchKey(query)
        if (q.isEmpty()) return 0
        var best = 0
        fun hit(s: Int) { if (s > best) best = s }
        val latin = q.all { it in 'a'..'z' }
        for (text in texts) {
            val ks = keys(text)
            if (ks.isEmpty()) continue
            if (ks.any { it == q }) hit(100)
            if (ks.any { it.startsWith(q) }) hit(if (q.length >= 2) 90 else 40)
            if (q.length >= 3 && ks.any { it.contains(q) }) hit(75)
            if (latin && q.length >= 3) {
                val sq = skeleton(q)
                if (sq.length >= 2 && ks.any { skeleton(it) == sq }) hit(82)
                else if (sq.length >= 3 && ks.any { skeleton(it).startsWith(sq) }) hit(68)
            }
            if (q.length >= 4) {
                val allowed = if (q.length >= 7) 2 else 1
                val d = ks.minOf { minOf(distance(q, it), distance(q, it.take(q.length))) }
                if (d <= allowed) hit(64 - 8 * d)
            }
        }
        return best
    }

    /** Levenshtein distance. */
    fun distance(a: String, b: String): Int {
        if (a == b) return 0
        var prev = IntArray(b.length + 1) { it }
        for (i in 1..a.length) {
            val cur = IntArray(b.length + 1)
            cur[0] = i
            for (j in 1..b.length) cur[j] = minOf(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + if (a[i - 1] == b[j - 1]) 0 else 1)
            prev = cur
        }
        return prev[b.length]
    }
}
