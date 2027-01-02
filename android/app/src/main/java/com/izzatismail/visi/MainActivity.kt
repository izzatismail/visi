package com.izzatismail.visi

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.izzatismail.visi.ui.VisiNavigation
import com.izzatismail.visi.ui.design.VisiTheme
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val container = (application as VisiApplication).container
        container.openLibrary()
        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) { container.whileVisible() }
        }
        setContent {
            VisiTheme {
                VisiNavigation(container)
            }
        }
    }
}
