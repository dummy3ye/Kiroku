package com.kiroku.app.ui.screens

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.kiroku.app.data.Db
import com.kiroku.app.ui.components.DayReview
import com.kiroku.app.ui.components.Screen

@Composable
fun ReviewScreen() {
    Screen {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(bottom = 40.dp)
        ) {
            DayReview(day = Db.dayKey(), showTitle = true)
        }
    }
}
