import AppKit
import CryptoKit
import Foundation

/// Wydanie z GitHuba, nowsze niż uruchomiona aplikacja.
struct AppRelease: Equatable {
    let version: String       // np. "1.2.0"
    let pageURL: URL          // strona wydania
    let downloadURL: URL      // plik dla tego Maca albo strona wydania, gdy go brak
    var sha256: String = ""   // skrót pliku podany przez GitHuba (pusty, gdy go brak)
}

enum UpdateError: LocalizedError, Equatable {
    case offline, noRelease, rateLimited, http(Int), invalid

    var errorDescription: String? {
        switch self {
        case .offline: tr("Brak połączenia z GitHubem. Sprawdź internet.", "Can't reach GitHub. Check your internet connection.")
        case .noRelease: tr("Na GitHubie nie ma jeszcze żadnego wydania.", "There are no releases on GitHub yet.")
        case .rateLimited: tr("GitHub chwilowo ograniczył liczbę zapytań. Spróbuj później.", "GitHub is limiting requests right now. Try again later.")
        case .http(let code): tr("GitHub odpowiedział błędem \(code).", "GitHub responded with error \(code).")
        case .invalid: tr("GitHub zwrócił wydanie bez numeru wersji.", "GitHub returned a release without a version number.")
        }
    }
}

/// Sprawdzanie aktualizacji: jedno zapytanie do api.github.com o najnowsze wydanie (bez danych o użytkowniku).
/// Automatyczne sprawdzanie wyłącza zmienna środowiskowa SMILEYY_NO_UPDATE_CHECK=1.
enum UpdateChecker {
    static let owner = "SmileyyPK"

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Sprawdzamy sami tylko w zbudowanej aplikacji: nie w testach i nie przy pracy w Xcode.
    static var autoCheckAllowed: Bool {
        let env = ProcessInfo.processInfo.environment
        if let value = env["SMILEYY_NO_UPDATE_CHECK"], !value.isEmpty, value != "0" { return false }
        if NSClassFromString("XCTestCase") != nil { return false }
        return !Bundle.main.bundlePath.contains("/DerivedData/") && !Bundle.main.bundlePath.contains("/build")
    }

    /// "v1.2.10" → [1, 2, 10]; tekst bez liczb → [].
    static func parse(_ text: String) -> [Int] {
        var trimmed = text.trimmingCharacters(in: .whitespaces)
        if trimmed.first == "v" || trimmed.first == "V" { trimmed.removeFirst() }
        var parts: [Int] = []
        for piece in trimmed.split(separator: ".", omittingEmptySubsequences: false) {
            let digits = piece.prefix { $0.isNumber }
            guard let number = Int(digits) else { break }
            parts.append(number)
            if digits.count != piece.count { break }
        }
        return parts
    }

    static func isNewer(_ latest: String, than current: String) -> Bool {
        let new = parse(latest), old = parse(current)
        guard !new.isEmpty, !old.isEmpty else { return false }
        let width = max(new.count, old.count)
        let a = new + Array(repeating: 0, count: width - new.count)
        let b = old + Array(repeating: 0, count: width - old.count)
        return b.lexicographicallyPrecedes(a)
    }

    /// Nazwa pliku w Releases dla tego Maca (wersja Intel pod Rosettą dostaje natywną).
    static func assetName(app: String, appleSilicon: Bool = isAppleSilicon) -> String {
        "\(app)-macOS-\(appleSilicon ? "AppleSilicon" : "Intel").zip"
    }

    static var isAppleSilicon: Bool {
        #if arch(arm64)
        return true
        #else
        var translated: Int32 = 0
        var size = MemoryLayout<Int32>.size
        return sysctlbyname("sysctl.proc_translated", &translated, &size, nil, 0) == 0 && translated == 1
        #endif
    }

    /// Odczyt odpowiedzi API `releases/latest`.
    static func release(from data: Data, repo: String, app: String,
                        appleSilicon: Bool = isAppleSilicon) throws -> AppRelease {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String, !parse(tag).isEmpty else { throw UpdateError.invalid }
        let page = (json["html_url"] as? String).flatMap(URL.init(string:))
            ?? URL(string: "https://github.com/\(owner)/\(repo)/releases/latest")!
        // plik dla tej architektury, a gdy go nie ma — uniwersalny <app>-macOS.zip
        let wanted = [assetName(app: app, appleSilicon: appleSilicon), "\(app)-macOS.zip"]
        let assets = json["assets"] as? [[String: Any]] ?? []
        let asset = wanted.lazy.compactMap { name in
            assets.first { $0["name"] as? String == name && ($0["browser_download_url"] as? String) != nil }
        }.first
        let download = (asset?["browser_download_url"] as? String).flatMap(URL.init(string:)) ?? page
        let digest = asset?["digest"] as? String ?? ""
        var version = tag
        if version.first == "v" || version.first == "V" { version.removeFirst() }
        return AppRelease(version: version, pageURL: page, downloadURL: download,
                          sha256: digest.hasPrefix("sha256:") ? String(digest.dropFirst(7)) : "")
    }

