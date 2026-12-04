package com.kiroku.app.model

import androidx.compose.ui.graphics.Color

enum class Mood(val key: String, val label: String, val color: Color, val picker: Boolean = true) {
    CALM("calm", "Calm", Color(0xFF6FAE8A)),
    GOOD("good", "Good", Color(0xFF4A88D6)),
    OKAY("okay", "Okay", Color(0xFF9B7FD4)),
    DRAINED("drained", "Drained", Color(0xFF8A8FA8)),
    ANXIOUS("anxious", "Anxious", Color(0xFFE0A04A)),
    SAD("sad", "Sad", Color(0xFF6C8EDB)),
    ANGRY("angry", "Angry", Color(0xFFE06A5A)),

    // Legacy keys kept so older check-ins still resolve.
    LOW("low", "Low", Color(0xFFF0875A), picker = false),
    GREAT("great", "Great", Color(0xFF4CC9A0), picker = false);

    companion object {
        val all: List<Mood> = entries.filter { it.picker }
        fun fromKey(key: String?): Mood? = entries.firstOrNull { it.key == key }
    }
}

fun moodColor(mood: Mood?, fallback: Color = Color(0xFF888888)): Color = mood?.color ?: fallback
