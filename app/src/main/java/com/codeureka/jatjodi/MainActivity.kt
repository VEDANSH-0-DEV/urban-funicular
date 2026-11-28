package com.codeureka.jatjodi

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.runtime.Composable
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import com.codeureka.jatjodi.data.AppViewModel
import com.codeureka.jatjodi.ui.*

class MainActivity : ComponentActivity() {
    private val vm: AppViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()   // required look on Android 15+ (target SDK 35/36)
        setContent { DhartiPutraTheme { AppNav(vm) } }
    }
}

@Composable
private fun AppNav(vm: AppViewModel) {
    val nav = rememberNavController()
    val start = if (vm.loggedIn) "list" else "login"

    NavHost(nav, startDestination = start) {
        composable("login") {
            LoginScreen(vm,
                onRegister = { nav.navigate("register") },
                onLoggedIn = { nav.navigate("list") { popUpTo("login") { inclusive = true } } })
        }
        composable("register") { RegisterScreen(vm, onBack = { nav.popBackStack() }) }
        composable("list") {
            ListScreen(vm,
                onOpen = { id -> nav.navigate("details/$id") },
                onSettings = { nav.navigate("settings") },
                onEditMine = { nav.navigate("edit") },
                onLogout = { vm.logout(); nav.navigate("login") { popUpTo(0) } })
        }
        composable("details/{id}") { entry ->
            DetailsScreen(vm, entry.arguments?.getString("id").orEmpty(), onBack = { nav.popBackStack() })
        }
        composable("edit") { EditScreen(vm, onBack = { nav.popBackStack() }) }
        composable("settings") { SettingsScreen(vm, onBack = { nav.popBackStack() }) }
    }
}
