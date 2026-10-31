# Kanały pozyskiwania Części – kandydaci (Q-026)

_Projektant perków · 2026-10-24 · dla: autor (Barti), Reżyser, Mechanik_
_Źródło: `docs/research/tematy/czesci-materialy.md` (P1–P8, K1–K20), KONCEPT §6–§8, §10, brief M4. **Wszystkie liczby ROBOCZE.** Nic nie trafia do `data/` ani `strings.csv` przed decyzjami autora (§12 raportu Badacza)._

## Luka

Po M4 jedynym nowym źródłem części są Koperty, a te albo zaleją grę pospolitymi (rachunek Badacza §2.3), albo, przed pierwszą Krwią, nie dadzą nic (martwy punkt §2.2). Brakuje też źródeł, które wynikają z decyzji „zabić czy ocalić” i z zasady „czas = waluta”, a nie z kolejnego licznika.

## Słownik ról (żeby kandydaci działali w wariancie A i B)

| Rola (P1) | Wariant B (role bez scalania) | Wariant A (Złom) |
| --- | --- | --- |
| **paliwo** – zużywa się przy budowie | Łańcuch | Złom |
| **komponent** – przypisany do typu pułapki, wraca przy rozbiórce | Sprężyna (Wyrok), Drut (Próba), później Mechanizm, Fiolka | Drut, Mechanizm, Fiolka |
| **relikwia** – 1 sztuka = 1 pułapka legendarna, tylko od demona | Trybik demona | Trybik demona |

Kotwice wartości do porównań (ROBOCZE, z danych M2/M3): 1 ofiara co 20 s, Wahadło 5 użyć (cykl ok. 100 s), Wahadło daje 1 Duszę i 4 Krwi, Dusza = 40 s piasku, Szara Koperta = 8 Krwi. Budowa traci netto ok. 1 paliwa. Przyjmuję **1 paliwo ≈ 10 s piasku, 1 komponent ≈ 30 s**.

Oznaczenia: **A/B** – działa w wariancie; **[P1]** – wymaga ról części (komponent wraca w 100%).

---

## Kandydaci (16)

### Mechaniczny Bies (pomysł autora, K11) – pięć wariantów do wyboru

Wspólna fikcja: demon czasu ma w piwnicy zardzewiałą kukłę z trybików, sprężyn i cudzych kości. Nakręcona, mieli to, co jej dasz, i wypluwa części. **Proponuję wybrać jeden wariant**, bo pięć maszyn w jednej piwnicy to dokładnie ta mnogość, przed którą ostrzega raport.

#### C01 · Bies-Mielarz / Grinder Fiend — wariant E (nowy) ★ FAWORYT
- **Nośnik:** poziomy Schematu (Mielarz I–III); odkrycie z Karty Schematu (rzadkość 3) albo z perka TRAPS T2.
- **Co robi:** pułapka typu Wyrok, która zamiast Duszy daje części. Ofiara wchodzi w paszczę Biesa, wypadają łańcuchy. **I:** 2 paliwa, 0 Dusz, Krew ×0,5 (2 zamiast 4). **II:** jak I + 1 komponent co 3. ofiarę (licznik na gnieździe). **III:** jak II + 3% szansy na relikwię (szansa na tabliczce). Budowa I: 2 paliwa + 1 komponent + 0:30, trwałość 6. Gracz zawsze widzi cenę: „bez Duszy (−40 s)”.
- **Skąd:** K11 (rozwinięcie wariantu A), P5 (zabicie → paliwo), W3 (źródło z rdzenia gry).
- **A/B:** oba.
- **Od Mechanika:** pole `TrapDef.part_yield: Dictionary[StringName, int]` (części za zabicie), opcjonalnie `part_yield_every: int` (komponent co n-tą ofiarę) i `relic_chance: float`. `soul_yield = 0` i `blood_yield` już istnieją. Efekt przy `victim_died`, dla automatyzacji ta sama ścieżka co Wyrok.
- **Ryzyko:** średnie. Przy dwóch Mielarzach paliwo zalewa grę (2 na ofiarę wobec straty ok. 1 na budowę). Ogranicznik: **1 Mielarz na piwnicę** (flaga `unique` albo limit) i to, że Mielarz nie daje Dusz, czyli nie karmi klepsydry. Przesuwa nastrój demona jak zabicie.
- **Faza:** życia 3–10 (po pierwszych perkach tempa ofiar).
- **Ocena:** najlepszy Bies. Koszt jest czytelny niezależnie od tego, czy Gniazda są wąskim gardłem (płacisz Duszą, nie wolnym slotem), fikcja to czyste „ciało jako waluta”, a implementacja to jedno pole w istniejącej klasie pułapki.

