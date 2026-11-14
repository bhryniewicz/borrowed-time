# 15 · Hazard i ryzyko

**Stan na:** 28.10.2026 · **Kanon:** `../DECYZJE.md` F9, F10, M2, M3, W4, E1, E2, E7, L2, L3, L4, D2, D9, D16, D17, D18, sekcja 3 („Hazard”, „Próba”, „Ostatnia Szansa”)
**Źródła:** Koncept v2 §9 (lista 5 miejsc – nieaktualna); Maszyny v3 §6–§7 + dec. 28.10; Koperty v2 §4.4–4.6, §9; Lata v3 3.4, 4.1; Krew i Dusze v3 2.1a; Perki §4 (gałąź Hazard, zbiegi); Analityk §9 (Katalog kontroli: Ruletka i Zakłady); system designu (ekran Hazard wycofany 28.10).
**Liczby robocze.**

---

## 1. Idea w jednym akapicie

Po wycofaniu ekranu **Hazard** (Bęben, Trzy Fiolki, Koło Demona, Gra z Demonem) i ekranu **Zabić czy ocalić** (zakłady o Próbę) ryzyko nie jest osobną mini-grą, tylko **sześcioma miejscami w pętli**: (1) **Próby** – każda ofiara w Próbie to rzut o ×2 łupu i Ocalonego/Trofeum; (2) **Słój Krwi** – Próba z trzecim wynikiem, **odbiciem** (−15 s z Twojej klepsydry); (3) **Czarna Koperta** – 2:00 piasku za jedną kartę w ciemno, 45% złą; (4) **Drobny Druk** – umowa: dobra karta odkryta + zła zakryta z 1–3 pieczęciami; (5) **Pakty** – najpierw dają, potem krótko zabierają; (6) **Ostatnia Szansa** – 12 lat za minutę życia. Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2). Wszędzie obowiązuje zasada uczciwości: **szanse i ceny zawsze widoczne liczbami przed decyzją tam, gdzie decyzja jest** (Próby, Lada, Pakty), a tam, gdzie los jest celowo ukryty (zawartość Kopert), gracz wie, że nie wie, i zna cenę. Demon oszukuje w słowach, nigdy w liczbach. Ulepszenia dają „szczęście”, ale nigdy nie zamieniają hazardu w pewniak (cap 95%).

---

## 2. Zasady szczegółowe

### 2.1 Mapa ryzyka (zastępuje Koncept v2 §9)

| # | Gdzie | Co stawiasz | Szansa | Wygrana | Przegrana | Widoczność szans | Plik |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | **Próba** (Maszyna rodziny `trial`) | ofiarę i cykl (5–14 s) | `survive_chance` 50/40/… ± modyfikatory, [5%, 95%] | przeżycie: Dusze ×2 + Ocalony 30/40/60% | śmierć: Krew ×2 + Trofeum 30/40/60% (obie strony coś dają – ryzyko dotyczy **której** waluty) | **tak** – nad Maszyną i w tooltipie, po wszystkich modyfikatorach | `03` |
| 2 | **Słój Krwi** (Próba II, Seria 2) | jak wyżej + **własny piasek** | przeżycie 40 / śmierć 45 / **odbicie 15%** (ROBOCZE) | jw. | odbicie: −15 s, ofiara znika bez łupu | **tak** – trzy liczby na Maszynie | `03` |
| 3 | **Czarna Koperta** | 2:00 piasku (+0:30 za kolejną) | 45% zła (rz. 5–6) / 45% mocna / 10% Demoniczna (rz. 7) | +3:00, +2/+10 lat, Onyks/Opal, Klucz, Zatrzymana Klepsydra | −1:00, −3 lata, Kruchy Kryształ, Rozbiórka, Demon Pamięta | **nie** (E2 – celowo); cena tak | `10` |
| 4 | **Drobny Druk** | nic (darmowa), ale „obie albo żadna” | zła karta: 1 pieczęć = rz. 2–3, 2 = rz. 4, 3 = rz. 5; szansa 3 pieczęci rośnie z Niepokojem (+15 pp/etap) | dobra rz. 3–5 odkryta | zła odpowiednia do pieczęci | **częściowo** – dobra jawna, siła złej jawna (pieczęcie), treść złej ukryta | `10` |
| 5 | **Pakty** (karty na Rękę) | przyszłość: Pokuta stoi 0:45, spłata 2:30, Próba = śmierć | deterministyczne (Dwie Strony Monety: 3 Próby po dokładnie 50%) | +120 Krwi, +2:00, ×3 Krwi, ×2 łupu | koszt zapisany na karcie | **tak** – cały Pakt na karcie | `10` |
| 6 | **Ostatnia Szansa** | 12 lat (pewna strata) | 100% | +1:00 | – (ryzyko: czy minuta wystarczy) | **tak** | `01`, `11` |
| – | **Popielata – klauzula** | kara jawna (Pośpiech 0:15, Zatwardziałość, Zgaszona Świeca, Krzepnięcie) | 0% losu – ryzyko w wyborze | podwójna Łaska | kara od razu | **tak** – klauzula na karcie | `10` |
| – | **Ofiara jednej waluty w Próbie** | cykl | jak Próba | ×2 w swojej walucie | „nic” | tak | `02` |
| – | **Onyks w Wyroku** | – | 15% ×3 / 5% odbicie −10 s | łup ×3 | −10 s | tak (tooltip kryształu) | `04` |
| – | **Lombard Ciała** (D249) | część ciała (12 sztuk + Głowa) | 0% losu | +0:30…+2:00, Głowa +10:00 | kara do końca życia, sumuje się; Głowa jako ostatnia = śmierć | tak | `08` |

