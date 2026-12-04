package com.kiroku.app.ui

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

private val timeFmt: DateTimeFormatter = DateTimeFormatter.ofPattern("h:mm a", Locale.getDefault())
private val hourFmt: DateTimeFormatter = DateTimeFormatter.ofPattern("h:00 a", Locale.getDefault())
private val longDateFmt: DateTimeFormatter = DateTimeFormatter.ofPattern("EEEE, MMMM d, yyyy", Locale.getDefault())
private val monthFmt: DateTimeFormatter = DateTimeFormatter.ofPattern("MMMM yyyy", Locale.getDefault())
private val dayShortFmt: DateTimeFormatter = DateTimeFormatter.ofPattern("EEEE d", Locale.getDefault())

private fun zone() = ZoneId.systemDefault()

fun fmtTime(ms: Long): String =
    Instant.ofEpochMilli(ms).atZone(zone()).format(timeFmt)

fun fmtHour(ms: Long): String =
    Instant.ofEpochMilli(ms).atZone(zone()).format(hourFmt)

fun parseDay(day: String): LocalDate = LocalDate.parse(day)

fun fmtLongDate(day: String): String = parseDay(day).format(longDateFmt)

fun fmtMonth(day: String): String = parseDay(day).format(monthFmt)

fun fmtDayShort(day: String, todayKey: String, yesterdayKey: String): String = when (day) {
    todayKey -> "Today"
    yesterdayKey -> "Yesterday"
    else -> parseDay(day).format(dayShortFmt)
}
