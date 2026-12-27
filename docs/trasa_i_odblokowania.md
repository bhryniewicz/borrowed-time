# Trasa, firmy i odblokowania – projekt do omówienia

Stan na 27.12.2026. **Część 1 opisuje grę sprzed zmiany. Część 2 (firmy zmieniają sale) jest odłożona decyzją autora z 27.12 – w grze jej nie ma. Co firmy robią naprawdę, mówi część 6. Część 3 to decyzje autora o długości przebiegu (5 pięter, potem do 8). Stan w grze i tabela pięter: część 7.** Wszystkie liczby w propozycjach są robocze. Nikt nie zagrał jeszcze z tymi zmianami.

**W skrócie**

- Na 1. piętrze nie ma firm. Od 2. piętra na każdym stoi **dokładnie jedna**: NIMB albo Siarka i Synowie. Na 2. piętrze szanse są równe, potem każda podpisana umowa przechyla je w stronę tej firmy (część 6).
- Umowa z firmą to **pakt**: daje przedmioty, perk albo waluty i nie zmienia sal ani cen. Na karcie „Schodzę” widać pieczęć firmy.
- Pomysł, żeby firma układała sale następnego piętra (część 2), jest odłożony.
- Przebieg ma **5 pięter**. Na 5. stoi pierwszy boss fabularny; pokonanie go daną postacią odblokowuje jej na stałe piętra 6–8 (części 3 i 7). Rozwidlenie dróg to dalej tylko propozycja.

**Słowa w tym pliku**

- **Sala** – jedna zwykła fala stworów.
- **Horda** – duża fala z bossem. Na piętrze są dwie: w środku i na końcu.
- **Drzwi firmy** – przystanek z jednymi drzwiami. Można wejść i podpisać jedną umowę albo ominąć.

---

## 1. Jak jest dziś

### Jak powstaje trasa

- Przebieg ma zawsze 3 piętra. Układ wszystkich losuje się na starcie przebiegu.
- Z tego samego ziarna losowego wychodzi zawsze ta sama trasa.
- Każde piętro kończy się hordą. Na ostatnim piętrze stoi tam boss główny, wszędzie indziej mini-boss.

| Co | Piętro 1 | Piętro 2 | Piętro 3 |
| --- | --- | --- | --- |
| Sale | 4–6 | 5–6 | 5–7 |
| Stwory razem, średnio | 99 | 131 | 163 |
| Sklepy na trasie | 1 | 1 (80%) albo 2 (20%) | 1 (70%) albo 2 (30%) |
| Drzwi firm: brak / jedne / dwoje | 20 / 60 / 20% | 15 / 55 / 30% | 10 / 50 / 40% |

Są cztery odmiany sal. Ta sama odmiana dwa razy z rzędu może być tylko zwykła.

| Odmiana | Co to znaczy | Ile takich sal na piętrze 2 |
| --- | --- | --- |
| Zwykła | bez zmian | 52% |
| Rój | mniej stworów, ale wychodzą trójkami | 17% |
| Kapanie | więcej stworów, wychodzą pojedynczo | 18% |
| Elita | mniej stworów, 40% to twardsze sztuki | 14% |

Po mini-bossie w środku piętra gra pyta „Co dalej?”: **Zostaję** albo **Schodzę**. Karta „Schodzę” pokazuje numer piętra, czas na dole i okazje zejścia. O salach na dole nie mówi nic.

### Trzy prawdziwe trasy z symulacji

Grał bot, który decyduje losowo. To sprawdzenie, czy trasa działa, a nie pomiar trudności.

**Przebieg 1 – koniec czasu na 3. piętrze**

- Piętro 1: sala, sala, sala, Sklep, mini-boss, **zejście**
- Piętro 2: sala, sala, drzwi firm, sala, Sklep, sala, mini-boss, **zejście**
- Piętro 3: pięć sal, Sklep, mini-boss, sala, sala… czas się skończył po 8:13

**Przebieg 2 – koniec czasu na 3. piętrze**

- Piętro 1: sala, drzwi firm, sala, sala, mini-boss, sala, sala, Sklep, mini-boss
- Piętro 2: sala, sala, Sklep, sala, drzwi firm, sala, mini-boss, **zejście**
- Piętro 3: sala, sala, Sklep, sala, sala, sala, Sklep, sala, mini-boss… czas się skończył po 9:37

**Przebieg 3 – wygrana po 12:16**

