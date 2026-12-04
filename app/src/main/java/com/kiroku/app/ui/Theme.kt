package com.kiroku.app.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily

data class KirokuTheme(
    val key: String,
    val name: String,
    val dark: Boolean,
    val bg: Color,
    val surface: Color,
    val text: Color,
    val sub: Color,
    val accent: Color,
    val line: Color,
    val fab: Color,
    val fabText: Color,
)

val THEMES: Map<String, KirokuTheme> = listOf(
    KirokuTheme("sage", "Sage", false, Color(0xFFE9EEE8), Color(0xFFF6F8F5), Color(0xFF1F2A22), Color(0xFF6B7A6E), Color(0xFF4F8A6A), Color(0xFFCDD8CF), Color(0xFF4F8A6A), Color(0xFFFFFFFF)),
    KirokuTheme("blush", "Blush", false, Color(0xFFF6F0F1), Color(0xFFFFFAFA), Color(0xFF2D2326), Color(0xFF7A6A6E), Color(0xFFD07A8C), Color(0xFFE7D9DC), Color(0xFFD07A8C), Color(0xFFFFFFFF)),
    KirokuTheme("latte", "Latte", false, Color(0xFFF5F1EA), Color(0xFFFCFAF6), Color(0xFF2B2621), Color(0xFF7A7368), Color(0xFFB07A52), Color(0xFFE3DACE), Color(0xFF2B2621), Color(0xFFF9F4EC)),
    KirokuTheme("linen", "Linen", false, Color(0xFFEFEEEA), Color(0xFFFAF9F7), Color(0xFF1A1A18), Color(0xFF6F6E6A), Color(0xFF3D6B8F), Color(0xFFDCDAD4), Color(0xFF1A1A18), Color(0xFFF7F6F3)),

    KirokuTheme("plum", "Plum", true,  Color(0xFF1A1423), Color(0xFF241C30), Color(0xFFF3EEF8), Color(0xFF9A8FA8), Color(0xFFF08CB5), Color(0xFF3A3048), Color(0xFF3A2D5C), Color(0xFFF3EEF8)),
    KirokuTheme("dusk", "Dusk", true,  Color(0xFF1B1C27), Color(0xFF252633), Color(0xFFF1F0F6), Color(0xFF9493A6), Color(0xFFF2A97E), Color(0xFF38394A), Color(0xFFF2A97E), Color(0xFF1B1C27)),
    KirokuTheme("forest", "Forest", true, Color(0xFF141A17), Color(0xFF1C2521), Color(0xFFEDF2EE), Color(0xFF8A9A90), Color(0xFF8FC7A0), Color(0xFF2C3A33), Color(0xFF2E5A42), Color(0xFFEDF7F1)),
    KirokuTheme("midnight", "Midnight", true, Color(0xFF0F1115), Color(0xFF171A20), Color(0xFFF2F4F8), Color(0xFF8A909A), Color(0xFF7AA2FF), Color(0xFF2A2F3A), Color(0xFF24304A), Color(0xFFE8F0FF)),
).associateBy { it.key }

val DefaultTheme = THEMES["plum"]!!

val Serif: FontFamily = FontFamily.Serif

enum class ThemeMode(val key: String, val label: String) {
    SYSTEM("system", "System"),
    LIGHT("light", "Light"),
    DARK("dark", "Dark");

    companion object {
        fun fromKey(key: String?): ThemeMode = entries.firstOrNull { it.key == key } ?: SYSTEM
    }
}

fun resolveTheme(mode: ThemeMode, lightKey: String, darkKey: String, systemDark: Boolean): KirokuTheme {
    val light = THEMES[lightKey]?.takeIf { !it.dark } ?: THEMES["sage"]!!
    val dark = THEMES[darkKey]?.takeIf { it.dark } ?: THEMES["plum"]!!
    return when (mode) {
        ThemeMode.LIGHT -> light
        ThemeMode.DARK -> dark
        ThemeMode.SYSTEM -> if (systemDark) dark else light
    }
}

data class ThemeController(
    val theme: KirokuTheme = DefaultTheme,
    val mode: ThemeMode = ThemeMode.SYSTEM,
    val lightKey: String = "sage",
    val darkKey: String = "plum",
    val setMode: (ThemeMode) -> Unit = {},
    val setLightTheme: (String) -> Unit = {},
    val setDarkTheme: (String) -> Unit = {},
)

val LocalTheme = staticCompositionLocalOf { ThemeController() }

@Composable
fun KirokuThemeProvider(controller: ThemeController, content: @Composable () -> Unit) {
    CompositionLocalProvider(LocalTheme provides controller, content = content)
}