#### C02 · Nakręcany Bies / Wind-up Fiend — wariant C ★ FAWORYT
- **Nośnik:** maszyna w rogu piwnicy, odblokowana perkiem TRAPS T2 (koszt 15 Blizn) albo Kluczem do Warsztatu (KEYS, M8). Poziom II: perk TRAPS T3.
- **Co robi:** przełącznik WŁ/WYŁ. Gdy pracuje, klepsydra leci ×1,2, a Bies co 40 s czasu gry wypluwa 1 paliwo, czyli **ok. 8 s piasku za paliwo** (cena na przycisku: „−8 s / ŁAŃCUCH”). **II:** co 4. zrzut to komponent wybrany przez gracza z poznanych. Stoi w każdej pauzie, nie wymaga klikania poza przełącznikiem.
- **Skąd:** K11 C, K8 (paliwo za piasek), §9.1 raportu („czas jako cena każdego materiału”).
- **A/B:** oba.
- **Od Mechanika:** urządzenie z przełącznikiem (stan w `Run`), mnożnik przez `Hourglass.add_time_mult` (już jest, limit `time_mult_max`), produkcja co n s. Staty: `fiend_time_mult` (1–2, baza 1,2), `fiend_interval_s` (5–600, baza 40). **Opcja:** Nakręcany Bies może **zastąpić zsyp z M6** jako jedno urządzenie (mniej systemów, D-023).
- **Ryzyko:** średnie. Pętla piasek → paliwo → pułapka → Dusza → piasek musi tracić (symulator). Gracz może zapomnieć wyłączyć; dlatego wyłącza się sam przy alarmie.
- **Faza:** życia 4+.
- **Ocena:** najbardziej „nasz” wariant (decyzja czas za materiał, ciągła i jawna). Dobra para z C01: Mielarz zjada Dusze, Nakręcany zjada piasek.

#### C03 · Bies Zębaty / Cogwork Fiend — wariant A
- **Nośnik:** Schemat w Gnieździe (Karta Schematu, rzadkość 3), poziomy I–III.
- **Co robi:** zajmuje Gniazdo, nie przyjmuje ofiar, co 45 s daje 1 paliwo; trwałość 6 zrzutów. II: + komponent co 3. zrzut. III: + 2% szansy na relikwię na zrzut.
- **Skąd:** K11 A (rekomendacja Badacza), Resource Converter z Dome Keepera.
- **A/B:** oba.
- **Od Mechanika:** nowy `TrapDef.kind` (generator, bez ofiary) + timer produkcji.
- **Ryzyko:** średnie–wysokie. **Koszt „zajęte Gniazdo” jest dziś pozorny:** przy 1 ofierze co 20 s i kolejce 1 jedno Wahadło przerabia cały strumień, a drugie Gniazdo często stoi. Bies byłby wtedy darmowym źródłem. Działa dopiero, gdy Gniazda staną się wąskim gardłem (perki tempa ofiar).
- **Ocena:** czytelny, ale słabszy od C01. Trzecie miejsce.

