package com.kiroku.app.model

data class CheckIn(
    val id: Long,
    val text: String,
    val mood: Mood?,
    val createdAt: Long,
    val day: String,
)
