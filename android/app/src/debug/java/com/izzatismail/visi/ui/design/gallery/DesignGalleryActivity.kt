package com.izzatismail.visi.ui.design.gallery

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import com.izzatismail.visi.ui.design.AddBadge
import com.izzatismail.visi.ui.design.CategoryArt
import com.izzatismail.visi.ui.design.Motif
import com.izzatismail.visi.ui.design.PlaceholderLandscape
import com.izzatismail.visi.ui.design.SunPlacement
import com.izzatismail.visi.ui.design.VisiAction
import com.izzatismail.visi.ui.design.VisiAddButton
import com.izzatismail.visi.ui.design.VisiBanner
import com.izzatismail.visi.ui.design.VisiButton
import com.izzatismail.visi.ui.design.VisiButtonStyle
import com.izzatismail.visi.ui.design.VisiChip
import com.izzatismail.visi.ui.design.VisiDialog
import com.izzatismail.visi.ui.design.VisiIcon
import com.izzatismail.visi.ui.design.VisiIconName
import com.izzatismail.visi.ui.design.VisiLinkRow
import com.izzatismail.visi.ui.design.VisiMessageBlock
import com.izzatismail.visi.ui.design.VisiNoteRow
import com.izzatismail.visi.ui.design.VisiPromptChip
import com.izzatismail.visi.ui.design.VisiRadius
import com.izzatismail.visi.ui.design.VisiResultChip
import com.izzatismail.visi.ui.design.VisiSheet
import com.izzatismail.visi.ui.design.VisiSpace
import com.izzatismail.visi.ui.design.VisiSwitch
import com.izzatismail.visi.ui.design.VisiSwitchRow
import com.izzatismail.visi.ui.design.VisiTextField
import com.izzatismail.visi.ui.design.VisiTheme
import com.izzatismail.visi.ui.design.VisiValueRow

/**
 * The design components with sample data, for comparison with the mockups. Debug builds only.
 *
 * `adb shell am start -n com.izzatismail.visi/.ui.design.gallery.DesignGalleryActivity --es page buttons
 * --ez ms true`. Pages: see [GalleryPage]. The wording is sample text from the mockups and design documents.
 */
class DesignGalleryActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val page = GalleryPage.entries.firstOrNull { it.name.equals(intent.getStringExtra("page"), true) }
        val malay = intent.getBooleanExtra("ms", false)
        setContent {
            VisiTheme {
                Gallery(page ?: GalleryPage.Buttons, Words(malay))
            }
        }
    }
}

enum class GalleryPage { Buttons, Chips, Rows, Banners, Fields, Blocks, Artwork, Sheet, Dialog }

private class Words(
    private val malay: Boolean,
) {
    operator fun invoke(
        english: String,
        bahasa: String,
    ) = if (malay) bahasa else english
}

@Composable
private fun Gallery(
    page: GalleryPage,
    words: Words,
) {
    Surface(Modifier.fillMaxSize()) {
        Column(
            modifier =
                Modifier
                    .safeDrawingPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(VisiSpace.m),
            verticalArrangement = Arrangement.spacedBy(VisiSpace.s),
        ) {
            when (page) {
                GalleryPage.Buttons -> Buttons(words)
                GalleryPage.Chips -> Chips(words)
                GalleryPage.Rows -> Rows(words)
                GalleryPage.Banners -> Banners(words)
                GalleryPage.Fields -> Fields(words)
                GalleryPage.Blocks -> Blocks(words)
                GalleryPage.Artwork -> ArtworkPage()
                GalleryPage.Sheet -> SheetPage(words)
                GalleryPage.Dialog -> DialogPage(words)
            }
        }
    }
}

@Composable
private fun Buttons(words: Words) {
    VisiButton(words("Save", "Simpan ke telefon"), {})
    VisiButton(words("Camera", "Kongsi"), {}, style = VisiButtonStyle.Secondary)
    VisiButton(words("Delete goal", "Padam semua"), {}, style = VisiButtonStyle.Destructive)
    VisiButton(words("Skip", "Kongsi"), {}, style = VisiButtonStyle.Text)
    VisiButton(
        words("Add photo", "Simpan ke telefon"),
        {},
        enabled = false,
        disabledReason =
            words(
                "9 of 9. That is the most a month can hold.",
                "Penambahan ke Foto dimatikan pada iPhone ini.",
            ),
    )
    VisiButton(words("Saving…", "Simpan ke telefon"), {}, working = true)
    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
        VisiAddButton(words("Add", "Tambah"), {})
    }
}