    static func latest(repo: String, app: String, session: URLSession = .shared) async throws -> AppRelease {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(owner)/\(repo)/releases/latest")!,
                                 timeoutInterval: 10)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("\(app)-update-check", forHTTPHeaderField: "User-Agent")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        let data: Data, response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw UpdateError.offline
        }
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch code {
        case 200: return try release(from: data, repo: repo, app: app)
        case 404: throw UpdateError.noRelease
        case 403, 429: throw UpdateError.rateLimited
        default: throw UpdateError.http(code)
        }
    }

    /// Nowsze wydanie albo nil, gdy masz najnowszą wersję.
    static func check(repo: String, app: String, current: String = currentVersion) async throws -> AppRelease? {
        let release = try await latest(repo: repo, app: app)
        return isNewer(release.version, than: current) ? release : nil
    }
}

/// Tekst aktualizacji w języku aplikacji.
func selfUpdateText(_ pl: String, _ en: String) -> String {
    tr(pl, en)
}

// MARK: - Aktualizacja jednym kliknięciem

/// Pobiera nową wersję, sprawdza SHA-256 podany przez GitHuba, rozpakowuje ją i zamyka aplikację.
/// Mały skrypt czeka na zamknięcie, wstawia nową wersję w miejsce starej (stara zostaje do udanej podmiany)
/// i otwiera ją. Gdy aplikację zainstalował SmileyyHub, poprawia też wersję w jego module.json.
/// Bez możliwości podmiany (kopia tylko do odczytu, aplikacja uruchomiona przez macOS z tymczasowej kopii)
/// `target` daje nil, a aplikacja otwiera pobieranie w przeglądarce, jak dawniej.
@MainActor
enum SelfUpdater {
    enum Failure: LocalizedError {
        case download(String), checksum, unpack, noFile

        var errorDescription: String? {
            switch self {
            case .download(let error): selfUpdateText("pobieranie się nie udało (\(error))", "the download failed (\(error))")
            case .checksum: selfUpdateText("pobrany plik jest uszkodzony", "the downloaded file is damaged")
            case .unpack: selfUpdateText("nie udało się rozpakować pliku", "the file couldn't be unpacked")
            case .noFile: selfUpdateText("nie ma pliku na ten system", "there is no file for this system")
            }
        }
    }

    private(set) static var busy = false

    static var installTitle: String { selfUpdateText("Zaktualizuj teraz", "Update now") }
    static func installTitle(version: String) -> String {
        selfUpdateText("Zaktualizuj do \(version) teraz", "Update to \(version) now")
    }
    static func downloading(_ percent: Int) -> String {
        selfUpdateText("Pobieram aktualizację… \(percent)%", "Downloading the update… \(percent)%")
    }
    static var restarting: String { selfUpdateText("Uruchamiam ponownie…", "Restarting…") }
    static func failureText(_ error: Error) -> String {
        selfUpdateText("Aktualizacja się nie udała: \(error.localizedDescription)",
                       "The update failed: \(error.localizedDescription)")
    }

    /// Pakiet .app do podmiany albo nil, gdy aplikacja nie może się sama zaktualizować.
    static var target: URL? {
        let app = Bundle.main.bundleURL.resolvingSymlinksInPath()
        let fm = FileManager.default
        guard app.pathExtension == "app", !app.path.contains("/AppTranslocation/"), UpdateChecker.autoCheckAllowed,
              fm.isWritableFile(atPath: app.deletingLastPathComponent().path), fm.isWritableFile(atPath: app.path)
        else { return nil }
        return app
    }

