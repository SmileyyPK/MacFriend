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
            Divider()
            VStack(spacing: 0) {
                AppearanceForm(draft: $draft, store: store, message: $message)
                Divider()
                bottomBar
            }
        }
        .frame(minWidth: 900, minHeight: 640)
        .onAppear {
            if !loaded {
                draft = store.current
                loaded = true
            }
            NSApp.activate()
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 10) {
            Button {
                draft = .random(keepingName: draft.name)
            } label: {
                Label("Losuj", systemImage: "dice")
            }
            Button("Przywróć Iskrę") { draft = .iskra }
            if let message {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if hasChanges {
                Text("Niezapisane zmiany")
                    .font(.callout)
                    .foregroundStyle(.orange)
            }
            Button("Zapisz") {
                store.save(draft)
                draft = store.current
                message = "Zapisano — \(draft.name) już jest na pulpicie."
            }
            .keyboardShortcut("s")
            .buttonStyle(.borderedProminent)
            .disabled(!hasChanges)
        }
        .padding(12)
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
        VStack(spacing: 16) {
            Text(appearance.name)
                .font(.title2.bold())
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(LinearGradient(colors: [Color(red: 0.85, green: 0.92, blue: 1),
                                                  Color(red: 0.98, green: 0.95, blue: 0.9)],
                                         startPoint: .top, endPoint: .bottom))
                Capsule()
                    .fill(Color.black.opacity(0.08))
                    .frame(width: size * 0.6, height: 14)
                    .padding(.bottom, 24)
                preview
                    .padding(.bottom, 26)
            }
            .frame(width: 300, height: 330)

            Picker("Podgląd", selection: $mode) {
                ForEach(PreviewMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Toggle("Pokaż dodatki sezonowe", isOn: $showSeasonal)

            VStack(spacing: 4) {
                Text("Tak wygląda na pulpicie (pixel art):")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                PixelDragonPreview(appearance: appearance, extras: extras, height: 110)
            }
            Spacer()
        }
        .padding(20)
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

// MARK: - Panel ustawień wyglądu

private struct AppearanceForm: View {
    @Binding var draft: DragonAppearance
    let store: AppearanceStore
    @Binding var message: String?
    @State private var presetTitle = ""

    var body: some View {
        Form {
            presetsSection

            Section("Imię smoczka") {
                TextField("Imię", text: $draft.name, prompt: Text("np. Iskra"))
            }

            Section("Kolory") {
                colorRow("Ciało", \.bodyColor)
                colorRow("Brzuszek", \.bellyColor)
                colorRow("Skrzydła", \.wingColor)
                colorRow("Różki", \.hornColor)
                colorRow("Oczy", \.eyeColor)
                colorRow("Płomyk ogona", \.flameColor)
            }

            Section("Kształt") {
                PercentSlider(title: "Rozmiar całości", value: $draft.size, range: DragonAppearance.sizeRange)
                PercentSlider(title: "Pulchność ciała", value: $draft.plumpness, range: DragonAppearance.plumpnessRange)
                PercentSlider(title: "Wielkość głowy", value: $draft.headSize, range: DragonAppearance.headSizeRange)
                PercentSlider(title: "Wielkość oczu", value: $draft.eyeSize, range: DragonAppearance.eyeSizeRange)
                PercentSlider(title: "Rozmiar skrzydeł", value: $draft.wingSize, range: DragonAppearance.wingSizeRange)
                PercentSlider(title: "Długość ogona", value: $draft.tailLength, range: DragonAppearance.tailLengthRange)
            }

            Section("Różki") {
                Picker("Rodzaj", selection: $draft.hornStyle) {
                    ForEach(HornStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                PercentSlider(title: "Długość", value: $draft.hornLength, range: DragonAppearance.hornLengthRange)
                    .disabled(draft.hornStyle == .none)
            }

            Section("Końcówka ogona") {
                Picker("Końcówka", selection: $draft.tailTip) {
                    ForEach(TailTip.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            Section("Detale") {
                Toggle("Rumieńce", isOn: $draft.blush)
                Toggle("Piegi", isOn: $draft.freckles)
                Toggle("Paski na brzuszku", isOn: $draft.bellyStripes)
                Toggle("Kiełki", isOn: $draft.fangs)
            }

            Section("Dodatki") {
                accessoryRow("Szalik", isOn: $draft.scarf, color: \.scarfColor)
                accessoryRow("Czapka z pomponem", isOn: $draft.hat, color: \.hatColor)
                accessoryRow("Kokardka", isOn: $draft.bow, color: \.bowColor)
                accessoryRow("Okulary", isOn: $draft.glasses, color: \.glassesColor)
                accessoryRow("Korona", isOn: $draft.crown, color: \.crownColor)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Presety

    private var presetsSection: some View {
        Section("Presety") {
            HStack(spacing: 12) {
                ForEach(DragonAppearance.builtInPresets, id: \.name) { preset in
                    Button {
                        draft = preset
                    } label: {
                        VStack(spacing: 2) {
                            DragonView(appearance: preset, size: 58, animated: false)
                            Text(preset.name).font(.caption)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .help("Wczytaj preset \(preset.name)")
                }
            }

            ForEach(store.customPresets) { preset in
                HStack {
                    DragonView(appearance: preset.appearance, size: 34, animated: false)
                    Text(preset.title)
                    Spacer()
                    Button("Wczytaj") { draft = preset.appearance }
                    Button(role: .destructive) {
                        store.deletePreset(id: preset.id)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .help("Usuń preset")
                }
            }

            HStack {
                TextField("Nazwa presetu", text: $presetTitle, prompt: Text(draft.name))
                Button("Zapisz jako preset") {
                    store.addPreset(draft, title: presetTitle)
                    message = "Dodano preset „\(presetTitle.isEmpty ? draft.name : presetTitle)”."
                    presetTitle = ""
                }
            }

            HStack {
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
            }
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
        ColorPicker(title, selection: colorBinding(keyPath), supportsOpacity: false)
    }

    private func accessoryRow(_ title: String, isOn: Binding<Bool>,
                              color keyPath: WritableKeyPath<DragonAppearance, RGBA>) -> some View {
        HStack {
            Toggle(title, isOn: isOn)
            Spacer()
            ColorPicker("Kolor: \(title)", selection: colorBinding(keyPath), supportsOpacity: false)
                .labelsHidden()
                .disabled(!isOn.wrappedValue)
        }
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