#### C04 · Ścierwojad / Scrap Crawler — wariant B
- **Nośnik:** perk HELPERS T2 (12 Blizn); zajmuje miejsce pomocnika.
- **Co robi:** mechaniczny pająk zbiera złom: +1 paliwa z każdej rozebranej pułapki i +1 paliwa na każde 5 zabitych. **Bez** zacinania się i kopania (raport: zacinanie stanie się obowiązkiem).
- **Skąd:** K11 B, Drillbert/Droneyard.
- **A/B:** oba.
- **Od Mechanika:** nowy typ w `HelperSystem` (pomocnik bez duszy, bez nawrócenia).
- **Ryzyko:** niskie dla ekonomii, ale rola pokrywa się z pomocnikiem Mechanikiem (naprawa) i z perkiem C09.
- **Ocena:** średnia. Ma sens tylko, jeśli Mechanik (pomocnik) nie dostanie tej roli.

#### C05 · Bies Dusznik / Soulgrinder — wariant D
- **Nośnik:** usługa w zakładce DEMON.
- **Co robi:** 1 Dusza → 1 komponent do wyboru, od razu (bez dojrzewania, żeby nie dokładać licznika).
- **Skąd:** K11 D, K9, Rafineria z Cult of the Lamb.
- **A/B:** oba [P1].
- **Od Mechanika:** metoda w `DemonShop`.
- **Ryzyko:** średnie: konkuruje ze sprzedażą Duszy (40 s) i z P8 (Dusza w Schemacie II).
- **Ocena:** niska. Dubluje C01 (też Dusza → części) bez gore i bez decyzji „gdzie wprowadzić ofiarę”. Odradzam.

### Koperty i Karty Losu

#### C06 · Rdzawa Koperta / Rusty Envelope ★ FAWORYT (bezpiecznik M4)
- **Nośnik:** Koperta (`EnvelopeDef`), kupowana za piasek.
- **Co robi:** 45 s piasku → 2 karty, wyłącznie typ PARTS; wagi rzadkości 70/25/5/0/0/0/0. Paliwo w 1–2 kartach na 3, komponent w ok. 1 na 4 (szanse na ekranie). Dostępna od pierwszej sekundy, bez Krwi.
- **Skąd:** bezpiecznik z §12.1a raportu (alternatywa dla K8), P4/K1 w wersji bez nowego systemu.
- **A/B:** oba.
- **Od Mechanika:** **nic nowego**, jeśli `EnvelopeDef` z M4 ma `price_type = SAND` i `allowed_types` (brief M4 to przewiduje, Czarna też jest za piasek). Opcjonalnie pole `price_step` (każda kolejna Rdzawa w tym życiu +15 s), wtedy to dokładnie K8.
- **Ryzyko:** niskie; koszt w piasku jest wprost życiem. Do sprawdzenia, czy nie zastępuje Szarej (Szara ma też Czas, Ofiary, Klątwy i jest za Krew).
- **Faza:** życia 1–5 (potem zastępują ją C01/C02 albo zsyp).
- **Ocena:** najtańsza odpowiedź na martwy punkt w M4: same dane, zero kodu, szanse widoczne jak w każdej Kopercie.

#### C07 · Karty Części M4 (zestaw wg P6) ★ FAWORYT
- **Nośnik:** Karty Losu, typ PARTS, timing INSTANT, efekt `AddParts`.
- **Co robi:** 3 karty zamiast „2× Łańcuch”:
  - **Kłębek Drutu / Coil of Wire** – 1 komponent Próby (rzadkość 2; Szara, Czerwona, Rdzawa).
  - **Sprężyny z Materaca / Mattress Springs** – 2 komponenty Wyroku (rzadkość 2; w A zamiast tego Mechanizm, rzadkość 3).
  - **Wór Złomu / Sack of Scrap** – 6 paliwa (rzadkość 3; tylko Czerwona). Duża paczka w rzadszej Kopercie zamiast drobnicy w Szarej.
