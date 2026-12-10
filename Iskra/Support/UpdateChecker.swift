import Foundation

/// Wydanie z GitHuba, nowsze niż uruchomiona aplikacja.
struct AppRelease: Equatable {
    let version: String       // np. "1.2.0"
    let pageURL: URL          // strona wydania
    let downloadURL: URL      // plik dla tego Maca albo strona wydania, gdy go brak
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
        let download = wanted.lazy.compactMap { name in
            assets.first { $0["name"] as? String == name }
                .flatMap { ($0["browser_download_url"] as? String).flatMap(URL.init(string:)) }
        }.first ?? page
        var version = tag
        if version.first == "v" || version.first == "V" { version.removeFirst() }
        return AppRelease(version: version, pageURL: page, downloadURL: download)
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
