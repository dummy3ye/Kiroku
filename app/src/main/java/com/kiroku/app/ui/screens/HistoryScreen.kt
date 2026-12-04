package com.kiroku.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kiroku.app.data.Db
import com.kiroku.app.model.CheckIn
import com.kiroku.app.model.moodColor
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif
import com.kiroku.app.ui.components.Screen
import com.kiroku.app.ui.components.pressScale
import com.kiroku.app.ui.fmtDayShort
import com.kiroku.app.ui.fmtMonth
import java.time.LocalDate

@Composable
fun HistoryScreen(onOpenDay: (String) -> Unit) {
    val t = LocalTheme.current.theme
    val tick by Db.tick.collectAsState()
    val days: List<Pair<String, List<CheckIn>>> = remember(tick) {
        val map = linkedMapOf<String, MutableList<CheckIn>>()
        Db.getAll().forEach { c -> map.getOrPut(c.day) { mutableListOf() }.add(c) }
        map.entries.map { it.key to it.value.toList() }.sortedByDescending { it.first }
    }
    val today = Db.dayKey()
    val yesterday = Db.dayKey(LocalDate.now().minusDays(1))

    Screen {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = 28.dp, bottom = 40.dp)
        ) {
            Text("History", color = t.text, fontFamily = Serif, fontSize = 30.sp)
            Spacer(Modifier.height(20.dp))

            if (days.isEmpty()) {
                Text("No check-ins yet.", color = t.sub, fontSize = 16.sp)
            } else {
                var lastMonth = ""
                days.forEach { (day, items) ->
                    val month = fmtMonth(day)
                    val header = month != lastMonth
                    lastMonth = month
                    if (header) {
                        Text(
                            month,
                            color = t.sub,
                            fontSize = 14.sp,
                            modifier = Modifier.padding(bottom = 10.dp, top = 14.dp)
                        )
                        Box(modifier = Modifier.fillMaxWidth().height(1.dp).background(t.line))
                    }
                    val moods = items.mapNotNull { it.mood }
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .pressScale(pressedScale = 0.985f, pressedAlpha = 0.72f) { onOpenDay(day) }
                            .padding(vertical = 14.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(modifier = Modifier.weight(1f).padding(end = 14.dp)) {
                            Text(fmtDayShort(day, today, yesterday), color = t.text, fontSize = 17.sp)
                            Spacer(Modifier.height(2.dp))
                            Text(items.first().text, color = t.sub, fontSize = 14.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        }
                        Column(horizontalAlignment = Alignment.End, modifier = Modifier.width(96.dp)) {
                            Text("${items.size} check-in${if (items.size == 1) "" else "s"}", color = t.sub, fontSize = 13.sp)
                            Spacer(Modifier.height(8.dp))
                            Row(
                                modifier = Modifier
                                    .width(96.dp)
                                    .height(4.dp)
                                    .clip(RoundedCornerShape(2.dp))
                                    .background(t.line)
                            ) {
                                moods.forEach { m ->
                                    Box(modifier = Modifier.weight(1f).height(4.dp).background(moodColor(m)))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
