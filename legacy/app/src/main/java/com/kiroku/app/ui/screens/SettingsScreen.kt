package com.kiroku.app.ui.screens

import android.content.Intent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kiroku.app.data.Db
import com.kiroku.app.model.CheckIn
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.Serif
import com.kiroku.app.ui.THEMES
import com.kiroku.app.ui.ThemeMode
import com.kiroku.app.ui.components.Screen
import com.kiroku.app.ui.components.pressScale
import com.kiroku.app.ui.fmtLongDate
import com.kiroku.app.ui.fmtTime
import org.json.JSONArray
import org.json.JSONObject

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsScreen() {
    val t = LocalTheme.current.theme
    val controller = LocalTheme.current
    val context = LocalContext.current
    val tick by Db.tick.collectAsState()
    val all = remember(tick) { Db.getAll() }
    val totalCheckins = all.size
    val totalDays = all.map { it.day }.distinct().size
    val ratedCount = all.count { it.mood != null }

    fun exportJson() {
        val arr = JSONArray()
        Db.getAll().forEach { c ->
            arr.put(JSONObject().apply {
                put("id", c.id)
                put("text", c.text)
                put("mood", c.mood?.key)
                put("created_at", c.createdAt)
                put("day", c.day)
            })
        }
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, "kiroku-export.json")
            putExtra(Intent.EXTRA_TEXT, arr.toString(2))
        }
        context.startActivity(Intent.createChooser(intent, "Export as JSON"))
    }

    fun exportMarkdown() {
        val items = Db.getAll()
        val byDay = linkedMapOf<String, MutableList<CheckIn>>()
        items.forEach { c -> byDay.getOrPut(c.day) { mutableListOf() }.add(c) }
        val sb = StringBuilder()
        sb.appendLine("# Kiroku Export")
        sb.appendLine()
        sb.appendLine("Exported from Kiroku. ${items.size} check-in${if (items.size == 1) "" else "s"} across ${byDay.size} day${if (byDay.size == 1) "" else "s"}.")
        byDay.entries.sortedByDescending { it.key }.forEach { (day, dayItems) ->
            sb.appendLine()
            sb.appendLine("## ${fmtLongDate(day)}")
            sb.appendLine()
            dayItems.sortedBy { it.createdAt }.forEach { c ->
                val mood = c.mood?.label?.let { " [$it]" } ?: ""
                sb.appendLine("- **${fmtTime(c.createdAt)}**$mood ${c.text.replace("\n", " ").trim()}")
            }
        }
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, "kiroku-export.md")
            putExtra(Intent.EXTRA_TEXT, sb.toString().trimEnd() + "\n")
        }
        context.startActivity(Intent.createChooser(intent, "Export as Markdown"))
    }

    Screen {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = 28.dp, bottom = 40.dp)
        ) {
            Text("Settings", color = t.text, fontFamily = Serif, fontSize = 30.sp)
            Spacer(Modifier.height(6.dp))
            Text("Make Kiroku feel like yours.", color = t.sub, fontSize = 14.sp)

            SectionLabel("Appearance")
            SettingsCard {
                Column(modifier = Modifier.padding(16.dp)) {
                    Text("Mode", color = t.text, fontSize = 16.sp)
                    Spacer(Modifier.height(4.dp))
                    Text("Follow your device, or choose light or dark.", color = t.sub, fontSize = 13.sp)
                    Spacer(Modifier.height(14.dp))
                    ModeSelector()

                    Spacer(Modifier.height(20.dp))
                    Box(modifier = Modifier.fillMaxWidth().height(1.dp).background(t.line))
                    Spacer(Modifier.height(18.dp))

                    if (controller.mode != ThemeMode.DARK) {
                        Text("Light theme", color = t.text, fontSize = 15.sp)
                        Spacer(Modifier.height(4.dp))
                        Text("For bright, easy mornings.", color = t.sub, fontSize = 13.sp)
                        Spacer(Modifier.height(12.dp))
                        ThemeChoices(
                            options = THEMES.values.filter { !it.dark },
                            selectedKey = controller.lightKey,
                            onSelect = { controller.setLightTheme(it) }
                        )
                    }

                    if (controller.mode == ThemeMode.SYSTEM) {
                        Spacer(Modifier.height(20.dp))
                    }

                    if (controller.mode != ThemeMode.LIGHT) {
                        Text("Dark theme", color = t.text, fontSize = 15.sp)
                        Spacer(Modifier.height(4.dp))
                        Text("For quiet, low-light hours.", color = t.sub, fontSize = 13.sp)
                        Spacer(Modifier.height(12.dp))
                        ThemeChoices(
                            options = THEMES.values.filter { it.dark },
                            selectedKey = controller.darkKey,
                            onSelect = { controller.setDarkTheme(it) }
                        )
                    }
                }
            }

            SectionLabel("Your data")
            SettingsCard {
                Row(
                    modifier = Modifier.fillMaxWidth().padding(16.dp),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    StatBlock(label = "Check-ins", value = totalCheckins.toString(), modifier = Modifier.weight(1f))
                    StatBlock(label = "Days", value = totalDays.toString(), modifier = Modifier.weight(1f))
                    StatBlock(label = "With mood", value = ratedCount.toString(), modifier = Modifier.weight(1f))
                }
            }

            SectionLabel("Export")
            SettingsCard {
                SettingsActionRow(
                    title = "Export as Markdown",
                    subtitle = "Easy to read and share.",
                    onClick = { exportMarkdown() }
                )
                RowDivider()
                SettingsActionRow(
                    title = "Export as JSON",
                    subtitle = "Full data backup.",
                    onClick = { exportJson() }
                )
            }

            SectionLabel("About")
            SettingsCard {
                SettingsInfoRow(title = "App", value = "Kiroku")
                RowDivider()
                SettingsInfoRow(title = "Version", value = "0.1.0")
                RowDivider()
                SettingsInfoRow(title = "Storage", value = "On this device")
                RowDivider()
                Column(modifier = Modifier.padding(horizontal = 16.dp, vertical = 14.dp)) {
                    Text("Private by design", color = t.text, fontSize = 15.sp)
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "Your check-ins stay on this device. No accounts, no network, no tracking.",
                        color = t.sub,
                        fontSize = 13.sp,
                        lineHeight = 19.sp
                    )
                }
            }
        }
    }
}

