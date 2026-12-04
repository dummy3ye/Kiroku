package com.kiroku.app.ui.screens

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kiroku.app.data.Db
import com.kiroku.app.model.Mood
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif
import com.kiroku.app.ui.components.MoodIcon
import com.kiroku.app.ui.components.pressScale

@Composable
fun CheckInScreen(onClose: () -> Unit, editId: Long? = null) {
    val t = LocalTheme.current.theme
    var text by remember { mutableStateOf("") }
    var mood by remember { mutableStateOf<Mood?>(null) }
    var loaded by remember { mutableStateOf(editId == null) }
    val focusRequester = remember { FocusRequester() }
    val focusManager = LocalFocusManager.current
    val scrollState = rememberScrollState()
    val isEditing = editId != null

    fun save() {
        val trimmed = text.trim()
        if (trimmed.isNotEmpty()) {
            focusManager.clearFocus()
            if (editId != null) Db.updateCheckIn(editId, trimmed, mood) else Db.addCheckIn(trimmed, mood)
            onClose()
        }
    }

    LaunchedEffect(editId) {
        if (editId != null) {
            val existing = Db.getCheckIn(editId)
            if (existing != null) {
                text = existing.text
                mood = existing.mood
            }
            loaded = true
        } else {
            try { focusRequester.requestFocus() } catch (_: Throwable) {}
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(t.bg)
            .statusBarsPadding()
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp)
                .padding(top = 10.dp, bottom = 6.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(10.dp))
                    .pressScale(pressedScale = 0.96f, pressedAlpha = 0.65f) { focusManager.clearFocus(); onClose() }
                    .padding(vertical = 8.dp, horizontal = 2.dp)
            ) {
                Text("Cancel", color = t.sub, fontSize = 16.sp)
            }
            Text(if (isEditing) "Edit check-in" else "Check in", color = t.text, fontSize = 16.sp)
            Box(modifier = Modifier.padding(vertical = 8.dp, horizontal = 2.dp)) {
                Text("Cancel", color = Color.Transparent, fontSize = 16.sp)
            }
        }

        Column(
            modifier = Modifier
                .weight(1f)
                .verticalScroll(scrollState)
                .padding(horizontal = 20.dp)
        ) {
            Spacer(Modifier.height(20.dp))
            Text("What just happened?", color = t.text, fontFamily = Serif, fontSize = 30.sp, lineHeight = 38.sp)

            Spacer(Modifier.height(24.dp))

            BasicTextField(
                value = text,
                onValueChange = { text = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 120.dp)
                    .focusRequester(focusRequester),
                textStyle = TextStyle(color = t.text, fontSize = 18.sp, lineHeight = 28.sp),
                cursorBrush = SolidColor(t.accent),
                keyboardOptions = KeyboardOptions(
                    capitalization = KeyboardCapitalization.Sentences
                ),
                decorationBox = { inner ->
                    Box(modifier = Modifier.fillMaxWidth()) {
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

            Spacer(Modifier.height(24.dp))
        }

        // Bottom block: moods + save. This rides above the keyboard smoothly via imePadding().
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .imePadding()
                .windowInsetsPadding(WindowInsets.navigationBars)
                .padding(horizontal = 20.dp)
                .padding(top = 8.dp, bottom = 16.dp)
        ) {
            Text("Mood", color = t.sub, fontSize = 14.sp)
            Spacer(Modifier.height(12.dp))
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Mood.all.chunked(4).forEach { rowMoods ->
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        rowMoods.forEach { m ->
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
                            val labelColor by animateColorAsState(
                                targetValue = when {
                                    on -> t.text
                                    dimmed -> t.sub.copy(alpha = 0.45f)
                                    else -> t.sub
                                },
                                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                                label = "moodLabel"
                            )
                            Column(
                                horizontalAlignment = Alignment.CenterHorizontally,
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(RoundedCornerShape(14.dp))
                                    .clickable(indication = null, interactionSource = interaction) { mood = if (on) null else m }
                                    .padding(vertical = 8.dp, horizontal = 2.dp)
                            ) {
                                Box(modifier = Modifier.graphicsLayer { this.alpha = alpha; scaleX = scale; scaleY = scale }) {
                                    MoodIcon(
                                        mood = m,
                                        color = m.color,
                                        size = 32.dp,
                                        selected = on,
                                        onColor = t.bg
                                    )
                                }
                                Spacer(Modifier.height(6.dp))
                                Text(m.label, color = labelColor, fontSize = 11.sp)
                            }
                        }
                        // keep grid aligned when a row is not full
                        repeat(4 - rowMoods.size) {
                            Spacer(Modifier.weight(1f))
                        }
                    }
                }
            }

            Spacer(Modifier.height(16.dp))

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
                Text(if (isEditing) "Save changes" else "Save check-in", color = fg, fontSize = 16.sp)
            }
        }
    }
}
