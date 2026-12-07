package com.satechdev.rafeeqapp.data.search

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SearchTest {
    private fun matches(query: String, vararg names: String) = Fuzzy.score(query, *names) >= 64

    @Test
    fun surahNamesInAnySpelling() {
        for (q in listOf("mulk", "Mulk", "mlk", "molk", "al mulk", "al-mulk")) assertTrue(q, matches(q, "Al-Mulk", "The Sovereignty"))
        assertTrue(matches("yaseen", "Yaseen"))
        assertTrue(matches("yasin", "Yaseen"))
        assertTrue(matches("rahman", "Ar-Rahmaan", "The Beneficent"))
        assertTrue(matches("sovereignty", "Al-Mulk", "The Sovereignty"))
        assertTrue(!matches("mulk", "Al-Baqara", "The Cow"))
    }

    @Test
    fun featuresAndPrayers() {
        assertTrue(matches("faj", "Fajr", "fajr fajar subh"))
        assertTrue(matches("fajar", "Fajr", "fajr subh"))
        assertTrue(matches("theme", "App theme", "theme dark light"))
        assertTrue(matches("asmaul", "Asma ul Husna", "asma ul husna 99"))
        assertTrue(matches("janaza", "Janaza", "janaza funeral"))
        assertTrue(matches("thme", "App theme"))
    }

    @Test
    fun arabicFoldsToItsLetters() {
        val uthmani = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        assertTrue(SearchText.fold(uthmani).contains(SearchText.fold("الرحمن")))
        assertTrue(SearchText.fold(uthmani).contains(SearchText.fold("رحیم")))
        assertEquals("in the name of god", SearchText.fold("In the name of God,"))
    }

    @Test
    fun highlightCoversTheOriginalLetters() {
        val text = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        val r = SearchText.ranges(text, SearchText.fold("الرحمن")).single()
        assertEquals("ٱلرَّحْمَٰنِ", text.substring(r.first, r.last + 1))
        val en = "In the name of God, The Most Gracious"
        val g = SearchText.ranges(en, SearchText.fold("god")).single()
        assertEquals("God", en.substring(g.first, g.last + 1))
    }

    @Test
    fun ayahsByTheirWords() {
        val texts = QuranSearch.Texts(
            mapOf(
                QuranSearch.Field.Arabic to listOf("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ", "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ"),
                QuranSearch.Field.English to listOf("In the name of God, The Most Gracious", "All praise is due to God alone"),
                QuranSearch.Field.Urdu to listOf("شروع الله کا نام لے کر", "سب طرح کی تعریف خدا ہی کو"),
                QuranSearch.Field.Transliteration to listOf("Bismillaahir Rahmaanir Raheem", "Alhamdu lillaahi Rabbil 'aalameen"),
            ),
        )
        val god = QuranSearch.find(texts, "God").first { it.field == QuranSearch.Field.English }
        assertEquals(2, god.total)
        val arabic = QuranSearch.find(texts, "الرحمن").first { it.field == QuranSearch.Field.Arabic }
        assertEquals(listOf(0), arabic.ayahs)
        assertEquals(listOf(1), QuranSearch.find(texts, "alhamdu").first { it.field == QuranSearch.Field.Transliteration }.ayahs)
        assertTrue(QuranSearch.find(texts, "go").isEmpty())
    }

    @Test
    fun everyWordOfASeveralWordQuery() {
        assertTrue(matches("namaz janaza", "Janaza", "namaz salah janaza funeral"))
        assertTrue(matches("eid namaz", "Eid ul-Fitr", "namaz salah eid ul fitr"))
        assertTrue(!matches("namaz theme", "Janaza", "namaz salah janaza funeral"))
    }

    @Test
    fun transliterationIgnoresSpacesApostrophesAndDoubles() {
        for (written in listOf("Wa qaalat", "wa'qa lat", "Waqaalat", "wa qa lat")) assertEquals(written, "waqalat", SearchText.translitKey(written))
        val texts = QuranSearch.Texts(
            mapOf(
                QuranSearch.Field.Arabic to listOf("x", "y"),
                QuranSearch.Field.English to listOf("a", "b"),
                QuranSearch.Field.Urdu to listOf("ا", "ب"),
                QuranSearch.Field.Transliteration to listOf("Bismillaahir Rahmaanir Raheem", "Wa qaalatil Yahoodu"),
            ),
        )
        assertEquals(listOf(1), QuranSearch.find(texts, "waqalat").first { it.field == QuranSearch.Field.Transliteration }.ayahs)
        val line = "Wa qaalatil Yahoodu"
        val r = SearchText.translitRanges(line, SearchText.translitKey("waqalat")).single()
        assertEquals("Wa qaalat", line.substring(r.first, r.last + 1))
    }
}
