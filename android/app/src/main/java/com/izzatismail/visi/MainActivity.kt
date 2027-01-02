package com.izzatismail.visi

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.izzatismail.visi.ui.VisiNavigation
import com.izzatismail.visi.ui.design.VisiTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val container = (application as VisiApplication).container
        container.openLibrary()
        setContent {
            VisiTheme {
                VisiNavigation(container)
            }
        }
    }
}
