import Foundation

/// Zapis i odczyt plików JSON w `~/Library/Application Support/MacFriend/`.
enum Persistence {
    /// Katalog danych aplikacji (tworzony przy pierwszym użyciu).
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent("MacFriend", isDirectory: true)
        moveLegacyFolder(from: base.appendingPathComponent(legacyFolder, isDirectory: true), to: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Dawna nazwa folderu danych (do wersji 1.7: imię smoczka „Iskra”).
    static let legacyFolder = "Iskra"

    /// Przenosi stary folder danych, jeśli nowego jeszcze nie ma. Zwraca `true`, gdy coś przeniesiono.
    @discardableResult
    static func moveLegacyFolder(from old: URL, to new: URL, fileManager: FileManager = .default) -> Bool {
        var isDir: ObjCBool = false
        guard !fileManager.fileExists(atPath: new.path),
              fileManager.fileExists(atPath: old.path, isDirectory: &isDir), isDir.boolValue else { return false }
        return (try? fileManager.moveItem(at: old, to: new)) != nil
    }

    static func url(_ name: String) -> URL {
        directory.appendingPathComponent(name)
    }

    /// Koder z czytelnym formatowaniem — pliki można podejrzeć i wymieniać.
    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    static func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        guard let data = try? Data(contentsOf: url(name)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    static func save<T: Encodable>(_ value: T, to name: String) {
        do {
            let data = try encoder.encode(value)
            try data.write(to: url(name), options: .atomic)
        } catch {
            NSLog("MacFriend: nie udało się zapisać \(name): \(error.localizedDescription)")
        }
    }
}
