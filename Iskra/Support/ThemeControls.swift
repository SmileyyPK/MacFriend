import SwiftUI

// Kontrolki w stylu strony smileyy. (kolory i czcionki: `Theme`).

// MARK: - Nagłówki i etykiety

/// Pasek marki: ikonka z płomykiem, „MacFriend.” i drobna etykieta po prawej.
struct BrandBar: View {
    var trailing: String = Theme.versionLabel

    var body: some View {
        HStack(spacing: 10) {
            AppIconTile(size: 26)
            Text("\(Text("MacFriend"))\(Text(".").foregroundStyle(Theme.red))")
                .font(Theme.sans(15, .bold))
                .foregroundStyle(Theme.text)
            Spacer()
            Text(trailing)
                .font(Theme.mono(11))
                .foregroundStyle(Theme.dim)
        }
    }
}

/// Kwadracik z płomykiem — jak ikony aplikacji na stronie.
struct AppIconTile: View {
    var size: CGFloat = 26

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(Theme.iconTile)
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .stroke(Theme.redLine.opacity(0.7), lineWidth: 1)
            )
            .overlay(
                Image(systemName: "flame.fill")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(LinearGradient(colors: [Theme.redHover, Theme.red2],
                                                    startPoint: .top, endPoint: .bottom))
            )
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Duży nagłówek z czerwoną kropką („Ustawienia.”) i opcjonalnym zdaniem pod spodem.
struct PageTitle: View {
    let title: String
    var subtitle: String?
    var size: CGFloat = 34

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(Text(title))\(Text(".").foregroundStyle(Theme.red))")
                .font(Theme.sans(size, .bold))
                .tracking(-size * 0.03)
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(Theme.sans(13.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Etykieta sekcji jak na stronie: krótka czerwona linia, numer w czerwieni, nazwa WIELKIMI literami.
struct SectionLabel: View {
    let number: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle()
                .fill(Theme.red)
                .frame(width: 28, height: 2)
            HStack(spacing: 8) {
                Text(number)
                    .foregroundStyle(Theme.red)
                Text(title.uppercased())
                    .foregroundStyle(Theme.dim)
            }
            .font(Theme.mono(11, .medium))
            .tracking(0.6)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Mała etykieta mono (np. nad podglądem).
struct MonoLabel: View {
    let text: String
    var color: Color = Theme.dim

    var body: some View {
        Text(text.uppercased())
            .font(Theme.mono(10.5, .medium))
            .tracking(0.6)
            .foregroundStyle(color)
    }
}

// MARK: - Karty i wiersze

/// Sekcja okna: etykieta z numerem i karta z wierszami.
struct ThemedSection<Content: View>: View {
    let number: String
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(number: number, title: title)
            ThemedCard { content }
        }
    }
}

/// Karta: tło `panel`, cienki obrys `line`, zaokrąglenie 16.
struct ThemedCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(.horizontal, padding)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

/// Cienka linia między wierszami karty.
struct RowDivider: View {
    var body: some View {
        Rectangle().fill(Theme.line).frame(height: 1)
    }
}

/// Wiersz karty: tytuł po lewej, kontrolka po prawej.
struct ThemedRow<Control: View>: View {
    let title: String
    @ViewBuilder var control: Control
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 14) {
            Text(title)
                .font(Theme.sans(13.5))
                .foregroundStyle(Theme.text)
                .opacity(isEnabled ? 1 : 0.4)
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: 0)
            control
        }
        .frame(minHeight: 30)
        .padding(.vertical, 8)
    }
}

/// Przypis pod wierszami karty (szary, mniejszy).
struct CardNote: View {
    let text: String
    var color: Color = Theme.dim

    var body: some View {
        Text(text)
            .font(Theme.sans(12))
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 10)
    }
}

// MARK: - Przełącznik

/// Przełącznik-pigułka: czerwony, gdy włączony. Cały wiersz jest klikalny.
struct AccentSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        SwitchRow(configuration: configuration)
    }

    private struct SwitchRow: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            Button {
                configuration.isOn.toggle()
            } label: {
                HStack(spacing: 14) {
                    configuration.label
                        .font(Theme.sans(13.5))
                        .foregroundStyle(Theme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    AccentSwitch(isOn: configuration.isOn)
                }
                .frame(minHeight: 30)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(isEnabled ? 1 : 0.4)
            .accessibilityAddTraits(.isToggle)
            .accessibilityValue(configuration.isOn ? tr("włączone", "on") : tr("wyłączone", "off"))
        }
    }
}

