# Propozycja P-116: nowa pula perków draftu (24 karty × 3 poziomy) i porządki w starych perkach

> Projektant perków, 2026-11-23. **To propozycja, nie wdrożenie** – żadnych zmian w `data/`, `strings.csv`, `assets.json`. Wszystkie liczby ROBOCZE (strojenie: Analityk). Wejście: Badacz P-114 (`docs/research/tematy/2026-11-23_perki_sloty_wyglad_pojawianie.md`), Analityk P-115 (`docs/balans/raporty/2026-11-23-perki-audyt/podsumowanie.md`), kierunek autora 22.11 (prostota, draft wg Lat, sklep z przedmiotami zamiast Kopert, bez autobattlera). Wpis: `docs/DECYZJE.md` „Propozycje” P-116.

## 0. W skrócie

- **Z 35 starych perków** zostaje 5, scala się 9 (w 4 perki), zmienia 6, usuwa 15. Drzewo Blizn staje się **Lustrem Blizn: 13 perków × 1–3 rangi** (trwały start); **węzły D269 znikają** (jeden stan zostaje: plansza jako Kodeks tylko do odczytu).
- **Nowa pula draftu: 24 karty × 3 poziomy** (Zwykłe 14 / Rzadkie 6 / Demoniczne 4). Styl: krwawy 5 + duszny 5 + 50/50 5 + 9 łączących; po doliczeniu synergii dostępność 8 / 8 / 7 i 5 kart „dla każdego”.
- **Zasada puli:** 23 z 24 kart to warunek / licznik / zmiana zasady / guzik (96%, wymóg ≥ 60%); jedna karta płaska (Rachunek Rzeźnika – kręgosłup krwawego); **0 kart „+X% waluty / podaży / tempa Maszyn”**. Każda karta stoi na jednej z dźwigni, które w P-115 przekraczają próg: czas na końcu / limit zabójstw / Ocalony w limicie / tempo piasku pod warunkiem / Lata / miks ofiar / akcja z ładunkiem.
- **Nowość bez nowego systemu:** karta to jedna ikona z licznikiem „teraz”; **naklejki demona** (KŁÓDKA / RDZA / CZYNSZ) jako jedna z trzech opcji Kajdan celuje w build gracza.

---

## 1. Stare perki: co z nimi (opis wg P-115)

### 1.1 Drzewo Blizn (35 plików w `data/perks/`) → Lustro Blizn

Legenda: Z = ZOSTAW, S = SCAL, M = ZMIEŃ, U = USUŃ. „Lustro” = trwały perk z rangami 1–3 kupowany Bliznami między życiami (P-112 pkt 10). „Draft” = nowa karta z §2.

| id (`data/perks/`) | Werdykt | Co dalej |
| --- | --- | --- |
| `borrowed_minute` | Z | **Lustro: POŻYCZONA MINUTA**, rangi 1:00 / 1:30 / 2:00 (ratunek 2:00 = ×1,31–1,34, najsilniejszy). Nie trafia do draftu (ogólny) |
| `deep_reserve` | S | **Lustro: ZAPAS** rangi II–III (+1:00 / +2:00) |
| `sand_reserve` | S | **Lustro: ZAPAS** ranga I (+0:30; same 0:30 to 5% startu – poniżej progu, dlatego ranga, nie osobny perk) |
| `ash_hourglass` | Z | **Lustro: CZAS Z POPIOŁU**, 3 rangi (jedyny powód, by Trofea coś znaczyły); nie dublować w drafcie |
| `quick_recruit` | S | **Lustro: POMOCNIK NA START** (klasa do wyboru, utrzymanie walutą – nie szkodzi dusznemu) |
| `third_hand` | S | j.w. (Spowiednik od startu szkodził dusznemu 0,74–0,86 przez utrzymanie w piasku) |
| `one_stays` | S | j.w. ranga 2 („pomocnik zostaje po śmierci”, `helper_carryover`) |
| `free_reroll` | M | **Lustro: DRUGI LOS** = 1 darmowy reroll draftu na życie (Koperty znikają) |
| `cheap_envelopes` | M | **Lustro: PIERWSZA RATA GRATIS** – pierwszy zakup w Sklepie za 0 (albo USUŃ razem z Kopertami, jeśli autor wytnie Sklep-start) |
| `quartz_seed` | Z | **Lustro: KAMIEŃ NA START** (1 Kwarc, P-113); USUŃ, jeśli kamienie znikną |
| `ripe_sinners` | M | **Lustro: TŁUM POD CIEBIE** – wybierasz walutę czoła fali (Krew: Zatwardziali, Dusze: Skruszeni); dziś działał odwrotnie do fantazji |
| `open_door` | S | j.w. (zostaje „Skruszeni ×2”; „fale −15%” wycięte – podaż szkodzi dusznemu) |
| `chalk_outline` | S | **Lustro: BUDOWA ODDAJE CZAS** (pierwsza budowa gratis + piasek z budowy); duplikat węzła PIERWSZY ODLEW |
| `clockwork_heart` | S | j.w. |
| `fifth_slot` | U | Gniazda nie są wąskim gardłem (×1,00) |
| `longer_queue` | U | kolejka nie blokuje |
| `scrap_stash` | U | Złom martwy (wydane 9–17%) |
| `careful_hands` | U | duplikat ŻYŁY ZWROTU, bot nie rozbiera |
| `masters_workshop` | U | szkodzi (0,84–0,88), Zaplecze wycinane |
| `cheaper_ink` | U | tańsze schematy = pułapka schematów |
| `torn_corner` | U | cele 30/60 wycinane |
| `remembered_drawing` | U | cel nie jest wąskim gardłem |
| `richer_damned` | U | podręcznikowe „+20% łupu” |
| `steady_hand` | U | ×1,00 |
| `mercy_ledger` | M | **Draft: ODSETKI LITOŚCI** (Ocalony +0:03 w limicie, duszny ×1,12). Nie ma go w Lustrze |
| `prayer_bones` | U | +pkt Próby = EV 0; sens ratuje **Draft: PECH PROCENTUJE** |
| `turned_glass` | U | ten sam limit zabójstw |
| `slow_grains` | U | j.w.; sens ratuje **Draft: RACHUNEK RZEŹNIKA** (limit jako stat) |
| `deeper_pockets` | U | Ręka znika |
| `wax_seal` | U | Czarna Koperta znika |
| `chapel_key` | S | zakładka SPRZEDAJ w Sklepie (nie osobny perk) |
| `pact_of_flesh` | Z | **Lustro: Pakt krwawego** – wzór dobrego perku: jedna zasada + cena |
| `pact_of_hours` | M | **Lustro: Pakt 50/50** (przepisać: Próba daje czas, cena w Daninie; treść po decyzji autora) |
| `pact_of_the_flock` | M | **Lustro: Pakt dusznego** (Chór / Spowiednik; dziś pomagał tylko krwawemu) |
| `one_more_chance` | Z | **Lustro: szczyt** (Druga Szansa, `waiting_for_effect`; ratunek = największa dźwignia) |

