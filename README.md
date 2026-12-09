# MacFriend — smoczek Iskra na pulpicie macOS

Mały, animowany smoczek-niemowlak, który mieszka na pulpicie: spaceruje po dolnej
krawędzi ekranu, siada na oknach, ziewa, zasypia, gdy nic nie robisz, mruczy przy
głaskaniu i cieszy się po podwójnym kliknięciu. Wygląd zmienisz w edytorze. Aplikacja
działa tylko w pasku menu (ikona 🔥 `flame.fill`) i nie ma ikony w Docku.

## Wymagania

- macOS 14 (Sonoma) lub nowszy
- Xcode 15+ (Swift 5.9+). Projekt testowany na Xcode 26.1.
- Brak zewnętrznych zależności, brak połączeń z internetem.

## Budowanie i uruchamianie

### W Xcode

1. Otwórz `MacFriend.xcodeproj`.
2. Wybierz schemat **MacFriend** → **Run** (⌘R).
3. Smoczek pojawi się na dole ekranu, a w pasku menu zobaczysz ikonę płomyka.

### Z terminala

```bash
xcodebuild -project MacFriend.xcodeproj -scheme MacFriend -configuration Release build
open ~/Library/Developer/Xcode/DerivedData/MacFriend-*/Build/Products/Release/MacFriend.app
```

> **Uwaga (iCloud Drive):** jeśli folder projektu leży na synchronizowanym Biurku
> lub w Dokumentach, **nie** ustawiaj `-derivedDataPath` wewnątrz projektu. iCloud
> dokleja do plików rozszerzone atrybuty i podpis aplikacji się nie udaje („resource fork,
> Finder information, or similar detritus not allowed”). Domyślny katalog DerivedData
> działa poprawnie.

Aplikacja jest podpisywana lokalnie (ad hoc, „Sign to Run Locally”), więc nie potrzebujesz
konta deweloperskiego. Żeby przekazać ją komuś dalej, ustaw własny zespół w
*Signing & Capabilities*.

### Regenerowanie projektu (opcjonalnie)