### 2.2 Próby – jedyne miejsce ryzyka „co cykl” (M2, M3)

- **Bez zakładów:** gracz nie stawia piasku ani Krwi na wynik; nie ma „pomóż/przeszkodź”. Wpływ gracza = wybór Maszyny, kryształu (Kwarc +10, Onyks 2 rzuty, Opal ×2 Ocalony), pomocnika (Spowiednik +15 / Kat −15 i +10 Trofeum), Łask (Lada +20 na 0:30; Łaska Prób +5), kart (Łut Szczęścia +20; Zatwardziałość −20), Chóru (Hazardzista +5), postaci (Hazardzista +5 pkt Ocalony), Kajdan (−10; Głusi Grzesznicy cap 40%), tagu Grzech (+20).
- **Wartość oczekiwana** Próby tier I (Skrzynia, 50%, Średni 10/10): 0,5 × 20 Krwi + 0,5 × 20 Dusz = 20 waluty / 5 s + 0,15 Trofeum + 0,15 Ocalonego – wyższa niż Wyrok I (10 / 6 s), ale losowa co do waluty. To celowa premia za oddanie kontroli (×2).
- Cewka Losu zmniejsza wariancję (2 z 3 wyników stałe).
- **Zysk z „szczęścia” nigdy nie jest pewniakiem:** `trial_survive_cap` 0,95, `floor` 0,05.

### 2.3 Słój Krwi – odbicie (dawna Ruletka)

- Trzy wyniki, każdy widoczny liczbą na Maszynie: `SURVIVE 40 · DIE 45 · BACKFIRE 15` (ROBOCZE podział; modyfikatory szansy przeżycia przesuwają granicę przeżycie/śmierć, **nie** zmieniają odbicia; Krzywy Bęben nie dotyczy).
- Odbicie: `backfire(machine_id, 15)` → `Hourglass.spend_sand(15, &"backfire")` – **bez floor 0:05** (świadome ryzyko; może zabić). Ofiara znika bez łupu, bez Trofeum, bez +1 s.
- Seria 2: dwa niezależne rzuty; dwa odbicia = −30 s.
- „Początek buildu losowości”: Słój + Onyks w Próbie (2 rzuty – odbicie liczy się jako gorszy wynik; drugi rzut może je anulować – ROBOCZE: tak) + Hazardzista w Chórze + Łaska.

### 2.4 Czarna Koperta i Drobny Druk – ryzyko ukryte, cena jawna

- Czarna: EV ma wychodzić ~0 (Koperty §9); najgorszy wynik −3:00 łącznie (cena + Głód), najlepszy zwykły +1:00 netto (Pożyczona Godzina), wyniki zmieniające życie: Klucz, Rozbiórka, Dekada.
- Wax Seal (perk): pierwsza Czarna bez złej karty.
- Drobny Druk: gracz „czyta pieczęcie” – 1 pieczęć zwykle warto podpisać, 3 raczej nie; demon podnosi stawkę z Niepokojem.
- Zabezpieczenie: żadna zła karta nie zabija (floor 0:05) i nie trwa do końca życia (E2).

### 2.5 Ruletka o lata – poza MVP (D9)

Ruletka o lata wypada z MVP (D9) – pełny opis i warunki powrotu w `POZA_MVP.md` P2. Nic z niej nie implementujemy.

