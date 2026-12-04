package com.kiroku.app.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.kiroku.app.model.Mood

@Composable
fun MoodIcon(
    mood: Mood,
    color: Color,
    size: Dp = 36.dp,
    modifier: Modifier = Modifier,
    selected: Boolean = false,
    onColor: Color = Color.White,
) {
    val fill by androidx.compose.animation.core.animateFloatAsState(
        targetValue = if (selected) 1f else 0f,
        animationSpec = androidx.compose.animation.core.spring(
            dampingRatio = androidx.compose.animation.core.Spring.DampingRatioMediumBouncy,
            stiffness = androidx.compose.animation.core.Spring.StiffnessMediumLow
        ),
        label = "moodFill"
    )
    Canvas(modifier.size(size)) {
        val r = this.size.minDimension / 2f
        val c = Offset(this.size.width / 2f, this.size.height / 2f)
        val stroke = r * 0.12f
        val radius = r - stroke / 2f

        // Filled background animates in when selected.
        if (fill > 0f) {
            drawCircle(color = color.copy(alpha = 0.18f + (0.82f * fill)), radius = radius)
        }
        // Outline always present; fades slightly when filled.
        drawCircle(
            color = color.copy(alpha = 1f - (0.15f * fill)),
            radius = radius,
            style = Stroke(width = stroke)
        )

        val feature = androidx.compose.ui.graphics.lerp(color, onColor, fill)
        val eyeY = c.y - r * 0.18f
        val eyeDx = r * 0.28f
        val er = r * 0.08f
        drawCircle(feature, er, Offset(c.x - eyeDx, eyeY))
        drawCircle(feature, er, Offset(c.x + eyeDx, eyeY))
        val mouthY = c.y + r * 0.25f
        val mw = r * 0.45f
        when (mood) {
            Mood.CALM -> {
                drawArc(
                    color = feature,
                    startAngle = 20f,
                    sweepAngle = 140f,
                    useCenter = false,
                    topLeft = Offset(c.x - mw / 2, mouthY - r * 0.22f),
                    size = Size(mw, r * 0.28f),
                    style = Stroke(stroke, cap = StrokeCap.Round)
                )
            }
            Mood.GOOD -> {
                drawArc(
                    color = feature,
                    startAngle = 10f,
                    sweepAngle = 160f,
                    useCenter = false,
                    topLeft = Offset(c.x - mw / 2, mouthY - r * 0.20f),
                    size = Size(mw, r * 0.36f),
                    style = Stroke(stroke, cap = StrokeCap.Round)
                )
            }
            Mood.OKAY -> {
                drawLine(feature, Offset(c.x - mw / 2, mouthY), Offset(c.x + mw / 2, mouthY), strokeWidth = stroke, cap = StrokeCap.Round)
            }
            Mood.DRAINED -> {
                drawLine(feature, Offset(c.x - mw / 2, mouthY), Offset(c.x + mw / 2, mouthY), strokeWidth = stroke, cap = StrokeCap.Round)
                val lidY = eyeY - er * 0.2f
                drawLine(feature, Offset(c.x - eyeDx - er * 1.6f, lidY), Offset(c.x - eyeDx + er * 1.6f, lidY + er * 0.8f), strokeWidth = stroke * 0.8f, cap = StrokeCap.Round)
                drawLine(feature, Offset(c.x + eyeDx + er * 1.6f, lidY), Offset(c.x + eyeDx - er * 1.6f, lidY + er * 0.8f), strokeWidth = stroke * 0.8f, cap = StrokeCap.Round)
            }
            Mood.ANXIOUS -> {
                drawArc(
                    color = feature,
                    startAngle = 200f,
                    sweepAngle = 140f,
                    useCenter = false,
                    topLeft = Offset(c.x - mw * 0.35f, mouthY - r * 0.02f),
                    size = Size(mw * 0.7f, r * 0.18f),
                    style = Stroke(stroke, cap = StrokeCap.Round)
                )
                val browY = eyeY - er * 2.4f
                drawLine(feature, Offset(c.x - eyeDx - er * 1.6f, browY + er * 0.8f), Offset(c.x - eyeDx + er * 1.6f, browY), strokeWidth = stroke * 0.75f, cap = StrokeCap.Round)
                drawLine(feature, Offset(c.x + eyeDx + er * 1.6f, browY + er * 0.8f), Offset(c.x + eyeDx - er * 1.6f, browY), strokeWidth = stroke * 0.75f, cap = StrokeCap.Round)
            }
            Mood.SAD -> {
                drawArc(
                    color = feature,
                    startAngle = 200f,
                    sweepAngle = 140f,
                    useCenter = false,
                    topLeft = Offset(c.x - mw / 2, mouthY - r * 0.05f),
                    size = Size(mw, r * 0.32f),
                    style = Stroke(stroke, cap = StrokeCap.Round)
                )
            }
            Mood.ANGRY -> {
                drawLine(feature, Offset(c.x - mw / 2, mouthY), Offset(c.x + mw / 2, mouthY), strokeWidth = stroke, cap = StrokeCap.Round)
                val browY = eyeY - er * 2.2f
                drawLine(feature, Offset(c.x - eyeDx - er * 1.6f, browY), Offset(c.x - eyeDx + er * 1.8f, browY + er * 1.1f), strokeWidth = stroke * 0.8f, cap = StrokeCap.Round)
                drawLine(feature, Offset(c.x + eyeDx + er * 1.6f, browY), Offset(c.x + eyeDx - er * 1.8f, browY + er * 1.1f), strokeWidth = stroke * 0.8f, cap = StrokeCap.Round)
            }
            Mood.LOW, Mood.GREAT -> {
                drawArc(
                    color = feature,
                    startAngle = 200f,
                    sweepAngle = 140f,
                    useCenter = false,
                    topLeft = Offset(c.x - mw / 2, mouthY - r * 0.05f),
                    size = Size(mw, r * 0.32f),
                    style = Stroke(stroke, cap = StrokeCap.Round)
                )
            }
        }
    }
}