- Piętro 1: sala, drzwi firm, sala, sala, mini-boss, sala, Sklep, mini-boss
- Piętro 2: sala, sala, Sklep, sala, drzwi firm, sala, sala, mini-boss, **zejście**
- Piętro 3: sala, sala, sala, drzwi firm, sala, Sklep, mini-boss, sala, sala, sala, boss główny

W żadnym z trzech przebiegów trasa się nie zepsuła. W dwóch przebiegach drzwi Siarki na 2. piętrze były zamknięte losowo i gra nie mówi dlaczego.

### Dziwne przypadki

Z 5000 wylosowanych tras i z trzech przebiegów powyżej:

1. **Schodząc od razu, łatwo ominąć Sklep na trasie.** Kto zawsze schodzi przy pierwszej okazji, w 27% przebiegów nie trafi na żaden Sklep-przystanek na piętrach 1 i 2. Zakupy są też możliwe poza przystankiem, więc szkoda jest mniejsza, niż wygląda.
2. **Nuda.** Na 17–25% pięter stoją co najmniej trzy zwykłe sale z rzędu. Na 6% pierwszych pięter wszystkie sale są zwykłe.
3. **Nie zawsze są drzwi firm.** W 3% przebiegów nie ma ich ani na 1., ani na 2. piętrze.
4. **Kończą się perki po hordach.** W puli są tylko 4. W przebiegu 3 wybór malał: 3, 3, 2, 1.
5. **Pierwszy boss nic nie odblokowuje.** Daje Udziały i odznakę klasy, ale gra potem wygląda tak samo.

---

## 2. Firmy a sale – ODŁOŻONE

**Autor, 27.12.2026: umowa ma być paktem, na razie bez większego wpływu na grę.** Tego, co niżej, nie ma w grze. Wyjątkiem jest ostatni wiersz tabeli zmian (zamknięte drzwi rywala) i pieczęć na karcie „Schodzę”. Opis zostaje na później.

### Zasada

**Piętro niżej urządza firma, z którą trzymasz.**

- „Trzymasz” z firmą, z którą podpisałeś **ostatnią ważną** umowę.
- Jedna ważna umowa z tą firmą to **poziom 1**, dwie lub więcej to **poziom 2**.
- Bez umowy piętro losuje się jak dziś.
- Podpis u drugiej firmy przełącza na nią. Umowy z obiema naraz są dozwolone, ale trasę ustala ostatnia.
- Gdy kontroler unieważni umowę, przestaje się liczyć dla następnych pięter. Piętro, na którym już stoisz, się nie zmienia.
- Firma działa od 2. piętra w dół. Umowa z ostatniego piętra nie ma już czego zmienić i druk to mówi.

### Dwie nowe odmiany sal

| Sala | Firma | Co jest w środku |
| --- | --- | --- |
| **Cicha zmiana** (nazwa robocza) | NIMB | 30% mniej stworów, o połowę słabsze ataki na pułapki (tam, gdzie stwory w ogóle atakują), zwykła zapłata |
| **Akord** (nazwa robocza) | Siarka | 30% więcej stworów, wychodzą szybciej, **podwójna zapłata**: 100 Krwi i 2 Zawory zamiast 50 i 1 |

Liczba tych sal jest **pewna**, a nie losowa. Dzięki temu można ją napisać na karcie.

### Co dokładnie się zmienia

Pierwsze cztery wiersze to wagi losowania pozostałych sal: im większa liczba, tym częściej wypada.

| | Bez umowy | NIMB 1 | NIMB 2 | Siarka 1 | Siarka 2 |
| --- | --- | --- | --- | --- | --- |
| Waga: zwykła | 5 | 5 | 5 | 3 | 2 |
| Waga: rój | 2 | 0,5 | 0 | 3 | 3 |
| Waga: kapanie | 2 | 2 | 2 | 2 | 2 |
| Waga: elita | 1,5 | 0,5 | 0 | 3 | 4 |
| **Pewne sale firmy** | – | **2 ciche** | **3 ciche** | **2 akordy** | **3 akordy** |
| Dodatkowa sala | – | – | – | – | +1 |
| Sklep przed mini-bossem | losowo | na pewno | na pewno | losowo | losowo |
| Ceny na tym piętrze | – | −10% | −20% | – | – |
| Naprawa pułapek na wejściu | – | – | wszystkie, za darmo | – | – |
| Kontrola | tylko z automatu | tylko z automatu | tylko z automatu | tylko z automatu | **zapowiedziana, przed ostatnią hordą** |
| Drzwi tej firmy | losowo | zawsze otwarte | zawsze otwarte | zawsze otwarte | zawsze otwarte |
| Szansa, że drzwi rywala są zamknięte | 12,5% | 25% | 50% | 25% | 50% |