- **Skąd:** P6, P2, uwaga z „Co to znaczy dla M4”.
- **A/B:** oba (nazwy kart zależą od wariantu, dlatego czekają).
- **Od Mechanika:** `AddParts` (planned M4) + filtr P2: karta z częścią, której nie wymaga żaden znany schemat, nie trafia do losowania. Propozycja: pole `FateCardDef.requires_part_known: bool` albo sprawdzanie w `EnvelopeSystem` po `AddParts.part`.
- **Ryzyko:** niskie, pod warunkiem że Szara nie ma kart z czystym paliwem w dużej wadze.
- **Faza:** M4, życia 1+.
- **Ocena:** obowiązkowe dla M4, gotowe do zapisu od razu po decyzji A/B.

#### C08 · List z Zleceniem / Demon's Errand
- **Nośnik:** Karta Losu, typ PACT, timing HAND (rzadkość 4; Czerwona, Lakowa). Później też zdarzenie demona (M8).
- **Co robi:** po użyciu z ręki demon stawia jawny cel z terminem, np. „3 Chciwych w Zapadni w 3:00”. Nagroda: 1 komponent do wyboru; w wersji rzadkiej (6) relikwia.
- **Skąd:** K14, zasada „każda relikwia ma drogę bez hazardu” (§11 raportu).
- **A/B:** oba.
- **Od Mechanika:** efekt `StartContract(goal: Dictionary, deadline_s: float, reward: CardEffect)`, licznik celu w `Run`, sygnał ukończenia; UI celu w HUD (Grafik).
- **Ryzyko:** niskie dla ekonomii; to kolejny licznik na ekranie, więc najwyżej 1 zlecenie naraz.
- **Faza:** życia 5+.
- **Ocena:** dobra. Najczystsza droga do relikwii bez hazardu; mocny kandydat na M8.

#### C09 · Zaliczka Demona / Demon's Advance — zależne od P-010
- **Nośnik:** Karta Losu, typ PACT, HAND (rzadkość 5).
- **Co robi:** komponent albo relikwia od razu; po 3:00 klepsydra zabiera 90 s. Pełne warunki na karcie, licznik spłaty w HUD. Nie pojawia się w Kopercie kupionej w alarmie.
- **Skąd:** K19.
- **A/B:** oba.
- **Od Mechanika:** efekt `DeferredSandCost(amount: float, delay_s: float)` + wyświetlenie długu.
- **Ryzyko:** średnie; uczciwe tylko z jawnymi warunkami (spełnione w projekcie).
- **Ocena:** dobra fikcyjnie (pakt z wierzycielem), czeka na decyzję autora.

### Perki za Blizny

#### C10 · Przeszukaj Szczątki / Pick the Remains ★ FAWORYT (ścieżka zabijania)
- **Nośnik:** perk VICTIMS T1, 6 Blizn.
- **Co robi:** zabita ofiara w masce zostawia 1 paliwo z szansą 50% zamiast 25% (szansa na tabliczce ofiary).
- **Skąd:** K2, P5 (zabicie → paliwo zależne od wyglądu: maska = metal).
- **A/B:** oba.
- **Od Mechanika:** reguła P5 (łup przy `victim_died`, pole łupu w `VictimDef`) + stat `kill_scrap_chance` (0–0,9, baza 0,25). Perk: `{"kill_scrap_chance": {"add": 0.25}}`.
- **Ryzyko:** średnie; rośnie razem z Katem (M6). Ogranicza go tempo ofiar i to, że dotyczy tylko masek.
- **Faza:** życia 2–6.
- **Ocena:** paliwo z rdzenia gry, bez kliknięć. Para z C11.