Bilans: **Z 5 · S 9 (→ ZAPAS, POMOCNIK NA START, BUDOWA ODDAJE CZAS, TŁUM POD CIEBIE + zakładka SPRZEDAJ) · M 6 · U 15** (= 35). **Lustro Blizn (13):** ZAPAS (3 rangi), POŻYCZONA MINUTA (3), JESZCZE JEDNA SZANSA (1), POMOCNIK NA START (2), BUDOWA ODDAJE CZAS (2), TŁUM POD CIEBIE (2), CZAS Z POPIOŁU (3), DRUGI LOS (2), KAMIEŃ NA START (1), PIERWSZA RATA GRATIS (1), 3 Pakty (po 1 na styl). **Reguła podziału:** Lustro = *trwały start i ratunki* (czas na końcu, pomocnik, tłum); draft = *zasady w życiu* (warunek, licznik, guzik). Żaden efekt nie jest w obu miejscach.

### 1.2 Węzły D269 (64: 40 gotowych + 24 `planned`) → karty draftu albo kosz

| Tor | Węzły | Werdykt | Co dalej |
| --- | --- | --- | --- |
| SPRING bl | OSTRZE ×1,05, WOLNE DŁONIE, ZERWANE KOŁO, UKRADZIONA GODZINA, RACHUNEK* | U / S | OSTRZE U; KOŁO + GODZINA → **DRUGIE OSTRZE**; DŁONIE (okno Passy) → **CZERWONA PASSA** |
| SPRING pr | ODWAŻNIK, MARTWY CIĘŻAR, SAKIEWKA, TALIZMAN, DYWIDENDA* | U / Z | +pkt i łup U; DYWIDENDA STRACHU → **karta**; TALIZMAN → **PECH PROCENTUJE** |
| SPRING so | MONETA, AUREOLA, SPOWIEDŹ*, PRASA KRWI, NAMASZCZENIE | U | waluta / +pkt Ocalenia martwe lub szkodzą; PRASA (3,9% użyć) wypada – jej rolę „akcja z ładunkiem” przejmuje **KRZYWY ZSYP** |
| DRIVE bs | MOCNA DŹWIGNIA, PIERWSZY ODLEW, NOWE STANOWISKO, CIASNA PIWNICA, ŻYŁA ZWROTU | S / U | → Lustro BUDOWA ODDAJE CZAS; Gniazda i zwrot U |
| DRIVE hp | UCZEŃ, DZWONEK, WSPÓLNA MISA, FARTUCH*, KAPTUR* | Z / M / U | UCZEŃ + DZWONEK → Lustro POMOCNIK NA START; MISA → **WSPÓLNA MISA** (z warunkiem); `planned` U |
| DRIVE tm | OLIWIARKA, MIECH*, RYTM*, PRZECIĄŻENIE | U | tempo martwe (cykl ×0,6 → 0,94–0,98) |
| FLOOR ch | KOCIOŁ, DODATKOWA ŁAWA, HYMN CHÓRU, KARMI*, SZYBKI WAR* | Z / U | HYMN → **HYMN CHÓRU** (karta), ŁAWA → poziom III Hymnu i **PRZEPEŁNIONE ŁAWY**; 3 węzły Alembiku U |
| FLOOR hk, sc | HAK, PIEC NA ZŁOM, DOJRZAŁE HAKI, … ; ZŁOM Z KOŚCI, RĘKA ZŁOMIARZA, … | U | Trofea mają sens tylko przez czas (Lustro: CZAS Z POPIOŁU); Złom martwy |
| HOOK dr | ZŁOTY ŁAŃCUCH, DZIESIĘCINA, RĘCE*, ŁAŃCUCH OKUPU | S / U | DZIESIĘCINA + RĘCE → Lustro TŁUM POD CIEBIE; ŁAŃCUCH OKUPU U (Okup nieosiągalny ≤ 14 min, 1,00); ZŁOTY U |
| HOOK sz, wv | LAMPY, ZEGAR WISIELCA, 7× `planned` | U | podaż pasywna martwa; w zamian aktywny guzik **KRZYWY ZSYP** (Dźwignia Zsypu z P-112 zostaje osobno, jako funkcja ekranu, nie perk) |
| KEYSTONE ×4 | TYGIEL, ŻELAZNE SZCZĘKI, ZATOR*, ZMIANA NOCNA* | M / U | ZMIANA NOCNA → **Demoniczna karta**; pozostałe trzy U, zastąpione 3 innymi Demonicznymi |

