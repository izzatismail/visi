package com.izzatismail.visi.ui.design

import android.content.Intent
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertHeightIsAtLeast
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsNotSelected
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.v2.createEmptyComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.unit.dp
import androidx.test.core.app.ActivityScenario
import androidx.test.platform.app.InstrumentationRegistry
import com.izzatismail.visi.ui.design.gallery.DesignGalleryActivity
import com.izzatismail.visi.ui.design.gallery.GalleryPage
import org.junit.After
import org.junit.Rule
import org.junit.Test

/** What TalkBack is told by the components, and that each can be reached and used. */
class ComponentsTest {
    @get:Rule
    val rule = createEmptyComposeRule()

    private var scenario: ActivityScenario<DesignGalleryActivity>? = null

    private fun open(page: GalleryPage) {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val intent = Intent(context, DesignGalleryActivity::class.java).putExtra("page", page.name)
        scenario = ActivityScenario.launch(intent)
    }

    @After
    fun close() {
        scenario?.close()
    }

    @Test
    fun aDisabledButtonGivesItsReason() {
        open(GalleryPage.Buttons)
        rule
            .onNodeWithText("Add photo")
            .assertIsNotEnabled()
            .assert(
                SemanticsMatcher.expectValue(
                    SemanticsProperties.StateDescription,
                    "9 of 9. That is the most a month can hold.",
                ),
            )
        rule.onNodeWithText("Saving…").assertIsNotEnabled()
    }

    @Test
    fun aChipSaysWhetherItIsSelected() {
        open(GalleryPage.Chips)
        rule.onNodeWithText("Health").assertIsSelected().assertHeightIsAtLeast(48.dp)
        rule
            .onNodeWithText("Career")
            .assertIsNotSelected()
            .performClick()
            .assertIsSelected()
        rule.onNodeWithText("Health").assertIsNotSelected()
    }

    @Test
    fun aSwitchRowIsOneSwitch() {
        open(GalleryPage.Rows)
        rule
            .onNodeWithText("Hide goal on widget")
            .assertIsOff()
            .performClick()
            .assertIsOn()
        rule.onNodeWithText("Note").assertIsNotEnabled()
    }

    @Test
    fun aDialogCloses() {
        open(GalleryPage.Dialog)
        rule.onNodeWithText("Delete this goal?").assertIsDisplayed()
        rule.onNodeWithText("Cancel").performScrollTo().performClick()
        rule.onNodeWithText("Delete this goal?").assertDoesNotExist()
    }

    @Test
    fun aSheetClosesFromItsRows() {
        open(GalleryPage.Sheet)
        rule.onNodeWithText("Photos").performScrollTo().performClick()
        rule.onNodeWithText("Photos").assertDoesNotExist()
    }
}
