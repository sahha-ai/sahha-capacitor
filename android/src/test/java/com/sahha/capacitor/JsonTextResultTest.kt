package com.sahha.capacitor

import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

/**
 * What getScores and getBiomarkers resolve with. The SDK hands back the Sahha API's JSON array
 * as text, and the app must get that text as it is: one JSON.parse gives the array.
 */
class JsonTextResultTest {

    @Test
    fun `the SDK's JSON text is returned as it is`() {
        val text = """[{"id":"a1","unit":"mg/dL","note":"a=b&c","state":null}]"""

        val result = jsonTextResult(text)

        assertEquals(text, result.getString("value"))
    }

    @Test
    fun `one parse of the value gives the array`() {
        val result = jsonTextResult("""[{"id":"a1"},{"id":"a2"}]""")

        val array = JSONArray(result.getString("value")!!)
        assertEquals(2, array.length())
        assertEquals("a2", array.getJSONObject(1).getString("id"))
    }

    @Test
    fun `an empty result stays an empty JSON array`() {
        val result = jsonTextResult("[]")

        assertEquals("[]", result.getString("value"))
        assertEquals(0, JSONArray(result.getString("value")!!).length())
    }

    @Test
    fun `no value resolves with an object that has no value`() {
        val result = jsonTextResult(null)

        assertFalse(result.has("value"))
        assertEquals(0, result.length())
    }
}