Bilans: z 40 gotowych ≈ 6 żyje jako karta lub Lustro 1:1, ≈ 8 scalone w 6 kart, ≈ 26 U; z 24 `planned` zostaje pomysł DYWIDENDY STRACHU. Plansza D269 → **Kodeks** (read-only; P-106).

---

## 2. Nowa pula draftu: 24 karty × 3 poziomy

### 2.1 Zasady puli (do `perki/00`, jeśli autor zaakceptuje)

1. **Rzadkość jest stałą cechą karty, poziom jest stanem perku** (nie dwie osie losowania): Zwykła `ash-light` · Rzadka `bone-shade` · Demoniczna `blood`. Poziom II = większa liczba, **poziom III = łagodniejszy warunek / dodatkowa zasada** (nigdy tylko liczba).
2. **Próg mocy (P-115): poziom I ≥ +10% życia albo ≥ +20% Lat dla stylu docelowego, ≤ ×1,3 na kartę** (dwie karty ≤ 1,7 < skok 1,8). Kolumna „moc” oznacza: [P115] = zmierzone prototypem / dźwignią w audycie, [papier] = szacunek do weryfikacji. **Karty [papier] mają status „do pomiaru”; po pomiarze ≥ 15% pick-rate albo przepisać.**
3. **W = wspólny limit:** każdy efekt dodający piasek (zabójstwo, Ocalony, Próba, Chór) wchodzi do limitu zabójstw `kill_bonus_cap_s_per_min` (bazowo 0:15/min, maks 0:30/min – D145) albo do twardego limitu wlewów na życie (D228, Hymn). Bez tego 50/50 ×4,25 (P-115). Wyjątki podniesienia limitu: RACHUNEK RZEŹNIKA, ZMIANA NOCNA, ZAKON LITOŚCI.
4. **Zero kart „+X% waluty / podaży / tempa Maszyn”**; walutę wolno ruszać tylko w zamian za czas / Lata / akcję. Wada nigdy w `sand_rate_mult` ani `quiet_sand_pct` (D145). Szanse Prób: `trial_survive_cap` 0,95 i `survivor_chance_cap` 0,90 bez zmian; żadna karta nie zamienia losu w pewniak.
5. **Archetypy** (P-114): T0 płaski · T1 licznik rosnący · T2 licznik zerowany błędem · T3 co N-ty · T4 ładunki / rozpad · T5 gniazdo z warunkiem · T6 zmiana zasady · T7 meta · T8 guzik. Rozkład: **T0 1 · T1 1 · T2 3 · T3 4 · T4 3 · T5 5 · T6 4 · T7 1 · T8 2** (= 24; T0 4%, T7 ≤ 3, T8 ≥ 2 ✓).
6. **Pierścień 0 (bez wymagań, do pierwszych 2 draftów):** RACHUNEK RZEŹNIKA, CZERWONA PASSA, DRUGIE OSTRZE, ODSETKI LITOŚCI, DYWIDENDA STRACHU, PECH PROCENTUJE, ODROCZONY DŁUG, ZEGAR WIERZYCIELA, CIERPLIWE SZKŁO (9 ✓). Karty z wymaganiem (kolumna „Wymaga”): m.in. HYMN CHÓRU i PRZEPEŁNIONE ŁAWY (Chór), WSPÓLNA MISA (Kat i Spowiednik), karty Prób (50/50).

### 2.2 Tabela A: tożsamość

| # | id | Nazwa EN / PL | Arch. | Styl | Rzadk. | Licznik „teraz” na ikonie | Wymaga | Wada |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `butchers_tab` | Butcher's Tab / Rachunek Rzeźnika | T0 | krwawy | Zwykła | `25` (limit /min) | – | brak (kosztem jest miejsce na pasie) |
| 2 | `red_run` | Red Run / Czerwona Passa | T2 | krwawy | Zwykła | `3/5` Passa; świeci od 5 | – | Passa pęka od Ocalenia |
| 3 | `second_edge` | Second Edge / Drugie Ostrze | T3 | krwawy | Zwykła | `4/6` cykli | Maszyna Wyroku | – |
| 4 | `hangmans_bell` | Hangman's Bell / Dzwon Kata | T8 | krwawy | Rzadka | pipsy ładunków `2` | ≥ 2 Maszyny | – |
| 5 | `night_shift` | Night Shift / Zmiana Nocna | T5 | krwawy | **Demoniczna** | `<1:00` świeci | – | Ocaleni w alarmie nie dają piasku |
| 6 | `mercy_interest` | Mercy's Interest / Odsetki Litości | T3 | duszny | Zwykła | `3/5` Ocalonych | – | – |
| 7 | `choir_hymn` | Choir Hymn / Hymn Chóru | T4 | duszny | Zwykła | `7/12` ładunków | Chór | limit wlewów na życie |
| 8 | `branded_tithe` | Branded Tithe / Piętno Dziesięciny | T1 | duszny | Rzadka | `2/5` Lat z perku | Pokuta | Lata szybciej niosą Kajdany |
| 9 | `overfull_pews` | Overfull Pews / Przepełnione Ławy | T5 | duszny | Zwykła | `PEŁNY` świeci | Chór | – |
| 10 | `order_of_mercy` | Order of Mercy / Zakon Litości | T6 | duszny | **Demoniczna** | `0:25` limit | Pokuta | Wyrok prawie nie daje piasku |
| 11 | `fear_dividend` | Fear's Dividend / Dywidenda Strachu | T2 | 50/50 | Zwykła | `2/3` przeżyć z rzędu | Próba | porażka zeruje |
| 12 | `misfortune_pays` | Misfortune Pays / Pech Procentuje | T2 | 50/50 | Zwykła | `1/3` porażek | Próba | – |
| 13 | `gamblers_tab` | Gambler's Tab / Rachunek Hazardu | T3 | 50/50 | Zwykła | `3/5` Prób | Próba | Lata z Danin szybciej |
| 14 | `wheel_marks` | Wheel Marks / Piętna na Kole | T4 | 50/50 | Zwykła | `4` ładunki | Próba | – |
| 15 | `creditors_coin` | Creditor's Coin / Moneta Wierzyciela | T6 | 50/50 | **Demoniczna** | `50%` stałe | Próba | szansa zawsze 50% (bez modyfikatorów) |
| 16 | `patient_glass` | Patient Glass / Cierpliwe Szkło | T5 | każdy | Zwykła | `×0,90` świeci | – | – |
| 17 | `blood_and_ash` | Blood & Ash / Krew i Popiół | T5 | K+D+50/50 | Rzadka | `☠ ✓` w fali | Wyrok + Pokuta | – |
| 18 | `shared_bowl` | Shared Bowl / Wspólna Misa | T5 | K+D | Zwykła | `−40%` świeci | Kat i Spowiednik | – |
| 19 | `crooked_chute` | Crooked Chute / Krzywy Zsyp | T8 | każdy | Rzadka | pipsy `2` | – | – |
| 20 | `deferred_debt` | Deferred Debt / Odroczony Dług | T4 | każdy | Zwykła | `1/4` | Danina | – |
| 21 | `firstborn_debt` | Firstborn Debt / Dług Pierworodny | T7 | każdy | Rzadka | ikona pierwszego perka z `+1` | ≥ 1 inny perk | – |
| 22 | `averted_eye` | Averted Eye / Odwrócone Oko | T6 | każdy | **Demoniczna** | `0/1` pominiętych Kajdan | Lata ≥ 15 | następne Kajdany wcześniej |
| 23 | `creditors_clock` | Creditor's Clock / Zegar Wierzyciela | T3 | każdy | Rzadka | `0:40` do Roku, `3/8` | – | Danina ×1,10 |
| 24 | `against_nature` | Against Nature / Wbrew Naturze | T6 | K+D | Zwykła | `NAT` świeci | Wyrok + Pokuta | – |

