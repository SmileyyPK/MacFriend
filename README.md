# MacFriend: pikselowy smoczek Iskra na pulpicie macOS

Mały smoczek w stylu pixel art, który mieszka na dole ekranu. Spaceruje sobie wzdłuż
Docka i co kilka minut opowiada w dymku **ciekawostkę o świecie** („💡 Wiesz, że…”).
Poza tym ziewa, zasypia, gdy nic nie robisz, mruczy przy głaskaniu i cieszy się po
podwójnym kliknięciu. Wygląd zmienisz w edytorze. Aplikacja działa tylko w pasku menu
(ikona płomyka 🔥) i nie ma ikony w Docku. Działa bez internetu.

## Co potrafi

- **Pixel art:** smoczek jest rysowany w niskiej rozdzielczości z twardymi pikselami,
  ograniczoną paletą kolorów i konturem, a animacje są „klatkowe” jak w starych grach.
- **Spacery po dole ekranu:** chodzi w lewo i w prawo nad Dockiem, czasem przystanie,
  usiądzie albo się rozejrzy.
- **Ciekawostki:** ok. 90 krótkich ciekawostek po polsku o zwierzętach, kosmosie, przyrodzie,
  nauce, historii i językach. Nie powtarzają się, dopóki nie padną wszystkie.
- **Interakcje:** przeciąganie, rzucanie, głaskanie, gonienie kursora, sen i budzenie.
- **Edytor wyglądu:** kolory, rogi, skrzydła, ogon, dodatki, presety, import i eksport.
- **Pory roku:** zimą szalik i czapka, wiosną kwiatek, latem okulary, jesienią listek.

## 📥 Pobierz

