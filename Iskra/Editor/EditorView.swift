import SwiftUI
import UniformTypeIdentifiers

/// Edytor wyglądu: po lewej żywy podgląd, po prawej panel z sekcjami.
struct EditorView: View {
    let model: AppModel
    @State private var draft = DragonAppearance.iskra
    @State private var loaded = false
    @State private var previewMode: PreviewMode = .idle
    @State private var showSeasonal = true
    @State private var message: String?

    private var store: AppearanceStore { model.appearanceStore }
    private var hasChanges: Bool { draft != store.current }

    var body: some View {
        HStack(spacing: 0) {
            PreviewPane(appearance: draft,
                        mode: $previewMode,
                        showSeasonal: $showSeasonal,
                        extras: showSeasonal ? model.settings.seasonalExtras() : .none)
                .frame(width: 340)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Theme.bg2.ignoresSafeArea())
                .overlay(alignment: .trailing) {
                    Rectangle().fill(Theme.line).frame(width: 1).ignoresSafeArea()
                }
            VStack(spacing: 0) {
                AppearanceForm(draft: $draft, store: store, message: $message)
                bottomBar
            }
        }
        .frame(minWidth: 900, minHeight: 640)
        .themedWindow()
        .onAppear {
            if !loaded {
                draft = store.current
                loaded = true
            }
            NSApp.activate()
        }
    }

    private var bottomBar: some View {
        FooterBar {
            Button {
                draft = .random(keepingName: draft.name)
            } label: {
                Label("Losuj", systemImage: "dice")
            }
            .buttonStyle(.ghost)
            Button("Przywróć Iskrę") { draft = .iskra }
                .buttonStyle(.ghost)
            if let message {
                Text(message)
                    .font(Theme.sans(12.5))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            Spacer()
            if hasChanges {
                HStack(spacing: 6) {
                    Circle().fill(Theme.red).frame(width: 6, height: 6)
                    Text("Niezapisane zmiany")
                }
                .font(Theme.mono(11, .medium))
                .foregroundStyle(Theme.red)
                .fixedSize()
            }
            Button("Zapisz") {
                store.save(draft)
                draft = store.current
                message = "Zapisano — \(draft.name) już jest na pulpicie."
            }
            .keyboardShortcut("s")
            .buttonStyle(.primary)
            .disabled(!hasChanges)
        }
    }
}

// MARK: - Podgląd

enum PreviewMode: String, CaseIterable, Identifiable {
    case idle, walking, sleeping, joy
    var id: String { rawValue }
    var title: String {
        switch self {
        case .idle: "Spoczynek"
        case .walking: "Chodzenie"
        case .sleeping: "Spanie"
        case .joy: "Radość"
        }
    }
}

/// Duży, żywy podgląd smoczka z przyciskami stanów.
private struct PreviewPane: View {
    let appearance: DragonAppearance
    @Binding var mode: PreviewMode
    @Binding var showSeasonal: Bool
    let extras: SeasonalExtras