extension ToggleStyle where Self == AccentSwitchStyle {
    static var accentSwitch: AccentSwitchStyle { AccentSwitchStyle() }
}

/// Sam przełącznik bez widocznej etykiety (etykieta tylko dla VoiceOver) — np. obok próbnika koloru.
struct AccentSwitchButton: View {
    let title: String
    @Binding var isOn: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            AccentSwitch(isOn: isOn)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? tr("włączone", "on") : tr("wyłączone", "off"))
    }
}

/// Sama pigułka przełącznika (bez etykiety).
struct AccentSwitch: View {
    let isOn: Bool

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? Theme.red : Theme.panel2)
                .overlay(Capsule().stroke(isOn ? Theme.red : Theme.line2, lineWidth: 1))
            Circle()
                .fill(isOn ? Theme.text : Theme.muted)
                .frame(width: 16, height: 16)
                .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1)
                .padding(3)
        }
        .frame(width: 38, height: 22)
        .animation(.snappy(duration: 0.18), value: isOn)
    }
}

// MARK: - Suwak

/// Suwak: czerwona część „wypełniona”, biała gałka. Dla VoiceOver udaje zwykły `Slider`.
struct AccentSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    @Environment(\.isEnabled) private var isEnabled
    @State private var active = false

    private let knob: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            let track = max(geo.size.width - knob, 1)
            let span = range.upperBound - range.lowerBound
            let t = CGFloat(min(max((value - range.lowerBound) / span, 0), 1))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.panel2)
                    .overlay(Capsule().stroke(Theme.line2, lineWidth: 1))
                    .frame(height: 4)
                Capsule()
                    .fill(LinearGradient(colors: [Theme.red2, Theme.red], startPoint: .leading, endPoint: .trailing))
                    .frame(width: knob / 2 + track * t, height: 4)
                Circle()
                    .fill(Theme.text)
                    .frame(width: knob, height: knob)
                    .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                    .background(Circle().fill(Theme.red.opacity(active ? 0.35 : 0)).frame(width: knob + 10, height: knob + 10))
                    .offset(x: track * t)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .onHover { active = $0 && isEnabled }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        guard isEnabled else { return }
                        let p = min(max((drag.location.x - knob / 2) / track, 0), 1)
                        value = range.lowerBound + Double(p) * span
                    }
            )
        }
        .frame(height: 22)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityRepresentation {
            Slider(value: $value, in: range)
        }
    }
}

// MARK: - Segmenty

/// Pigułka z segmentami (jak przełącznik systemu na stronie): wybrany segment biały z czarnym tekstem.
struct PillSegments<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [Value]
    let title: (Value) -> String
    /// `true` — segmenty dzielą całą dostępną szerokość.
    var fill = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { option in
                let selected = option == selection
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(Theme.sans(fill ? 12 : 12.5, .medium))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(selected ? Theme.onAccent : Theme.muted)
                        .padding(.horizontal, fill ? 7 : 11)
                        .frame(maxWidth: fill ? .infinity : nil, minHeight: 26)
                        .background(Capsule().fill(selected ? Theme.text : Color.clear))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(Theme.bg))
        .overlay(Capsule().stroke(Theme.line2, lineWidth: 1))
        .opacity(isEnabled ? 1 : 0.4)
        .animation(.snappy(duration: 0.18), value: selection)
    }
}

// MARK: - Lista rozwijana

/// Rozwijana lista w ciemnym polu (natywne menu, tylko „opakowanie” w stylu strony).
struct MenuField<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [Value]
    let label: (Value) -> String
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { Text(label($0)).tag($0) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Text(label(selection))
                .font(Theme.mono(12))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.visible)
        .tint(Theme.text)
        .fixedSize()
        .padding(.leading, 12)
        .padding(.trailing, 8)
        .frame(height: 28)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.panel2))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Theme.line2, lineWidth: 1))
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityLabel(title)
    }
}

// MARK: - Licznik