#### C11 · To, co Mieli przy Sobie / What They Carried ★ FAWORYT (ścieżka ocalania)
- **Nośnik:** perk HELPERS T1, 6 Blizn.
- **Co robi:** Ocalały oddaje 2 komponenty zamiast 1; rodzaj zależy od grzechu i widać go przed Próbą („PRZY SOBIE: DRUT”).
- **Skąd:** K3, P5, KONCEPT §7 („Ocaleni przynoszą, co mieli przy sobie”).
- **A/B:** oba.
- **Od Mechanika:** pole `SinDef.gift_part`, efekt przy `victim_survived`, stat `survivor_gift_count` (0–3, baza 1). Perk: `{"survivor_gift_count": {"add": 1}}`.
- **Ryzyko:** niskie; Próba i tak jest wolniejsza i niepewna.
- **Faza:** życia 2–6.
- **Ocena:** wymagana przez zasadę „obie ścieżki”: zabijanie daje paliwo, ocalanie komponenty, a ekonomia części staje się drugą stroną Nastroju Demona.

#### C12 · Złom z Krwią / Bloodied Scrap
- **Nośnik:** perk TRAPS T1, 4 Blizny.
- **Co robi:** rozebrana zepsuta pułapka zostawia +1 paliwa ponad zwrot (przy krwi ograniczonej: „czysty złom”, ten sam efekt).
- **Skąd:** K5, W7.
- **A/B:** oba.
- **Od Mechanika:** stat `dismantle_scrap_bonus` (0–5, krok 1, baza 0). Perk: `{"dismantle_scrap_bonus": {"add": 1}}`.
- **Ryzyko:** niskie: +1 na budowę wyrównuje stratę netto ok. 1 paliwa, więc to kręgosłup, nie nowy styl.
- **Faza:** życia 1–3 (pierwszy zakup).
- **Ocena:** dobry tani perk na start. Zamiast K6 (zob. odrzucone: `refund_ratio` psuje się na `ceil`).

#### C13 · Skrytka pod Podłogą / Loose Floorboard
- **Nośnik:** perk TRAPS T3, 35 Blizn.
- **Co robi:** do 3 części (wybierasz na ekranie Między życiami z tego, co zostało) przechodzi na następne życie.
- **Skąd:** K17, Loop Hero (100/60/30%).
- **A/B:** oba.
- **Od Mechanika:** pole w `Meta` (skrytka) + stat `stash_size` (0–10, krok 1, baza 0).
- **Ryzyko:** średnie: kula śnieżna na starcie życia; mały limit i wysoki tier.
- **Faza:** życia 8+.
- **Ocena:** średnia. Ładna fikcja, ale dokłada decyzję na ekranie Między życiami. Do rozważenia w M5.

#### C14 · Przetop / Melt Down (perk do reguły „nic nie przepada”)
- **Nośnik:** reguła systemu (Mechanik, M4) + perk ENVELOPES T1, 5 Blizn.
- **Co robi:** reguła: karta ponad limit ręki albo duplikat Karty Schematu zamienia się w 2 paliwa zamiast przepadać. Perk: zamiast 2 paliw dostajesz 1 komponent do wyboru.
- **Skąd:** K7, W7, uwaga Badacza do Q7 briefu M4.
- **A/B:** oba [P1 dla perka].
- **Od Mechanika:** reguła przy pełnej ręce i duplikacie + stat `overflow_part_mode` albo dwa staty (`overflow_fuel` 0–5, `overflow_component` 0–2).
- **Ryzyko:** niskie; usuwa frustrację pełnej ręki.
- **Ocena:** dobra jako reguła, perk do niej jest drugorzędny.

### Poziomy Schematów

#### C15 · Schematy II „Oszczędne” / Lean Mk II
- **Nośnik:** poziomy Schematu (Wahadło II, Zapadnia II, Waga II).
- **Co robi:** poziom II zużywa mniej paliwa, za to więcej komponentów (które wracają) albo Duszę (P8). Przykład Wahadło II: 1 paliwo + 1 Sprężyna + 1 Drut + 0:30, trwałość +2, wydajność ×1,25. Wariant z P8: 1 paliwo + 1 Sprężyna + związana Dusza.
- **Skąd:** K15, P8, Vampire Survivors (ewolucja z tego, co już masz).
- **A/B:** oba (B: Sprężyna/Drut; A: Drut/Mechanizm).
- **Od Mechanika:** bez P8 **nic**: pola `parts`, `sand_cost`, `durability_bonus`, `yield_mult` już są w `SchematicDef`. Z P8: pole `soul_cost: int`.
- **Ryzyko:** niskie; to „źródło” przez oszczędność. W wersji P8 rośnie presja na piasek (Dusza nie idzie na sprzedaż).
- **Faza:** życia 3+ (odkrycie z Karty Schematu albo perka).
- **Ocena:** dobra i tania. Nie dodaje nowego licznika, tylko zmienia to, ile paliwa ubywa.

