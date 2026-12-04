package com.kiroku.app.review

import com.kiroku.app.model.CheckIn
import com.kiroku.app.model.Mood

data class Part(val flex: Long, val mood: Mood?)
data class Row(val hourStart: Long, val parts: List<Part>)
data class MoodPct(val mood: Mood, val pct: Int)
data class ReviewResult(
    val rows: List<Row>,
    val pct: List<MoodPct>,
    val total: Int,
)

private const val HOUR = 3_600_000L

/** A mood lasts from its check-in until the next rated check-in (or [endMs]). */
fun buildReview(items: List<CheckIn>, endMs: Long): ReviewResult {
    val rated = items.filter { it.mood != null }
    val segs = rated.mapIndexedNotNull { k, r ->
        val end = if (k + 1 < rated.size) rated[k + 1].createdAt else endMs
        if (end > r.createdAt) Triple(r.createdAt, end, r.mood!!) else null
    }

    val totals = linkedMapOf<Mood, Long>()
    for (s in segs) {
        totals[s.third] = (totals[s.third] ?: 0L) + (s.second - s.first)
    }
    val sum = totals.values.sum().coerceAtLeast(1L)
    val pct = Mood.all.filter { (totals[it] ?: 0L) > 0L }.map { m ->
        val raw = (totals[m]!! * 100.0) / sum
        MoodPct(m, kotlin.math.round(raw).toInt())
    }

    val rows = mutableListOf<Row>()
    if (segs.isNotEmpty()) {
        val cal = java.util.Calendar.getInstance().apply {
            timeInMillis = segs.first().first
            set(java.util.Calendar.MINUTE, 0)
            set(java.util.Calendar.SECOND, 0)
            set(java.util.Calendar.MILLISECOND, 0)
        }
        var hs = cal.timeInMillis
        while (hs < endMs) {
            val parts = mutableListOf<Part>()
            var cursor = hs
            for (s in segs) {
                val a = maxOf(s.first, hs)
                val b = minOf(s.second, hs + HOUR)
                if (b <= a) continue
                if (a > cursor) parts.add(Part(a - cursor, null))
                parts.add(Part(b - a, s.third))
                cursor = b
            }
            if (cursor < hs + HOUR) parts.add(Part(hs + HOUR - cursor, null))
            rows.add(Row(hs, parts))
            hs += HOUR
        }
    }

    return ReviewResult(rows = rows, pct = pct, total = items.size)
}
