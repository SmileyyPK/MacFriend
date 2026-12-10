<p align="center">
  <img src="assets/icon.svg" width="128" height="128" alt="Ikona MacFriend">
</p>

<h1 align="center">MacFriend</h1>

<p align="center">
  <b>Pikselowy smoczek Iskra na pulpicie macOS i Windows.</b><br>
  Spaceruje po dole ekranu, opowiada ciekawostki o świecie, przypomina o wodzie i przerwie, mruczy przy głaskaniu i zasypia, gdy odpoczywasz.
</p>

<p align="center">
  <a href="https://github.com/SmileyyPK/MacFriend/releases/latest"><img src="https://img.shields.io/github/v/release/SmileyyPK/MacFriend?label=wydanie&color=ff2a3d" alt="Najnowsze wydanie"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?logo=windows&logoColor=white" alt="Windows 10 i 11">
  <img src="https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white" alt="Swift">
  <img src="https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/Qt-PySide6-41CD52?logo=qt&logoColor=white" alt="PySide6">
  <img src="https://img.shields.io/badge/język-PL%20%7C%20EN-ff2a3d" alt="Polski i angielski">
  <img src="https://img.shields.io/badge/internet-niepotrzebny-2ea043" alt="Działa offline">
  <a href="https://github.com/SmileyyPK/MacFriend/actions/workflows/tests.yml"><img src="https://github.com/SmileyyPK/MacFriend/actions/workflows/tests.yml/badge.svg" alt="Testy"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/licencja-MIT-blue" alt="Licencja MIT"></a>
</p>

<p align="center">
  <a href="https://smileyypk.github.io/"><b>smileyypk.github.io</b></a> · wszystkie moje aplikacje w jednym miejscu
</p>

<p align="center">
  <img src="assets/dragons.png" width="660" alt="Cztery smoczki w stylu pixel art: Iskra, Mięta w zimowej czapce, Jagódka z kwiatkiem i Popiołek w okularach">
</p>

---

## W skrócie

| Czynność | Reakcja smoczka |
|:---:|---|
| **nic nie robisz** | Spaceruje po dole ekranu i co kilka minut opowiada **ciekawostkę o świecie**. |
| **głaszczesz kursorem** | Mruczy, a nad głową lecą serduszka. |
| **podwójny klik** | Radośnie podskakuje z iskierkami i kółkami dymu. |
| **przeciągasz i puszczasz** | Leci, odbija się od krawędzi ekranu i miękko ląduje. |
| **pracujesz godzinę** | Podchodzi do kursora z dymkiem: **💧 pora na wodę** albo **👀 przerwa od ekranu**. |
| **bateria poniżej 20%** | Ziewa, zwalnia i prosi o ładowarkę. |
| **wybija północ** | Zakłada szlafmycę i idzie w piżamce do rana. |
| **masz urodziny** | Czapeczka imprezowa, konfetti i życzenia. |

Mały smoczek w stylu pixel art, który mieszka na dole ekranu: nad Dockiem na Macu i nad paskiem
zadań na Windowsie. Spaceruje, co kilka minut opowiada w dymku **ciekawostkę o świecie**
(„💡 Wiesz, że…”), ziewa, zasypia, gdy nic nie robisz, mruczy przy głaskaniu i cieszy się po
podwójnym kliknięciu. Przypomina o piciu wody i przerwie od ekranu, ale nie systemowym powiadomieniem:
sam podchodzi do kursora z dymkiem. Wygląd zmienisz w edytorze. Mówi po polsku albo po angielsku.
Aplikacja ma tylko ikonę w pasku menu (macOS) albo w zasobniku obok zegara (Windows) i działa bez
internetu. O nowej wersji powie sam smoczek.

## Spis treści