### Ciało gracza (P-010)

#### C16 · Palec za Mechanizm / A Finger for a Clockwork
- **Nośnik:** Pokój Ofiary (Kaplica, M8).
- **Co robi:** oddajesz palec, dostajesz komponent rzadki (Mechanizm) od razu. Minus do końca życia: rozmowa nawracająca kosztuje +5 s (`conversion_step_cost_s` +5). Drugi palec: relikwia, minus +10 s do HELP w Próbie. Pikselowa krew na ladzie, przy krwi ograniczonej bandaż bez krwi.
- **Skąd:** K18, KONCEPT §10 (Pokój Ofiary), §9.5 raportu (ciało jako ostatnia rezerwa).
- **A/B:** oba.
- **Od Mechanika:** efekt Paktu z modyfikatorem statu na resztę życia (np. `AddRunModifier(stat, add, mult)`), integracja z Pokojem Ofiary.
- **Ryzyko:** średnie; to mocny kanał w alarmie, więc limit 2 na życie.
- **Ocena:** fabularnie najmocniejszy, ale zależy w całości od P-010. Czeka.

---

## Faworyci (6)

| # | Kandydat | Nośnik | Dlaczego |
| --- | --- | --- | --- |
| C01 | Bies-Mielarz | Schemat I–III | Zmechanizowany demon, który płaci Duszą zamiast wolnym Gniazdem; jedno pole w `TrapDef`. |
| C02 | Nakręcany Bies | maszyna (perk TRAPS T2 / Klucz) | Czas za materiał jako ciągła, jawna decyzja; może zastąpić zsyp z M6. |
| C06 | Rdzawa Koperta | Koperta za piasek | Bezpiecznik M4 bez nowego kodu. |
| C07 | Karty Części M4 | Karty PARTS | Komponenty i duże paczki zamiast „2× Łańcuch”, bez pustaków. |
| C10 | Przeszukaj Szczątki | perk VICTIMS T1 | Paliwo z zabijania, bez kliknięć. |
| C11 | To, co Mieli przy Sobie | perk HELPERS T1 | Komponenty z ocalania; równowaga obu ścieżek. |

Na granicy: C08 (zlecenie, droga do relikwii bez hazardu), C15 (Schematy II), C12 (Złom z Krwią).

## Odrzucone (checklista odsiewu)