@Composable
private fun Chips(words: Words) {
    var chosen by rememberSaveable { mutableIntStateOf(0) }
    val labels =
        listOf(
            words("Health", "Menegak"),
            words("Career", "Segi empat sama"),
            words("Money", "Minimal"),
            words("Family", "Warm"),
            words("Learning", "Dark"),
            words("Travel", "Penuh (1 hingga 2 min)"),
            words("Personal", "Pendek (30 saat)"),
            words("Other", "Foto"),
        )
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(VisiSpace.s),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        labels.forEachIndexed { index, label -> VisiChip(label, chosen == index, { chosen = index }) }
    }
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(VisiSpace.s),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        VisiPromptChip(words("What went well?", "Dari nota"), {})
        VisiPromptChip(words("What got in the way?", "Baris sorotan"), {})
    }
    VisiResultChip(VisiIconName.Circle, words("Set result", "Tetapkan keputusan"), {})
    VisiResultChip(VisiIconName.Check, words("Achieved", "Tercapai"), {})
    VisiResultChip(VisiIconName.Partly, words("Partly", "Belum lagi"), {})
    VisiResultChip(VisiIconName.Circle, words("Not yet", "Belum lagi"), {})
    Row {
        var on by rememberSaveable { mutableStateOf(true) }
        VisiSwitch(on, { on = it })
        VisiSwitch(!on, { on = !it }, Modifier.padding(start = VisiSpace.m))
    }
}

@Composable
private fun Rows(words: Words) {
    var hidden by rememberSaveable { mutableStateOf(false) }
    var results by rememberSaveable { mutableStateOf(true) }
    VisiLinkRow(words("Reminders", "Peringatan"), {})
    VisiLinkRow(
        words("Note", "Nota"),
        {},
        hint = words("Opens on 1 June", "Video penuh sahaja"),
        enabled = false,
    )
    VisiSwitchRow(words("Hide goal on widget", "Sembunyikan matlamat pada widget"), hidden, { hidden = it })
    VisiSwitchRow(
        words("Show results", "Tunjuk keputusan"),
        results,
        { results = it },
        hint = words("Full video only", "Video penuh sahaja"),
    )
    VisiValueRow(words("Year", "Tahun"), "2026")
    VisiLinkRow(words("Delete all", "Padam semua"), {}, destructive = true)
    VisiNoteRow(
        words("12 Mar", "12 Mac"),
        words("Ran twice this week. Felt lighter.", "Lari dua kali minggu ini."),
        {},
    )
}

@Composable
private fun Banners(words: Words) {
    VisiBanner(
        words(
            "Keep a copy of your photos safe. Turn on backup to your own cloud storage.",
            "Pendekkan matlamat atau baris sorotan, atau tinggalkan baris sorotan. Bulan anda tidak diubah.",
        ),
        actions =
            listOf(
                VisiAction(words("Set up backup", "Sandaran")) {},
                VisiAction(words("Not now", "Peringatan")) {},
            ),
    )
    VisiBanner(
        words("The last backup didn't finish. It will try again.", "Teks ini terlalu lebar untuk dimuatkan"),
        error = true,
        actions = listOf(VisiAction(words("Try now", "Kongsi")) {}),
    )
}

@Composable
private fun Fields(words: Words) {
    val sample = words("Run 5 km without stopping", "Lari 5 km tanpa berhenti")
    var goal by rememberSaveable { mutableStateOf(sample) }
    var empty by rememberSaveable { mutableStateOf("") }
    var note by rememberSaveable { mutableStateOf(words("Ran twice this week. Felt lighter.", "Lari dua kali.")) }
    VisiTextField(
        goal,
        { goal = it },
        words("Goal", "Baris sorotan"),
        count = goal.codePointCount(0, goal.length),
        max = 80,
    )
    VisiTextField(
        empty,
        { empty = it },
        words("Goal", "Baris sorotan"),
        placeholder = words("Your goal for this month", "Dari nota"),
        count = empty.codePointCount(0, empty.length),
        max = 80,
        message = words("Enter a goal to save.", "Teks ini terlalu lebar untuk dimuatkan"),
    )
    VisiTextField(
        sample,
        {},
        words("Goal", "Baris sorotan"),
        count = 80,
        max = 80,
        message = words("That is the longest a goal can be.", "Teks ini terlalu lebar untuk dimuatkan"),
        error = true,
    )
    VisiTextField(note, { note = it }, words("Note", "Nota"), multiline = true)
}