/// Licznik „− 5 min +” (przytrzymanie przycisku powtarza krok).
struct ValueStepper: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var unit: String = ""
    /// Krok jednego kliknięcia (np. 5 minut).
    var step: Int = 1

    var body: some View {
        HStack(spacing: 0) {
            stepButton("minus", delta: -step)
            Text(unit.isEmpty ? "\(value)" : "\(value) \(unit)")
                .font(Theme.mono(12, .medium))
                .foregroundStyle(Theme.text)
                .monospacedDigit()
                .frame(minWidth: 54)
            stepButton("plus", delta: step)
        }
        .frame(height: 28)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.panel2))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Theme.line2, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(unit.isEmpty ? "\(value)" : "\(value) \(unit)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(step)
            case .decrement: change(-step)
            @unknown default: break
            }
        }
    }

    private func stepButton(_ symbol: String, delta: Int) -> some View {
        Button {
            change(delta)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(canStep(delta) ? Theme.red : Theme.dim)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(!canStep(delta))
    }

    private func canStep(_ delta: Int) -> Bool { range.contains(value + delta) }

    private func change(_ delta: Int) {
        if canStep(delta) { value += delta }
    }
}

// MARK: - Pole tekstowe

/// Pole tekstowe: tło `panel2`, obrys `line2`, przy pisaniu obrys czerwony.
struct ThemedTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(title, text: $text, prompt: Text(placeholder))
            .textFieldStyle(.plain)
            .labelsHidden()
            .font(Theme.sans(13.5))
            .foregroundStyle(Theme.text)
            .focused($focused)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel2))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(focused ? Theme.red : Theme.line2, lineWidth: 1)
            )
            .animation(.easeOut(duration: 0.15), value: focused)
    }
}

// MARK: - Przyciski

/// Przycisk główny: czerwona pigułka z czarnym tekstem.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PrimaryButton(configuration: configuration)
    }

    private struct PrimaryButton: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled
        @State private var hovering = false

        var body: some View {
            configuration.label
                .font(Theme.sans(13, .bold))
                .foregroundStyle(isEnabled ? Theme.onAccent : Theme.dim)
                .padding(.horizontal, 18)
                .frame(height: 34)
                .background(Capsule().fill(fill))
                .overlay(Capsule().stroke(isEnabled ? Color.clear : Theme.line2, lineWidth: 1))
                .shadow(color: Theme.red.opacity(isEnabled && hovering ? 0.35 : 0), radius: 10, y: 2)
                .contentShape(Capsule())
                .onHover { hovering = $0 }
                .animation(.easeOut(duration: 0.12), value: hovering)
        }

        private var fill: Color {
            guard isEnabled else { return Theme.panel2 }
            if configuration.isPressed { return Theme.red2 }
            return hovering ? Theme.redHover : Theme.red
        }
    }
}

/// Przycisk drugorzędny („ghost”): przezroczysty, z obrysem; `danger` — różowy tekst (usuń).
struct GhostButtonStyle: ButtonStyle {
    var danger = false
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        GhostButton(configuration: configuration, danger: danger, compact: compact)
    }

    private struct GhostButton: View {
        let configuration: ButtonStyleConfiguration
        let danger: Bool
        let compact: Bool
        @Environment(\.isEnabled) private var isEnabled
        @State private var hovering = false

        var body: some View {
            configuration.label
                .font(Theme.sans(compact ? 12 : 13, .medium))
                .foregroundStyle(danger ? Theme.errorText : Theme.text)
                .padding(.horizontal, compact ? 10 : 15)
                .frame(minWidth: compact ? 28 : nil, minHeight: compact ? 28 : 34)
                .background(Capsule().fill(background))
                .overlay(Capsule().stroke(border, lineWidth: 1))
                .contentShape(Capsule())
                .opacity(isEnabled ? 1 : 0.4)
                .onHover { hovering = $0 && isEnabled }
                .animation(.easeOut(duration: 0.12), value: hovering)
        }

        private var background: Color {
            if configuration.isPressed { return danger ? Theme.redSoft : Theme.panel2 }
            if hovering && danger { return Theme.redSoft }
            return .clear
        }

        private var border: Color {
            if danger { return hovering ? Theme.redLine : Theme.line2 }
            return hovering ? Theme.text : Theme.line2
        }
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == GhostButtonStyle {
    static var ghost: GhostButtonStyle { GhostButtonStyle() }
    static func ghost(danger: Bool = false, compact: Bool = false) -> GhostButtonStyle {
        GhostButtonStyle(danger: danger, compact: compact)
    }
}

// MARK: - Stopka okna

/// Pasek na dole okna: tło `bg2`, linia u góry.
struct FooterBar<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 10) { content }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Theme.bg2)
            .overlay(alignment: .top) { RowDivider() }
    }
}
