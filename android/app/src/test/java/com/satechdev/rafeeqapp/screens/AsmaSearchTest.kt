package com.satechdev.rafeeqapp.screens

import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

class AsmaSearchTest {
    private fun load(file: String, nabi: Boolean) = JSONArray(File("src/main/res/raw/$file").readText()).let { json ->
        List(json.length()) { i ->
            json.getJSONObject(i).run {
                AsmaName(getInt("number"), getString("name"), getString("transliteration"), getString("meaning"), getString("desc"), getString("urduMeaning"), nabi)
            }
        }
    }
    private val allah = load("asma_ul_husna.json", false)
    private val nabi = load("asma_un_nabi.json", true)

    private fun first(list: List<AsmaName>, query: String) = AsmaSearch.search(list, query).firstOrNull()?.number

    @Test
    fun spellingsOfTheName() {
        assertEquals(30, first(allah, "Latif"))
        assertEquals(30, first(allah, "lateef"))
        assertEquals(30, first(allah, "Al-Lateef"))
        assertEquals(30, first(allah, "lateif"))
        assertEquals(1, first(allah, "rahman"))
        assertEquals(2, first(allah, "rahim"))
        assertEquals(1, first(nabi, "muhamad"))
    }

    @Test
    fun arabicAndUrduLetters() {
        assertEquals(30, first(allah, "لطیف"))
        assertEquals(30, first(allah, "اللطيف"))
        assertEquals(1, first(nabi, "محمد"))
    }

    @Test
    fun numbers() {
        assertEquals(listOf(56), AsmaSearch.search(allah, "56").map { it.number })
        assertEquals(listOf(56), AsmaSearch.search(allah, "۵۶").map { it.number })
    }

    @Test
    fun meanings() {
        assertEquals(2, first(allah, "merciful"))
        assertEquals(2, first(allah, "mercifull"))
        assertEquals(1, first(allah, "مہربان"))
        assertEquals(54, first(nabi, "lamp"))
    }

    @Test
    fun nothingForNonsense() {
        assertEquals(emptyList<Int>(), AsmaSearch.search(allah, "zzqx").map { it.number })
    }
}
