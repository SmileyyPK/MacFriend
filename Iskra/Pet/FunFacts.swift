import AppKit

/// Ciekawostki o świecie, które smoczek opowiada w dymkach: wbudowane (po polsku albo
/// po angielsku) i własne z pliku `fun-facts.txt` w katalogu danych aplikacji.
///
/// Losowanie działa jak „worek”: każda ciekawostka pada raz, dopiero potem worek jest
/// tasowany od nowa — dzięki temu długo nic się nie powtarza.
@MainActor
final class FunFacts {
    private var bag: [String] = []
    /// Z czego napełniono worek (język, tryb, data zmiany pliku) — po zmianie worek się odświeża.
    private var bagSource = ""
    private var cachedCustom: (date: Date?, facts: [String]) = (nil, [])

    /// Następna ciekawostka z worka. `onlyCustom`: tylko własne (gdy plik coś zawiera).
    func next(onlyCustom: Bool = false) -> String {
        let custom = customFacts()
        let useOnlyCustom = onlyCustom && !custom.isEmpty
        let source = "\(Lang.current)|\(useOnlyCustom)|\(custom.count)|\(cachedCustom.date?.timeIntervalSince1970 ?? 0)"
        if source != bagSource {
            bagSource = source
            bag = []
        }
        if bag.isEmpty {
            bag = (useOnlyCustom ? custom : Self.builtIn + custom).shuffled()
        }
        return bag.removeLast()
    }

    /// Ile sekund pokazywać dymek, żeby dało się go spokojnie przeczytać.
    static func readingTime(for text: String) -> Double {
        min(14, max(6, Double(text.count) / 12))
    }

    /// Wbudowane ciekawostki w bieżącym języku.
    static var builtIn: [String] { Lang.current == .en ? english : polish }

    // MARK: - Własne ciekawostki

    static var customFileURL: URL { Persistence.url("fun-facts.txt") }

    /// Własne ciekawostki: jedna w linii, puste linie i linie od „#” są pomijane.
    static func parse(_ text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
            .map { String($0.prefix(300)) }
    }

    /// Czyta plik tylko wtedy, gdy się zmienił.
    func customFacts() -> [String] {
        let url = Self.customFileURL
        let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        guard date != cachedCustom.date else { return cachedCustom.facts }
        let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        cachedCustom = (date, Self.parse(text))
        return cachedCustom.facts
    }

    /// Liczba własnych ciekawostek (do Ustawień).
    static func customCount() -> Int {
        parse((try? String(contentsOf: customFileURL, encoding: .utf8)) ?? "").count
    }

    /// Otwiera plik w edytorze tekstu; za pierwszym razem tworzy go z krótką instrukcją.
    static func openCustomFile() {
        let url = customFileURL
        if !FileManager.default.fileExists(atPath: url.path) {
            try? template.write(to: url, atomically: true, encoding: .utf8)
        }
        NSWorkspace.shared.open(url)
    }

    static let template = """
    # MacFriend: własne ciekawostki · your own fun facts
    # Jedna ciekawostka w linii. Linie zaczynające się od # są pomijane.
    # One fact per line. Lines starting with # are skipped.
    # Zapisz plik, a smoczek zacznie je opowiadać. Save the file and the dragon will tell them.
    #
    # Przykład / example:
    # Mój kot ma na imię Pixel i boi się odkurzacza.

    """

    // MARK: - Wbudowane

