package com.kiroku.app.ui.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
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
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kiroku.app.data.Db
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif
import com.kiroku.app.ui.components.PlusIcon
import com.kiroku.app.ui.components.Screen
import com.kiroku.app.ui.components.Timeline
import com.kiroku.app.ui.components.pressScale

@Composable
fun TodayScreen(onCheckIn: () -> Unit, onEdit: (Long) -> Unit) {
    val t = LocalTheme.current.theme
    val tick by Db.tick.collectAsState()
    val items = remember(tick) { Db.getDay(Db.dayKey()) }

    Screen {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = 28.dp, bottom = 120.dp)
        ) {
            Text("Today", color = t.sub, fontSize = 15.sp)
            Spacer(Modifier.height(10.dp))
            Box(modifier = Modifier.fillMaxWidth().height(1.dp).background(t.line))
            Spacer(Modifier.height(22.dp))

            AnimatedContent(
                targetState = items.isNotEmpty(),
                transitionSpec = {
                    (fadeIn(spring(stiffness = Spring.StiffnessLow)) +
                        scaleIn(initialScale = 0.98f, animationSpec = spring(stiffness = Spring.StiffnessLow))) togetherWith
                        fadeOut(spring(stiffness = Spring.StiffnessMedium))
                },
                label = "todayContent"
            ) { hasItems ->
                if (hasItems) {
                    Timeline(items, onEdit = onEdit)
                } else {
                    Column(modifier = Modifier.padding(top = 36.dp)) {
                        Text("What just happened?", color = t.text, fontFamily = Serif, fontSize = 30.sp, lineHeight = 38.sp)
                    }
                }
            }
        }

        Box(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .padding(bottom = 20.dp)
                .clip(RoundedCornerShape(28.dp))
                .background(t.fab)
                .pressScale(pressedScale = 0.95f) { onCheckIn() }
                .padding(vertical = 14.dp, horizontal = 24.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                PlusIcon(color = t.fabText, size = 20.dp)
                Spacer(Modifier.width(10.dp))
                Text("Check in", color = t.fabText, fontSize = 17.sp)
            }
        }
    }
}