- Zwykłe sale zostają też u Siarki, żeby między trudnymi był oddech.
- Zniżka NIMB dodaje się do umowy „ceny −30%”. Przy poziomie 2 daje to razem −50% – do sprawdzenia, czy nie za mocno.
- Zapowiedziana kontrola działa jak dzisiejsza: unieważnia jedną umowę i daje do wyboru rozporządzenie. Różnica: widać ją na trasie i można się przygotować.
- Samo podnoszenie Podejrzenia nie wystarczy. W pomiarze z 26.12 dawało tylko 0,1–0,2 dodatkowej wizyty kontrolera na przebieg i prawie nic nie kosztowało.

### Jak duża to różnica

Policzone na modelu losowania, po 20 000 pięter nr 2 na wariant. Model dla dzisiejszych ustawień zgadza się z prawdziwym generatorem. To sam układ, bez walki.

| Średnio na piętrze 2 | Bez umowy | NIMB 1 | NIMB 2 | Siarka 1 | Siarka 2 |
| --- | --- | --- | --- | --- | --- |
| Sale | 5,5 | 5,5 | 5,5 | 5,5 | 6,5 |
| Sale rój, elita i akord | 1,7 | 0,4 | 0 | 3,8 | 5,1 |
| Stwory bez hord | 81 | 75 | 71 | 89 | 91 |
| Krew za wszystkie fale | 575 | 575 | 575 | 675 | 775 |
| Sklep przed mini-bossem | 53% | 100% | 100% | 53% | 56% |

- Kto schodzi zaraz po mini-bossie, i tak trafi na salę firmy: w 95–96% przypadków na poziomie 1, zawsze na poziomie 2.
- **Ryzyko:** w pomiarze z 26.12 dobry gracz zarabiał na Siarce więcej niż na NIMB, a tu Siarka dostaje jeszcze więcej Krwi. Przed włączeniem trzeba porównać „zawsze NIMB”, „zawsze Siarka” i „nigdy”.

**To samo piętro 2 w trzech wersjach** (przykład z modelu, nie z gry; w nawiasie liczba stworów):

- Bez umowy: rój (8), zwykła (12), zwykła (13), elita (11), zwykła (15), drzwi firm, mini-boss, rój (13), Sklep, horda
- NIMB 2: zwykła (10), **cicha (8)**, drzwi firm, **cicha (9)**, kapanie (17), **cicha (10)**, Sklep, mini-boss, zwykła (17), horda
- Siarka 2: zwykła (8), zwykła (10), **akord (13)**, rój (9), **akord (17)**, drzwi firm, mini-boss, **akord (17)**, Sklep, rój (11), **kontrola**, horda

### Gdzie gracz to widzi

Ten sam znaczek firmy stoi w czterech miejscach:

1. **Na umowie, przed podpisem.** Nowy wiersz: „Piętro niżej: 2 ciche zmiany, Sklep przed mini-bossem, ceny −10%”.
2. **Na karcie „Schodzę”.** Znaczek firmy i to, co czeka: liczba sal każdej odmiany, Sklepy, drzwi firm, kontrola. Bez umowy karta pokazuje to samo, tylko bez znaczka.
3. **Na pasku trasy.** Znaczek na każdej sali firmy, na jej Sklepie i na kontroli. Dymek mówi dlaczego: „Akord. Podwójna zapłata: 100 Krwi. Bo podpisałeś: Zaliczka (Siarka i Synowie)”.
4. **Na zamkniętych drzwiach rywala.** „Zamknięte: trzymasz z Siarką”.

Karty nadal są dwie: Zostaję i Schodzę. Osobnych drzwi do każdej sali w grze nie ma, więc rolę „znaczka na drzwiach” pełni pasek trasy.

### Jedna zmiana, bez której to nie zadziała

Drzwi firm muszą stać na **każdym** piętrze przed pierwszą okazją zejścia. Dziś brakuje ich tam na 20 / 15 / 10% pięter (1 / 2 / 3). Nowe wagi dla jednych i dwojga drzwi: 80 / 20, 65 / 35, 55 / 45%.

---

## 3. Długość przebiegu i odblokowania – DECYZJE AUTORA

Decyzje z 27.12.2026. Wcześniejsza propozycja (3 piętra na start) odpada.

