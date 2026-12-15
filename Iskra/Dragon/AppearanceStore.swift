import SwiftUI

/// Zapisany przez użytkownika preset (cały smoczek + nazwa presetu).
struct SavedPreset: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var appearance: DragonAppearance
}

/// Przechowuje aktualny wygląd smoczka i własne presety użytkownika.
@MainActor @Observable
final class AppearanceStore {
    private static let appearanceFile = "appearance.json"
    private static let presetsFile = "presets.json"

    /// Wygląd widoczny na pulpicie.
    private(set) var current: DragonAppearance
    /// Własne presety użytkownika.
    private(set) var customPresets: [SavedPreset]

    init() {
        current = Persistence.load(DragonAppearance.self, from: Self.appearanceFile)?.sanitized().withEnglishName() ?? .spark
        customPresets = Persistence.load([SavedPreset].self, from: Self.presetsFile) ?? []
    }

    /// Zapisuje wygląd — smoczek na pulpicie zmienia się od razu.
    func save(_ appearance: DragonAppearance) {
        current = appearance.sanitized()
        Persistence.save(current, to: Self.appearanceFile)
    }

    func addPreset(_ appearance: DragonAppearance, title: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        customPresets.append(SavedPreset(title: clean.isEmpty ? appearance.name : String(clean.prefix(30)),
                                         appearance: appearance.sanitized()))
        Persistence.save(customPresets, to: Self.presetsFile)
    }

    func deletePreset(id: UUID) {
        customPresets.removeAll { $0.id == id }
        Persistence.save(customPresets, to: Self.presetsFile)
    }

    /// Eksport jednego smoczka do pliku `.json` (do wymiany z innymi).
    func export(_ appearance: DragonAppearance, to url: URL) throws {
        let data = try Persistence.encoder.encode(appearance.sanitized())
        try data.write(to: url, options: .atomic)
    }

    /// Import smoczka z pliku `.json`. Wartości są przycinane do bezpiecznych zakresów.
    func importAppearance(from url: URL) throws -> DragonAppearance {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(DragonAppearance.self, from: data).sanitized()
    }
}