| Pomysł | Źródło | Powód |
| --- | --- | --- |
| Perk „Lepszy recykling” (`refund_ratio` 0,5 → 0,65/0,75) | K6 | **Psuje się na regule `ceil` (D-012):** przy dowolnym `refund_ratio > 0,5` przepis z 2 sztuk wraca w całości (ceil(2 × 0,51) = 2), a z 3 sztuk przy 0,67 też (ceil(2,01) = 3). Wahadło i Waga stają się darmowe. Zastępuje go C12 (+1 płasko). Uwaga dla Mechanika: `refund_ratio` jest w `STATY.md` jako „modyfikowalny perkami”, a nie powinien być. |
| Wyprawa Ocalałego po części | K4 | Kolejny licznik i timer na Ocalałego obok paska nawrócenia; raport sam notuje nieufność graczy do takich szans; mikrozarządzanie. |
| Zacinanie i „kopnij Biesa” | K11 B | Obowiązek klikania pod spadającym piaskiem. Ścierwojad (C04) zostaje bez tego. |
| „Szarpnij zsyp wcześniej” jako perk hazardu | K1 | Zachęca do pilnowania licznika co minutę; zsypu jeszcze nie ma (M6). Wrócić, jeśli autor wybierze zsyp zamiast C02. |
| Gwarantowany Łańcuch w Szarej Kopercie | §12.1a | Wymaga nowego pola „slot gwarantowany” i robi z Szarej dostawcę paliwa, czyli zalew pospolitych. C06 robi to samo czyściej. |
| Skrzynia złomiarza (dochód rosnący w życiu) | K16 | Procent składany (lekcja Brotato Endless) i dubel C02/C03. |
| Łup części z Ruletki | K12 | Presja na hazard jako źródło materiału; do decyzji przy M7, nie teraz. |
| Bonus Kroniki za komplet części | K20 | Mały, niewidoczny efekt; bonusy Kroniki lepiej zaprojektować całościowo (poza AC M4). |
| Stała wymiana u demona (4 paliwa → 1 komponent) | K9, P7 | Ręczna konwersja w kółko i ryzyko pętli z zyskiem; ewentualnie jako jednorazowa „okazja” w Karcie Losu po decyzji P1. |
| Perk „rabat na zakup za piasek” | K8 | Dubluje C02/C06; rabat na coś, co kosztuje życie, rozmywa czytelność ceny. |

## Zamówienia u Mechanika (do wpisania w KOLEJKĘ po decyzjach autora, nie wpisane)

Według priorytetu faworytów:
1. **C06/C07 (M4):** potwierdzić, że `EnvelopeDef` obsługuje `price_type = SAND` z `allowed_types = [PARTS]`; filtr P2 w losowaniu (karta `AddParts` z nieznaną częścią nie wypada); opcjonalnie `EnvelopeDef.price_step`.
2. **C01:** `TrapDef.part_yield: Dictionary[StringName, int]`, `part_yield_every: int`, `relic_chance: float` (0–0,1), limit „1 na piwnicę” (`unique: bool`).
3. **C02:** urządzenie z przełącznikiem w `Run`, staty `fiend_time_mult` (1–2, baza 1,2), `fiend_interval_s` (5–600, baza 40), automatyczne wyłączenie przy alarmie.
4. **C10/C11 (reguła P5):** łup przy `victim_died` (`VictimDef`) i `victim_survived` (`SinDef.gift_part`); staty `kill_scrap_chance` (0–0,9, baza 0,25), `survivor_gift_count` (0–3, krok 1, baza 1).
5. **C12:** stat `dismantle_scrap_bonus` (0–5, krok 1, baza 0). Przy okazji: oznaczyć `refund_ratio` jako niemodyfikowalny perkami albo zmienić regułę zaokrąglenia dla perków.
6. Później: `StartContract` (C08), `DeferredSandCost` (C09), `SchematicDef.soul_cost` (C15, jeśli P8), skrytka w `Meta` + `stash_size` (C13), reguła przepełnienia ręki (C14), modyfikator na resztę życia (C16).

## Pytania do autora

1. **Który Bies?** Rekomenduję **E (Mielarz)** albo **C (Nakręcany)**, najwyżej jeden w grze. A (Zębaty) ma dziś pozorny koszt, B i D dublują inne role.
2. **Czy Nakręcany Bies może zastąpić zsyp z M6** (jedno urządzenie zamiast dwóch)?
3. **Bezpiecznik M4:** Rdzawa Koperta (C06, same dane) czy Łańcuch za piasek u demona (K8, rekomendacja Badacza, wymaga kodu w `DemonShop`)?
4. **Wariant A czy B i role części (P1)?** Od tego zależą nazwy w C07 i to, czy C05/C14/C15 mają sens.
5. **P5 jako reguła bazowa:** zabicie daje paliwo, ocalenie komponent? Bez tego C10/C11 nie mają czego wzmacniać.
6. **P-010:** czy wchodzą ciało gracza (C16) i zaliczka u demona (C09)?