### Zasady

- **Minimum to 5 pięter.** Tyle ma każdy przebieg.
- **Na 5. piętrze stoi pierwszy boss fabularny.** Daje kawałek lore i pieczątkę. Bossowie na piętrach 1–4 to mini-bossowie.
- **Głębia sięga na razie 8. piętra.** Co stanie dalej i jacy bossowie, autor ustali później.
- **Po bossie 5. piętra gracz wybiera:** „Zamykam zlecenie” (wygrana) albo „Schodzę głębiej”. Przy pierwszej wygranej daną postacią wyboru nie ma, zlecenie się kończy.
- **Firmy to pakt.** Dają przedmioty, perki albo waluty i wpływ na późniejsze ścieżki. Nie dają questów.

### Co z tego jest w grze

| Decyzja | Stan |
| --- | --- |
| 5 pięter, potem do 8 | działa |
| Boss na 5. otwiera piętra 6–8, druga kartka raportu pisze „Odblokowano: piętra 6–8” z imieniem postaci | działa |
| Wybór „Zamykam zlecenie” / „Schodzę głębiej” | działa |
| Pieczątka za bossa | tylko w zapisie, gracz jej nie widzi |
| Lore za bossa | działa: druga kartka raportu z wpisem (`LORE_BOSS_5`) i pieczątką, po pierwszym pokonaniu daną postacią |
| Głębia otwiera się osobno dla każdej postaci | działa |
| Na 1. piętrze nie ma firm, od 2. stoi na każdym dokładnie jedna | działa |
| Trudny poziom dopiero po pokonaniu wszystkich bossów daną postacią | działa w zasadach; ekran wyboru nie pokazuje jeszcze powodu |
| Trzy znaki klasy: bez umów, z NIMB, z Siarką | działa: karta postaci, obok odznaki ukończenia; niezdobyte są blade, dymek mówi, za co są |
| Koszt czasu z druku nie przechodzi na następne piętro | działa |
| Mnożnik Udziałów za poziom trudności tylko za wykonane zlecenie | działa |

Sześć ostatnich wierszy pochodzi z odpowiedzi autora zapisanych w `docs/decyzje_gameplay.md`, „Runda 27.12 (9)”.

### Czy da się to dziś wygrać

**W pomiarze nie.** Najlepszy bot (`budowniczy`) nie przeszedł 5 pięter ani razu na 20 żyć. Inne prace zmieniały w tym czasie kod gry, więc liczby są orientacyjne.

| | 3 piętra (przed zmianą) | 5 pięter |
| --- | --- | --- |
| Wygrane | 4 z 8 | **0 z 20** |
| Dokąd doszedł | 3. piętro | 19 razy 4., raz 5. |
| Czas życia, mediana | 14:32 | 21:36 (od 18:37 do 27:56) |
| Dlaczego koniec | 4 razy brak czasu | 20 razy zepsute wszystkie Maszyny |

Próby zmian, po 4 życia, tylko w pamięci. Wygranych było 0 w każdej:

- słabsi bossowie na 4. i 5. piętrze: dalej koniec na 4.;
- naprawa Maszyn za pół ceny: wszystkie życia doszły do 5.;
- naprawa za pół ceny i Maszyny z 200 zamiast 100 życia: wszystkie doszły do 5.

Bossa 5. piętra i pięter 6–8 żaden bot nie zobaczył. Sprawdzają je tylko testy i przejście z pomijaniem fal.

---

## 4. Pytania do autora

1. **Czym ułatwić 4. i 5. piętro?** Rekomendacja: zacząć od naprawy Maszyn za pół ceny, bo tylko próby z tą zmianą doprowadziły boty do 5. piętra. To nie wystarczy do wygranej, więc potem trzeba stroić dopływ Zaworów i atak stworów od 4. piętra.
2. **Czy śmierć na piętrach 6–8 ma zostawiać wygraną z 5.?** Rekomendacja: tak, i tak jest teraz. Inaczej schodzenie głębiej się nie opłaca. Zerwanie zlecenia odbiera wygraną, ale pieczątka zostaje.
3. **Gdzie pokazać lore i pieczątkę?** Rekomendacja: na raporcie końcowym. Po pierwszym pokonaniu bossa wjeżdża druga kartka z tekstem, a na niej odbija się pieczątka.
4. **Czy wygrana na 8. piętrze ma dawać dodatkowe Udziały?** Dziś nie daje nic ponad zwykłą wygraną. Rekomendacja: tak, drugi raz premia za zlecenie (roboczo +15).
5. **Czy na 8. piętrze ma stać osobny boss?** Dziś to ten sam Audytor generalny z życiem ×1,5. Rekomendacja: tak, ale dopiero gdy 5 pięter da się wygrać.