@Composable
private fun SectionLabel(text: String) {
    val t = LocalTheme.current.theme
    Text(
        text = text,
        color = t.sub,
        fontSize = 13.sp,
        modifier = Modifier.padding(top = 26.dp, bottom = 10.dp)
    )
}

@Composable
private fun SettingsCard(content: @Composable () -> Unit) {
    val t = LocalTheme.current.theme
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(t.surface)
    ) {
        content()
    }
}

@Composable
private fun RowDivider() {
    val t = LocalTheme.current.theme
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
            .height(1.dp)
            .background(t.line)
    )
}

@Composable
private fun SettingsActionRow(title: String, subtitle: String, onClick: () -> Unit) {
    val t = LocalTheme.current.theme
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .pressScale(pressedScale = 0.985f, pressedAlpha = 0.7f, onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(title, color = t.text, fontSize = 15.sp)
            Spacer(Modifier.height(4.dp))
            Text(subtitle, color = t.sub, fontSize = 13.sp, lineHeight = 18.sp)
        }
        Spacer(Modifier.width(12.dp))
        ChevronRight(color = t.sub)
    }
}

@Composable
private fun ChevronRight(color: androidx.compose.ui.graphics.Color) {
    Canvas(modifier = Modifier.size(16.dp)) {
        val s = size.minDimension
        val stroke = s * 0.12f
        drawLine(color, Offset(s * 0.35f, s * 0.2f), Offset(s * 0.68f, s * 0.5f), strokeWidth = stroke, cap = StrokeCap.Round)
        drawLine(color, Offset(s * 0.68f, s * 0.5f), Offset(s * 0.35f, s * 0.8f), strokeWidth = stroke, cap = StrokeCap.Round)
    }
}

@Composable
private fun StatBlock(label: String, value: String, modifier: Modifier = Modifier) {
    val t = LocalTheme.current.theme
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(14.dp))
            .background(t.bg)
            .padding(vertical = 14.dp, horizontal = 10.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(value, color = t.text, fontFamily = Serif, fontSize = 24.sp)
        Spacer(Modifier.height(4.dp))
        Text(label, color = t.sub, fontSize = 12.sp)
    }
}

@Composable
private fun ModeSelector() {
    val t = LocalTheme.current.theme
    val controller = LocalTheme.current
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(t.bg)
            .padding(4.dp),
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        ThemeMode.entries.forEach { mode ->
            val selected = controller.mode == mode
            val bg by animateColorAsState(
                targetValue = if (selected) t.surface else androidx.compose.ui.graphics.Color.Transparent,
                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                label = "modeBg"
            )
            val border by animateColorAsState(
                targetValue = if (selected) t.line else androidx.compose.ui.graphics.Color.Transparent,
                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                label = "modeBorder"
            )
            val textColor by animateColorAsState(
                targetValue = if (selected) t.text else t.sub,
                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                label = "modeText"
            )
            Box(
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(10.dp))
                    .background(bg)
                    .border(1.dp, border, RoundedCornerShape(10.dp))
                    .pressScale(pressedScale = 0.97f, onClick = { controller.setMode(mode) })
                    .padding(vertical = 10.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(mode.label, color = textColor, fontSize = 14.sp)
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ThemeChoices(
    options: List<com.kiroku.app.ui.KirokuTheme>,
    selectedKey: String,
    onSelect: (String) -> Unit,
) {
    val t = LocalTheme.current.theme
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(14.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        options.forEach { th ->
            val selected = th.key == selectedKey
            val border by animateColorAsState(
                targetValue = if (selected) t.accent else t.line,
                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                label = "themeBorder"
            )
            val labelColor by animateColorAsState(
                targetValue = if (selected) t.text else t.sub,
                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                label = "themeLabel"
            )
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                modifier = Modifier
                    .clip(RoundedCornerShape(14.dp))
                    .pressScale(pressedScale = 0.95f, onClick = { onSelect(th.key) })
                    .padding(vertical = 4.dp, horizontal = 2.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(width = 52.dp, height = 64.dp)
                        .clip(RoundedCornerShape(16.dp))
                        .background(th.bg)
                        .border(
                            width = if (selected) 2.dp else 1.dp,
                            color = border,
                            shape = RoundedCornerShape(16.dp)
                        )
                ) {
                    // small surface/accent preview bars (no middle circle)
                    Column(
                        modifier = Modifier
                            .align(Alignment.BottomStart)
                            .padding(8.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Box(Modifier.width(18.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(th.surface))
                        Box(Modifier.width(12.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(th.accent))
                    }
                }
                Spacer(Modifier.height(8.dp))
                Text(th.name, color = labelColor, fontSize = 12.sp)
            }
        }
    }
}

@Composable
private fun SettingsInfoRow(title: String, value: String) {
    val t = LocalTheme.current.theme
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(title, color = t.text, fontSize = 15.sp, modifier = Modifier.weight(1f))
        Spacer(Modifier.width(12.dp))
        Text(value, color = t.sub, fontSize = 14.sp)
    }
}
