package com.satechdev.rafeeqapp.data.search

/**
 * A search for a place in the Quran by its numbers: "23:23" (surah 23 ayah 23, and juz 23's
 * 23rd ayah), "345" (surah, juz, the Quran's 345th ayah, ayah 345 wherever there is one),
 * "ayah 23", "surah 23", "juz 28" or "para 28", "surah 2 ayah 255", "juz 30 ayah 5". Urdu
 * and Arabic digits and words count as well. As the iOS app's QuranNumberQuery.
 */
data class QuranNumberQuery(val kind: Kind, val first: Int, val second: Int?) {
    enum class Kind { Any, Ayah, Surah, Juz }

    companion object {
        private val words = mapOf(
            "ayah" to Kind.Ayah, "ayat" to Kind.Ayah, "aayat" to Kind.Ayah, "aya" to Kind.Ayah, "ayaat" to Kind.Ayah, "ayath" to Kind.Ayah, "ayahs" to Kind.Ayah,
            "verse" to Kind.Ayah, "آیت" to Kind.Ayah, "ایت" to Kind.Ayah, "آیۃ" to Kind.Ayah, "آیات" to Kind.Ayah,
            "surah" to Kind.Surah, "sura" to Kind.Surah, "surat" to Kind.Surah, "soorah" to Kind.Surah, "chapter" to Kind.Surah,
            "سورت" to Kind.Surah, "سورہ" to Kind.Surah, "سورة" to Kind.Surah, "سورۃ" to Kind.Surah,
            "juz" to Kind.Juz, "juzz" to Kind.Juz, "para" to Kind.Juz, "parah" to Kind.Juz, "paara" to Kind.Juz, "sipara" to Kind.Juz, "siparah" to Kind.Juz,
            "پارہ" to Kind.Juz, "پارے" to Kind.Juz, "جز" to Kind.Juz, "جزء" to Kind.Juz, "سپارہ" to Kind.Juz,
        )

        fun parse(query: String): QuranNumberQuery? {
            // Words and runs of digits, any digits as English ones; everything else separates them.
            val tokens = mutableListOf<String>()
            val current = StringBuilder()
            var digits = false
            fun flush() {
                if (current.isNotEmpty()) tokens += current.toString()
                current.clear()
            }
            for (ch in query.lowercase()) {
                when {
                    Character.isDigit(ch) -> {
                        if (!digits) flush()
                        digits = true
                        current.append(Character.getNumericValue(ch))
                    }
                    Character.isLetter(ch) -> {
                        if (digits) flush()
                        digits = false
                        current.append(ch)
                    }
                    else -> flush()
                }
            }
            flush()

            val numbers = mutableListOf<Int>()
            val kinds = mutableListOf<Kind?>()
            var pending: Kind? = null
            for (token in tokens) {
                val n = if (token.all { it in '0'..'9' }) token.take(6).toIntOrNull() else null
                if (n != null) {
                    if (n <= 0 || n >= 100_000) return null
                    numbers += n
                    kinds += pending
                    pending = null
                } else {
                    pending = words[token] ?: return null
                }
            }
            if (numbers.size !in 1..2) return null
            if (numbers.size == 2) {
                // "ayah 23 surah 2": the surah or juz first.
                if (kinds[0] == Kind.Ayah) return QuranNumberQuery(if (kinds[1] == Kind.Juz) Kind.Juz else Kind.Surah, numbers[1], numbers[0])
                val kind = when (kinds[0]) { Kind.Juz -> Kind.Juz; Kind.Surah -> Kind.Surah; else -> Kind.Any }
                return QuranNumberQuery(kind, numbers[0], numbers[1])
            }
            // "23 ayah": the word after the number says what it is.
            return QuranNumberQuery(kinds[0] ?: pending ?: Kind.Any, numbers[0], null)
        }
    }
}