---

## 5. Kontrakt wdrożenia części 2 – ODŁOŻONY

**Ten kontrakt nie opisuje obecnej gry** – patrz część 6.

Dla programistów. Nazwy pól są propozycją. Nic z tego jeszcze nie istnieje, chyba że napisano inaczej.

### Dane – `data/balance.json`

Nowa sekcja `phase.route.gen.firms`:

```json
"firms": {
  "enabled": true,
  "from_floor": 2,
  "nimbus": [
    {"weights": {"swarm": 0.5, "elite": 0.5}, "rooms": {"quiet": 2}, "battles_add": 0,
     "shop_before_mini": true, "inspection": false, "rival_closed_chance": 0.25,
     "effects": [{"type": "stat_mod", "stat": "price_mult_all", "op": "mult", "value": 0.9}]},
    {"weights": {"swarm": 0, "elite": 0}, "rooms": {"quiet": 3}, "battles_add": 0,
     "shop_before_mini": true, "inspection": false, "rival_closed_chance": 0.5,
     "effects": [{"type": "stat_mod", "stat": "price_mult_all", "op": "mult", "value": 0.8},
                 {"type": "machines_repair_all"}]}
  ],
  "sulphur": [
    {"weights": {"standard": 3, "swarm": 3, "elite": 3}, "rooms": {"piecework": 2}, "battles_add": 0,
     "shop_before_mini": false, "inspection": false, "rival_closed_chance": 0.25, "effects": []},
    {"weights": {"standard": 2, "swarm": 3, "elite": 4}, "rooms": {"piecework": 3}, "battles_add": 1,
     "shop_before_mini": false, "inspection": true, "rival_closed_chance": 0.5, "effects": []}
  ]
}
```

- Wiersz listy to poziom (1, 2); wyższy poziom bierze ostatni wiersz. `weights` nadpisuje wagi szablonów, brak wpisu = waga zwykła.
- Nowe wpisy w `phase.route.gen.templates`. Pole `firm` wyłącza szablon ze zwykłego losowania:
  - `quiet`: `{"firm": "nimbus", "count_mult": 0.7, "attack_mult": 0.5}`
  - `piecework`: `{"firm": "sulphur", "count_mult": 1.3, "spawn_every_s": 3, "pay_mult": 2}`
- Zmiana istniejącego pola `phase.route.gen.event.count`: `[[0, 0.8, 0.2], [0, 0.65, 0.35], [0, 0.55, 0.45]]`.
- Bez umowy obowiązuje dalej `side_deals.doors.single_chance` (0,25 na jedne zamknięte drzwi, czyli 12,5% na daną firmę).
- Uwaga: część zwykłych sal na piętrach 2–3 ma dziś atak 0, więc `attack_mult` działa tylko w pozostałych. Pewne jest mniej stworów.

### Logika

1. **Stan firmy** liczy się z istniejącego `Run.side_deals.signed`: firma ostatniego wpisu i liczba wpisów tej firmy. Bez nowego pola w zapisie.
2. **Start życia** losuje bazę wszystkich pięter jak dziś i zapamiętuje stan strumienia `route` przed każdym piętrem.
3. **Otwarcie „Co dalej?”** cofa strumień do stanu zapamiętanego dla piętra niżej i losuje je z wariantem firmy. Wynik trafia do `floor_plans[depth]`, więc karta pokazuje dokładnie to, co będzie. Po „Zostaję” i nowej umowie losuje się ponownie z tego samego stanu.
4. Skutek: to samo ziarno i te same umowy dają tę samą trasę. Bez umów trasa jest taka jak wylosowana na starcie.
5. **Wejście na piętro** zdejmuje efekty poprzedniego piętra i nakłada `effects` ze źródłem `floor_firm:<id>`.
6. **Zapłata** za salę mnoży `phase.wave_pay.wave` przez `pay_mult` wpisu.
7. **Kontrola** z trasy rusza przy wejściu w `HORDE_READY` ostatniej hordy, omija bezpieczniki automatu i liczy się do `max_per_floor`.
8. Przy stałym planie (`phase.route.random` = false) albo wyłączonym `firms.enabled` wszystko działa jak dziś.

