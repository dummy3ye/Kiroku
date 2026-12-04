package com.kiroku.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.Spacer
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.kiroku.app.data.Db
import com.kiroku.app.ui.DefaultTheme
import com.kiroku.app.ui.KirokuThemeProvider
import com.kiroku.app.ui.LocalTheme
import com.kiroku.app.ui.THEMES
import com.kiroku.app.ui.ThemeController
import com.kiroku.app.ui.ThemeMode
import com.kiroku.app.ui.resolveTheme
import androidx.compose.foundation.isSystemInDarkTheme
import com.kiroku.app.ui.components.HistoryIcon
import com.kiroku.app.ui.components.ReviewIcon
import com.kiroku.app.ui.components.SettingsIcon
import com.kiroku.app.ui.components.TodayIcon
import com.kiroku.app.ui.screens.CheckInScreen
import com.kiroku.app.ui.screens.DayScreen
import com.kiroku.app.ui.screens.HistoryScreen
import com.kiroku.app.ui.screens.ReviewScreen
import com.kiroku.app.ui.screens.SettingsScreen
import com.kiroku.app.ui.screens.TodayScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Db.init(this)
        enableEdgeToEdge()
        setContent {
            var mode by remember {
                mutableStateOf(ThemeMode.fromKey(Db.getSetting("theme_mode")))
            }
            var lightKey by remember {
                mutableStateOf(Db.getSetting("theme_light")?.takeIf { THEMES[it]?.dark == false } ?: "sage")
            }
            var darkKey by remember {
                mutableStateOf(Db.getSetting("theme_dark")?.takeIf { THEMES[it]?.dark == true } ?: "plum")
            }
            val systemDark = isSystemInDarkTheme()
            val theme = resolveTheme(mode, lightKey, darkKey, systemDark)
            LaunchedEffect(theme.key, theme.dark) {
                val bg = theme.bg.toArgb()
                enableEdgeToEdge(
                    statusBarStyle = if (theme.dark) SystemBarStyle.dark(bg) else SystemBarStyle.light(bg, bg),
                    navigationBarStyle = if (theme.dark) SystemBarStyle.dark(bg) else SystemBarStyle.light(bg, bg),
                )
            }
            val controller = ThemeController(
                theme = theme,
                mode = mode,
                lightKey = lightKey,
                darkKey = darkKey,
                setMode = { m -> Db.setSetting("theme_mode", m.key); mode = m },
                setLightTheme = { k -> if (THEMES[k]?.dark == false) { Db.setSetting("theme_light", k); lightKey = k } },
                setDarkTheme = { k -> if (THEMES[k]?.dark == true) { Db.setSetting("theme_dark", k); darkKey = k } },
            )
            KirokuThemeProvider(controller) {
                AppRoot()
            }
        }
    }
}

private enum class Tab(val route: String, val label: String) {
    TODAY("today", "Today"),
    REVIEW("review", "Review"),
    HISTORY("history", "History"),
    SETTINGS("settings", "Settings");
}

private val TABS = Tab.entries

