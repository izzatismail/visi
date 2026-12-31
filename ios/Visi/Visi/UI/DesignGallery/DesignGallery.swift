#if DEBUG
    import SwiftUI
    import VisiDesign

    /// The design components with sample data, for comparison with the mockups. Debug builds only.
    ///
    /// Started by launch arguments, for example `-designGallery Buttons` and, for the Malay sample wording,
    /// `-galleryMalay`. `-galleryScreen 2` scrolls down by about one screen, for screenshots. The wording is sample text from the mockups and design documents.
    struct DesignGallery: View {
        enum Page: String, CaseIterable {
            case buttons, chips, rows, banners, fields, blocks, artwork, sheet, dialog
            /// For UI tests only: a sheet with a field, and a field that stops at a length.
            case sheetfield, longsheet, limit
        }

        let page: Page
        let malay: Bool

        /// The page asked for at launch, or nil to start the app as usual.
        static func fromLaunchArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> DesignGallery? {
            guard let flag = arguments.firstIndex(of: "-designGallery"), arguments.indices.contains(flag + 1),
                let page = Page(rawValue: arguments[flag + 1].lowercased())
            else { return nil }
            return DesignGallery(page: page, malay: arguments.contains("-galleryMalay"))
        }

        @State private var position = ScrollPosition()
        @State private var viewport: CGFloat = 0
        @State private var chosen = 0
        @State private var firstOn = true
        @State private var secondOn = false
        @State private var hidden = false
        @State private var results = true
        @State private var goal: String?
        @State private var empty = ""
        @State private var note: String?
        @State private var limited = "Run 5 km ok"
        @State private var sheetOpen = true
        @State private var dialogOpen = true

        private func words(_ english: String, _ bahasa: String) -> String {
            malay ? bahasa : english
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: VisiSpace.s) {
                    switch page {
                    case .buttons: buttons
                    case .chips: chips
                    case .rows: rows
                    case .banners: banners
                    case .fields: fields
                    case .blocks: blocks
                    case .artwork: artwork
                    case .sheet: sheetPage
                    case .dialog: dialogPage
                    case .sheetfield: sheetFieldPage
                    case .longsheet: longSheetPage
                    case .limit: limitPage
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(VisiSpace.m)
            }
            .scrollPosition($position)
            .background(VisiColor.background)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                viewport = $0
            }
            .task {
                let screen = UserDefaults.standard.integer(forKey: "galleryScreen")
                guard screen > 1 else { return }
                // Once the page is laid out. A little overlap, so that nothing is lost between two screenshots.
                try? await Task.sleep(for: .milliseconds(700))
                position.scrollTo(y: CGFloat(screen - 1) * (viewport - 80))
            }
        }

        @ViewBuilder private var buttons: some View {
            VisiButton(words("Save", "Simpan ke telefon")) {}
            VisiButton(words("Camera", "Kongsi"), style: .secondary) {}
            VisiButton(words("Delete goal", "Padam semua"), style: .destructive) {}
            VisiButton(words("Skip", "Kongsi"), style: .text) {}
            VisiButton(
                words("Add photo", "Simpan ke telefon"), enabled: false,
                disabledReason: words(
                    "9 of 9. That is the most a month can hold.",
                    "Penambahan ke Foto dimatikan pada iPhone ini.")
            ) {}
            VisiButton(words("Saving…", "Simpan ke telefon"), working: true) {}
            VisiAddButton(words("Add", "Tambah")) {}
                .frame(maxWidth: .infinity)
        }

        @ViewBuilder private var chips: some View {
            let labels = [
                words("Health", "Menegak"), words("Career", "Segi empat sama"), words("Money", "Minimal"),
                words("Family", "Warm"), words("Learning", "Dark"), words("Travel", "Penuh (1 hingga 2 min)"),
                words("Personal", "Pendek (30 saat)"), words("Other", "Foto"),
            ]
            VisiFlow {
                ForEach(labels.indices, id: \.self) { index in
                    VisiChip(labels[index], selected: chosen == index) { chosen = index }
                }
            }
            VisiFlow {
                VisiPromptChip(words("What went well?", "Dari nota")) {}
                VisiPromptChip(words("What got in the way?", "Baris sorotan")) {}
            }
            VisiResultChip(icon: .circle, words("Set result", "Tetapkan keputusan")) {}
            VisiResultChip(icon: .check, words("Achieved", "Tercapai")) {}
            VisiResultChip(icon: .partly, words("Partly", "Belum lagi")) {}
            VisiResultChip(icon: .circle, words("Not yet", "Belum lagi")) {}
            HStack(spacing: VisiSpace.m) {
                VisiSwitch(words("Show results", "Tunjuk keputusan"), isOn: $firstOn)
                VisiSwitch(words("Hide goal on widget", "Sembunyikan matlamat pada widget"), isOn: $secondOn)
            }
        }

        @ViewBuilder private var rows: some View {
            VisiLinkRow(words("Reminders", "Peringatan")) {}
            VisiLinkRow(
                words("Note", "Nota"), hint: words("Opens on 1 June", "Video penuh sahaja"), enabled: false
            ) {}
            VisiSwitchRow(words("Hide goal on widget", "Sembunyikan matlamat pada widget"), isOn: $hidden)
            VisiSwitchRow(
                words("Show results", "Tunjuk keputusan"), isOn: $results,
                hint: words("Full video only", "Video penuh sahaja"))
            VisiValueRow(words("Year", "Tahun"), value: "2026")
            VisiLinkRow(words("Delete all", "Padam semua"), destructive: true) {}
            VisiNoteRow(
                date: words("12 Mar", "12 Mac"),
                text: words("Ran twice this week. Felt lighter.", "Lari dua kali minggu ini.")
            ) {}
        }

        @ViewBuilder private var banners: some View {
            VisiBanner(
                words(
                    "Keep a copy of your photos safe. Turn on backup to your own cloud storage.",
                    "Pendekkan matlamat atau baris sorotan, atau tinggalkan baris sorotan. Bulan anda tidak diubah."),
                actions: [
                    VisiAction(words("Set up backup", "Sandaran")) {},
                    VisiAction(words("Not now", "Peringatan")) {},
                ])
            VisiBanner(
                words("The last backup didn't finish. It will try again.", "Teks ini terlalu lebar untuk dimuatkan"),
                error: true,
                actions: [VisiAction(words("Try now", "Kongsi")) {}])
        }

        @ViewBuilder private var fields: some View {
            let sample = words("Run 5 km without stopping", "Lari 5 km tanpa berhenti")
            let goalText = Binding {
                goal ?? sample
            } set: {
                goal = $0
            }
            let noteText = Binding {
                note ?? words("Ran twice this week. Felt lighter.", "Lari dua kali.")
            } set: {
                note = $0
            }
            let label = words("Goal", "Baris sorotan")
            VisiTextField(label, text: goalText, count: goalText.wrappedValue.unicodeScalars.count, max: 80)
            VisiTextField(
                label, text: $empty, placeholder: words("Your goal for this month", "Dari nota"),
                count: empty.unicodeScalars.count, max: 80,
                message: words("Enter a goal to save.", "Teks ini terlalu lebar untuk dimuatkan"))
            VisiTextField(
                label, text: .constant(sample), count: 80, max: 80,
                message: words("That is the longest a goal can be.", "Teks ini terlalu lebar untuk dimuatkan"),
                error: true)
            VisiTextField(words("Note", "Nota"), text: noteText, multiline: true)
        }

        @ViewBuilder private var blocks: some View {
            VisiMessageBlock(
                words("Couldn't load this month", "Teks ini terlalu lebar untuk dimuatkan"),
                message: words("Your photos and notes have not been changed.", "Bulan anda tidak diubah."),
                // The Malay sample is long on purpose, to show the button growing.
                action: VisiAction(words("Try again", "Teks ini terlalu lebar untuk dimuatkan")) {})
            VisiMessageBlock(words("No notes yet", "Nota"))
        }

        @ViewBuilder private var artwork: some View {
            VisiFlow(spacing: VisiSpace.s, lineSpacing: VisiSpace.s) {
                ForEach(Motif.allCases, id: \.self) { motif in
                    ZStack(alignment: .top) {
                        PlaceholderLandscape(.tile)
                        CategoryArt(motif, size: 32).padding(.top, 18)
                        AddBadge(size: 32).padding(.top, 64)
                    }
                    .frame(width: 116, height: 116)
                    .clipShape(.rect(cornerRadius: VisiRadius.photo))
                }
                ForEach(VisiIconName.allCases, id: \.self) { VisiIcon($0, color: VisiColor.text) }
            }
            // Larger, to check the shapes and corners.
            VisiFlow(spacing: VisiSpace.m, lineSpacing: VisiSpace.m) {
                ForEach(Motif.allCases, id: \.self) { CategoryArt($0, size: 96) }
            }
            ZStack(alignment: .top) {
                PlaceholderLandscape(.single)
                CategoryArt(.neutral, size: 88).padding(.top, 22)
                AddBadge(size: 48).padding(.top, 268)
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(.rect(cornerRadius: VisiRadius.photo))
            Text(verbatim: "2x2").visiText(.caption)
            HStack(spacing: VisiSpace.gridGap) {
                ForEach([SunPlacement.gridTwoTop, .gridTwoBottom], id: \.self) { placement in
                    let top = placement == .gridTwoTop
                    ZStack(alignment: .topLeading) {
                        PlaceholderLandscape(placement)
                        CategoryArt(.health, size: 40).padding(.leading, top ? 105 : 32).padding(.top, top ? 20 : 68)
                        AddBadge(size: 40).padding(.leading, top ? 105 : 32).padding(.top, top ? 72 : 118)
                    }
                    .frame(width: 177, height: 177)
                    .clipShape(.rect(cornerRadius: VisiRadius.photo))
                }
            }
        }

        private var sheetPage: some View {
            VisiButton(words("Add", "Tambah")) { sheetOpen = true }
                .visiSheet(words("Add", "Tambah"), isPresented: $sheetOpen) {
                    VisiLinkRow(
                        words("Note", "Nota"), hint: words("Opens on 1 June", "Video penuh sahaja"), enabled: false
                    ) {}
                    VisiLinkRow(words("Photos", "Foto")) { sheetOpen = false }
                    VisiLinkRow(words("Goal", "Baris sorotan")) { sheetOpen = false }
                    VisiLinkRow(
                        words("Result", "Keputusan"), hint: words("Opens on 1 June", "Video penuh sahaja"),
                        enabled: false
                    ) {}
                }
        }

        private var sheetFieldPage: some View {
            VisiButton(words("Add", "Tambah")) { sheetOpen = true }
                .visiSheet(words("Add", "Tambah"), isPresented: $sheetOpen) {
                    VisiTextField(words("Note", "Nota"), text: $empty, multiline: true)
                    VisiButton(words("Save", "Simpan ke telefon")) { sheetOpen = false }
                }
        }

        private var longSheetPage: some View {
            VisiButton(words("Add", "Tambah")) { sheetOpen = true }
                .visiSheet(words("Add", "Tambah"), isPresented: $sheetOpen) {
                    ForEach(1...20, id: \.self) { number in
                        VisiLinkRow(words("Goal \(number)", "Matlamat \(number)")) { sheetOpen = false }
                    }
                }
        }

        @ViewBuilder private var limitPage: some View {
            let cut = Binding {
                limited
            } set: {
                limited = String($0.prefix(11))
            }
            VisiTextField(words("Goal", "Baris sorotan"), text: cut, count: limited.count, max: 11)
        }

        private var dialogPage: some View {
            VisiButton(words("Delete goal", "Padam semua"), style: .destructive) { dialogOpen = true }
                .visiDialog(
                    isPresented: $dialogOpen,
                    title: words("Delete this goal?", "Teks ini terlalu lebar untuk dimuatkan"),
                    message: words(
                        "Its category and result will also be removed. Notes and photos for this month are kept. "
                            + "This cannot be undone.",
                        "Pendekkan matlamat atau baris sorotan, atau tinggalkan baris sorotan. "
                            + "Bulan anda tidak diubah."),
                    confirm: VisiAction(words("Delete", "Padam semua")) { dialogOpen = false },
                    dismiss: VisiAction(words("Cancel", "Kongsi")) { dialogOpen = false },
                    destructive: true)
        }
    }
#endif