### Snapshot

| Pole | Zawartość |
| --- | --- |
| `run.phase.floor_firm` | `{firm, level, because}`; `because` = id umowy, `{}` = zwykłe piętro |
| `run.phase.offer.next_floor` | `{firm, level, because, rooms {szablon: liczba}, waves, shops, events, inspection, price_mult, repair}` |
| `run.phase.route[]` – nowe pola węzła | `firm`, `because`, `pay_mult`, `inspection` |
| `run.side_deals.route` | `{firm, level, because}` – co obowiązywałoby dla piętra niżej teraz |
| `run.side_deals.offer.deals[].route_after` | `{firm, level, rooms, battles_add, shop_before_mini, inspection, price_mult, repair}`; `{}` na ostatnim piętrze |
| `run.side_deals.doors[].why` | nowa wartość `door_rival` obok `door_closed` i `door_empty` |

### Zdarzenia

| Zdarzenie | Kiedy i co niesie |
| --- | --- |
| `floor_generated` (istnieje) | bez zmian: baza wszystkich pięter na starcie życia |
| `floor_rerouted` (nowe) | przy wejściu na piętro firmy: pola `floor_generated` + `firm`, `level`, `because` |
| `descend_offered` (istnieje) | dochodzi `next_floor` |
| `wave_paid` (istnieje) | dochodzi `pay_mult`, `firm` |
| `controller_visit` (istnieje) | dochodzi `source`: `reels` albo `route`; z trasy `cells` jest puste |

Nowych akcji gracza nie ma. Zostają `choose_event_door`, `side_deal_accept`, `side_deal_decline`, `stay_floor`, `descend_floor`.

### Zapis

- Nowe pole `PhaseSystem.route_states` (stany strumienia jako tekst) idzie do zapisu życia razem z `floor_plans`.
- Zapis życia sprzed zmiany nie ma tego pola: takie życie dogrywa się bez wpływu firm.
- `Meta` bez zmian, schemat zostaje 11.

### Pliki do zmiany

| Plik | Zmiana |
| --- | --- |
| `data/balance.json` | sekcje powyżej |
| `scripts/autoload/rng.gd` | odczyt i ustawienie stanu jednego strumienia |
| `scripts/autoload/event_bus.gd` | sygnał `floor_rerouted`, opisy pól |
| `scripts/systems/floor_gen.gd` | `make_floor` z wariantem, `_rooms`, `_room` (`attack_mult` mnoży `attack` wpisu), `_pick_template`, `_shops`, `validate` |
| `scripts/systems/phase_system.gd` | `start_life`, `_open_offer`, `offer_json`, `_enter_floor`, `_pay_entry`, `to_json` |
| `scripts/systems/side_deal_system.gd` | stan firmy, `_roll_doors`, `offer_json`, `to_json` |
| `scripts/systems/floor_route.gd` | nowe pola w `nodes` |
| `scripts/systems/controller_visit.gd` | wizyta z trasy |
| `scripts/ui/phase_offer_flow.gd`, `scripts/ui/stay_screen.gd` | wiersze i znaczek na karcie „Schodzę” |
| `scripts/ui/route/route_bar.gd` | znaczek i dymek |
| `scripts/ui/side_deal/side_deal_paper.gd`, `scripts/ui/side_deal/side_deal_doors.gd` | wiersz „Piętro niżej”, napis na drzwiach rywala |
| `locale/strings.csv` | nazwy odmian, dymki, powód `door_rival` |

`phase_system.gd` zmieniają teraz inne prace (PLAY przed falą, panel bojowy). Wdrożenie dopiero po ich zakończeniu.

Nowych grafik nie potrzeba: ikony i pieczęcie obu firm już są. Do sprawdzenia, czy animacja kontrolera zadziała bez pól automatu.

### Testy i pomiar

- To samo ziarno i te same umowy = ta sama trasa; bez umów = baza ze startu; „Zostaję” i nowa umowa = nowy wariant.
- Liczba sal firmy dokładnie z danych; Sklep NIMB zawsze do mini-bossa włącznie.
- Zapowiedź na karcie = to, co stoi na piętrze.
- Zniżka znika po zejściu; wczytanie zapisu w trakcie „Co dalej?” niczego nie zmienia.
- Drzwi rywala zamknięte tak często, jak mówią dane (10 000 prób).
- Pomiar: „zawsze NIMB”, „zawsze Siarka”, „nigdy” na tych samych 30 ziarnach, boty zrównoważony i nowicjusz. Alarm, gdy jedna firma wygrywa wyraźnie częściej albo zawsze daje więcej.