### 2.6 Ostatnia Szansa – ryzyko pewnej straty

Nie jest losowa; ryzyko polega na tym, że 12 lat (12% Progu) idzie za 1:00, która może nie wystarczyć. Perk One More Chance: 2 razy. Krótszy Lont: 0:30. Zastępuje „wszystko albo nic na Blizny” (sekcja 3 DECYZJE.md).

### 2.7 Zasady uczciwości (F9, F10)

1. **Każda liczba widoczna przed decyzją tam, gdzie jest decyzja:** szansa Próby (po modyfikatorach), trzy liczby Słoja, pełna treść Paktu, klauzula, cena każdej Koperty, pieczęcie DD, cena Ostatniej Szansy.
2. **Szansa w UI = szansa w kodzie:** test 10 000 rzutów ±1% (Maszyny v3 T3 AC) dla każdej Próby i każdej konfiguracji modyfikatorów; `LootCalc`/`ResolveSystem` to czyste funkcje.
3. **Ukryte tylko to, co ma być ukryte**, i gracz o tym wie: zawartość i szanse Kopert (E2). Rzadkość po odsłonięciu.
4. **Losowość tylko przez `Rng`** z osobnym strumieniem (`trials`, `envelopes`, `alembic`, `victims`) – bez „gumowej taśmy”, bez licznika pecha (`pity_counter` usunięty), bez cichego podkręcania.
5. **Demon oszukuje w słowach, nigdy w liczbach:** teksty mogą zniechęcać/zachęcać, liczby są prawdziwe.
6. **Ryzyko nie zabija przez zaskoczenie:** karty i klauzule floor 0:05; odbicie Słoja i Onyksu **może** zabić, bo liczba jest na Maszynie (gracz wie); utrzymanie Spowiednika może dobić (gracz widzi).
7. **Szczęście ≠ pewniak:** cap 95% szansy Próby; Dwie Strony Monety wymusza 50%; max 5 lat stawki.
8. **Brak nieskończonej pętli:** Czarna drożeje +0:30, Upust drożeje w pp, Danina max 5, Pakty jednorazowe.
9. **Nie kopiujemy Piły:** próby z ceną jako idea; bez cytatów, lalki, haseł.

### 2.8 Perki i zbiegi dotyczące ryzyka (E7, D2, D18)

| Perk | Stan | Efekt |
| --- | --- | --- |
| Cheap Envelopes | OK | Koperty −10% Krwi |
| Deeper Pockets (zastępuje Loaded Help – D18) | OK | +1 slot Ręki (2 → 3); Loaded Help poza MVP (D2, `POZA_MVP.md` P1) |
| Free Reroll | OK | 1 `REROLL` Koperty na życie |
| Wax Seal | OK | pierwsza Czarna bez złej |
| Demon's Wager (zbieg Pomocnicy+Hazard) | **POZA MVP** (D2, P1) | zbieg wolny – zamiennik od projektanta perków (ROBOCZE) |
| Double or Nothing (zbieg Hazard+Klepsydra) | **POZA MVP** (D2, P1) | zbieg wolny – zamiennik od projektanta perków (ROBOCZE); w MVP **nie ma żadnego zakładu** |
| Pact of the Flock | OK | Koperty +25% Krwi (cena) |
| Hazardzista (postać) | OK | +5 pkt Ocalony / piasek +5% |

### 2.9 Profil `gamble` (L4)

Udział ofiar w Próbach + Koperty (1 = 2 ofiary). Kajdany `gamble`: Fałszywe Koperty, Krzywy Bęben; Ostatnie: Demon nie gra. Tag < 10% nie wypada.

---

## 3. Przypadki brzegowe i interakcje