    static let polish: [String] = [
        // Zwierzęta
        "Ośmiornica ma trzy serca i niebieską krew.",
        "Płetwal błękitny to największe zwierzę, jakie kiedykolwiek żyło na Ziemi.",
        "Serce płetwala błękitnego waży około 180 kg.",
        "Rekiny pływały w oceanach, zanim na Ziemi pojawiły się drzewa.",
        "Koala śpi nawet 20 godzin na dobę.",
        "Flamingi są różowe przez to, co jedzą: barwniki z alg i drobnych skorupiaków.",
        "Kolibry potrafią latać do tyłu.",
        "Wydry morskie śpią, trzymając się za łapki, żeby nie odpłynąć od siebie.",
        "Odciski palców koali są bardzo podobne do ludzkich.",
        "Paski zebry są niepowtarzalne jak odciski palców.",
        "Pszczoły tańczą, żeby pokazać innym pszczołom drogę do kwiatów.",
        "Na pół kilograma miodu pszczoły odwiedzają około 2 milionów kwiatów.",
        "Delfiny śpią „połową mózgu”, druga połowa czuwa.",
        "Żyrafa ma w szyi tyle samo kręgów co człowiek: siedem.",
        "Gepard potrafi rozpędzić się do ponad 100 km/h.",
        "Sokół wędrowny w locie nurkowym przekracza 300 km/h.",
        "Pingwiny cesarskie nurkują na głębokość ponad 500 metrów.",
        "Słonie rozpoznają siebie w lustrze.",
        "Kruki i wrony potrafią rozwiązywać zagadki i używać narzędzi.",
        "Niesporczaki przetrwają mróz, suszę, a nawet próżnię kosmiczną.",
        "Mrówki nie mają płuc. Oddychają przez maleńkie otworki w ciele.",
        "Motyle czują smak nóżkami.",
        "Ośmiornice zmieniają kolor w ułamku sekundy.",
        "Kangury nie potrafią chodzić do tyłu.",
        "Kot przesypia około dwóch trzecich swojego życia.",
        "Żubr to największy lądowy ssak Europy. Mieszka m.in. w Puszczy Białowieskiej.",
        "Grzyby są bliżej spokrewnione ze zwierzętami niż z roślinami.",
        "Największy znany organizm to grzyb opieńka w Oregonie. Zajmuje około 9 km².",

        // Ciało człowieka
        "Noworodek ma około 300 kości, a dorosły człowiek 206. Część z nich się zrasta.",
        "Najmniejsza kość w ciele, strzemiączko w uchu, ma około 3 mm.",
        "Mózg zużywa około 20% energii całego ciała.",
        "DNA z jednej komórki, rozciągnięte, miałoby około 2 metrów.",
        "Ciało człowieka składa się z około 37 bilionów komórek.",
        "Paznokcie u rąk rosną szybciej niż u nóg.",
        "Mrugamy średnio 15–20 razy na minutę.",
        "Żołądek co kilka dni odnawia swoją wyściółkę.",

        // Kosmos
        "Światło ze Słońca leci do Ziemi około 8 minut.",
        "Doba na Wenus trwa dłużej niż cały wenusjański rok.",
        "Do Jowisza zmieściłoby się ponad 1300 Ziem.",
        "Doba na Jowiszu trwa niecałe 10 godzin.",
        "Księżyc oddala się od Ziemi o około 3,8 cm rocznie.",
        "Ślady butów astronautów na Księżycu mogą przetrwać miliony lat, bo nie ma tam wiatru.",
        "Łyżeczka materii z gwiazdy neutronowej ważyłaby miliony ton.",
        "Zachody Słońca na Marsie są niebieskawe.",
        "Olympus Mons na Marsie jest około 2,5 raza wyższy od Mount Everestu.",
        "W kosmosie panuje cisza: dźwięk nie ma się tam w czym rozchodzić.",
        "Ziemia pędzi wokół Słońca z prędkością około 30 km na sekundę.",
        "Wielkiego Muru Chińskiego nie widać gołym okiem z Księżyca.",

        // Ziemia i przyroda
        "Mount Everest rośnie o kilka milimetrów rocznie.",
        "Rów Mariański ma prawie 11 km głębokości, więcej niż Everest ma wysokości.",
        "Antarktyda to największa pustynia świata. Pustynia to miejsce z małą ilością opadów.",
        "W lądolodzie Antarktydy jest zamknięta większość słodkiej wody na Ziemi.",
        "Kanada ma więcej jezior niż jakikolwiek inny kraj.",
        "Rosja leży w 11 strefach czasowych.",
        "Na Islandii praktycznie nie ma komarów.",
        "Ziemia nie jest idealną kulą. Jest lekko spłaszczona na biegunach.",
        "Na biegunach dzień i noc trwają po mniej więcej pół roku.",
        "Błyskawica jest kilka razy gorętsza niż powierzchnia Słońca.",
        "Zwykła chmura cumulus może ważyć około 500 ton.",
        "Płatki śniegu mają zwykle sześć ramion.",
        "Tęczę widzimy zawsze wtedy, gdy stoimy tyłem do Słońca.",
        "Niektóre bambusy rosną nawet około 90 cm na dobę.",
        "Najstarsze żyjące drzewa, sosny długowieczne, mają ponad 4800 lat.",
        "Wielka Rafa Koralowa to największa budowla stworzona przez żywe organizmy.",
        "Bałtyk jest kilka razy mniej słony niż ocean.",
        "Wisła to najdłuższa rzeka w Polsce. Ma ponad 1000 km.",
        "Najwyższy szczyt Polski to Rysy: 2499 m n.p.m.",
        "W Polsce jest około 7 tysięcy jezior.",

        // Nauka
        "Woda w punkcie potrójnym może jednocześnie wrzeć i zamarzać.",
        "Gorąca woda czasem zamarza szybciej niż zimna. To efekt Mpemby, naukowcy wciąż go badają.",
        "Diament i grafit z ołówka są zbudowane z tego samego pierwiastka: węgla.",
        "Dźwięk w wodzie biegnie ponad 4 razy szybciej niż w powietrzu.",
        "Pomidor to z punktu widzenia botaniki owoc.",
        "Banan to botanicznie jagoda, a truskawka już nie.",
        "Orzeszki ziemne to nie orzechy, tylko rośliny strączkowe, jak groch.",
        "Miód praktycznie się nie psuje, jeśli jest dobrze zamknięty.",
        "Wieża Eiffla latem jest wyższa o kilkanaście centymetrów, bo metal rozszerza się od ciepła.",
        "Kostkę Rubika można ułożyć na ponad 43 tryliony sposobów.",

        // Historia i ludzie
        "Maria Skłodowska-Curie jako jedyna osoba dostała Nagrody Nobla w dwóch naukach: fizyce i chemii.",
        "Mikołaj Kopernik opisał, że to Ziemia krąży wokół Słońca, a nie odwrotnie.",
        "Kleopatra żyła bliżej naszych czasów niż czasów budowy piramidy Cheopsa.",
        "Uniwersytet Oksfordzki jest starszy niż państwo Azteków.",
        "Piramida Cheopsa przez około 3800 lat była najwyższą budowlą świata.",
        "Najstarsze zachowane zdjęcie zrobiono w latach 20. XIX wieku.",
        "Pierwszy komputerowy „bug” to prawdziwa ćma znaleziona w komputerze w 1947 roku.",
        "Pierwszy e-mail wysłano w 1971 roku.",
        "Pierwsze znane igrzyska olimpijskie odbyły się w Grecji w 776 r. p.n.e.",
        "Ziemniaki przypłynęły do Europy z Ameryki Południowej.",
        "Marchewki bywały kiedyś głównie fioletowe i żółte. Pomarańczowe upowszechnili Holendrzy.",

        // Języki
        "Na świecie używa się ponad 7000 języków.",
        "Alfabet hawajski ma tylko 13 liter.",
        "Znak @ po polsku to „małpa”, a po czesku „zavináč”, czyli rolmops."
    ]