---

## 6. Wdrożone roboczo (27.12.2026)

Na 1. piętrze nie ma firm, od 2. na każdym stoi dokładnie jedna. Umowa z nią to pakt. Liczby są robocze, z walką nikt ich nie zmierzył.

**Co działa**

- Umowa daje to, co stoi na druku: przedmioty, perk albo waluty. Tak jak przed tą zmianą.
- Gracz „trzyma” z firmą z **ostatniej ważnej** umowy. Umowa unieważniona przez kontrolera się nie liczy.
- Na karcie „Schodzę” wisi pieczęć tej firmy, bez dymka. Grafika pieczęci jest tymczasowa.
- Która firma stoi na piętrze, losuje się przy wejściu na nie. Na 2. piętrze szanse są równe: **50% na 50%**. Każda podpisana umowa dodaje swojej firmie **10 punktów** (jedna umowa z Siarką: 60% na 40%). Żadna nie spada poniżej 10%.
- Umowa unieważniona przez kontrolera dalej przechyla szanse, bo gracz ją podpisał.
- Firma, której skończyły się druki, już nie przychodzi. Zamkniętych drzwi nie ma.
- Drzwi stoją najwcześniej przed 2. falą, najpóźniej przed mini-bossem w środku piętra.
- Czas do oddania „za 180 s” przepada, jeśli gracz wcześniej zejdzie na następne piętro. Stały haczyk („co 90 s tracisz 10 s”) działa dalej, bo jego zysk też trwa.

**Czego umowa nie zmienia:** sal, liczby stworów, Sklepów na trasie, zapłaty za fale i kontroli na trasie. Firma nie daje też sama z siebie zniżki ani darmowej naprawy na następnym piętrze. Trasa wylosowana na starcie zostaje taka sama. Same druki mogą dalej dawać na przykład niższe ceny, jeśli tak na nich napisano.

**Na później:** z kim gracz trzyma, jest zapisane w stanie przebiegu. Od tego mają zależeć późniejsze ścieżki, przedmioty i perki. Dziś nic więcej z tego nie korzysta.

**Dla programistów**

- Stan: `run.side_deals.ally` = `{firm, signatures, because}`, `{}` = z nikim. Wynika z zapisanej listy `signed`, więc zapis gry się nie zmienił.
- Karta: `run.phase.offer.firm` (id firmy albo `""`), to samo pole w zdarzeniu `descend_offered`.
- Firma piętra: `run.phase.floor_firm` = `{firm, chance}` (`{}` na 1. piętrze), ta sama w `run.phase.route[].firm` na węźle `event`; `door` wypełnia się po wejściu. Szanse piętro niżej: `run.phase.ahead.firms` = `{nimbus, sulphur}`.
- Liczby: `data/balance.json` → `phase.route.firms` (`from_floor`, `good`, `evil`, `good_chance`, `step`, `min_chance`). Firmy wyłącza `phase.route.event.enabled`.
- Kod: `scripts/systems/floor_firm.gd`, miejsce na trasie `scripts/systems/floor_gen.gd`, drzwi `scripts/systems/side_deal_system.gd`, pieczęć `scripts/ui/stay_card.gd`. Test: `tests/unit/test_floor_firm.gd`. Podgląd: `tests/scenes/floor_firm_probe.tscn`.

---

## 7. Wdrożone roboczo: 5 pięter, potem do 8 (27.12.2026)

Wszystkie liczby są robocze.

**Co widzi gracz**