    @State private var emitter = ParticleEmitter()
    @State private var hop: CGFloat = 0
    private let size: CGFloat = 230

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                MonoLabel(text: "Podgląd na żywo")
                if appearance.name.isEmpty {
                    Text(" ").font(Theme.sans(28, .bold))
                } else {
                    Text("\(Text(appearance.name))\(Text(".").foregroundStyle(Theme.red))")
                        .font(Theme.sans(28, .bold))
                        .tracking(-0.8)
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                }
            }
            .padding(.leading, 2)

            ZStack(alignment: .bottom) {
                StageBackground()
                Ellipse()
                    .fill(RadialGradient(colors: [Color.black.opacity(0.7), Color.black.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: size * 0.32))
                    .frame(width: size * 0.7, height: 18)
                    .padding(.bottom, 22)
                preview
                    .padding(.bottom, 26)
            }
            .frame(width: 292, height: 316)

            PillSegments(selection: $mode, options: PreviewMode.allCases, title: { $0.title }, fill: true)
                .frame(width: 292)

            Toggle("Pokaż dodatki sezonowe", isOn: $showSeasonal)
                .toggleStyle(.accentSwitch)
                .frame(width: 292)

            VStack(alignment: .leading, spacing: 8) {
                MonoLabel(text: "Tak wygląda na pulpicie · pixel art")
                PixelDragonPreview(appearance: appearance, extras: extras, height: 96)
                    .frame(maxWidth: .infinity)
            }
            .padding(14)
            .frame(width: 292)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line, lineWidth: 1))
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 20)
        .task(id: mode) { await runJoyEffects() }
    }

    @ViewBuilder private var preview: some View {
        if mode == .walking {
            // Pętla klatek tylko w edytorze i tylko w trybie „Chodzenie”.
            TimelineView(.animation) { context in
                DragonView(appearance: appearance,
                           pose: pose(walkPhase: context.date.timeIntervalSinceReferenceDate * 9),
                           extras: extras, size: size)
            }
        } else {
            DragonView(appearance: appearance, pose: pose(walkPhase: 0), extras: extras, size: size)
                .overlay { ParticlesLayer(emitter: emitter, unit: size / 100) }
                .overlay {
                    if mode == .sleeping {
                        ZzzView(unit: size / 100, origin: DragonGeometry(appearance).head(15, -18), toLeft: false)
                    }
                }
        }
    }

    private func pose(walkPhase: Double) -> DragonPose {
        var p = DragonPose()
        switch mode {
        case .idle: break
        case .walking:
            p.walking = true
            p.walkPhase = walkPhase
        case .sleeping:
            p.mood = .sleeping
            p.sitting = true
        case .joy:
            p.mood = .happy
            p.hop = hop
        }
        return p
    }

    private func runJoyEffects() async {
        emitter.clear()
        hop = 0
        guard mode == .joy else { return }
        while !Task.isCancelled {
            let g = DragonGeometry(appearance)
            emitter.smoke(from: g.face(4, 6), toLeft: false)
            emitter.sparks(around: g.headCenter, count: 5)
            withAnimation(.easeOut(duration: 0.2)) { hop = 14 }
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(.easeIn(duration: 0.18)) { hop = 0 }
            try? await Task.sleep(for: .milliseconds(1400))
        }
    }
}

/// Tło „sceny” podglądu: ciemna karta z czerwoną poświatą i delikatną siatką — jak na stronie.
private struct StageBackground: View {
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        shape
            .fill(Theme.panel)
            .overlay(
                RadialGradient(colors: [Theme.red.opacity(0.28), Theme.red.opacity(0)],
                               center: UnitPoint(x: 0.5, y: 0.38), startRadius: 0, endRadius: 200)
            )
            .overlay(
                Canvas { ctx, canvasSize in
                    let step: CGFloat = 24
                    var grid = Path()
                    var x = step
                    while x < canvasSize.width {
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: canvasSize.height))
                        x += step
                    }
                    var y = step
                    while y < canvasSize.height {
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: canvasSize.width, y: y))
                        y += step
                    }
                    ctx.stroke(grid, with: .color(.white.opacity(0.035)), lineWidth: 1)
                }
            )
            .overlay(alignment: .bottom) {
                // Linia „podłogi”.
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, Theme.line2, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1)
                    .padding(.bottom, 30)
            }
            .clipShape(shape)
            .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}

// MARK: - Panel ustawień wyglądu