Gotowe wersje, bez instalowania Pythona ani Xcode, są w [Releases](https://github.com/SmileyyPK/MacFriend/releases/latest) i na stronie [smileyypk.github.io](https://smileyypk.github.io):

| System | Plik |
|---|---|
| macOS 14+ (Apple Silicon i Intel) | [MacFriend-macOS.zip](https://github.com/SmileyyPK/MacFriend/releases/latest/download/MacFriend-macOS.zip) |

Aplikacja nie jest podpisana płatnym certyfikatem Apple, więc przy pierwszym uruchomieniu wybierz **Ustawienia systemowe → Prywatność i ochrona → Otwórz mimo to**.

## Wymagania

- Mac z **macOS 14 (Sonoma)** lub nowszym (Apple Silicon albo Intel)
- **Xcode 15** lub nowszy (darmowy, z App Store). Projekt testowany na Xcode 26.1.
- Brak zewnętrznych zależności i kont deweloperskich.

## Instalacja krok po kroku

### 1. Zainstaluj Xcode

1. Otwórz **App Store**, wyszukaj **Xcode** i kliknij **Pobierz** (to kilka GB, chwilę potrwa).
2. Uruchom Xcode raz, zaakceptuj licencję i poczekaj, aż doinstaluje komponenty.
3. W Terminalu upewnij się, że narzędzia wskazują na Xcode:

   ```bash
   sudo xcode-select -s /Applications/Xcode.app
   ```

### 2. Pobierz projekt

```bash
git clone https://github.com/SmileyyPK/MacFriend.git
cd MacFriend
```

Bez gita: na stronie repozytorium kliknij **Code → Download ZIP**, rozpakuj archiwum
i w Terminalu przejdź do rozpakowanego folderu (`cd ~/Downloads/MacFriend-main`).

### 3. Zbuduj i zainstaluj

**Opcja A: jedno polecenie (zalecane)**

```bash
./scripts/install.sh
```

Skrypt zbuduje wersję Release, skopiuje `MacFriend.app` do folderu **Aplikacje**
(albo do `~/Applications`, jeśli brak uprawnień) i ją uruchomi.

**Opcja B: w Xcode**

1. Otwórz `MacFriend.xcodeproj` (dwuklik).
2. U góry wybierz schemat **MacFriend** i naciśnij **⌘R** (Run).
3. Smoczek pojawi się na dole ekranu, a w pasku menu zobaczysz ikonę płomyka.

**Opcja C: ręcznie z terminala**

```bash
xcodebuild -project MacFriend.xcodeproj -scheme MacFriend -configuration Release build
open ~/Library/Developer/Xcode/DerivedData/MacFriend-*/Build/Products/Release/MacFriend.app
```

### 4. (Opcjonalnie) Uruchamianie przy logowaniu

Menu płomyka → **Ustawienia…** → **Uruchamiaj przy logowaniu**.

### Odinstalowanie

1. Menu płomyka → **Zakończ**.
2. Usuń `MacFriend.app` z folderu Aplikacje.
3. Ustawienia i wygląd smoczka usuniesz poleceniami:

   ```bash
   defaults delete pl.macfriend.Iskra
   rm -rf ~/Library/Application\ Support/Iskra
   ```

## Rozwiązywanie problemów

- **„resource fork, Finder information, or similar detritus not allowed”** przy budowaniu:
  folder projektu leży w iCloud Drive (Biurko lub Dokumenty), a `-derivedDataPath`
  wskazuje do środka projektu. Użyj domyślnego DerivedData albo `./scripts/install.sh`,
  który buduje w folderze tymczasowym.
- **„xcodebuild: error: tool 'xcodebuild' requires Xcode”**: wykonaj krok
  `sudo xcode-select -s /Applications/Xcode.app`.
- **Nie widać smoczka:** sprawdź menu płomyka → **Pokaż smoczka** albo **Przywołaj tutaj**.
- **Za dużo albo za mało ciekawostek:** Ustawienia → **Dymki** → Częstotliwość
  (Rzadko / Czasami / Często) albo przełącznik **Opowiadaj ciekawostki o świecie**.
  Ciekawostkę na życzenie wywołasz z menu: **Powiedz ciekawostkę 💡**.
- **Aplikacja przekazana komuś jako plik .app się nie otwiera:** jest podpisana lokalnie
  (ad hoc). Najprościej, żeby ta osoba zbudowała ją sama według instrukcji powyżej.
  Możesz też ustawić własny zespół w Xcode: *Signing & Capabilities*.

## Obsługa

| Czynność | Reakcja smoczka |
|---|---|
| Nic nie rób | spaceruje po dole ekranu i co kilka minut opowiada ciekawostkę |
| Przeciągnij myszką | macha nóżkami (`held`), po puszczeniu spada z grawitacją i miękko ląduje |
| Rzut (przeciągnij i puść w ruchu) | leci, odbija się od krawędzi ekranu |
| Powolne ruchy kursorem nad smoczkiem | mruczy, lecą serduszka (`petted`) |
| Podwójne kliknięcie | radosne podskoki z iskierkami i kółkami dymu (`celebrating`) |
| Szybkie kręcenie kursorem obok | goni kursor (maks. 10 s, potem się „męczy” i siada) |
| Kliknięcie śpiącego | budzi się i ziewa |
| Brak aktywności przez X minut | zasypia („z z z”), budzi się, gdy wrócisz |

Menu w pasku menu: **Pokaż/Ukryj smoczka**, **Schowaj na 1 godzinę**, **Przywołaj tutaj**
(smoczek zjawia się przy kursorze), **Powiedz ciekawostkę 💡**, **Edytor wyglądu…**,
**Ustawienia…**, **Zakończ**.

Siadanie na oknach jest domyślnie wyłączone, żeby smoczek trzymał się dołu ekranu.
Włączysz je w Ustawieniach → **Zachowanie**.

### Regenerowanie projektu (dla programistów)

Plik `MacFriend.xcodeproj` jest w repozytorium. Powstał z `project.yml` narzędziem
[XcodeGen](https://github.com/yonaskolb/XcodeGen). Po dodaniu nowych plików odtworzysz go
poleceniem `xcodegen generate`.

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
│   ├── FunFacts.swift              // ciekawostki o świecie + losowanie bez powtórek
│   └── WindowScanner.swift         // CGWindowList + przeliczanie współrzędnych
├── Dragon/
│   ├── DragonAppearance.swift      // model Codable + presety + losowanie
│   ├── AppearanceStore.swift       // zapis wyglądu i własnych presetów, import/eksport
│   ├── DragonView.swift            // smoczek w SwiftUI (edytor, miniaturki)
│   ├── DragonPuppet.swift          // smoczek na pulpicie: warstwy Core Animation
│   ├── PixelArt.swift              // zamiana rysunku w pixel art + podgląd w edytorze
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
- **`DragonPuppet`** (pulpit): każda część jest raz rysowana do małego obrazka
  (`ImageRenderer` na tym samym `Canvas`, ok. 52 piksele na szerokość) i ustawiana jako
  warstwa Core Animation. Oddech, machanie skrzydełkami, migotanie płomyka, machanie
  nóżkami, „z z z”, podskok i przysiad to animacje CA wykonywane przez serwer okien.
  Obrazki są przerysowywane tylko po zmianie wyglądu lub nastroju.

**Pixel art.** `PixelArt.pixelate` „czyści” mały obrazek każdej części: piksel jest albo
pełny, albo przezroczysty (próg alfy), kolory są ograniczone do 8 poziomów na kanał,
a wokół kształtu powstaje kontur z przyciemnionego koloru sąsiada. Warstwy mają
`magnificationFilter = .nearest`, więc po powiększeniu piksele są ostre. Animacje to
dwie klatki na zmianę (`CAKeyframeAnimation` z `calculationMode = .discrete`), a krok
i przesunięcia nóżek są zaokrąglane do całych pikseli.

**Ciekawostki.** `FunFacts` trzyma listę ciekawostek i losuje je „z worka” (bez powtórek).
Pętla dymków w `PetBrain` co kilka minut wybiera ciekawostkę (ok. 75%) albo zwykłe zdanie.
Czas wyświetlania zależy od długości tekstu (6–14 s).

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
są losowane z wagami (w dzień z `idle`: 65% chodzenie, 15% siadanie, 8% skok na okno (gdy włączony),
5% ziewnięcie, 7% rozglądanie się; wieczorem więcej siadania i ziewania). Timery to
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

## Licencja

MIT – możesz używać, zmieniać i rozpowszechniać ten kod, jeśli zostawisz informację o autorze. Pełna treść jest w pliku [LICENSE](LICENSE).