- Każdy przebieg ma 5 pięter. Na końcu pięter 1–4 stoi mini-boss, na końcu 5. boss główny (Audytor generalny).
- Pierwsze pokonanie go daną postacią kończy przebieg wygraną i na stałe otwiera tej postaci piętra 6–8. Na raporcie końcowym stoi jedna linia: „Odblokowano: piętra 6–8”.
- Od następnego przebiegu tą postacią po bossie 5. piętra gra pyta „Co dalej?”: **Zamykam zlecenie** (wygrana jak dziś) albo **Schodzę głębiej**.
- Na 8. piętrze czeka ten sam boss główny z większym życiem (×1,5).
- Karta zejścia pokazuje nazwę następnego piętra i to, na którym piętrze czeka jaki boss.
- Śmierć na piętrach 6–8 nie odbiera wygranej z 5. piętra. Zerwanie zlecenia odbiera, ale pieczątka bossa zostaje.
- Dwa wyższe poziomy trudności są zamknięte, dopóki postać nie pokona bossa 5. i bossa 8. piętra. Pierwszy poziom jest zawsze otwarty.
- Poziom ukończenia klasy to liczba pokonanych bossów: 0, 1 albo 2. Osobno zbiera się trzy znaki za wygrane zlecenie: bez umów, z umową NIMB, z umową Siarki. Wygrana z umowami obu firm daje oba znaki.
- Mnożnik Udziałów za poziom trudności działa tylko za wykonane zlecenie. Po przegranej Udziały są bez mnożnika.
- Stare zapisy: jeśli głębia była już otwarta, dostaje ją każda postać z wygraną. Wygrane sprzed 5 pięter głębi nie otwierają. Dawna odznaka „bez umów” zamienia się w znak „bez umów”.
- Gdy kończą się perki po hordach, wolne miejsca w wyborze zajmują wypłaty: Krew, Dusze, Zawory.

**Piętra**

| Piętro | Nazwa | Sala | Małe fale (stwory) | Hordy | Życie stworów | Atak stworów | Atak bossów |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Piwnica zakładowa | piwnica | 8–16 | 16, 22 | ×1,0 | 0 | 0 |
| 2 | Archiwum spraw | archiwum | 12–20 | 22, 28 | ×1,9 | 1 | 3, 3 |
| 3 | Kotłownia | kotłownia | 16–24 | 28, 34 | ×3,0 | 1,6 | 5, 6 |
| 4 | Krypta założycieli | krypta | 20–28 | 34, 40 | ×4,3 | 2,2 | 7, 8 |
| 5 | Kaplica zakładowa | kaplica | 24–32 | 40, 46 | ×5,8 | 2,8 | 9, 10 |
| 6 | Dział zwolnień | archiwum | 28–36 | 46, 52 | ×7,5 | 3,4 | 11, 12 |
| 7 | Skarbiec zarządu | krypta | 32–40 | 52, 58 | ×9,4 | 4,0 | 13, 14 |
| 8 | Otchłań | otchłań | 36–44 | 58, 64 | ×11,5 | 4,6 | 15, 16 |

Piętra 1–3 mają te same plany co wcześniej. Wzory przedłużenia, n = numer piętra:

- mała fala = wartość z piętra 1 + 4 × (n − 1); horda = wartość z piętra 1 + 6 × (n − 1)
- życie stworów = 1 + 0,9 × (n − 1) + 0,1 × (n − 1) × (n − 2)
- atak stworów = 1,6 + 0,6 × (n − 3) od piętra 3; atak bossów = 5 + 2 × (n − 3), na końcu piętra o 1 więcej

**Dla programistów**

- Liczba pięter: `data/balance.json` → `phase.floors.base` i `phase.floors.deep`. Czyta je tylko `scripts/systems/run_depth.gd` (`base()`, `deep()`). Życie bossa na dnie: `phase.boss.deep_hp_mult`.
- Plany, nazwy i pule stworów: `data/floors.json`, po jednym wpisie na piętro. Osobnych pól dla ostatniego piętra już nie ma.
- Snapshot `run.phase`: `depths` (piętra tego przebiegu), `floors` = `{base, deep, deep_open}`, `ahead` = `{depth, name, boss, locked, goal {depth, name, boss, boss_name}}` (`{}` na dnie). `offer`: `can_close`, `next_name`, `next_boss`, `goal`.
- Akcja `close_order` („Zamykam zlecenie”); zejście głębiej to zwykłe `descend_floor`.
- Zapis stały, schemat 13: `boss_stamps` {postać: {piętro: ile razy}} – z niego wynika głębia, poziom ukończenia i trudność; `character_goals.marks_by_character` {postać: [znaki]}. Zdarzenie `depth_unlocked`, pola podsumowania `unlocked_floors` = `{from, to, lore_key, character}`, `unlocked_difficulties`, `new_marks`.
- Karta postaci, `characters[]`: `deep_open`, `bosses`, `done_level`, `done_max`, `marks`, `difficulties` (z `locked`, `why`, `locked_key`, `locked_args`). Poziom zamyka `needs_all_bosses` w `difficulty.levels`.
- Wpis lore: tekst `LORE_BOSS_5`. Gra jeszcze nigdzie nie pokazuje jego treści.
- Wypłaty zamiast perków: `phase.reward.supplies`.
- Test: `tests/unit/test_deep_floors.gd`.