@Composable
private fun AppRoot() {
    val nav = rememberNavController()
    val t = LocalTheme.current.theme
    val backStack by nav.currentBackStackEntryAsState()
    val currentRoute = backStack?.destination?.route
    val showTabs = TABS.any { it.route == currentRoute }

    Scaffold(
        containerColor = t.bg,
        bottomBar = {
            if (showTabs) {
                Column(modifier = Modifier.background(t.bg).navigationBarsPadding()) {
                    Box(Modifier.fillMaxWidth().height(1.dp).background(t.line))
                    Row(
                        modifier = Modifier.fillMaxWidth().height(60.dp).padding(horizontal = 10.dp),
                        horizontalArrangement = Arrangement.SpaceAround,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        TABS.forEach { tab ->
                            val selected = currentRoute == tab.route
                            val color by animateColorAsState(
                                targetValue = if (selected) t.text else t.sub,
                                animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
                                label = "tabColor"
                            )
                            Column(
                                horizontalAlignment = Alignment.CenterHorizontally,
                                modifier = Modifier
                                    .weight(1f)
                                    .clickable(
                                        indication = null,
                                        interactionSource = remember(tab.route) { MutableInteractionSource() }
                                    ) {
                                        if (currentRoute != tab.route) {
                                            nav.navigate(tab.route) {
                                                popUpTo("today") { saveState = true }
                                                launchSingleTop = true
                                                restoreState = true
                                            }
                                        }
                                    }
                                    .padding(vertical = 8.dp)
                            ) {
                                when (tab) {
                                    Tab.TODAY -> TodayIcon(color = color, size = 22.dp)
                                    Tab.REVIEW -> ReviewIcon(color = color, size = 22.dp)
                                    Tab.HISTORY -> HistoryIcon(color = color, size = 22.dp)
                                    Tab.SETTINGS -> SettingsIcon(color = color, size = 22.dp)
                                }
                                Spacer(Modifier.height(4.dp))
                                Text(tab.label, fontSize = 11.sp, color = color)
                            }
                        }
                    }
                }
            }
        }
    ) { inner ->
        Box(modifier = Modifier.fillMaxSize().padding(inner).background(t.bg)) {
            NavHost(
                navController = nav,
                startDestination = "today",
                enterTransition = { androidx.compose.animation.fadeIn(spring(stiffness = Spring.StiffnessMediumLow)) + androidx.compose.animation.scaleIn(initialScale = 0.98f, animationSpec = spring(stiffness = Spring.StiffnessMediumLow)) },
                exitTransition = { androidx.compose.animation.fadeOut(spring(stiffness = Spring.StiffnessMediumLow)) },
                popEnterTransition = { androidx.compose.animation.fadeIn(spring(stiffness = Spring.StiffnessMediumLow)) },
                popExitTransition = { androidx.compose.animation.fadeOut(spring(stiffness = Spring.StiffnessMediumLow)) + androidx.compose.animation.scaleOut(targetScale = 0.98f, animationSpec = spring(stiffness = Spring.StiffnessMediumLow)) },
            ) {
                composable("today") { TodayScreen(onCheckIn = { nav.navigate("checkin") }, onEdit = { id -> nav.navigate("checkin?editId=$id") }) }
                composable("review") { ReviewScreen() }
                composable("history") {
                    HistoryScreen(onOpenDay = { day -> nav.navigate("day/$day") })
                }
                composable("settings") { SettingsScreen() }
                composable(
                    route = "checkin?editId={editId}",
                    arguments = listOf(navArgument("editId") { type = NavType.LongType; defaultValue = -1L }),
                    enterTransition = { androidx.compose.animation.slideInVertically(animationSpec = spring(dampingRatio = 0.86f, stiffness = Spring.StiffnessMediumLow), initialOffsetY = { it / 3 }) + androidx.compose.animation.fadeIn(spring(stiffness = Spring.StiffnessMediumLow)) },
                    exitTransition = { androidx.compose.animation.fadeOut(spring(stiffness = Spring.StiffnessMediumLow)) },
                    popEnterTransition = { androidx.compose.animation.fadeIn(spring(stiffness = Spring.StiffnessMediumLow)) },
                    popExitTransition = { androidx.compose.animation.slideOutVertically(animationSpec = spring(stiffness = Spring.StiffnessMedium), targetOffsetY = { it / 4 }) + androidx.compose.animation.fadeOut(spring(stiffness = Spring.StiffnessMedium)) },
                ) { entry ->
                    val editId = entry.arguments?.getLong("editId")?.takeIf { it > 0 }
                    CheckInScreen(onClose = { nav.popBackStack() }, editId = editId)
                }
                composable(
                    route = "day/{day}",
                    arguments = listOf(navArgument("day") { type = NavType.StringType })
                ) { entry ->
                    val day = entry.arguments?.getString("day") ?: Db.dayKey()
                    DayScreen(day = day, onBack = { nav.popBackStack() }, onEdit = { id -> nav.navigate("checkin?editId=$id") })
                }
            }
        }
    }
}
