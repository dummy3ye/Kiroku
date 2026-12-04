package com.kiroku.app.ui.screens

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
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
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif
import com.kiroku.app.ui.components.BackIcon
import com.kiroku.app.ui.components.DayReview
import com.kiroku.app.ui.components.Screen
import com.kiroku.app.ui.components.Timeline
import com.kiroku.app.ui.components.pressScale

@Composable
fun DayScreen(day: String, onBack: () -> Unit, onEdit: (Long) -> Unit) {
    val t = LocalTheme.current.theme
    val tick by Db.tick.collectAsState()
    val items = remember(day, tick) { Db.getDay(day) }

    Screen {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = 20.dp, bottom = 48.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .pressScale(pressedScale = 0.94f, pressedAlpha = 0.65f) { onBack() },
                contentAlignment = Alignment.Center
            ) {
                BackIcon(color = t.text, size = 22.dp)
            }
            Text(
                "Timeline",
                color = t.text,
                fontFamily = Serif,
                fontSize = 28.sp,
                modifier = Modifier.padding(top = 16.dp, bottom = 20.dp)
            )
            Timeline(items, onEdit = onEdit)
            Spacer(Modifier.height(8.dp))
            DayReview(day = day, showTitle = false)
        }
    }
}