- **Odbicie Słoja przy 0:10 piasku:** śmierć (po Borrowed Minute / Ostatniej Szansie, jeśli są). Liczba 15% była widoczna – zgodne z zasadą 6.
- **Onyks w Próbie (2 rzuty) a Słój:** rzut A = odbicie, rzut B = przeżycie → przeżycie (lepszy dla gracza). Dwa odbicia → odbicie.
- **Dwie Strony Monety a Słój:** szansa przeżycia 50%, odbicie 15% → przeżycie 42,5 / śmierć 42,5 / odbicie 15 (ROBOCZE: Pakt ustala stosunek przeżycie:śmierć 1:1 w pozostałej puli).
- **Czarna za ostatnie 2:00:** zakup zablokowany przy `sand ≤ price + 5` (ROBOCZE).
- **Wax Seal a Czarna z Talii (darmowa):** liczy się jako „pierwsza Czarna”, jeśli pierwsza.
- **Drobny Druk a Fałszywe Koperty:** ROBOCZE bez zmian.
- **Ostatnia Szansa:** zabiera `years`, nie `years_peak`.
- **Próba a Niewinny (60/60):** ×2 = 120 w jednej walucie + zawsze Ocalony przy przeżyciu – najwyższa stawka na jednego grzesznika; −0 pkt (Niewinny bez kary), Szczególny −15.
- **Hazardzista (postać) + Hazardzista (Szczególny w Chórze):** +5 pkt Ocalony i +5 pkt przeżycia – sumują się.
- **Demon nie gra a Talia:** żeton bezużyteczny.
- **Kajdany `gamble` u gracza bez Prób:** niemożliwe (< 10%).

---

## 4. Na ekranie

- **Próba:** nad Maszyną stała plakietka `SURVIVE 55%` (po modyfikatorach, aktualizowana przy zmianie pomocnika/boostu); Słój: `40 · 45 · 15` z ikonami (płomyk `grace`, kropla `blood`, klepsydra `alarm`). Tooltip rozbicia: `BASE 40 · CONFESSOR +15 · QUARTZ +10 · HARDENED −10 = 55`.
- **Czarna Koperta:** w zakładce bez szans, tylko `2:00 SAND`; przy najechaniu: `ONE CARD · FACE DOWN · THE REST IS MY SECRET`.
- **Drobny Druk:** pieczęcie 1–3 na rewersie złej (`alarm`), dobra odkryta; `SIGN` (`DangerButton`) / `REFUSE`.
- **Pakt:** cała treść na karcie, dwie linie: `GET:` / `PAY:`.
- **Ostatnia Szansa:** `LAST CHANCE · 12 YEARS · +1:00 · ONCE` w panelu (alarm) i na ladzie.
- **Klauzula:** na dole karty `CLAUSE · HASTE 0:15`.
- Ekrany wycofane: Hazard (`ScreenGamble`: Bęben, Trzy Fiolki, Koło Demona, Gra z Demonem), Zabić czy ocalić (`ScreenKillOrSpare`, `BetOption`, `StakeStepper`) – usunąć z systemu designu lub oznaczyć `WITHDRAWN`.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Systemy | `ResolveSystem` (Próby, odbicie), `EnvelopeSystem` (Czarna, DD, Pakty), `Hourglass`/`YearsSystem` (Ostatnia Szansa). **Brak** `GambleSystem` (wycofany razem z ekranem – jego odpowiedzialności rozdzielone) |
| Rng | `Rng.stream(&"trials")`, `&"envelopes"`, `&"alembic"`, `&"victims"` – osobne strumienie, seed życia w `Run.run_seed` |
| Staty | `trial_survive_add`, `trial_survive_cap` 0.95, `trial_survive_floor` 0.05, `backfire_chance` (per Maszyna/kryształ), `backfire_sand_s` 15 / 10, `extra_loot_add` (Krzywy Bęben −10), `envelope_black_bad_pct` 0.45, `fine_print_three_seals_pct` 0.2 + 0.15×stage, `curse_floor_s` 5 |
| Sygnały | `trial_resolved(machine_id, victim_uid, chance_shown, chance_used, survived)` (obie liczby – test parzystości), `backfire(machine_id, sand_lost)`, `fine_print_signed(good, bad, seals)`, `card_revealed(..., is_bad)`, `last_chance_used`, `risk_taken(kind, stake, ev)` (zbiorczy dla Analityka – ROBOCZE) |
| GameAPI | `decide({type:"place_victim", …})` (Próba), `decide({type:"buy_envelope", id:"black"})`, `decide({type:"fine_print", answer})`, `decide({type:"play_card", uid})` (Pakt), `decide({type:"last_chance"})`; `available_actions()` zwraca przy każdej z nich `chance`, `payout`, `cost`, `ev_hint` (tylko dla botów; UI nie pokazuje EV) |
| Testy | `test_trial_parity.gd`: dla każdej Maszyny `trial` × zestaw modyfikatorów: 10 000 rzutów, |UI − kod| ≤ 1 pp; `test_envelope_distribution.gd` |

---

## 6. Samouczek

