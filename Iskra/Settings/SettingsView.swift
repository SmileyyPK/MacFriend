import SwiftUI

/// Okno ustawień (scena `Settings`) — ciemne, w stylu strony smileyy.
struct SettingsView: View {
    let model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launchAtLogin = false
    @State private var loginError: String?

    var body: some View {
        @Bindable var s = model.settings
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    VStack(alignment: .leading, spacing: 22) {
                        BrandBar()
                        PageTitle(title: "Ustawienia",
                                  subtitle: "Jak smoczek się rusza, kiedy śpi i co mówi w dymkach.")
                    }

                    ThemedSection(number: "01", title: "Ruch") {
                        PercentSlider(title: "Szybkość chodzenia", value: $s.walkSpeed, range: 0.5...2)
                        RowDivider()
                        PercentSlider(title: "Jak często się przemieszcza", value: $s.activity, range: 0.3...2)
                        RowDivider()
                        PercentSlider(title: "Rozmiar smoczka", value: $s.petScale, range: 0.5...2)
                    }

                    ThemedSection(number: "02", title: "Sen i noc") {
                        ThemedRow(title: "Zasypia po bezczynności") {
                            ValueStepper(title: "Zasypia po minutach bezczynności",
                                         value: $s.sleepAfterMinutes, range: 1...120, unit: "min")
                        }
                        RowDivider()
                        ThemedRow(title: "Tryb nocny") {
                            HStack(spacing: 8) {
                                Text("od").font(Theme.mono(11)).foregroundStyle(Theme.dim)
                                MenuField(title: "Tryb nocny od", selection: $s.nightStartHour,
                                          options: Array(0..<24), label: hourLabel)
                                Text("do").font(Theme.mono(11)).foregroundStyle(Theme.dim)
                                MenuField(title: "Tryb nocny do", selection: $s.nightEndHour,
                                          options: Array(0..<24), label: hourLabel)
                            }
                        }
                        RowDivider()
                        CardNote(text: "Wieczorem smoczek częściej ziewa i siada, a raz na wieczór zapyta, czy nie pora spać.")
                    }

                    ThemedSection(number: "03", title: "Zachowanie") {
                        Toggle("Siadanie na oknach", isOn: $s.windowSitting)
                        RowDivider()
                        Toggle("Gonienie kursora", isOn: $s.cursorChasing)
                            .disabled(reduceMotion)
                        if reduceMotion {
                            RowDivider()
                            CardNote(text: "Włączone jest systemowe „Ogranicz ruch” — smoczek ma mniej animacji i nie goni kursora.")
                        }
                    }

                    ThemedSection(number: "04", title: "Dymki") {
                        Toggle("Pokazuj dymki z tekstem", isOn: $s.bubblesEnabled)
                        RowDivider()
                        ThemedRow(title: "Częstotliwość") {
                            PillSegments(selection: $s.bubbleFrequency,
                                         options: BubbleFrequency.allCases) { $0.title }
                        }
                        .disabled(!s.bubblesEnabled)
                        RowDivider()
                        Toggle("Opowiadaj ciekawostki o świecie 💡", isOn: $s.funFactsEnabled)
                            .disabled(!s.bubblesEnabled)
                        RowDivider()
                        CardNote(text: "Ciekawostki zapisane są w aplikacji, więc działają bez internetu. Kolejną możesz też wywołać z menu.")
                    }

                    ThemedSection(number: "05", title: "Pory roku") {
                        ThemedRow(title: "Pora roku") {
                            MenuField(title: "Pora roku", selection: $s.seasonMode,
                                      options: SeasonMode.allCases) { $0.title }
                        }
                        RowDivider()
                        Toggle("Zima: szalik, czapka i płatki śniegu", isOn: $s.seasonalWinter)
                        RowDivider()
                        Toggle("Wiosna: kwiatek przy różku", isOn: $s.seasonalSpring)
                        RowDivider()
                        Toggle("Lato: okularki przeciwsłoneczne", isOn: $s.seasonalSummer)
                        RowDivider()
                        Toggle("Jesień: listek na głowie", isOn: $s.seasonalAutumn)
                    }

                    ThemedSection(number: "06", title: "System") {
                        Toggle("Uruchamiaj przy logowaniu", isOn: Binding(
                            get: { launchAtLogin },
                            set: { setLaunchAtLogin($0) }
                        ))
                        if let loginError {
                            CardNote(text: loginError, color: Theme.errorText)
                        }
                        RowDivider()
                        HStack {
                            Button {
                                model.settings.resetToDefaults()
                            } label: {
                                Label("Przywróć ustawienia domyślne", systemImage: "arrow.counterclockwise")
                            }
                            .buttonStyle(.ghost)
                            Spacer()
                        }
                        .padding(.vertical, 12)
                    }
                }
                .toggleStyle(.accentSwitch)
                .padding(.horizontal, 28)
                .padding(.top, 6)
                .padding(.bottom, 32)
            }

            FooterBar {
                Circle().fill(Theme.red).frame(width: 6, height: 6)
                Text("Zmiany zapisują się od razu")
                Spacer()
                Text("⌘, ustawienia · ⌘Q zakończ")
            }
            .font(Theme.mono(11))
            .foregroundStyle(Theme.dim)
        }
        .frame(width: 520, height: 720)
        .themedWindow()
        .onAppear {
            launchAtLogin = model.settings.launchAtLoginEnabled
            NSApp.activate()
        }
    }

    private func hourLabel(_ hour: Int) -> String {
        String(format: "%02d:00", hour)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try model.settings.setLaunchAtLogin(enabled)
            loginError = nil
        } catch {
            loginError = "Nie udało się zmienić autostartu: \(error.localizedDescription)"
        }
        launchAtLogin = model.settings.launchAtLoginEnabled
    }
}

/// Suwak z etykietą i wartością w procentach.
struct PercentSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        ThemedRow(title: title) {
            HStack(spacing: 10) {
                // Stała szerokość — suwaki w karcie stoją równo jeden pod drugim.
                AccentSlider(value: $value, range: range)
                    .frame(width: 160)
                    .accessibilityLabel(title)
                Text("\(Int((value * 100).rounded()))%")
                    .font(Theme.mono(12))
                    .monospacedDigit()
                    .foregroundStyle(Theme.muted)
                    .frame(width: 40, alignment: .trailing)
            }
        }
    }
}
