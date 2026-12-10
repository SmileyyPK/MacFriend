import SwiftUI

/// Okno ustawień (scena `Settings`) — ciemne, w stylu strony smileyy.
struct SettingsView: View {
    let model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launchAtLogin = false
    @State private var loginError: String?
    @State private var customCount = 0

    var body: some View {
        @Bindable var s = model.settings
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    VStack(alignment: .leading, spacing: 22) {
                        BrandBar()
                        PageTitle(title: tr("Ustawienia", "Settings"),
                                  subtitle: tr("Jak smoczek się rusza, kiedy śpi, o czym przypomina i co mówi w dymkach.",
                                               "How the dragon moves, when it sleeps, what it reminds you of and what it says."))
                    }

                    ThemedSection(number: "01", title: tr("Ruch", "Movement")) {
                        PercentSlider(title: tr("Szybkość chodzenia", "Walking speed"), value: $s.walkSpeed, range: 0.5...2)
                        RowDivider()
                        PercentSlider(title: tr("Jak często się przemieszcza", "How often it moves"), value: $s.activity, range: 0.3...2)
                        RowDivider()
                        PercentSlider(title: tr("Rozmiar smoczka", "Dragon size"), value: $s.petScale, range: 0.5...2)
                    }

                    ThemedSection(number: "02", title: tr("Sen i noc", "Sleep and night")) {
                        ThemedRow(title: tr("Zasypia po bezczynności", "Falls asleep when idle")) {
                            ValueStepper(title: tr("Zasypia po minutach bezczynności", "Falls asleep after idle minutes"),
                                         value: $s.sleepAfterMinutes, range: 1...120, unit: "min")
                        }
                        RowDivider()
                        ThemedRow(title: tr("Tryb nocny", "Night mode")) {
                            HStack(spacing: 8) {
                                Text(tr("od", "from")).font(Theme.mono(11)).foregroundStyle(Theme.dim)
                                MenuField(title: tr("Tryb nocny od", "Night mode from"), selection: $s.nightStartHour,
                                          options: Array(0..<24), label: hourLabel)
                                Text(tr("do", "to")).font(Theme.mono(11)).foregroundStyle(Theme.dim)
                                MenuField(title: tr("Tryb nocny do", "Night mode to"), selection: $s.nightEndHour,
                                          options: Array(0..<24), label: hourLabel)
                            }
                        }
                        RowDivider()
                        Toggle(tr("Piżamka od północy do rana 🌙", "Pyjamas from midnight until morning 🌙"), isOn: $s.pajamas)
                        RowDivider()
                        CardNote(text: tr("Wieczorem smoczek częściej ziewa i siada, a raz na wieczór zapyta, czy nie pora spać.",
                                          "In the evening the dragon yawns and sits more often, and once an evening asks if it's bedtime."))
                    }

                    ThemedSection(number: "03", title: tr("Zachowanie", "Behaviour")) {
                        Toggle(tr("Siadanie na oknach", "Sitting on windows"), isOn: $s.windowSitting)
                        RowDivider()
                        Toggle(tr("Gonienie kursora", "Chasing the cursor"), isOn: $s.cursorChasing)
                            .disabled(reduceMotion)
                        if reduceMotion {
                            RowDivider()
                            CardNote(text: tr("Włączone jest systemowe „Ogranicz ruch” — smoczek ma mniej animacji i nie goni kursora.",
                                              "System “Reduce motion” is on, so the dragon has fewer animations and doesn't chase the cursor."))
                        }
                    }

                    ThemedSection(number: "04", title: tr("Przypomnienia", "Reminders")) {
                        Toggle(tr("Picie wody 💧", "Drinking water 💧"), isOn: $s.waterReminder)
                        ThemedRow(title: tr("Co ile", "Every")) {
                            ValueStepper(title: tr("Przypomnienie o wodzie co ile minut", "Water reminder every minutes"),
                                         value: $s.waterEveryMinutes, range: 15...240, unit: "min", step: 5)
                        }
                        .disabled(!s.waterReminder)
                        RowDivider()
                        Toggle(tr("Przerwa od ekranu 👀", "Screen break 👀"), isOn: $s.breakReminder)
                        ThemedRow(title: tr("Co ile", "Every")) {
                            ValueStepper(title: tr("Przerwa od ekranu co ile minut", "Screen break every minutes"),
                                         value: $s.breakEveryMinutes, range: 15...240, unit: "min", step: 5)
                        }
                        .disabled(!s.breakReminder)
                        RowDivider()
                        CardNote(text: tr("Liczy się tylko czas, gdy pracujesz. Smoczek podchodzi do kursora i mówi w dymku, bez systemowych powiadomień. Po 5 minutach z dala od komputera licznik przerwy zaczyna od nowa.",
                                          "Only time you spend working counts. The dragon walks up to the cursor and tells you in a bubble, with no system notifications. After 5 minutes away from the computer the break timer starts over."))
                    }

                    ThemedSection(number: "05", title: tr("Wydarzenia", "Events")) {
                        Toggle(tr("Zmęczony przy słabej baterii 🔋", "Tired when the battery is low 🔋"), isOn: $s.batteryReaction)
                        RowDivider()
                        Toggle(tr("Moje urodziny 🎂", "My birthday 🎂"), isOn: Binding(
                            get: { s.birthdayMonth != 0 },
                            set: { on in
                                if on {
                                    let today = Calendar.current.dateComponents([.month, .day], from: .now)
                                    s.birthdayDay = today.day ?? 1
                                    s.birthdayMonth = today.month ?? 1
                                } else {
                                    s.birthdayMonth = 0
                                }
                            }
                        ))
                        if s.birthdayMonth != 0 {
                            ThemedRow(title: tr("Data", "Date")) {
                                HStack(spacing: 8) {
                                    MenuField(title: tr("Dzień urodzin", "Birthday day"), selection: $s.birthdayDay,
                                              options: Array(1...daysIn(month: s.birthdayMonth))) { "\($0)" }
                                    MenuField(title: tr("Miesiąc urodzin", "Birthday month"), selection: Binding(
                                        get: { s.birthdayMonth },
                                        set: { month in
                                            s.birthdayMonth = month
                                            s.birthdayDay = min(s.birthdayDay, daysIn(month: month))
                                        }
                                    ), options: Array(1...12), label: monthName)
                                }
                            }
                        }
                        RowDivider()
                        CardNote(text: tr("Przy słabej baterii smoczek ziewa i zwalnia. W urodziny zakłada czapeczkę i sypie konfetti. Data zostaje tylko na tym Macu.",
                                          "With a low battery the dragon yawns and slows down. On your birthday it wears a party hat and throws confetti. The date stays on this Mac."))
                    }

                    ThemedSection(number: "06", title: tr("Dymki", "Bubbles")) {
                        Toggle(tr("Pokazuj dymki z tekstem", "Show speech bubbles"), isOn: $s.bubblesEnabled)
                        RowDivider()
                        ThemedRow(title: tr("Częstotliwość", "Frequency")) {
                            PillSegments(selection: $s.bubbleFrequency,
                                         options: BubbleFrequency.allCases) { $0.title }
                        }
                        .disabled(!s.bubblesEnabled)
                        RowDivider()
                        Toggle(tr("Opowiadaj ciekawostki o świecie 💡", "Tell fun facts about the world 💡"), isOn: $s.funFactsEnabled)
                            .disabled(!s.bubblesEnabled)
                        RowDivider()
                        ThemedRow(title: tr("Moje ciekawostki", "My fun facts")) {
                            HStack(spacing: 10) {
                                Text(customFactsLabel)
                                    .font(Theme.mono(11))
                                    .foregroundStyle(Theme.dim)
                                Button(tr("Otwórz plik", "Open file")) { FunFacts.openCustomFile() }
                                    .buttonStyle(.ghost)
                            }
                        }
                        RowDivider()
                        Toggle(tr("Tylko moje ciekawostki", "Only my fun facts"), isOn: $s.onlyCustomFacts)
                            .disabled(!s.bubblesEnabled || customCount == 0)
                        RowDivider()
                        CardNote(text: tr("Ciekawostki zapisane są w aplikacji, więc działają bez internetu. Własne dopisz w pliku fun-facts.txt, po jednej w linii; smoczek wczyta je po zapisaniu pliku.",
                                          "Fun facts are built into the app, so they work offline. Add your own to fun-facts.txt, one per line; the dragon picks them up once you save the file."))
                    }

                    ThemedSection(number: "07", title: tr("Pory roku", "Seasons")) {
                        ThemedRow(title: tr("Pora roku", "Season")) {
                            MenuField(title: tr("Pora roku", "Season"), selection: $s.seasonMode,
                                      options: SeasonMode.allCases) { $0.title }
                        }
                        RowDivider()
                        Toggle(tr("Zima: szalik, czapka i płatki śniegu", "Winter: scarf, hat and snowflakes"), isOn: $s.seasonalWinter)
                        RowDivider()
                        Toggle(tr("Wiosna: kwiatek przy różku", "Spring: a flower by the horn"), isOn: $s.seasonalSpring)
                        RowDivider()
                        Toggle(tr("Lato: okularki przeciwsłoneczne", "Summer: sunglasses"), isOn: $s.seasonalSummer)
                        RowDivider()
                        Toggle(tr("Jesień: listek na głowie", "Autumn: a leaf on the head"), isOn: $s.seasonalAutumn)
                    }

                    ThemedSection(number: "08", title: tr("Język i system", "Language and system")) {
                        ThemedRow(title: tr("Język", "Language")) {
                            MenuField(title: tr("Język", "Language"), selection: $s.language,
                                      options: AppLanguage.allCases) { $0.title }
                        }
                        RowDivider()
                        Toggle(tr("Uruchamiaj przy logowaniu", "Open at login"), isOn: Binding(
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
                                Label(tr("Przywróć ustawienia domyślne", "Restore defaults"), systemImage: "arrow.counterclockwise")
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
                Text(tr("Zmiany zapisują się od razu", "Changes are saved right away"))
                Spacer()
                Text(tr("⌘, ustawienia · ⌘Q zakończ", "⌘, settings · ⌘Q quit"))
            }
            .font(Theme.mono(11))
            .foregroundStyle(Theme.dim)
        }
        .frame(width: 520, height: 720)
        .themedWindow()
        // Zmiana języka przebudowuje całe okno (także kontrolki z własnymi tekstami).
        .id(s.language)
        .onAppear {
            launchAtLogin = model.settings.launchAtLoginEnabled
            customCount = FunFacts.customCount()
            NSApp.activate()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            customCount = FunFacts.customCount()
        }
    }

    private var customFactsLabel: String {
        switch Lang.current {
        case .en: customCount == 1 ? "1 fact" : "\(customCount) facts"
        case .pl: "\(customCount) " + polishPlural(customCount, "ciekawostka", "ciekawostki", "ciekawostek")
        }
    }

    private func polishPlural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        if n == 1 { return one }
        let tens = n % 100, ones = n % 10
        return (2...4).contains(ones) && !(12...14).contains(tens) ? few : many
    }

    private func daysIn(month: Int) -> Int {
        [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][max(0, min(11, month - 1))]
    }

    private func monthName(_ month: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: Lang.current == .en ? "en" : "pl")
        return calendar.standaloneMonthSymbols[max(0, min(11, month - 1))]
    }

    private func hourLabel(_ hour: Int) -> String {
        String(format: "%02d:00", hour)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try model.settings.setLaunchAtLogin(enabled)
            loginError = nil
        } catch {
            loginError = tr("Nie udało się zmienić autostartu: ", "Couldn't change the login item: ") + error.localizedDescription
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