Plik `MacFriend.xcodeproj` jest w repozytorium. Powstał z `project.yml` narzędziem
[XcodeGen](https://github.com/yonaskolb/XcodeGen). Po dodaniu nowych plików możesz go
odtworzyć:

```bash
xcodegen generate
```

## Obsługa

| Czynność | Reakcja smoczka |
|---|---|
| Przeciągnij myszką | macha nóżkami (`held`), po puszczeniu spada z grawitacją i miękko ląduje |
| Rzut (przeciągnij i puść w ruchu) | leci, odbija się od krawędzi ekranu |
| Powolne ruchy kursorem nad smoczkiem | mruczy, lecą serduszka (`petted`) |
| Podwójne kliknięcie | radosne podskoki z iskierkami i kółkami dymu (`celebrating`) |
| Szybkie kręcenie kursorem obok | goni kursor (maks. 10 s, potem się „męczy” i siada) |
| Kliknięcie śpiącego | budzi się i ziewa |
| Brak aktywności przez X minut | zasypia („z z z”), budzi się, gdy wrócisz |

Menu w pasku menu: **Pokaż/Ukryj smoczka**, **Schowaj na 1 godzinę**, **Przywołaj tutaj**
(smoczek zjawia się przy kursorze), **Edytor wyglądu…**, **Ustawienia…**, **Zakończ**.

## Architektura

```
Iskra/
├── IskraApp.swift              // @main, MenuBarExtra, okna Edytora i Ustawień
├── AppModel.swift              // wspólny stan: ustawienia, wygląd, mózg, okno
├── Pet/
│   ├── PetWindowController.swift   // NSPanel, pętla ruchu, mysz, hit-testing, siadanie na oknach
│   ├── PetBrain.swift              // maszyna stanów, decyzje z wagami, timery, dymki
│   ├── PetPhysics.swift            // grawitacja, podłoga, ściany, lądowanie na oknach
│   ├── PetRootView.swift           // SwiftUI nad smoczkiem: dymek i cząsteczki
│   └── WindowScanner.swift         // CGWindowList + przeliczanie współrzędnych
├── Dragon/
│   ├── DragonAppearance.swift      // model Codable + presety + losowanie
│   ├── AppearanceStore.swift       // zapis wyglądu i własnych presetów, import/eksport
│   ├── DragonView.swift            // smoczek w SwiftUI (edytor, miniaturki)
│   ├── DragonPuppet.swift          // smoczek na pulpicie: warstwy Core Animation
│   ├── Parts/                      // Body, Head, Eyes, Horns, Wings, Tail, Accessories + geometria
│   └── Effects/                    // iskierki, dym, serduszka, śnieg, dymek, „z z z”
├── Editor/EditorView.swift
├── Settings/SettingsStore.swift, SettingsView.swift
└── Support/IdleMonitor.swift, Season.swift, Persistence.swift
```

**Rysunek.** Każda część smoczka to funkcja budująca `Path` w przestrzeni projektowej
100×100 (`DragonPaths`) i funkcja malująca ją w `GraphicsContext` (`DragonPainter`). Nie ma
żadnych plików graficznych. Ten sam kod rysuje smoczka w dwóch miejscach:

- **`DragonView`** (edytor): wszystkie części w jednym `Canvas`, animacje z `TimelineView`.
  Edytor jest na pierwszym planie, więc liczy się płynność.
- **`DragonPuppet`** (pulpit): każda część jest raz rysowana do obrazka (`ImageRenderer`
  na tym samym `Canvas`) i ustawiana jako warstwa Core Animation. Oddech, machanie
  skrzydełkami, migotanie płomyka, machanie nóżkami, „z z z”, podskok i przysiad to
  animacje CA wykonywane przez serwer okien. Obrazki są przerysowywane tylko po zmianie
  wyglądu lub nastroju.

**Okno.** Przezroczysty `NSPanel` (`.borderless` + `.nonactivatingPanel`, `level = .floating`,
`collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`) jest tylko trochę większy
od smoczka. Kliknięcia w przezroczyste miejsca przechodzą do aplikacji pod spodem:
`ignoresMouseEvents` jest włączane, dopóki kursor nie znajdzie się nad sylwetką smoczka
(elipsa głowy i tułowia). Do śledzenia kursora wystarcza globalny monitor `mouseMoved`,
który nie wymaga uprawnień.

**Ruch.** Pozycja smoczka to punkt między stopami w globalnych współrzędnych AppKit.
Ruch polega na przesuwaniu okna. Pętla 60 kl./s (`Timer`) działa **tylko** podczas
chodzenia, gonienia, skoku i spadania. Podłoga to dolna krawędź `visibleFrame` (nad Dockiem).
Smoczek przenosi się na monitor, na którym jest kursor.

**Siadanie na oknach.** `CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)`,
tylko okna z `kCGWindowLayer == 0`. Do geometrii używane jest wyłącznie `kCGWindowBounds`.
Do filtrowania czytane są też numer okna (żeby śledzić to samo okno) i przezroczystość
(pominięcie niewidocznych okien). Aplikacja nigdy nie czyta tytułów ani zawartości okien.
Przeliczanie współrzędnych: CG ma początek w lewym **górnym** rogu ekranu głównego,
AppKit w lewym **dolnym**. Oba układy są globalne dla wszystkich monitorów i mają wspólną
oś X, więc `yAppKit = wysokośćEkranuGłównego − (yCG + wysokość)`, gdzie ekran główny to
ten z ramką zaczynającą się w (0, 0). Siedząc na oknie, smoczek co sekundę sprawdza, czy
okno nadal tam jest. Gdy okno się rusza, sprawdza częściej i „jedzie” razem z nim. Gdy okno
zniknie albo zostanie zasłonięte, smoczek spada.

**Zachowanie.** `PetBrain` to maszyna stanów: `idle`, `walking`, `sitting`, `sittingOnWindow`,
`chasingCursor`, `sleepy`, `sleeping`, `held`, `falling`, `celebrating`, `petted`. Przejścia
są losowane z wagami (w dzień z `idle`: 40% chodzenie, 25% siadanie, 15% skok na okno,
10% ziewnięcie, 10% rozglądanie się; wieczorem więcej siadania i ziewania). Timery to
zadania „śpiące” (`Task.sleep`). Bezczynność użytkownika jest sprawdzana co 5 s przez
`CGEventSource.secondsSinceLastEventType(.combinedSessionState, …)`.

**Trwałość.** Wygląd (`appearance.json`) i własne presety (`presets.json`) leżą w
`~/Library/Application Support/Iskra/`. Ustawienia są w `UserDefaults`. Wszystko przetrwa
restart aplikacji.

## Prywatność i bezpieczeństwo

- Zero połączeń sieciowych.
- Nie wymaga uprawnień **Dostępności** ani **Nagrywania ekranu**.
- Nie odczytuje tytułów ani zawartości okien innych aplikacji, tylko ich prostokąty.
- Szanuje systemowe **„Ogranicz ruch”**: wyłącza animacje ciągłe (zostaje mruganie),
  rzadziej chodzi i nie goni kursora.

## Wymiana smoczkami

W edytorze: **Eksportuj do pliku…** zapisuje smoczka jako `.json`, a **Importuj z pliku…**
wczytuje go i dodaje do presetów. Importowane wartości są przycinane do bezpiecznych
zakresów, a brakujące pola dostają wartości domyślne.
