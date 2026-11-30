package com.sahha.capacitor

import ai.sahha.api.demographic.SahhaDemographic
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DemographicResultTest {

    @Test
    fun `no demographic stored resolves with an object that has no demographic`() {
        val result = demographicResult(null)

        assertFalse(result.has("demographic"))
        assertEquals(0, result.length())
    }

    @Test
    fun `a stored demographic is returned as a JSON string`() {
        val result = demographicResult(SahhaDemographic(gender = "Female", birthDate = "1990-01-31"))

        val demographic = JSONObject(result.getString("demographic")!!)
        assertEquals("Female", demographic.getString("gender"))
        assertEquals("1990-01-31", demographic.getString("birthDate"))
    }

    @Test
    fun `fields the profile has not set are JSON nulls, not left out`() {
        val result = demographicResult(SahhaDemographic(gender = "Female"))

        val demographic = JSONObject(result.getString("demographic")!!)
        assertTrue(demographic.has("birthDate"))
        assertTrue(demographic.isNull("birthDate"))
    }
}
