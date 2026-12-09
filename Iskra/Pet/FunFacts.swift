import Foundation

/// Ciekawostki o świecie, które smoczek opowiada w dymkach.
///
/// Losowanie działa jak „worek”: każda ciekawostka pada raz, dopiero potem worek jest
/// tasowany od nowa — dzięki temu długo nic się nie powtarza.
@MainActor
final class FunFacts {
    private var bag: [String] = []

    /// Następna ciekawostka z worka.
    func next() -> String {
        if bag.isEmpty { bag = Self.all.shuffled() }
        return bag.removeLast()
    }

    /// Ile sekund pokazywać dymek, żeby dało się go spokojnie przeczytać.
    static func readingTime(for text: String) -> Double {
        min(14, max(6, Double(text.count) / 12))
    }

    static let all: [String] = [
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
}