- [W skrócie](#w-skrócie)
- [Co potrafi](#-co-potrafi)
- [Pobierz](#-pobierz)
- [Obsługa](#-obsługa)
- [Ustawienia](#-ustawienia)
- [Własne ciekawostki](#-własne-ciekawostki)
- [Wersja na Windows](#-wersja-na-windows)
- [Rozwiązywanie problemów](#rozwiązywanie-problemów)
- [Budowanie ze źródeł](#budowanie-ze-źródeł)
- [Architektura](#architektura)
- [Prywatność i bezpieczeństwo](#prywatność-i-bezpieczeństwo)
- [Wymiana smoczkami](#wymiana-smoczkami)
- [Licencja](#licencja)

## ✨ Co potrafi

| | Funkcja | Opis |
|---|---|---|
| 🎨 | **Pixel art** | Smoczek jest rysowany w niskiej rozdzielczości z twardymi pikselami, ograniczoną paletą kolorów i konturem, a animacje są „klatkowe” jak w starych grach. |
| 🚶 | **Spacery po dole ekranu** | Chodzi w lewo i w prawo nad Dockiem albo paskiem zadań, czasem przystanie, usiądzie albo się rozejrzy. |
| 💡 | **Ciekawostki** | 92 krótkie ciekawostki o zwierzętach, kosmosie, przyrodzie, nauce, historii i językach, po polsku i po angielsku. Nie powtarzają się, dopóki nie padną wszystkie. |
| 📝 | **Własne ciekawostki** | Dopisz swoje w pliku `fun-facts.txt` (jedna w linii). Smoczek miesza je z wbudowanymi albo opowiada tylko Twoje. |
| 💧 | **Przypomnienia** | O piciu wody (domyślnie co 60 min) i przerwie od ekranu (co 50 min). Smoczek podchodzi do kursora z dymkiem, bez systemowych powiadomień. Liczy się tylko czas, gdy pracujesz. |
| 🔋 | **Słaba bateria** | Poniżej 20% na baterii smoczek jest zmęczony: ziewa, zwalnia i prosi o ładowarkę. Po podłączeniu dziękuje. |
| 🛌 | **Piżamka o północy** | O północy zakłada szlafmycę w paski i nosi ją do rana. |
| 🎂 | **Urodziny** | Podaj datę, a w ten dzień smoczek założy czapeczkę, sypnie konfetti i złoży życzenia. |
| 🌍 | **Polski i angielski** | Interfejs, dymki i ciekawostki w obu językach. Domyślnie jak w systemie. |
| 🖐️ | **Interakcje** | Przeciąganie, rzucanie, głaskanie, gonienie kursora, sen i budzenie. |
| 🪟 | **Siadanie na oknach** | Po włączeniu w Ustawieniach wskakuje na górne krawędzie okien i „jedzie” razem z nimi. |
| 🖌️ | **Edytor wyglądu** | Kolory, rogi, skrzydła, ogon, dodatki, presety, import i eksport. |
| ❄️ | **Pory roku** | Zimą szalik i czapka (i płatki śniegu), wiosną kwiatek, latem okulary, jesienią listek. |
| 🌙 | **Tryb nocny** | Wieczorem częściej ziewa i siada, a raz na wieczór zapyta, czy nie pora spać. |
| 🔔 | **Powiadomienie o aktualizacji** | Przy starcie i raz na dobę sprawdza na GitHubie, czy jest nowa wersja. Gdy jest, smoczek mówi o tym w dymku, a w menu pojawia się **Pobierz nową wersję**. |
| 💻 | **macOS i Windows** | Ten sam smoczek, te same ciekawostki i ten sam edytor. Pliki smoczków działają na obu systemach. |

## 📥 Pobierz

Gotowe wersje, bez instalowania Pythona ani Xcode, są w
[Releases](https://github.com/SmileyyPK/MacFriend/releases/latest) i na stronie
[smileyypk.github.io](https://smileyypk.github.io):

| System | Plik |
|---|---|
| macOS 14 Sonoma lub nowszy (Apple Silicon i Intel) | [MacFriend-macOS.zip](https://github.com/SmileyyPK/MacFriend/releases/latest/download/MacFriend-macOS.zip) |
| Windows 10 i 11 (64-bit) | [MacFriend-Windows.exe](https://github.com/SmileyyPK/MacFriend/releases/latest/download/MacFriend-Windows.exe) |

**macOS:** rozpakuj, przeciągnij `MacFriend.app` do **Aplikacji** i uruchom. Aplikacja nie jest
podpisana płatnym certyfikatem Apple, więc za pierwszym razem wybierz
**Ustawienia systemowe → Prywatność i ochrona → Otwórz mimo to**.

**Windows:** pobierz `MacFriend-Windows.exe` i uruchom. To jeden plik, bez instalatora. Jeśli pojawi się
niebieskie okno **„System Windows ochronił ten komputer”**, kliknij **Więcej informacji → Uruchom mimo to**.

## 🖐️ Obsługa

| Czynność | Reakcja smoczka |
|---|---|
| Nic nie rób | spaceruje po dole ekranu i co kilka minut opowiada ciekawostkę |
| Przeciągnij myszką | macha nóżkami, po puszczeniu spada z grawitacją i miękko ląduje |
| Rzut (przeciągnij i puść w ruchu) | leci, odbija się od krawędzi ekranu |
| Powolne ruchy kursorem nad smoczkiem | mruczy, lecą serduszka |
| Podwójne kliknięcie | radosne podskoki z iskierkami i kółkami dymu |
| Szybkie kręcenie kursorem obok | goni kursor (maks. 10 s, potem się „męczy” i siada) |
| Kliknięcie śpiącego | budzi się i ziewa |
| Brak aktywności przez X minut | zasypia („z z z”), budzi się, gdy wrócisz |

**Menu** (ikona płomyka 🔥 w pasku menu na Macu albo w zasobniku na Windowsie): **Pokaż/Ukryj smoczka**,
**Schowaj na 1 godzinę**, **Przywołaj tutaj** (smoczek zjawia się przy kursorze),
**Powiedz ciekawostkę 💡**, **Edytor wyglądu…**, **Ustawienia…**, **Sprawdź aktualizacje…** (albo
**Pobierz nową wersję**, gdy jest), **Zakończ**.

Siadanie na oknach jest domyślnie wyłączone, żeby smoczek trzymał się dołu ekranu.
Włączysz je w Ustawieniach → **Zachowanie**.

## ⚙️ Ustawienia

Menu płomyka → **Ustawienia…** (na Macu także **⌘,**). Zmiany zapisują się od razu.

| Sekcja | Co ustawisz |
|---|---|
| **Ruch** | szybkość chodzenia, jak często się przemieszcza, rozmiar smoczka |
| **Sen i noc** | po ilu minutach bezczynności zasypia, godziny trybu nocnego, piżamka od północy |
| **Zachowanie** | siadanie na oknach, gonienie kursora |
| **Przypomnienia** | woda i przerwa od ekranu: włącz/wyłącz i co ile minut (15–240) |
| **Wydarzenia** | zmęczenie przy słabej baterii, data Twoich urodzin |
| **Dymki** | dymki, częstotliwość, ciekawostki, **Moje ciekawostki → Otwórz plik**, tylko moje ciekawostki |
| **Pory roku** | pora automatycznie albo na sztywno, dodatki sezonowe |
| **Język i system** | polski / angielski / jak w systemie, autostart, przywracanie domyślnych |

**Przypomnienia** liczą tylko czas, gdy dotykasz myszy albo klawiatury. Po 5 minutach z dala od
komputera licznik przerwy zaczyna od nowa (przerwa już była). Gdy smoczek siedzi na oknie albo kursor jest
na innym monitorze, mówi przypomnienie tam, gdzie jest.

**Piżamka** obowiązuje od północy do końca trybu nocnego (domyślnie do 6:00). Urodziny 29 lutego
smoczek obchodzi 28 lutego w latach nieprzestępnych. **Przywróć ustawienia domyślne** nie rusza języka
ani daty urodzin.

## 📝 Własne ciekawostki

Ustawienia → **Dymki** → **Moje ciekawostki** → **Otwórz plik**. Za pierwszym razem aplikacja tworzy plik
z krótką instrukcją i otwiera go w edytorze tekstu:

| System | Plik |
|---|---|
| macOS | `~/Library/Application Support/Iskra/fun-facts.txt` |
| Windows | `%APPDATA%\MacFriend\fun-facts.txt` |

```text
# Linie od # są pomijane.
Mój kot ma na imię Pixel i boi się odkurzacza.
Pierwszy komputer w naszym domu miał 4 MB RAM-u.
```

Jedna ciekawostka w linii (do 300 znaków), kodowanie UTF-8. Po zapisaniu pliku smoczek sam wczyta zmiany.
Własne ciekawostki trafiają do tego samego „worka” co wbudowane; przełącznik **Tylko moje ciekawostki**
zostawia wyłącznie Twoje (gdy plik jest pusty, smoczek wraca do wbudowanych).

## 🪟 Wersja na Windows

Ta sama aplikacja, napisana w Pythonie z Qt (folder [`windows/`](windows)). Rysunek smoczka to
**dokładnie te same kształty i liczby** co w Swifcie, przepisane na `QPainterPath`, a pixel art
powstaje tym samym algorytmem. Dlatego smoczek wygląda identycznie na obu systemach.

| | macOS | Windows |
|---|---|---|
| Gdzie chodzi | nad Dockiem | nad paskiem zadań |
| Ikona z menu | pasek menu | zasobnik obok zegara (dwuklik = **Przywołaj tutaj**) |
| Siadanie na oknach | `CGWindowList` | `EnumWindows` + ramki z DWM |
| Bezczynność | `CGEventSource` | `GetLastInputInfo` |
| Bateria | IOKit (`IOPSCopyPowerSourcesInfo`) | `GetSystemPowerStatus` |
| Język „jak w systemie” | polski, gdy jest na liście języków albo region to Polska | język interfejsu Windows |
| „Ogranicz ruch” | Ustawienia systemowe → Dostępność | Ułatwienia dostępu → Efekty wizualne → **Efekty animacji** |
| Autostart | Elementy logowania | klucz `Run` w rejestrze użytkownika |
| Dane | `UserDefaults` i `~/Library/Application Support/Iskra` | `%APPDATA%\MacFriend` |

Na obu systemach smoczek nie potrzebuje żadnych uprawnień, a kliknięcia poza jego sylwetką trafiają
do programów pod spodem. Można uruchomić tylko jedną kopię programu naraz.

## Rozwiązywanie problemów

- **Nie widać smoczka:** sprawdź menu płomyka → **Pokaż smoczka** albo **Przywołaj tutaj**.
- **Przypomnienia przychodzą za często albo wcale:** Ustawienia → **Przypomnienia** → co ile minut.
  Licznik stoi, gdy nie dotykasz komputera, a przy wyłączonym smoczku (Ukryj / Schowaj na 1 godzinę)
  przypomnień nie ma.
- **Smoczek mówi w złym języku:** Ustawienia → **Język i system** → Język.
- **Własne ciekawostki się nie pojawiają:** sprawdź, czy linie nie zaczynają się od `#` i czy plik jest
  zapisany jako UTF-8. Licznik obok **Otwórz plik** pokazuje, ile ciekawostek smoczek widzi.
- **Za dużo albo za mało ciekawostek:** Ustawienia → **Dymki** → Częstotliwość
  (Rzadko / Czasami / Często) albo przełącznik **Opowiadaj ciekawostki o świecie**.
  Ciekawostkę na życzenie wywołasz z menu: **Powiedz ciekawostkę 💡**.
- **Windows: nie widać ikony w zasobniku:** kliknij strzałkę **^** obok zegara. Ikonę możesz przeciągnąć
  na pasek, żeby była zawsze widoczna.
- **Windows: smoczek nie goni kursora:** w Windowsie są wyłączone **Efekty animacji** (Ułatwienia dostępu →
  Efekty wizualne). Wtedy smoczek ma mniej animacji, tak samo jak przy „Ogranicz ruch” na Macu.
- **macOS: „resource fork, Finder information, or similar detritus not allowed”** przy budowaniu:
  folder projektu leży w iCloud Drive (Biurko lub Dokumenty), a `-derivedDataPath` wskazuje do środka
  projektu. Użyj domyślnego DerivedData albo `./scripts/install.sh`, który buduje w folderze tymczasowym.
- **macOS: „xcodebuild: error: tool 'xcodebuild' requires Xcode”:** wykonaj
  `sudo xcode-select -s /Applications/Xcode.app`.
- **macOS: aplikacja przekazana komuś jako plik .app się nie otwiera:** jest podpisana lokalnie (ad hoc).
  Najprościej, żeby ta osoba pobrała ją z Releases albo zbudowała sama.

## Budowanie ze źródeł

### macOS

**Wymagania:** macOS 14 (Sonoma) lub nowszy, **Xcode 15** lub nowszy (projekt testowany na Xcode 26.1).
Bez zewnętrznych zależności i kont deweloperskich.

```bash
git clone https://github.com/SmileyyPK/MacFriend.git
cd MacFriend
./scripts/install.sh
```

Skrypt zbuduje wersję Release, skopiuje `MacFriend.app` do folderu **Aplikacje** (albo do
`~/Applications`, jeśli brak uprawnień) i ją uruchomi.

**W Xcode:** otwórz `MacFriend.xcodeproj`, wybierz schemat **MacFriend** i naciśnij **⌘R**.

**Z terminala:**

```bash
xcodebuild -project MacFriend.xcodeproj -scheme MacFriend -configuration Release build
open ~/Library/Developer/Xcode/DerivedData/MacFriend-*/Build/Products/Release/MacFriend.app
```

Plik `MacFriend.xcodeproj` powstał z `project.yml` narzędziem
[XcodeGen](https://github.com/yonaskolb/XcodeGen). Po dodaniu nowych plików: `xcodegen generate`.

### Windows

**Wymagania:** Python 3.12.

```powershell
cd windows
py -3.12 -m venv .venv
.venv\Scripts\activate
pip install -r requirements-dev.txt
python -m macfriend          # uruchomienie
python -m pytest             # testy
pip install pyinstaller
python packaging\build.py    # dist\upload\MacFriend-Windows.exe
```

Testy (81) sprawdzają: geometrię smoczka zgodną ze Swiftem, rysowanie każdej kombinacji różków, ogona
i dodatków, pixel art (tylko pełne albo przezroczyste piksele, ograniczone kolory, kontur), wczytywanie
plików smoczków z Maca, fizykę (odbicie, lądowanie na podłodze i oknach, skok po paraboli), zasłonięte
fragmenty okien, ustawienia, tryb nocny i pory roku, maszynę stanów (głaskanie, sen, radość, gonienie
kursora), przypomnienia (liczenie tylko czasu pracy, podejście do kursora), słabą baterię, piżamkę,
urodziny (także 29 lutego), własne ciekawostki z pliku, wersję angielską oraz edytor i Ustawienia. Budowanie `.exe` kończy się testem spakowanego programu: rysuje
smoczka i sprawdza czcionki.

### Wydawanie nowej wersji

Workflow [`release.yml`](.github/workflows/release.yml) buduje uniwersalną aplikację na Maca
(Apple Silicon + Intel) oraz `.exe` na Windowsa i publikuje `MacFriend-macOS.zip`
i `MacFriend-Windows.exe` w Releases:

```bash
git tag v1.2.1
git push --tags
```

Uruchomienie ręczne (**Actions → release → Run workflow**) tylko buduje, bez publikowania.

### Odinstalowanie

**macOS:** menu płomyka → **Zakończ**, usuń `MacFriend.app` z Aplikacji, a ustawienia i wygląd smoczka
usuniesz poleceniami:

```bash
defaults delete pl.macfriend.Iskra
rm -rf ~/Library/Application\ Support/Iskra
```

**Windows:** w Ustawieniach wyłącz autostart, potem ikona w zasobniku → **Zakończ**, usuń
`MacFriend-Windows.exe` i folder `%APPDATA%\MacFriend` (wpisz to w pasku adresu Eksploratora).

## Architektura

```
Iskra/                              // wersja na Maca (Swift)
├── IskraApp.swift                  // @main, MenuBarExtra, okna Edytora i Ustawień
├── AppModel.swift                  // wspólny stan: ustawienia, wygląd, mózg, okno
├── Pet/
│   ├── PetWindowController.swift   // NSPanel, pętla ruchu, mysz, hit-testing, siadanie na oknach
│   ├── PetBrain.swift              // maszyna stanów, decyzje z wagami, timery, dymki
│   ├── PetPhysics.swift            // grawitacja, podłoga, ściany, lądowanie na oknach
│   ├── PetRootView.swift           // SwiftUI nad smoczkiem: dymek i cząsteczki
│   ├── FunFacts.swift              // ciekawostki PL/EN + własne z pliku, losowanie bez powtórek
│   ├── Reminders.swift             // liczniki przypomnień i teksty zdarzeń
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
└── Support/IdleMonitor.swift, Season.swift, Persistence.swift, UpdateChecker.swift (aktualizacje z GitHuba),
            Localization.swift (tr("pl", "en")), PowerMonitor.swift (bateria)

windows/                            // wersja na Windows (Python + PySide6)
├── macfriend/
│   ├── app.py                      // start, ikona w zasobniku, menu, ukrywanie i przywoływanie
│   ├── pet.py                      // przezroczyste okno, pętla ruchu, mysz, siadanie na oknach
│   ├── brain.py                    // ta sama maszyna stanów, wagi i dymki co PetBrain.swift
│   ├── physics.py                  // grawitacja, podłoga, ściany, lądowanie na oknach
│   ├── drawing.py                  // wszystkie części smoczka (QPainterPath) i gładki rysunek
│   ├── pixel.py                    // pixel art (numpy) i smoczek z warstw z animacjami „klatkowymi”
│   ├── effects.py                  // iskierki, dym, serduszka, śnieg, pikselowy dymek
│   ├── appearance.py               // model wyglądu zgodny z JSON-em z Maca, presety, losowanie
│   ├── store.py                    // ustawienia, wygląd i presety w %APPDATA%\MacFriend
│   ├── system.py                   // WinAPI: okna, bezczynność, bateria, efekty animacji, kliknięcia, autostart
│   ├── reminders.py                // liczniki przypomnień i teksty zdarzeń
│   ├── i18n.py                     // język: tr("pl", "en")
│   ├── editor.py, settings_window.py, theme.py
│   ├── updates.py                  // sprawdzanie aktualizacji (GitHub Releases)
│   └── funfacts.py                 // te same 92 ciekawostki (PL i EN) + własne z pliku
├── tests/                          // pytest
└── packaging/                      // PyInstaller → MacFriend-Windows.exe
```

**Rysunek.** Każda część smoczka to ścieżka w przestrzeni projektowej 100×100. Nie ma żadnych plików
graficznych. Ten sam kod rysuje smoczka w edytorze (gładko, z płynnymi animacjami) i na pulpicie
(każda część osobno, w małej rozdzielczości, jako pixel art).

**Pixel art.** Każda część jest rysowana w płótnie o szerokości 52 pikseli i „czyszczona”: piksel jest albo
pełny, albo przezroczysty (próg alfy), kolory są ograniczone do 8 poziomów na kanał, a wokół kształtu
powstaje kontur z przyciemnionego koloru sąsiada. Po powiększeniu bez wygładzania piksele są ostre.
Animacje to dwie klatki na zmianę, a krok i przesunięcia nóżek są zaokrąglane do całych pikseli.

**Ciekawostki.** Lista jest losowana „z worka” (bez powtórek). Pętla dymków co kilka minut wybiera
ciekawostkę (ok. 75%) albo zwykłe zdanie. Czas wyświetlania zależy od długości tekstu (6–14 s).

**Okno.** Przezroczyste okno bez ramki, zawsze na wierzchu, tylko trochę większe od smoczka.
Kliknięcia w przezroczyste miejsca przechodzą do programu pod spodem, dopóki kursor nie znajdzie się
nad sylwetką smoczka (elipsa głowy i tułowia). Na Macu to `ignoresMouseEvents`, na Windowsie
styl okna `WS_EX_TRANSPARENT`.

**Ruch.** Pozycja smoczka to punkt między stopami. Pętla 60 kl./s działa **tylko** podczas chodzenia,
gonienia, skoku i spadania. Podłoga to dolna krawędź obszaru roboczego ekranu (nad Dockiem albo paskiem
zadań). Smoczek przenosi się na monitor, na którym jest kursor.

**Siadanie na oknach.** Aplikacja czyta wyłącznie prostokąty zwykłych okien (na Windowsie: widocznych,
niezminimalizowanych i nie z innego pulpitu wirtualnego) i odejmuje fragmenty krawędzi zasłonięte przez
okna wyżej w stosie. Nigdy nie czyta tytułów ani zawartości okien. Siedząc na oknie, smoczek co sekundę
sprawdza, czy okno nadal tam jest. Gdy okno się rusza, sprawdza częściej i „jedzie” razem z nim.
Gdy okno zniknie albo zostanie zasłonięte, smoczek spada.

**Zachowanie.** Maszyna stanów: `idle`, `walking`, `sitting`, `sittingOnWindow`, `chasingCursor`,
`sleepy`, `sleeping`, `held`, `falling`, `celebrating`, `petted`. Przejścia są losowane z wagami
(w dzień z `idle`: 65% chodzenie, 15% siadanie, 8% skok na okno (gdy włączony), 5% ziewnięcie,
7% rozglądanie się; wieczorem i przy słabej baterii więcej siadania i ziewania). Co 5 s smoczek sprawdza
bezczynność użytkownika, liczniki przypomnień, piżamkę i urodziny, a co 30 s baterię.

**Przypomnienie.** Gdy licznik dojdzie do celu, a smoczek odpoczywa albo spaceruje, idzie (1,8× szybciej)
na podłogę obok kursora, od swojej strony, odwraca się do niego i mówi przypomnienie przez 9 s. Złapany,
w locie albo w trakcie gonitwy czeka na lepszą chwilę.

**Języki.** Każdy tekst jest zapisany parą `tr("po polsku", "in English")`. Zmiana języka w Ustawieniach
od razu przebudowuje okna i menu, a nowe dymki są już w nowym języku.

## Prywatność i bezpieczeństwo

- Jedyne połączenie to sprawdzenie aktualizacji: jedno zapytanie do `api.github.com` o najnowsze wydanie,
  bez żadnych Twoich danych. Bez internetu smoczek działa normalnie. Automatyczne sprawdzanie wyłączysz
  zmienną środowiskową `SMILEYY_NO_UPDATE_CHECK=1`.
- Nie wymaga uprawnień **Dostępności** ani **Nagrywania ekranu** (macOS) ani uprawnień administratora (Windows).
- Nie odczytuje tytułów ani zawartości okien innych aplikacji, tylko ich prostokąty.
- Data urodzin, poziom baterii i własne ciekawostki zostają na komputerze: nic z tego nie jest nigdzie
  wysyłane. Stan baterii jest odczytywany bez żadnych uprawnień.
- Szanuje systemowe ograniczenie animacji: wyłącza animacje ciągłe (zostaje mruganie),
  rzadziej chodzi i nie goni kursora.

## Wymiana smoczkami

W edytorze: **Eksportuj do pliku…** zapisuje smoczka jako `.json`, a **Importuj z pliku…** wczytuje go
i dodaje do presetów. Plik ma ten sam format na Macu i na Windowsie, więc smoczka zrobionego na jednym
systemie wczytasz na drugim. Importowane wartości są przycinane do bezpiecznych zakresów, a brakujące
pola dostają wartości domyślne.

## Licencja

[MIT](LICENSE): możesz używać, zmieniać i rozpowszechniać ten kod, jeśli zostawisz informację o autorze.

Czcionki [Space Grotesk](https://github.com/floriankarsten/space-grotesk) i
[JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) są na licencji SIL Open Font License
(pliki licencji w `Iskra/Resources/Fonts` i `windows/macfriend/assets/fonts`).

---

<p align="center">Zrobione przez <a href="https://smileyypk.github.io">Smileyy</a> · więcej aplikacji na <a href="https://smileyypk.github.io">smileyypk.github.io</a></p>
