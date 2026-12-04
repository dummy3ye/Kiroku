package com.kiroku.app.ui.components

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.kiroku.app.data.Db
import com.kiroku.app.model.Mood
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif

@Composable
fun CheckInSheet(visible: Boolean, onClose: () -> Unit) {
    if (!visible) return

    Dialog(
        onDismissRequest = onClose,
        properties = DialogProperties(
            usePlatformDefaultWidth = false,
            decorFitsSystemWindows = false,
            dismissOnClickOutside = false,
        )
    ) {
        val t = LocalTheme.current.theme
        var text by remember { mutableStateOf("") }
        var mood by remember { mutableStateOf<Mood?>(null) }
        val focusRequester = remember { FocusRequester() }

        fun save() {
            val trimmed = text.trim()
            if (trimmed.isNotEmpty()) {
                Db.addCheckIn(trimmed, mood)
                onClose()
            }
        }

        LaunchedEffect(Unit) {
            try { focusRequester.requestFocus() } catch (_: Throwable) {}
        }

        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(t.bg)
                .statusBarsPadding()
                .navigationBarsPadding()
                .imePadding()
        ) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp)
                    .padding(top = 14.dp, bottom = 24.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(12.dp))
                            .clickable { onClose() }
                            .padding(vertical = 8.dp, horizontal = 4.dp)
                    ) {
                        Text("Cancel", color = t.sub, fontSize = 16.sp)
                    }
                    val canSaveTop = text.trim().isNotEmpty()
                    val topSaveColor by animateColorAsState(
                        targetValue = if (canSaveTop) t.accent else t.sub.copy(alpha = 0.5f),
                        animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                        label = "topSaveColor"
                    )
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(12.dp))
                            .clickable(enabled = canSaveTop) { save() }
                            .padding(vertical = 8.dp, horizontal = 4.dp)
                    ) {
                        Text("Save", color = topSaveColor, fontSize = 16.sp)
                    }
                }

                Spacer(Modifier.height(28.dp))
                Text("What just happened?", color = t.text, fontFamily = Serif, fontSize = 30.sp, lineHeight = 38.sp)

                Spacer(Modifier.height(28.dp))

                BasicTextField(
                    value = text,
                    onValueChange = { text = it },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(180.dp)
                        .focusRequester(focusRequester),
                    textStyle = TextStyle(color = t.text, fontSize = 18.sp, lineHeight = 28.sp),
                    cursorBrush = SolidColor(t.accent),
                    decorationBox = { inner ->
                        Box {
                            if (text.isEmpty()) {
                                Text(
                                    "How it went.",
                                    color = t.sub.copy(alpha = 0.7f),
                                    fontSize = 18.sp,
                                    lineHeight = 28.sp
                                )
                            }
                            inner()
                        }
                    }
                )

                Spacer(Modifier.height(20.dp))

                Text("Mood", color = t.sub, fontSize = 14.sp)
                Spacer(Modifier.height(14.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Mood.all.forEach { m ->
                        val on = mood == m
                        val dimmed = mood != null && !on
                        val alpha by animateFloatAsState(
                            targetValue = if (dimmed) 0.35f else 1f,
                            animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                            label = "moodAlpha"
                        )
                        val scale by animateFloatAsState(
                            targetValue = if (on) 1.1f else 1f,
                            animationSpec = spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessMediumLow),
                            label = "moodScale"
                        )
                        val interaction = remember(m.key) { MutableInteractionSource() }
                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier
                                .graphicsLayer { this.alpha = alpha; scaleX = scale; scaleY = scale }
                                .clickable(indication = null, interactionSource = interaction) { mood = if (on) null else m }
                                .padding(vertical = 6.dp, horizontal = 8.dp)
                        ) {
                            MoodIcon(m, m.color, size = 34.dp)
                            Spacer(Modifier.height(6.dp))
                            Text(m.label, color = t.sub, fontSize = 12.sp)
                        }
                    }
                }

                Spacer(Modifier.weight(1f))
                Spacer(Modifier.height(28.dp))

                val canSave = text.trim().isNotEmpty()
                val bg by animateColorAsState(
                    targetValue = if (canSave) t.fab else t.line,
                    animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                    label = "saveBg"
                )
                val fg by animateColorAsState(
                    targetValue = if (canSave) t.fabText else t.sub,
                    animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                    label = "saveFg"
                )
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(bg)
                        .pressScale(pressedScale = 0.97f, enabled = canSave) { save() }
                        .padding(vertical = 16.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text("Save check-in", color = fg, fontSize = 16.sp)
                }
            }
        }
    }
}