@Composable
private fun Blocks(words: Words) {
    VisiMessageBlock(
        title = words("Couldn't load this month", "Teks ini terlalu lebar untuk dimuatkan"),
        message =
            words(
                "Your photos and notes have not been changed.",
                "Bulan anda tidak diubah.",
            ),
        // The Malay sample is long on purpose, to show the button growing.
        action = VisiAction(words("Try again", "Teks ini terlalu lebar untuk dimuatkan")) {},
    )
    VisiMessageBlock(title = words("No notes yet", "Nota"), motif = Motif.Neutral)
}

@Composable
private fun ArtworkPage() {
    val tile = RoundedCornerShape(VisiRadius.photo)
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(VisiSpace.s),
        verticalArrangement = Arrangement.spacedBy(VisiSpace.s),
    ) {
        Motif.entries.forEach { motif ->
            Box(Modifier.size(116.dp).clip(tile)) {
                PlaceholderLandscape(SunPlacement.Tile, Modifier.fillMaxSize())
                CategoryArt(motif, 32.dp, Modifier.align(Alignment.TopCenter).padding(top = 18.dp))
                AddBadge(32.dp, Modifier.align(Alignment.TopCenter).padding(top = 64.dp))
            }
        }
        VisiIconName.entries.forEach { VisiIcon(it, VisiTheme.colors.text) }
    }
    // Larger, to check the shapes and corners.
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(VisiSpace.m),
        verticalArrangement = Arrangement.spacedBy(VisiSpace.m),
    ) {
        Motif.entries.forEach { CategoryArt(it, 96.dp) }
    }
    Box(Modifier.fillMaxWidth().aspectRatio(1f).clip(tile)) {
        PlaceholderLandscape(SunPlacement.Single, Modifier.fillMaxSize())
        CategoryArt(Motif.Neutral, 88.dp, Modifier.align(Alignment.TopCenter).padding(top = 22.dp))
        AddBadge(48.dp, Modifier.align(Alignment.TopCenter).padding(top = 268.dp))
    }
    Text("2x2", style = VisiTheme.text.caption)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(VisiSpace.gridGap)) {
        listOf(SunPlacement.GridTwoTop, SunPlacement.GridTwoBottom).forEach { placement ->
            val top = placement == SunPlacement.GridTwoTop
            Box(Modifier.size(177.dp).clip(tile)) {
                PlaceholderLandscape(placement, Modifier.fillMaxSize())
                val start = if (top) 105.dp else 32.dp
                CategoryArt(Motif.Health, 40.dp, Modifier.padding(start = start, top = if (top) 20.dp else 68.dp))
                AddBadge(40.dp, Modifier.padding(start = start, top = if (top) 72.dp else 118.dp))
            }
        }
    }
}

@Composable
private fun SheetPage(words: Words) {
    var open by rememberSaveable { mutableStateOf(true) }
    VisiButton(words("Add", "Tambah"), { open = true })
    if (open) {
        VisiSheet(words("Add", "Tambah"), { open = false }) {
            VisiLinkRow(
                words("Note", "Nota"),
                {},
                hint = words("Opens on 1 June", "Video penuh sahaja"),
                enabled = false,
            )
            VisiLinkRow(words("Photos", "Foto"), { open = false })
            VisiLinkRow(words("Goal", "Baris sorotan"), { open = false })
            VisiLinkRow(
                words("Result", "Keputusan"),
                {},
                hint = words("Opens on 1 June", "Video penuh sahaja"),
                enabled = false,
            )
        }
    }
}

@Composable
private fun DialogPage(words: Words) {
    var open by rememberSaveable { mutableStateOf(true) }
    VisiButton(words("Delete goal", "Padam semua"), { open = true }, style = VisiButtonStyle.Destructive)
    if (open) {
        VisiDialog(
            title = words("Delete this goal?", "Teks ini terlalu lebar untuk dimuatkan"),
            message =
                words(
                    "Its category and result will also be removed. Notes and photos for this month are kept. " +
                        "This cannot be undone.",
                    "Pendekkan matlamat atau baris sorotan, atau tinggalkan baris sorotan. Bulan anda tidak diubah.",
                ),
            confirm = VisiAction(words("Delete", "Padam semua")) { open = false },
            dismiss = VisiAction(words("Cancel", "Kongsi")) { open = false },
            onDismissRequest = { open = false },
            destructive = true,
        )
    }
}
