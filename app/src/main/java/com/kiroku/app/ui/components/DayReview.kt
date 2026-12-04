package com.kiroku.app.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kiroku.app.data.Db
import com.kiroku.app.review.buildReview
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif
import com.kiroku.app.ui.fmtHour
import com.kiroku.app.ui.fmtLongDate

@Composable
fun DayReview(day: String, showTitle: Boolean = true) {
    val t = LocalTheme.current.theme
    val tick by Db.tick.collectAsState()
    val items = remember(day, tick) { Db.getDay(day) }
    val isToday = day == Db.dayKey()
    val end = if (isToday) System.currentTimeMillis() else (items.lastOrNull()?.createdAt ?: 0L) + 30 * 60_000L
    val r = remember(items, end) { buildReview(items, end) }

    Column {
        if (showTitle) {
            Text("Your day", color = t.text, fontFamily = Serif, fontSize = 30.sp, modifier = Modifier.padding(top = 28.dp))
        }
        Text(fmtLongDate(day), color = t.sub, fontSize = 15.sp, modifier = Modifier.padding(top = 8.dp, bottom = 18.dp))

        if (r.rows.isEmpty()) {
            Text(
                "Add a mood to your check-ins to see your day as a map.",
                color = t.sub,
                fontSize = 15.sp,
                lineHeight = 22.sp,
                modifier = Modifier.padding(top = 16.dp)
            )
        } else {
            Column(modifier = Modifier.padding(top = 6.dp)) {
                r.rows.forEach { row ->
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(vertical = 7.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(fmtHour(row.hourStart), color = t.sub, fontSize = 13.sp, modifier = Modifier.width(72.dp))
                        Row(
                            modifier = Modifier
                                .weight(1f)
                                .height(6.dp)
                                .clip(RoundedCornerShape(3.dp))
                                .background(t.line)
                        ) {
                            row.parts.forEach { p ->
                                val weight = p.flex.toFloat().coerceAtLeast(0f)
                                if (weight > 0f) {
                                    Box(
                                        modifier = Modifier
                                            .weight(weight)
                                            .height(6.dp)
                                            .background(p.mood?.color ?: androidx.compose.ui.graphics.Color.Transparent)
                                    )
                                }
                            }
                        }
                    }
                }
            }

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 24.dp)
                    .height(10.dp)
                    .clip(RoundedCornerShape(5.dp))
            ) {
                r.pct.forEach { p ->
                    Box(
                        modifier = Modifier
                            .weight(p.pct.toFloat().coerceAtLeast(1f))
                            .height(10.dp)
                            .background(p.mood.color)
                    )
                }
            }

            Column(modifier = Modifier.padding(top = 16.dp)) {
                r.pct.forEach { p ->
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        MoodIcon(p.mood, p.mood.color, size = 24.dp)
                        Text(p.mood.label, color = t.text, fontSize = 17.sp, modifier = Modifier.padding(start = 12.dp).weight(1f))
                        Text("${p.pct}%", color = t.sub, fontSize = 17.sp)
                    }
                }
            }
        }

        Text(
            "${r.total} check-in${if (r.total == 1) "" else "s"}",
            color = t.sub,
            fontSize = 14.sp,
            modifier = Modifier.padding(top = 18.dp)
        )
    }
}
