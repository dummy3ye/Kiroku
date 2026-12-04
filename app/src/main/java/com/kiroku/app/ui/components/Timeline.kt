package com.kiroku.app.ui.components

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kiroku.app.data.Db
import com.kiroku.app.model.CheckIn
import com.kiroku.app.model.moodColor
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.fmtTime

@OptIn(ExperimentalFoundationApi::class, ExperimentalMaterial3Api::class)
@Composable
fun Timeline(items: List<CheckIn>, onEdit: (Long) -> Unit = {}) {
    val t = LocalTheme.current.theme
    var selected by remember { mutableStateOf<CheckIn?>(null) }
    var confirmDelete by remember { mutableStateOf<CheckIn?>(null) }

    Column {
        items.forEachIndexed { i, item ->
            val last = i == items.lastIndex
            val color = moodColor(item.mood, t.sub)
            val interaction = remember(item.id) { MutableInteractionSource() }
            val pressed by interaction.collectIsPressedAsState()
            val bg by animateColorAsState(
                targetValue = if (pressed || selected?.id == item.id) t.surface else Color.Transparent,
                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                label = "rowBg"
            )

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(IntrinsicSize.Min)
                    .clip(RoundedCornerShape(14.dp))
                    .background(bg)
                    .combinedClickable(
                        interactionSource = interaction,
                        indication = null,
                        onClick = { selected = item },
                        onLongClick = { selected = item }
                    )
                    .padding(horizontal = 4.dp)
            ) {
                Column(
                    modifier = Modifier.width(20.dp).fillMaxHeight(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .padding(top = 8.dp)
                            .size(10.dp)
                            .clip(CircleShape)
                            .then(
                                if (last) Modifier.border(2.dp, color, CircleShape)
                                else Modifier.background(color)
                            )
                    )
                    if (!last) {
                        Box(
                            modifier = Modifier
                                .width(1.5.dp)
                                .weight(1f)
                                .background(t.line)
                        )
                    }
                }
                Column(modifier = Modifier.weight(1f).padding(start = 12.dp, top = 2.dp, bottom = 22.dp)) {
                    Text(text = fmtTime(item.createdAt), color = t.accent, fontSize = 13.sp)
                    Spacer(Modifier.height(4.dp))
                    Text(text = item.text, color = t.text, fontSize = 17.sp, lineHeight = 25.sp)
                }
            }
        }
    }

    val active = selected
    if (active != null && confirmDelete == null) {
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { selected = null },
            sheetState = sheetState,
            containerColor = t.surface,
            dragHandle = {
                Box(
                    Modifier
                        .padding(top = 12.dp, bottom = 4.dp)
                        .width(36.dp)
                        .height(4.dp)
                        .clip(RoundedCornerShape(2.dp))
                        .background(t.line)
                )
            }
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
                    .padding(bottom = 28.dp)
            ) {
                Text(fmtTime(active.createdAt), color = t.sub, fontSize = 13.sp)
                Spacer(Modifier.height(6.dp))
                Text(
                    active.text,
                    color = t.text,
                    fontSize = 18.sp,
                    lineHeight = 26.sp,
                    maxLines = 4,
                    overflow = TextOverflow.Ellipsis
                )

                Spacer(Modifier.height(20.dp))

                ActionRow(
                    label = "Edit check-in",
                    color = t.text,
                    onClick = {
                        val id = active.id
                        selected = null
                        onEdit(id)
                    }
                )
                Spacer(Modifier.height(10.dp))
                ActionRow(
                    label = "Delete",
                    color = Color(0xFFE06A5A),
                    onClick = { confirmDelete = active }
                )
            }
        }
    }

    val toDelete = confirmDelete
    if (toDelete != null) {
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { confirmDelete = null; selected = null },
            sheetState = sheetState,
            containerColor = t.surface,
            dragHandle = {
                Box(
                    Modifier
                        .padding(top = 12.dp, bottom = 4.dp)
                        .width(36.dp)
                        .height(4.dp)
                        .clip(RoundedCornerShape(2.dp))
                        .background(t.line)
                )
            }
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
                    .padding(bottom = 28.dp)
            ) {
                Text("Delete this check-in?", color = t.text, fontSize = 20.sp)
                Spacer(Modifier.height(8.dp))
                Text("This can't be undone.", color = t.sub, fontSize = 14.sp, lineHeight = 20.sp)
                Spacer(Modifier.height(20.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(14.dp))
                            .background(t.bg)
                            .pressScale(0.97f) { confirmDelete = null; selected = null }
                            .padding(vertical = 14.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text("Keep", color = t.text, fontSize = 15.sp)
                    }
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(14.dp))
                            .background(Color(0xFFE06A5A).copy(alpha = 0.14f))
                            .pressScale(0.97f) {
                                Db.deleteCheckIn(toDelete.id)
                                confirmDelete = null
                                selected = null
                            }
                            .padding(vertical = 14.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text("Delete", color = Color(0xFFE06A5A), fontSize = 15.sp)
                    }
                }
            }
        }
    }
}

@Composable
private fun ActionRow(label: String, color: Color, onClick: () -> Unit) {
    val t = LocalTheme.current.theme
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(t.bg)
            .pressScale(pressedScale = 0.985f, pressedAlpha = 0.72f, onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 15.dp)
    ) {
        Text(label, color = color, fontSize = 15.sp)
    }
}