Łącznie: 4 Demoniczne, 6 Rzadkich, 14 Zwykłych. Dostępność wg stylu: krwawy 5 własnych + 3 łączące (17, 18, 24) = 8; duszny 5 + 3 = 8; 50/50 5 + 2 (17, 24 – oba wymagają Wyroku i Pokuty, czyli miksu) = 7; „dla każdego”: 16, 19, 20, 21, 22, 23 (6, w tym 1 Demoniczna i 1 meta).

### 2.3 Tabela B: poziomy, efekty, staty, moc

Format poziomów: **I** (zdanie na karcie) / **II** (większa liczba) / **III** (łagodniejszy warunek albo nowa zasada). „W” = wspólny limit. Staty: `ist.` = jest w `data/stats.json`; **ZAM.** = zamówienie u Mechanika (nie istnieje, nie zakładam). Efekty z `effects_catalog.json`: `implemented` oprócz `cond_stat_mod` (`planned`).

| # | I / II / III | Staty i efekty | Moc vs próg |
| --- | --- | --- | --- |
| 1 | I: limit zabójstw +0:10/min (z 0:15 na 0:25). II: +0:15 (0:30 = maks D145). III: jak II, **Kajdany nie obniżają limitu**. | `kill_bonus_cap_s_per_min` ist.; III: flaga `kill_cap_shackle_immune` **ZAM.** | [P115] +15 → krwawy ×1,12 (II); I ≈ ×1,07 [papier]. Enabler dla kart 2, 3, 5 |
| 2 | I: przy Passie ≥ 5 każde zabójstwo Wyrokiem +0:03 (W). II: +0:04. III: próg Passy ≥ 3. | `event_hook victim_died` + warunek Passy: `cond_stat_mod` (**planned**) lub parametr `where streak_ge` **ZAM.**; Passa = stan `streak` ist. (`streak_window_s`) | [papier] ×1,05–1,10; ryzyko: krwawy już nasyca limit – działa tylko z kartą 1 |
| 3 | I: co 6. cykl Maszyny Wyroku jest podwójny i oddaje +0:03 (W). II: co 5, +0:04. III: liczą się cykle wszystkich Maszyn (nie tylko Wyroku). | `cycle_double_every_n`, `double_cycle_sand_s` ist. | [papier] ×1,05–1,12; Maszyny martwe jako tempo, ale tu płacą czasem |
| 4 | I: **GUZIK** – wszystkie Maszyny kończą cykl teraz; 2 ładunki, każda spłacona Danina odnawia 1. II: 3 ładunki. III: ładunek wraca też co 2:00. | akcja `use_perk` (przez `GameAPI.decide`) **ZAM.**; efekt `cycle_finish_all` **ZAM.** (`machine_boost_timed` ist. nie kończy cyklu); `perk_state.charges` **ZAM.** | [papier] ≥ ×1,05 (konwersja w zabójstwa → czas w limicie); karta „na decyzję”, nie na liczbę |
| 5 | I (**Demoniczna**): gdy piasek < 1:00 (świeci) zabójstwo daje +2 s zamiast +1 s, a limit zabójstw ×2 (maks 0:30/min); w tym stanie Ocaleni nie dają piasku. II: próg < 1:30. III: próg < 2:00 i pierwsze zabójstwo w alarmie (< 0:30) +0:10. | `cond_stat_mod` (**planned**) na `kill_bonus_s` i `kill_bonus_cap_s_per_min` ist.; wada: `cond_stat_mod` na przyrost Ocalonego **ZAM.** | [papier] ×1,15–1,30 w krwawym; konflikt z kartą 1 II (limit już 0:30 – wtedy tylko podwójna stawka); build-defining: „żyj na krawędzi” |
| 6 | I: Ocalony +0:03 (W); co 5. Ocalony dodatkowo +0:10. II: +0:04 i +0:12. III: co 3. Ocalony. | `event_hook victim_spared` + `sand_per_victim_s` ist.; licznik `perk_state.counter` **ZAM.** | [P115] +0:03 w limicie → duszny ×1,12 [1,02–1,37]; z bonusem II ≈ ×1,2, III ≤ ×1,3 |
| 7 | I: Ocalony dołączający do Chóru +0:05 (12 ładunków). II: +0:08, 15 ładunków. III: jak II, **+1 miejsce Chóru** (dawna ŁAWA). | `choir_join_sand_s`, `choir_join_sand_uses`, `choir_slots_add` ist. | [P115] HYMN (wlew do 2:00 w 90–100% żyć dusznego): II ≈ ×1,2 (limit D228 pilnuje) |
| 8 | I: Naznaczeni +3 pkt w fali; Naznaczony, którego ocalisz, daje +1 Rok (do 5 Lat z perku). II: +5 pkt, do 8. III: także Naznaczony zabity Wyrokiem daje +1 Rok. | `marked_pct_add`, `add_years` ist.; limit źródła Lat `years_perk_cap` **ZAM.** (zasada: jedno źródło ≤ 10% Progu, 10 Lat) | [P115] +5 pkt → Lata ×1,48–1,81; **dotyka Q12** (Lata ← perk ← Lata) – patrz pytanie 3 |
| 9 | I: gdy Chór jest pełny (świeci) przepełniony Ocalony odchodzi i płaci +0:05 (W). II: +0:08. III: Chór ma +1 miejsce i pełny = 90% pojemności. | `choir_slots_add` ist.; zdarzenie `choir_full_overflow` **ZAM.** | [papier] ×1,05–1,10 – **najsłabsza karta**, kandydat do przepisania po pomiarze |
| 10 | I (**Demoniczna**): Ocalony +0:05, limit zabójstw 0:25/min, ale zabójstwo Wyrokiem daje 0 s. II: Ocalony +0:06. III: limit 0:30/min i zabójstwo daje +0:01. | `kill_bonus_s` (0 przy Wyroku), `kill_bonus_cap_s_per_min`, `event_hook victim_spared` ist.; rozróżnienie źródła zabójstwa (Wyrok vs Próba) **ZAM.** | [papier] ×1,25–1,45 – **ryzyko > ×1,3**; Analityk ma przyciąć do ×1,3 (liczba lub limit). Nie nieskończone: limit < 1 s/s |
| 11 | I: przeżyta Próba +0:03 (W); 3 przeżycia z rzędu +0:10 dodatkowo. II: +0:04 i +0:12. III: bonus co 2 przeżycia. Porażka zeruje. | `event_hook trial_resolved` + licznik **ZAM.** | [papier] ×1,05–1,15 (50/50); cap 0,95 nietknięty |
| 12 | I: przegrana Próba +0:04 (W); po 3 porażkach z rzędu następna Próba ma +10 pkt (liczba na ekranie Próby; cap 95%). II: +0:06. III: litość po 2 porażkach. | `trial_survive_add` ist.; `trial_pity_after` / `trial_pity_add` **ZAM.** | [papier] ×1,05–1,12; łagodzi pech, nie robi pewniaka (cap) |
| 13 | I: co 5. Próba (niezależnie od wyniku) liczy się jako spłacona Danina. II: co 4. III: co 3 i spłata nie zużywa kroku Daniny z licznika kary. | `tribute_paid` jako efekt `tribute_credit` **ZAM.** | [papier] Lata ×1,1–1,2, mniej kar za brak Daniny; hamulec Lata (3 karty Lat → pytanie 3) |
| 14 | I: Naznaczony, który przeżył Próbę, +0:10 (4 ładunki). II: 6. III: Naznaczony ginący w Próbie też +0:05. | `event_hook trial_resolved` + `where marked` **ZAM.**; efekt `add_sand_instant` ist. | [papier] ×1,03–1,08 – średnia; zależna od proporcji Naznaczonych |
| 15 | I (**Demoniczna**): każda Próba ma stałe 50% (modyfikatory szansy nie działają), łup ×2,25, wygrana +0:04 (W). II: ×2,5, +0:05. III: przegrana nie zabija ofiary całkiem – zwraca ½ łupu. | `trial_fixed_chance` ist. (`special_rule:coil_fixed`), `trial_loot_mult` ist. | [papier] ×1,15–1,30 w 50/50; szansa **zawsze 50% i jawna**, nigdy ponad cap |
| 16 | I: gdy żadna Maszyna nie stoi bezczynnie (świeci) piasek płynie ×0,90. II: ×0,85. III: wystarczy 80% Maszyn pracujących. | `sand_rate_mult` ist. + `cond_stat_mod` (**planned**) z warunkiem `machines_idle == 0` **ZAM.**; premia, nie wada (D145 zgodne) | [P115] ×0,85 → życie ×1,09–1,17 stale; warunkowo I ≈ ×1,05 → **I poniżej progu**, potrzebuje ×0,88 / ×0,85 (Analityk) |
| 17 | I: fala, w której ktoś zginął i ktoś ocalał, daje +0:08 (W). II: +0:10. III: wystarczy zabity pod Wyrokiem i ocalony pod Pokutą w oknie 20 s (nie jedna fala). | zdarzenia `victim_died` / `victim_spared` + `wave_id` **ZAM.** | [papier] ×1,08–1,15 dla stylu mieszanego; **cel: 50/50 i hybrydy** |
| 18 | I: gdy masz Kata i Spowiednika, utrzymanie obu −40% (piasek). II: −50%. III: wystarczy jeden pomocnik, −25%. | `helper_upkeep_mult_executioner`, `helper_upkeep_mult_confessor` ist.; warunek `has_helper_both` **ZAM.** | [P115] utrzymanie w piasku zabierało dusznemu 0,74–0,86: karta odzyskuje ×1,10–1,20 [papier] |
| 19 | I: **GUZIK** – oddaj jedną ofiarę z pierścienia do Zsypu, następna spada natychmiast; 2 ładunki, Danina odnawia 1. II: 3 ładunki. III: ładunek wraca też co 3. falę. | `shuffle_rings`, `summon_next_victim` ist. + akcja `use_perk` **ZAM.** | [papier] decyzja, nie liczba; wybierasz skład (Skruszony pod Pokutę) |
| 20 | I: raz na 4 Daniny kara za brak Daniny = 0. II: raz na 3. III: kara za brak −50% także poza ładunkiem. | `tribute_miss` modyfikator **ZAM.** (kara D248: `miss_base_s` 20 …) | [papier] ×1,03–1,08; **najbardziej „defensywna”** – rezerwa w puli |
| 21 | I: pierwszy wybrany w tym życiu perk działa o 1 poziom wyżej (max III). II: dwa pierwsze perki. III: pierwszy perk od razu na III i nie liczy się do pasa 12. | `perk_level_bonus` **ZAM.** | [papier] zależna od wyboru, ≤ ×1,3; meta nie rośnie bez ograniczeń |
| 22 | I (**Demoniczna**): pierwsze Kajdany w życiu zostają pominięte; kolejne przychodzą o 5 Lat wcześniej. II: o 3 Lata. III: pomijasz dwoje pierwszych. | `shackle_skip_first`, `shackle_threshold_add_years` **ZAM.** | [papier] rodzi zależność od ryzyka: stałe progi 20/40/55/70/80/90 (Kajdany) przesuwają się; nigdy nie zabiera trwałego postępu |
| 23 | I: +1 Rok co 60 s (do 8 Lat z perku); Danina ×1,10. II: co 50 s, do 10 Lat. III: Danina bez dopłaty. | `periodic` + `add_years` ist.; `tribute_amount_mult` ist.; limit źródła Lat **ZAM.** | [P115] +1 Rok/60 s → Lata ×1,42–2,05 (bez limitu); z limitem 8 ≈ ×1,5; **Q12** |
| 24 | I: Zatwardziały pod Pokutą albo Skruszony pod Wyrokiem: +0:03 (W), Passa i licznik Ocaleń nie pękają. II: +0:04. III: także Niewinny pod Próbą. | typ ofiary i Maszyny w `victim_died/spared` (istnieje w payloadzie – **do potwierdzenia w `API.md`**) | [papier] ×1,05–1,12 – karta „wbrew regułom”, łączy style |

