import SwiftUI

/// Okno ustawień (scena `Settings`).
struct SettingsView: View {
    let model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launchAtLogin = false
    @State private var loginError: String?

    var body: some View {
        @Bindable var s = model.settings
        Form {
            Section("Ruch") {
                PercentSlider(title: "Szybkość chodzenia", value: $s.walkSpeed, range: 0.5...2)
                PercentSlider(title: "Jak często się przemieszcza", value: $s.activity, range: 0.3...2)
                PercentSlider(title: "Rozmiar smoczka", value: $s.petScale, range: 0.5...2)
            }

            Section("Sen i noc") {
                Stepper("Zasypia po \(s.sleepAfterMinutes) min bezczynności",
                        value: $s.sleepAfterMinutes, in: 1...120)
                Picker("Tryb nocny od", selection: $s.nightStartHour) {
                    ForEach(0..<24, id: \.self) { Text(hourLabel($0)).tag($0) }
                }
                Picker("Tryb nocny do", selection: $s.nightEndHour) {
                    ForEach(0..<24, id: \.self) { Text(hourLabel($0)).tag($0) }
                }
                Text("Wieczorem smoczek częściej ziewa i siada, a raz na wieczór zapyta, czy nie pora spać.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Zachowanie") {
                Toggle("Siadanie na oknach", isOn: $s.windowSitting)
                Toggle("Gonienie kursora", isOn: $s.cursorChasing)
                    .disabled(reduceMotion)
                if reduceMotion {
                    Text("Włączone jest systemowe „Ogranicz ruch” — smoczek ma mniej animacji i nie goni kursora.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Dymki") {
                Toggle("Pokazuj dymki z tekstem", isOn: $s.bubblesEnabled)
                Picker("Częstotliwość", selection: $s.bubbleFrequency) {
                    ForEach(BubbleFrequency.allCases) { Text($0.title).tag($0) }
                }
                .disabled(!s.bubblesEnabled)
                Toggle("Opowiadaj ciekawostki o świecie 💡", isOn: $s.funFactsEnabled)
                    .disabled(!s.bubblesEnabled)
                Text("Ciekawostki zapisane są w aplikacji, więc działają bez internetu. Kolejną możesz też wywołać z menu.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Pory roku") {
                Picker("Pora roku", selection: $s.seasonMode) {
                    ForEach(SeasonMode.allCases) { Text($0.title).tag($0) }
                }
                Toggle("Zima: szalik, czapka i płatki śniegu", isOn: $s.seasonalWinter)
                Toggle("Wiosna: kwiatek przy różku", isOn: $s.seasonalSpring)
                Toggle("Lato: okularki przeciwsłoneczne", isOn: $s.seasonalSummer)
                Toggle("Jesień: listek na głowie", isOn: $s.seasonalAutumn)
            }

            Section("System") {
                Toggle("Uruchamiaj przy logowaniu", isOn: Binding(
                    get: { launchAtLogin },
                    set: { setLaunchAtLogin($0) }
                ))
                if let loginError {
                    Text(loginError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Button("Przywróć ustawienia domyślne") {
                    model.settings.resetToDefaults()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 700)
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
        LabeledContent(title) {
            HStack {
                Slider(value: $value, in: range)
                    .frame(minWidth: 140)
                Text("\(Int((value * 100).rounded()))%")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 46, alignment: .trailing)
            }
        }
    }
}
