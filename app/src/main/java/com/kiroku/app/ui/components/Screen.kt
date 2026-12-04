package com.kiroku.app.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.kiroku.app.ui.LocalTheme

@Composable
fun Screen(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) {
    val t = LocalTheme.current.theme
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(t.bg)
            .statusBarsPadding()
            .padding(horizontal = 20.dp),
        content = content
    )
}