private struct AppearanceForm: View {
    @Binding var draft: DragonAppearance
    let store: AppearanceStore
    @Binding var message: String?
    @State private var presetTitle = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 22) {
                    BrandBar()
                    PageTitle(title: "Edytor Iskry",
                              subtitle: "Kolory, kształt i dodatki. Podgląd zmienia się od razu, a po zapisaniu przebiera się też smoczek na pulpicie.")
                }

                presetsSection

                ThemedSection(number: "02", title: "Imię smoczka") {
                    ThemedTextField(title: "Imię", text: $draft.name, placeholder: "np. Iskra")
                        .padding(.vertical, 12)
                }

                ThemedSection(number: "03", title: "Kolory") {
                    Grid(horizontalSpacing: 28, verticalSpacing: 0) {
                        GridRow {
                            colorRow("Ciało", \.bodyColor)
                            colorRow("Brzuszek", \.bellyColor)
                        }
                        GridRow { RowDivider().gridCellColumns(2) }
                        GridRow {
                            colorRow("Skrzydła", \.wingColor)
                            colorRow("Różki", \.hornColor)
                        }
                        GridRow { RowDivider().gridCellColumns(2) }
                        GridRow {
                            colorRow("Oczy", \.eyeColor)
                            colorRow("Płomyk ogona", \.flameColor)
                        }
                    }
                }

                ThemedSection(number: "04", title: "Kształt") {
                    PercentSlider(title: "Rozmiar całości", value: $draft.size, range: DragonAppearance.sizeRange)
                    RowDivider()
                    PercentSlider(title: "Pulchność ciała", value: $draft.plumpness, range: DragonAppearance.plumpnessRange)
                    RowDivider()
                    PercentSlider(title: "Wielkość głowy", value: $draft.headSize, range: DragonAppearance.headSizeRange)
                    RowDivider()
                    PercentSlider(title: "Wielkość oczu", value: $draft.eyeSize, range: DragonAppearance.eyeSizeRange)
                    RowDivider()
                    PercentSlider(title: "Rozmiar skrzydeł", value: $draft.wingSize, range: DragonAppearance.wingSizeRange)
                    RowDivider()
                    PercentSlider(title: "Długość ogona", value: $draft.tailLength, range: DragonAppearance.tailLengthRange)
                }

                ThemedSection(number: "05", title: "Różki") {
                    ThemedRow(title: "Rodzaj") {
                        PillSegments(selection: $draft.hornStyle, options: HornStyle.allCases) { $0.title }
                    }
                    RowDivider()
                    PercentSlider(title: "Długość", value: $draft.hornLength, range: DragonAppearance.hornLengthRange)
                        .disabled(draft.hornStyle == .none)
                }

                ThemedSection(number: "06", title: "Końcówka ogona") {
                    ThemedRow(title: "Końcówka") {
                        PillSegments(selection: $draft.tailTip, options: TailTip.allCases) { $0.title }
                    }
                }

                ThemedSection(number: "07", title: "Detale") {
                    Grid(horizontalSpacing: 28, verticalSpacing: 0) {
                        GridRow {
                            Toggle("Rumieńce", isOn: $draft.blush)
                            Toggle("Piegi", isOn: $draft.freckles)
                        }
                        GridRow { RowDivider().gridCellColumns(2) }
                        GridRow {
                            Toggle("Paski na brzuszku", isOn: $draft.bellyStripes)
                            Toggle("Kiełki", isOn: $draft.fangs)
                        }
                    }
                }

                ThemedSection(number: "08", title: "Dodatki") {
                    accessoryRow("Szalik", isOn: $draft.scarf, color: \.scarfColor)
                    RowDivider()
                    accessoryRow("Czapka z pomponem", isOn: $draft.hat, color: \.hatColor)
                    RowDivider()
                    accessoryRow("Kokardka", isOn: $draft.bow, color: \.bowColor)
                    RowDivider()
                    accessoryRow("Okulary", isOn: $draft.glasses, color: \.glassesColor)
                    RowDivider()
                    accessoryRow("Korona", isOn: $draft.crown, color: \.crownColor)
                }
            }
            .toggleStyle(.accentSwitch)
            .padding(.horizontal, 32)
            .padding(.top, 6)
            .padding(.bottom, 32)
        }
    }

    // MARK: Presety

    private var presetsSection: some View {
        ThemedSection(number: "01", title: "Presety") {
            HStack(spacing: 10) {
                ForEach(DragonAppearance.builtInPresets, id: \.name) { preset in
                    PresetTile(preset: preset, selected: draft == preset) {
                        draft = preset
                    }
                }
            }
            .padding(.vertical, 12)

            ForEach(store.customPresets) { preset in
                RowDivider()
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Theme.iconTile)
                        .frame(width: 36, height: 36)
                        .overlay(alignment: .bottom) {
                            DragonView(appearance: preset.appearance, size: 30, animated: false)
                                .padding(.bottom, 2)
                        }
                    Text(preset.title)
                        .font(Theme.sans(13.5, .medium))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                    Spacer()
                    Button("Wczytaj") { draft = preset.appearance }
                        .buttonStyle(.ghost(compact: true))
                    Button(role: .destructive) {
                        store.deletePreset(id: preset.id)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.ghost(danger: true, compact: true))
                    .help("Usuń preset")
                    .accessibilityLabel("Usuń preset \(preset.title)")
                }
                .padding(.vertical, 9)
            }

            RowDivider()
            HStack(spacing: 10) {
                ThemedTextField(title: "Nazwa presetu", text: $presetTitle, placeholder: draft.name)
                Button("Zapisz jako preset") {
                    store.addPreset(draft, title: presetTitle)
                    message = "Dodano preset „\(presetTitle.isEmpty ? draft.name : presetTitle)”."
                    presetTitle = ""
                }
                .buttonStyle(.ghost)
            }
            .padding(.vertical, 12)

            RowDivider()
            HStack(spacing: 10) {
                Button {
                    exportDraft()
                } label: {
                    Label("Eksportuj do pliku…", systemImage: "square.and.arrow.up")
                }
                Button {
                    importDraft()
                } label: {
                    Label("Importuj z pliku…", systemImage: "square.and.arrow.down")
                }
                Spacer()
                Text(".json")
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.dim)
            }
            .buttonStyle(.ghost)
            .padding(.vertical, 12)
        }
    }

    // MARK: Wiersze

    private func colorBinding(_ keyPath: WritableKeyPath<DragonAppearance, RGBA>) -> Binding<Color> {
        Binding(
            get: { draft[keyPath: keyPath].color },
            set: { draft[keyPath: keyPath] = RGBA($0) }
        )
    }

    private func colorRow(_ title: String, _ keyPath: WritableKeyPath<DragonAppearance, RGBA>) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(Theme.sans(13.5))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(hexString(draft[keyPath: keyPath]))
                .font(Theme.mono(11))
                .foregroundStyle(Theme.dim)
            ColorPicker(title, selection: colorBinding(keyPath), supportsOpacity: false)
                .labelsHidden()
        }
        .frame(minHeight: 30)
        .padding(.vertical, 8)
    }

    private func accessoryRow(_ title: String, isOn: Binding<Bool>,
                              color keyPath: WritableKeyPath<DragonAppearance, RGBA>) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(Theme.sans(13.5))
                .foregroundStyle(Theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture { isOn.wrappedValue.toggle() }
                .accessibilityHidden(true)
            ColorPicker("Kolor: \(title)", selection: colorBinding(keyPath), supportsOpacity: false)
                .labelsHidden()
                .disabled(!isOn.wrappedValue)
                .opacity(isOn.wrappedValue ? 1 : 0.35)
            AccentSwitchButton(title: title, isOn: isOn)
        }
        .frame(minHeight: 30)
        .padding(.vertical, 8)
    }

    /// Kolor jako „#RRGGBB” (drobna etykieta mono przy próbniku).
    private func hexString(_ c: RGBA) -> String {
        func byte(_ x: Double) -> Int { Int((min(max(x, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(c.r), byte(c.g), byte(c.b))
    }

    // MARK: Plik .json

    private func exportDraft() {
        let panel = NSSavePanel()
        panel.title = "Eksportuj smoczka"
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "\(draft.name).json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.export(draft, to: url)
            message = "Wyeksportowano plik \(url.lastPathComponent)."
        } catch {
            message = "Nie udało się zapisać pliku: \(error.localizedDescription)"
        }
    }

    private func importDraft() {
        let panel = NSOpenPanel()
        panel.title = "Importuj smoczka"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let imported = try store.importAppearance(from: url)
            draft = imported
            store.addPreset(imported, title: imported.name)
            message = "Wczytano smoczka „\(imported.name)” i dodano go do presetów."
        } catch {
            message = "To nie jest poprawny plik smoczka (.json)."
        }
    }
}

/// Kafelek wbudowanego presetu: miniaturka smoczka i nazwa; wybrany ma czerwony obrys.
private struct PresetTile: View {
    let preset: DragonAppearance
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    private let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                DragonView(appearance: preset, size: 54, animated: false)
                    .padding(.top, 10)
                Text(preset.name)
                    .font(Theme.sans(12.5, .medium))
                    .foregroundStyle(selected ? Theme.red : Theme.text)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 10)
            .background(shape.fill(selected ? Theme.redSoft : (hovering ? Theme.panel2 : Theme.bg)))
            .overlay(shape.stroke(selected ? Theme.redLine : (hovering ? Theme.line2 : Theme.line), lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help("Wczytaj preset \(preset.name)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