    /// Przycisk „Zaktualizuj teraz”. `status` dostaje postęp, `failed` błąd; po udanym pobraniu aplikacja się zamyka.
    static func updateOrOpen(_ release: AppRelease, status: @escaping (String) -> Void,
                             failed: @escaping (String) -> Void) {
        guard let old = target else {
            NSWorkspace.shared.open(release.downloadURL)
            return
        }
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            do {
                status(downloading(0))
                let new = try await prepare(release) { status(downloading($0)) }
                status(restarting)
                try installAndRestart(new: new, old: old, release: release)
                NSApp.terminate(nil)
            } catch {
                busy = false
                failed(failureText(error))
            }
        }
    }

    static func prepare(_ release: AppRelease, progress: @escaping (Int) -> Void) async throws -> URL {
        guard release.downloadURL.pathExtension == "zip" else { throw Failure.noFile }
        let stage = FileManager.default.temporaryDirectory.appendingPathComponent("smileyy-update-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: true)
        let archive = try await download(release.downloadURL, to: stage.appendingPathComponent("update.zip"),
                                         progress: progress)
        defer { try? FileManager.default.removeItem(at: archive) }
        if !release.sha256.isEmpty {
            let data = try Data(contentsOf: archive)
            let sha = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            guard sha == release.sha256.lowercased() else { throw Failure.checksum }
        }
        let out = stage.appendingPathComponent("new")
        guard run("/usr/bin/ditto", ["-x", "-k", archive.path, out.path]) == 0 else { throw Failure.unpack }
        _ = run("/usr/bin/xattr", ["-dr", "com.apple.quarantine", out.path])
        let apps = (try? FileManager.default.contentsOfDirectory(at: out, includingPropertiesForKeys: nil)) ?? []
        guard let app = apps.filter({ $0.pathExtension == "app" }).sorted(by: { $0.path < $1.path }).first
        else { throw Failure.unpack }
        return app
    }

    private static func download(_ url: URL, to destination: URL,
                                 progress: @escaping (Int) -> Void) async throws -> URL {
        var observation: NSKeyValueObservation?
        defer { observation?.invalidate() }
        return try await withCheckedThrowingContinuation { continuation in
            let task = URLSession.shared.downloadTask(with: url) { file, response, error in
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard let file, error == nil, code == 200 else {
                    let reason = error?.localizedDescription ?? "HTTP \(code)"
                    continuation.resume(throwing: Failure.download(reason))
                    return
                }
                do {
                    try? FileManager.default.removeItem(at: destination)
                    try FileManager.default.moveItem(at: file, to: destination)
                    continuation.resume(returning: destination)
                } catch {
                    continuation.resume(throwing: Failure.download(error.localizedDescription))
                }
            }
            var last = -1
            observation = task.progress.observe(\.fractionCompleted) { value, _ in
                let percent = Int(value.fractionCompleted * 100)
                guard percent != last else { return }
                last = percent
                Task { @MainActor in progress(percent) }
            }
            task.resume()
        }
    }

    /// Nowa treść module.json, gdy aplikację zainstalował SmileyyHub (inaczej nil).
    static func hubManifest(old: URL, version: String, sha256: String) -> Data? {
        let file = old.deletingLastPathComponent().appendingPathComponent("module.json")
        guard let data = try? Data(contentsOf: file),
              var json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              json["entry"] as? String == old.lastPathComponent else { return nil }
        json["version"] = version
        if !sha256.isEmpty { json["sha256"] = sha256 }
        json["installed_at"] = Date().timeIntervalSince1970
        return try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys])
    }

    static func script(new: URL, old: URL, pid: Int32) -> String {
        func q(_ path: String) -> String { "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        let backup = old.path + ".old"
        let manifest = old.deletingLastPathComponent().appendingPathComponent("module.json").path
        return """
        #!/bin/sh
        # Aktualizacja: czekamy na zamknięcie starej wersji, podmieniamy ją na nową i otwieramy.
        n=0
        while kill -0 \(pid) 2>/dev/null; do
          n=$((n+1)); [ $n -gt 300 ] && { rm -f "$0"; exit 1; }  # aplikacja się nie zamknęła: nic nie zmieniamy
          sleep 0.2
        done
        rm -rf \(q(backup))
        if mv \(q(old.path)) \(q(backup)); then
          if mv \(q(new.path)) \(q(old.path)); then
            rm -rf \(q(backup))
            [ -f \(q(manifest + ".new")) ] && mv \(q(manifest + ".new")) \(q(manifest))
          else
            mv \(q(backup)) \(q(old.path))
          fi
        fi
        rm -f \(q(manifest + ".new"))
        open \(q(old.path))
        rm -f "$0"

        """
    }

    static func installAndRestart(new: URL, old: URL, release: AppRelease) throws {
        if let manifest = hubManifest(old: old, version: release.version, sha256: release.sha256) {
            try manifest.write(to: old.deletingLastPathComponent().appendingPathComponent("module.json.new"))
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("smileyy-update-\(UUID().uuidString).sh")
        try script(new: new, old: old, pid: ProcessInfo.processInfo.processIdentifier)
            .write(to: file, atomically: true, encoding: .utf8)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [file.path]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    @discardableResult
    private static func run(_ tool: String, _ arguments: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return -1 }
        process.waitUntilExit()
        return process.terminationStatus
    }
}