@Composable
fun BackIcon(color: Color, modifier: Modifier = Modifier, size: Dp = 26.dp) {
    Canvas(modifier.size(size)) {
        val s = this.size.minDimension
        val stroke = s * 0.09f
        drawLine(color, Offset(s * 0.68f, s * 0.22f), Offset(s * 0.30f, s * 0.5f), stroke, cap = StrokeCap.Round)
        drawLine(color, Offset(s * 0.30f, s * 0.5f), Offset(s * 0.68f, s * 0.78f), stroke, cap = StrokeCap.Round)
        drawLine(color, Offset(s * 0.32f, s * 0.5f), Offset(s * 0.78f, s * 0.5f), stroke, cap = StrokeCap.Round)
    }
}

@Composable
fun PlusIcon(color: Color, modifier: Modifier = Modifier, size: Dp = 26.dp) {
    Canvas(modifier.size(size)) {
        val w = this.size.width
        val h = this.size.height
        val stroke = w * 0.1f
        drawLine(color, Offset(w * 0.5f, h * 0.2f), Offset(w * 0.5f, h * 0.8f), stroke, cap = StrokeCap.Round)
        drawLine(color, Offset(w * 0.2f, h * 0.5f), Offset(w * 0.8f, h * 0.5f), stroke, cap = StrokeCap.Round)
    }
}

@Composable
fun TodayIcon(color: Color, modifier: Modifier = Modifier, size: Dp = 24.dp) {
    Canvas(modifier.size(size)) {
        val w = this.size.width
        val h = this.size.height
        val cx = w / 2f
        val cy = h / 2f
        val r = w * 0.18f
        val stroke = w * 0.075f
        drawCircle(color, r, Offset(cx, cy), style = Stroke(stroke))
        val rayInner = w * 0.30f
        val rayOuter = w * 0.44f
        for (i in 0 until 8) {
            val a = Math.toRadians((i * 45.0) - 90.0)
            val cos = kotlin.math.cos(a).toFloat()
            val sin = kotlin.math.sin(a).toFloat()
            drawLine(color, Offset(cx + cos * rayInner, cy + sin * rayInner), Offset(cx + cos * rayOuter, cy + sin * rayOuter), stroke, cap = StrokeCap.Round)
        }
    }
}

@Composable
fun ReviewIcon(color: Color, modifier: Modifier = Modifier, size: Dp = 24.dp) {
    Canvas(modifier.size(size)) {
        val w = this.size.width
        val h = this.size.height
        val stroke = w * 0.075f
        val pad = w * 0.14f
        drawArc(color, -90f, 360f, false, topLeft = Offset(pad, pad), size = Size(w - pad * 2, h - pad * 2), style = Stroke(stroke))
        drawArc(color, -90f, 180f, true, topLeft = Offset(pad, pad), size = Size(w - pad * 2, h - pad * 2))
    }
}

@Composable
fun HistoryIcon(color: Color, modifier: Modifier = Modifier, size: Dp = 24.dp) {
    Canvas(modifier.size(size)) {
        val w = this.size.width
        val h = this.size.height
        val stroke = w * 0.075f
        val left = w * 0.16f
        val top = h * 0.20f
        val right = w * 0.84f
        val bottom = h * 0.84f
        val rad = w * 0.10f
        drawRoundRect(color, topLeft = Offset(left, top), size = Size(right - left, bottom - top), cornerRadius = CornerRadius(rad, rad), style = Stroke(stroke))
        drawLine(color, Offset(left, h * 0.38f), Offset(right, h * 0.38f), stroke)
        drawLine(color, Offset(w * 0.36f, h * 0.12f), Offset(w * 0.36f, h * 0.28f), stroke, cap = StrokeCap.Round)
        drawLine(color, Offset(w * 0.64f, h * 0.12f), Offset(w * 0.64f, h * 0.28f), stroke, cap = StrokeCap.Round)
    }
}

@Composable
fun SettingsIcon(color: Color, modifier: Modifier = Modifier, size: Dp = 24.dp) {
    Canvas(modifier.size(size)) {
        val w = this.size.width
        val h = this.size.height
        val stroke = w * 0.075f
        val left = w * 0.18f
        val right = w * 0.82f
        val ys = listOf(h * 0.30f, h * 0.50f, h * 0.70f)
        val knobs = listOf(w * 0.62f, w * 0.38f, w * 0.58f)
        for (i in ys.indices) {
            val y = ys[i]
            drawLine(color, Offset(left, y), Offset(right, y), stroke, cap = StrokeCap.Round)
            drawCircle(color, radius = w * 0.085f, center = Offset(knobs[i], y), style = Stroke(stroke))
        }
    }
}