**Build-defining Demoniczne (4):** ZMIANA NOCNA (krwawy: „żyj na krawędzi alarmu”), ZAKON LITOŚCI (duszny: „czas z łaski, nie z noża”), MONETA WIERZYCIELA (50/50: „zawsze 50%”), ODWRÓCONE OKO (każdy: „mniej Kajdan, krótsza droga”). Każda ma wadę w treści i zmienia, **jak** się gra, nie ile się zarabia.

### 2.4 Kontrola puli

| Kryterium | Wynik |
| --- | --- |
| ≥ 60% z warunkiem / licznikiem / zasadą | 23 / 24 (96%); płaska tylko #1 |
| 0 kart „+X% waluty” | tak (karta 15 zmienia łup w zamian za stałą szansę i czas; 13 zamienia Próby w Daninę) |
| Czas we wspólnym limicie (W) | 2, 3, 6, 7, 9, 11, 12, 14, 15, 17, 24 + podnoszą limit 1, 5, 10 |
| Lata | 8, 13 (pośrednio), 23 – **3 karty**, dotykają Q12; limit jednego źródła ≤ 10 Lat |
| Guziki (T8) | 2 (#4, #19), Danina odnawia ładunek |
| Meta (T7) | 1 (#21) |
| Karty bez zakładów, Koperty, Złomu, Schematów | tak; żadna nie dotyka wycofanych elementów |
| Obie ścieżki | Krew: 1–5, 18; Dusze: 6–10, 18; wspólne: 11–24 |

---

## 3. Pojawianie się

### 3.1 Draft

- **Kiedy:** progi Lat wg P-107, **2 · 4 · 7 · 10 · 14 · 18 · 23 · 29 …** (pierwszy przy 1. Daninie ≈ 2 Lata); typowe życie 14–17 Lat = **5 draftów** [4–7]; wygrane życie ok. 12 (do 100 Lat). Gęstszy harmonogram dla 6–9 draftów (P-114) = pytanie 5.
- **Ile kart:** zawsze **3**, wybierasz 1. Slot 1–2: wg tagów stylu (profil gracza liczony z tego, co dotąd zarobił i gdzie stawiał ofiary); slot 3: ogólna; **ULEPSZENIE:** jeśli masz perk poniżej III, jeden slot (60%) to jego następny poziom (karta ma gniazdo w kolorze poziomu). Brak wymogu = pierścień 0 (9 kart, §2.1 pkt 6).
- **Rzadkość (wagi robocze, rosnące z % Progu):** Lata < 20: Zwykła 80% / Rzadka 20% / Demoniczna 0%; 20–50: 65 / 30 / 5; > 50: 45 / 40 / 15. **Demoniczna: maks 1 na życie, nigdy w pierwszym drafcie.** Wagi liczbą na ekranie wyboru (`RARE 20%`).
- **Reroll:** kosztuje **walutę mniejszościową** (tę, której masz mniej; wzór P-107): 50 → 75 → 100 w danym drafcie (ROBOCZE, wielokrotności 5); **pierwszy reroll w życiu gratis**, jeśli masz Lustro DRUGI LOS. Nigdy za piasek.
- **Odrzucenie wszystkich trzech:** **+0:10 piasku** (jednorazowo na draft, poza limitem zabójstw, łącznie ≤ 0:50 na życie; ROBOCZE). Skip jest realnym wyborem, ale nie pewniakiem.
- **Duplikat:** karta, którą masz, wraca tylko jako ULEPSZENIE poziomu; po III znika z oferty.
- **Pauza:** draft zatrzymuje Klepsydrę (`push_pause("draft")`), pełne odsłonięcie ≤ 2 s animacji + decyzja.
- **Kolejność nakładek:** Kajdany → draft → Scena (jak w P-106). Demoniczne **przy Scenie Demona**: 1 z 4 w „Ostatnim Wspomnieniu” (zastępuje KEYSTONE'y).

### 3.2 Naklejki demona jako treść Kajdan (zmienia L4 – patrz pytanie 2)

Przy progu Kajdan (20/40/55/70/80/90) z trzech opcji demona **jedna jest naklejką** (dwie pozostałe to dzisiejsze płaskie Kajdany). Wybierając naklejkę, **gracz wskazuje, który z posiadanych perków** ją dostanie; jawnie, z liczbami, bez losu (Drobny Druk zostaje jedynym sekretem).

| Naklejka | Opis (liczba przed decyzją) | Siła rośnie z progiem |
| --- | --- | --- |
| **KŁÓDKA** | perk wyłączony do spłaty następnej Daniny w terminie | 1 Danina → 2 → 3 |
| **RDZA** | po 3 Daninach perk traci 1 poziom (I znika; wraca do puli draftu) | licznik `3` na ikonie, 3 → 2 → 1 Danina |
| **CZYNSZ** | −0:05 piasku przy każdej Daninie, póki perk żyje (wada zdarzeniowa, nie tempo – D145) | 0:05 → 0:10 → 0:15 |

Zasady ochronne: **nigdy na Demoniczny**, nigdy w Ostatnich Kajdanach, gracz decyduje który perk, Koperty nadal nie dają Kajdan. Cel: porównywalna dotkliwość z −25% Krwi, ale większa wariancja wyborów (A-P6).

### 3.3 Perk a przedmiot ze sklepu (żeby się nie dublowało)

| | **Perk (draft, Lustro)** | **Przedmiot (sklep w prawym panelu)** |
| --- | --- | --- |
| Rola | zmienia **zasadę** gry do końca życia | daje **teraz**: czas, waluta, kamień, kupowane za walutę |
| Źródło | Lata (draft) lub Blizny (Lustro) | Krew / Dusze |
| Trwałość | do końca życia; ładunki odnawia Danina | jednorazowy albo z krótkim licznikiem zużycia |
| Przykłady | wszystkie 24 karty | Fiolka Godziny, Knot Duszy, Nadpłata Daniny, Godzina na Kredyt (D256 T1–T4) |
| Gdzie lądują | lewy pas ikon (max 12) | prawy panel |

Reguły rozdziału: (1) **żaden perk nie sprzedaje „+0:30 piasku teraz”** (to Fiolka Godziny, Godzina na Kredyt); (2) **żaden przedmiot nie ma stałego warunku ani licznika zasad**; (3) perki T8 (guzik) mają **ładunki z Daniny**, przedmioty – jedno użycie; (4) HYMN CHÓRU (T5 z D256) przechodzi z węzła do karty; KLEPSYDRA Z POPIOŁU (T7 z D256) zostaje w Lustrze; (5) Dźwignia Zsypu z P-112 pozostaje funkcją ekranu; KRZYWY ZSYP to jej perkowa odmiana (guzik z ładunkiem), nie dublet – pytanie 4.

---

## 4. Wygląd karty perka

**Nośnik:** jedna ilustracja v3 (tusz, `filter: "linear"`) w dwóch rozmiarach: **karta draftu 380×540 px** (3 karty + odstępy 48 px = 1332 px szer.) i **ikona na lewym pasie 64×64 px**. Jedna rama, trzy strefy; UI pikselowe, tylko 21 tokenów z `docs/grafika/tokens.json`, obrys 1 px `ink`, bez gradientów i zaokrągleń.

```
┌─────────────────────────────┐ <- ramka rzadkości (2 px, token niżej)
│ [ikona 96]  NAZWA CAPS      │ strefa 1: ikona v3 + nazwa Silkscreen (hd-title 24, ≤ 18 znaków)
│ [licznik]   ●●○ poziom      │          pipsy poziomu I–III, licznik w rogu ikony (hd-label 16, ≤ 3 znaki)
├─────────────────────────────┤
│ Jedno zdanie z liczbą.      │ strefa 2: opis (hd-body 22/28), liczba Silkscreen, kolor `bone`
│ Wada: …                     │          wada w `flesh`
├─────────────────────────────┤
│ [gniazdo] ≥ 5   TERAZ 3/5   │ strefa 3: warunek jako gniazdo (ikona + próg) + „TERAZ”
└─────────────────────────────┘          poziom III = gniazdo w innym kolorze (łagodniejszy warunek)
```

- **Tło karty** `void-2`, strefa 3 `void-deep`; tekst `bone` / drugorzędny `flesh`; wada `flesh`.
- **Rzadkość = kolor ramki** (2 px; Demoniczna 4 px), widoczna **przed** tekstem: **Zwykła `ash-light`** · **Rzadka `bone-shade`** · **Demoniczna `blood`** z wnętrzem `scab-dark` i napisem `DEMONIC` w `flesh`. Liczba rzadkości (`RARE 20%`) w `flesh-dark`. `alarm` zostaje wyłącznie na zagrożenie (np. RDZA tuż przed utratą poziomu), nie na rzadkość.
- **Warunek spełniony = „świeci”:** ikona z obwódką `bone` i blikiem; niespełniony = `flesh-dark`. Zieleń `grace` zarezerwowana dla Ocalonych (nie sygnał aktywności).
- **Licznik na ikonie** (także na pasie 64 px): `3/5`, `0:40`, `25`, pipsy ładunków. Perk bez stanu nie udaje licznika. Zdarzenie `perk_triggered` → ikona na pasie mruga raz (150 ms) i pokazuje „+0:03” przy Klepsydrze – nic nie dzieje się bez śladu.
- **Naklejki** na ikonie pasa: KŁÓDKA (`ash-light`), RDZA (`scab`, licznik `3`), CZYNSZ (`blood`, `−0:05`).
- **Podgląd:** najechanie na kartę w drafcie pokazuje „po wyborze: limit 0:15 → 0:25”.

**Juice odsłonięcia – 4 takty (≤ 2 s):**
1. 0–0,35 s: pauza, tło przyciemnione `void-deep` 60%, 3 rewersy (jednolite) wjeżdżają z dołu.
2. 0,35–0,95 s: odwracają się **kolejno co 0,15 s**.
3. Ramka rzadkości rozbłyska (100 ms) i gra dźwięk rzadkości **zanim** pojawi się tekst (fade 150 ms).
4. Po wyborze: wybrana karta kurczy się i **wlatuje na lewy pas** (350 ms, pips +1 lub nowa ikona); dwie pozostałe demon zgarnia ręką (300 ms).
- Suwak tempa animacji w Ustawieniach działa też na drafty; **Spacja** skraca odsłonięcie. **„Ogranicz ruch”:** karty od razu odwrócone, ramka bez rozbłysku, wybór = zamiana bez lotu (pierwsza klatka).

**Ikony do narysowania (dla Grafika; `icon_perk_<id>`, status `missing` do czasu rysunków):** 24 ikony kart (kolejność: **4 Demoniczne najpierw** – `night_shift`, `order_of_mercy`, `creditors_coin`, `averted_eye`); 3 naklejki (`icon_sticker_padlock`, `_rust`, `_rent`); 6 gniazd warunku (`icon_cond_streak`, `_sand_low`, `_wave`, `_tribute`, `_choir`, `_trial`); 3 ramki rzadkości; ok. 36 elementów. Wskazówka motywów: kości, szkło, sznur, rdza, łańcuch, dzwon, moneta, oko demona.

---

## 5. Co zamawiam / mierzę (nie wdrażam)

**Mechanik (KOLEJKA – po akceptacji):** `DraftSystem` (`pick_draft`, `reroll_draft`, `skip_draft`), `perk_state {id, level, counter, active, charges}` w snapshocie + zdarzenie `perk_triggered`, akcja `use_perk` (guziki, boty też), `level_effects[]` w `PerkDef`/`FateCardDef`, `cond_stat_mod` (planned → implemented, warunki: Passa ≥ N, piasek < X, maszyny bez bezczynności, oba pomocnicy, Chór pełny, fala miksowa), `perk_sticker {kind, counter}`; nowe staty/efekty z kolumny „ZAM.” (§2.3): `kill_cap_shackle_immune`, `cycle_finish_all`, `years_perk_cap`, `tribute_credit`, `trial_pity_after/_add`, `perk_level_bonus`, `shackle_skip_first`, `shackle_threshold_add_years`, `choir_full_overflow`.
**Analityk (po akceptacji):** weryfikacja kart [papier] (priorytet: 5, 10, 15, 16, 17, 18, 23), limit śnieżki 5–7 kart ×1,6–2,0, A-P1–A-P8 z P-114, równe szanse trzech stylów, pick-rate ≥ 15%, czy Demoniczna 10 mieści się w ×1,3.
**Grafik:** §4, ikony.

## 6. Otwarte pytania do autora (max 6, po jednym; rekomendacje)

1. **Trzy stopnie rzadkości (Zwykła / Rzadka / Demoniczna) jako stała cecha karty** czy dwa stopnie + Demoniczne tylko przy Scenie Demona? *Rekomendacja: trzy stopnie; Demoniczna od 20 Lat, max 1 na życie.*
2. **Naklejki demona (KŁÓDKA / RDZA / CZYNSZ) jako 1 z 3 opcji Kajdan** (zmienia treść L4, progi bez zmian)? *Rekomendacja: tak, od drugiego progu Kajdan, nigdy w Ostatnich.*
3. **Karty Lat (Piętno Dziesięciny, Rachunek Hazardu, Zegar Wierzyciela) w drafcie wyzwalanym Latami** (Q12: pętla Lata → perk → Lata)? *Rekomendacja: tak, z limitem jednego źródła ≤ 10 Lat na życie; jeśli nie – wypadają 3 karty, zostaje 21.*
4. **Guziki (Dzwon Kata, Krzywy Zsyp):** 2 w puli i Dźwignia Zsypu osobno, czy jeden guzik, a Dźwignia przechodzi w perk? *Rekomendacja: 2 + Dźwignia osobno.*
5. **Harmonogram draftów:** P-107 (5 na życie) czy gęstszy (2, 3, 5, 7, 9, 12, 15, 18 = ok. 7)? *Rekomendacja: P-107; gęściej dopiero po pierwszym pomiarze, bo 5–7 kart ≥ +10% daje ×1,6–2,0 i grozi śnieżką.*
6. **Odrzucenie wszystkich kart = +0:10 piasku** i reroll za walutę mniejszościową (50 → 75 → 100)? *Rekomendacja: tak; liczby do strojenia Analityka.*

_Historia: 2026-11-23 – dokument założony (projektant perków; zlecenie autora 23.11 na podstawie P-114 i P-115)._