Kwestie w plikach `03` (Próba, Seria), `10` (Czarna, Drobny Druk, zła karta), `11` (cena w latach, Ostatnia Szansa). Dodatkowo:

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsza Próba (= pierwsza Maszyna w życiu 1; kwestia `first_machine`) | – | patrz `14` #3 |
| Pierwsze odbicie (Słój/Onyks) | `tutorial_seen.backfire` | *The jar bit back. Fifteen seconds of yours. It said so on the glass.* / Słój ugryzł. Piętnaście twoich sekund. Było napisane na szkle. |
| Pierwszy Pakt zagrany | `tutorial_seen.pact` | *Signed. You'll get yours first. Then I get mine.* / Podpisane. Najpierw dostaniesz swoje. Potem ja swoje. |
| Pierwsza Próba z pomocnikiem przy 95% | `tutorial_seen.cap` | *Ninety-five. That's as kind as the odds get. Nothing here is certain.* / Dziewięćdziesiąt pięć. Łaskawiej los nie bywa. Tu nic nie jest pewne. |

---

## 7. Co sprawdza Analityk (Analityk §9: „Próba”, „Koperty”; sekcja „Ruletka i Zakłady” – **wycofana / POZA MVP**, D49)

| Metryka | Alarm |
| --- | --- |
| `trial_chance_parity` | |UI − kod| > 1 pp |
| `trial_ev_vs_verdict` – wartość Próby I vs Wyrok I na minutę | Próba > 1,8× Wyroku (zawsze lepsza) lub < 0,9× (nigdy) |
| `blood_jar_backfire_deaths` | > 10% śmierci w runach ze Słojem |
| `black_ev`, `black_loop_profit` | EV poza ±10% ceny; zysk z pętli przy 10:00 zapasu > 0 |
| `fine_print_sign_by_seals` – podpisywalność wg pieczęci | 3 pieczęcie podpisywane > 50% i opłacalne (demon za miękki) |
| `gamble_style_win_share` | > 60% wygranych |
| `hazard_ends_run_share` – życia zakończone bezpośrednio przez ryzyko (odbicie, Głód, Pożyczka) | > 30% u bota `hazardzista` |
| `risk_free_run_share` – wygrane kampanie bez żadnego ryzyka poza Próbami | 0% (hazard obowiązkowy) lub 100% (hazard bezwartościowy) |
| `pact_play_rate`, `pact_net_value` | Pakt nigdy niezagrany / zawsze dodatni (brak ceny) |
| `last_chance_value` | zestrojony bot zawsze kupuje (za tania) |
| `double_or_nothing_use` (jeśli wejdzie) | zawsze/nigdy |

---

## 8. Poza MVP / odrzucone

- Ekran Hazard: Bęben (6 komór, 1–5 naboi), Trzy Fiolki, Koło Demona – wycofane; Słój Krwi przejmuje rolę „Ruletki” jako Próba losowości (M2).
- Zakład o Próbę (kurs ×2,5 itd.), pomóż/przeszkodź, `BetOption`, `StakeStepper`, ekran Zabić czy ocalić – wycofane (M3, W4).
- Gra z Demonem (zdarzenie: fiolki, kość) – poza MVP.
- Ostatnia Szansa „wszystko albo nic na Blizny” – zastąpiona.
- Lakowa Koperta – poza MVP.
- `GambleSystem` jako osobny system – usunięty z architektury.
- Perki z zakładami Loaded Help, Demon's Wager, Double or Nothing – poza MVP (D2, `POZA_MVP.md` P1); Deeper Pockets zajmuje węzeł Loaded Help (D18).
- Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).
- Pakty z Lat („+5 lat, piasek 1,3× przez 3 min”) – poza katalogiem.
- Hazardzista z tańszą Czarną – nie w MVP (Q12).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Szanse i ceny zawsze widoczne; demon oszukuje w słowach | F9 |
| Nie kopiujemy Piły | F10 |
| Ruletka jako Próba losowości (Słój Krwi) | M2 |
| Próby bez zakładów, ±10 pkt | M3, D16 |
| Ekrany Hazard i Zabić czy ocalić wycofane | W4 |
| Czarna Koperta, Drobny Druk | E1 |
| Szanse ukryte w Kopertach, złe krótko, floor 0:05 | E2 |
| Perki Hazardu | E7 |
| Ruletka o lata poza MVP | D9 |
| Ostatnia Szansa za 12 lat | L3 |
| Tag `gamble` w Kajdanach | L4 |
| Perki z zakładami poza MVP; Deeper Pockets | D2, D18 |
| Lista miejsc hazardu (nowa) | sekcja 3 („Hazard”) |