    static let english: [String] = [
        "An octopus has three hearts and blue blood.",
        "The blue whale is the largest animal that has ever lived on Earth.",
        "A blue whale's heart weighs about 180 kg.",
        "Sharks swam in the oceans before trees appeared on Earth.",
        "A koala can sleep up to 20 hours a day.",
        "Flamingos are pink because of what they eat: pigments from algae and tiny crustaceans.",
        "Hummingbirds can fly backwards.",
        "Sea otters hold paws while they sleep so they don't drift apart.",
        "Koala fingerprints are very similar to human ones.",
        "A zebra's stripes are as unique as fingerprints.",
        "Bees dance to show other bees the way to flowers.",
        "To make half a kilo of honey, bees visit about 2 million flowers.",
        "Dolphins sleep with \"half a brain\" while the other half stays awake.",
        "A giraffe has as many neck vertebrae as a human: seven.",
        "A cheetah can reach over 100 km/h.",
        "A diving peregrine falcon goes faster than 300 km/h.",
        "Emperor penguins dive deeper than 500 metres.",
        "Elephants recognise themselves in a mirror.",
        "Ravens and crows can solve puzzles and use tools.",
        "Tardigrades survive frost, drought and even the vacuum of space.",
        "Ants have no lungs. They breathe through tiny holes in their bodies.",
        "Butterflies taste with their feet.",
        "Octopuses change colour in a fraction of a second.",
        "Kangaroos can't walk backwards.",
        "A cat sleeps for about two thirds of its life.",
        "The European bison is Europe's largest land mammal. It lives in places like the Białowieża Forest.",
        "Fungi are more closely related to animals than to plants.",
        "The largest known organism is a honey fungus in Oregon. It covers about 9 km².",
        "A newborn has about 300 bones and an adult 206. Some of them fuse together.",
        "The smallest bone in the body, the stirrup in the ear, is about 3 mm long.",
        "The brain uses about 20% of the whole body's energy.",
        "The DNA from a single cell, stretched out, would be about 2 metres long.",
        "The human body is made of about 37 trillion cells.",
        "Fingernails grow faster than toenails.",
        "We blink about 15–20 times a minute.",
        "The stomach renews its lining every few days.",
        "Sunlight takes about 8 minutes to reach Earth.",
        "A day on Venus lasts longer than a whole Venusian year.",
        "More than 1,300 Earths would fit inside Jupiter.",
        "A day on Jupiter lasts less than 10 hours.",
        "The Moon moves about 3.8 cm away from Earth every year.",
        "Astronauts' footprints on the Moon can last millions of years, because there is no wind.",
        "A teaspoon of neutron star matter would weigh millions of tonnes.",
        "Sunsets on Mars are bluish.",
        "Olympus Mons on Mars is about 2.5 times taller than Mount Everest.",
        "Space is silent: sound has nothing to travel through.",
        "Earth races around the Sun at about 30 km per second.",
        "The Great Wall of China is not visible to the naked eye from the Moon.",
        "Mount Everest grows a few millimetres every year.",
        "The Mariana Trench is almost 11 km deep, deeper than Everest is tall.",
        "Antarctica is the largest desert in the world. A desert is a place with very little rainfall.",
        "Most of Earth's fresh water is locked in the Antarctic ice sheet.",
        "Canada has more lakes than any other country.",
        "Russia spans 11 time zones.",
        "There are practically no mosquitoes in Iceland.",
        "Earth is not a perfect sphere. It is slightly flattened at the poles.",
        "At the poles, day and night each last about half a year.",
        "Lightning is several times hotter than the surface of the Sun.",
        "An ordinary cumulus cloud can weigh about 500 tonnes.",
        "Snowflakes usually have six arms.",
        "You always see a rainbow with your back to the Sun.",
        "Some bamboo can grow about 90 cm in a day.",
        "The oldest living trees, bristlecone pines, are more than 4,800 years old.",
        "The Great Barrier Reef is the largest structure built by living things.",
        "The Baltic Sea is several times less salty than the ocean.",
        "The Vistula is the longest river in Poland. It is over 1,000 km long.",
        "Poland's highest peak is Rysy: 2,499 m above sea level.",
        "Poland has about 7,000 lakes.",
        "At its triple point, water can boil and freeze at the same time.",
        "Hot water sometimes freezes faster than cold water. It's called the Mpemba effect and scientists are still studying it.",
        "Diamond and pencil graphite are made of the same element: carbon.",
        "Sound travels more than 4 times faster in water than in air.",
        "Botanically speaking, a tomato is a fruit.",
        "Botanically, a banana is a berry, but a strawberry isn't.",
        "Peanuts aren't nuts but legumes, like peas.",
        "Honey practically never goes bad if it's well sealed.",
        "The Eiffel Tower is about fifteen centimetres taller in summer, because metal expands in the heat.",
        "A Rubik's Cube can be arranged in more than 43 quintillion ways.",
        "Marie Skłodowska-Curie is the only person to win Nobel Prizes in two sciences: physics and chemistry.",
        "Nicolaus Copernicus described how the Earth orbits the Sun, not the other way round.",
        "Cleopatra lived closer to our time than to the building of the Great Pyramid.",
        "Oxford University is older than the Aztec Empire.",
        "The Great Pyramid was the tallest structure in the world for about 3,800 years.",
        "The oldest surviving photograph was taken in the 1820s.",
        "The first computer \"bug\" was a real moth found inside a computer in 1947.",
        "The first e-mail was sent in 1971.",
        "The first known Olympic Games were held in Greece in 776 BC.",
        "Potatoes came to Europe from South America.",
        "Carrots used to be mostly purple and yellow. The Dutch made orange ones popular.",
        "More than 7,000 languages are spoken in the world.",
        "The Hawaiian alphabet has only 13 letters.",
        "In Polish the @ sign is called \"małpa\" (monkey), and in Czech \"zavináč\", a rolled pickled herring."
    ]
}
