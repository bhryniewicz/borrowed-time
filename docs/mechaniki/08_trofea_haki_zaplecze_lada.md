# 08 · Trofea, Haki, Zaplecze i Lada Demona

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` Z1–Z7, C6, M8, P2–P3, P5, O6, K1, L3, S6, D6, D9, D14, D14b, D14c, D1, D24
**Źródła:** Kolejka ofiar v3 §7–§9; Krew i Dusze v3 2.3, 2.6, 4.2–4.3; Lata v3 4.1, 3.6; Maszyny v3 §4–§5; Koperty v2 (Lichwa, Demon Pamięta); Perki §4 (Chapel Key, Master's Workshop); Piwnica v4 §5, §7.
**Liczby robocze**, `data/backroom/*.tres`, `data/counter/*.tres`.

---

## 1. Idea w jednym akapicie

Zabity zostawia czasem **Trofeum** (`+1 TROPHY` nad Maszyną) – ząb, maskę, pukiel – które trafia na **tacę w Hakowni (max 4)**; piąte automatycznie spala najstarsze. Trofeum można **powiesić** na Haku (+5% Krwi ze wszystkich zabójstw do końca życia; start 2 Haki, max 5) albo **spalić** w Piecu (+0:20 piasku). Zabity Szczególny zostawia **specjalne Trofeum** z własnym efektem po spaleniu; zabity Naznaczony (Wyrok II+) zostawia **Klepsydrę** (+2 lata, nie da się powiesić). **Zaplecze** (`ROOMS`) to mapa pomieszczeń, gdzie czas **płynie**: od startu Chór, Alembik, Hakownia, Piec; do zbudowania Złomowisko (`BUILD`, 60 Krwi + 15 Dusz); za kluczem Warsztat (koszt budowy Maszyn w piasku −15% do końca życia – D14b) i Kaplica (Pokój Ofiary: 4 części ciała). **Klucz** z Karty Losu to jeden przedmiot z wyborem przy użyciu (D1): otworzyć zamknięte pomieszczenie **albo** +1 Gniazdo do końca życia; gdy wszystko otwarte, nadal można wziąć Gniazdo; „+1 rok” tylko jako trzecia opcja, gdy gracz nie chce żadnego. **Lada Demona** (`DEMON`, czas **stoi**) sprzedaje za Krew (Upust, Danina, Szał, Kwarc, Kat), za Dusze (Okup, Łaska, Granat, Spowiednik) i za Lata (Pieczęć, Zerwanie Kajdan, Ostatnia Szansa). Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).

---

## 2. Zasady szczegółowe

### 2.1 Trofea (Z1, Z2)

| Skąd | Szansa |
| --- | --- |
| Wyrok tier II / III | 5% / 10% |
| Próba tier I / II / III (śmierć) | 30% / 40% / 60% |
| Kat przy Próbie | +10 pkt |
| Zabity Szczególny | zawsze, specjalne |
| Zabity Naznaczony w Wyroku tier II+ | zawsze, Klepsydra Naznaczonego (dodatkowo do zwykłego rzutu) |
| Ofiara jednej waluty w złej Maszynie | nigdy („nic”) |

Przepływ: `trophy_dropped` → znacznik `+1 TROPHY` nad Maszyną (zwykłe ramka `blood`, specjalne `alarm` + wykrzyknik) → taca w Hakowni (`TRAY 3/4`). Taca pełna + nowe: **najstarsze** spala się samo z efektem spalenia; komunikat `TRAY FULL · TOOTH BURNT · +0:20` (specjalne też – z własnym efektem).

| Wybór | Gdzie | Efekt |
| --- | --- | --- |
| Powieś (`HANG`) | wolny Hak | +5% Krwi z każdego zabójstwa do końca życia (do sumy premii) |
| Spal (`BURN`) | Piec | zwykłe +0:20; specjalne wg tabeli |
| Zdejmij i spal (`UNHOOK → BURN`) | Hak → Piec | efekt spalenia, tracisz +5% |
| Klepsydra Naznaczonego | tylko Piec | +2 lata |

Haki: start **2**, kolejne **50 / 100 / 150 Krwi**, max **5** (+25%). Reset co życie. HUD: `HOOKS 1/2`, `TRAY 3/4`.

Specjalne Trofea:

| Szczególny | Trofeum | EN | Spalenie | Powieszenie |
| --- | --- | --- | --- | --- |
| Zegarmistrz | Zegar | THE WATCH | +0:30 piasku | +5% jak zwykłe |
| Kowal | Młot | THE HAMMER | 15 Złomu | +5% |
| Lichwiarz | Sakiewka | THE PURSE | 100 Krwi | +5% |
| Hazardzista | Talia | THE DECK | darmowa Koperta (gracz wybiera rodzaj ze sklepu; Czarna też; nie podnosi licznika ceny – ROBOCZE) | +5% |
| Kapłan | Różaniec | THE ROSARY | jeden Ocalony z Chóru → pomocnik za darmo (wybór i klasa gracza) | +5% |
| Naznaczony | Klepsydra | THE HOURGLASS | +2 lata | **nie da się** |

**Blizna ze spalenia (D6, ROBOCZE):** spalenie **specjalnego** Trofeum (Szczególnego lub Klepsydry Naznaczonego) daje **z szansą 50% (ROBOCZE, D6b)** dodatkowo **+1 Bliznę** (krótkie `+1` nad Piecem, bez licznika w HUD). To jedno z dwóch bardzo rzadkich źródeł Blizn w trakcie życia (drugie: Alembik – Onyks/Opal, `06`); wzór Blizn za życie dobiera Analityk po M3.

### 2.2 Zaplecze – mapa (Z3)

| Rodzaj | Pomieszczenia | Jak się dostaje | Czas |
| --- | --- | --- | --- |
| Od startu | **Chór** (`choir`), **Alembik** (`alembic`), **Hakownia** (`hook_room`) z **Piecem** (`furnace`) | są; waluty kupują ulepszenia (miejsca, kotły, Haki) | płynie |
| Do zbudowania | **Złomowisko** (`scrapyard`) | jeden przycisk `BUILD · 60 BLOOD + 15 SOULS`; bez schematu; 5 Złomu / min | płynie |
| Za kluczem | **Warsztat** (`workshop`), **Kaplica** (`chapel`) | tylko klucz (albo perk od startu); bez schematu i budowy | płynie |
| Próg (`threshold`) | czekający Ocaleni | zawsze | – |

Wejście: zakładka `ROOMS` w prawym panelu → mapa (`ScreenBackroom`); klik pomieszczenia → ekran pomieszczenia; Esc wraca. Rama, prawy panel zostają. Demon na dolnym pasku znika na Zapleczu i Ladzie.

Złomowisko: po `BUILD` licznik `+5 IN 0:42`; Master's Workshop (zbieg): zbudowane od startu, „budowle −30%” → cena kotłów/miejsc/Haków −30% (ROBOCZE przemapowanie).

Warsztat (D14b): po otwarciu **koszt budowy Maszyn w piasku −15% do końca życia** (stat `build_sand_mult` 0.85; dotyczy tylko piasku – waluty i Złom bez zmian). Nic nie produkuje, nie ma licznika; na mapie po otwarciu plakietka `WORKSHOP · BUILD −15% SAND`. Dawne „Warsztat produkuje Mechanizm” (Kolejka v3) i „5 Złomu / min” (robocze z D14) – **nieaktualne**; Mechanizm usunięty (D14, D14c). Krew i Dusze 4.3 podawało dodatkowy koszt (125 Krwi + 25 Dusz) – **nieaktualne**, Kolejka v3: tylko klucz.

### 2.3 Klucze (Z4, D1)

1. Źródło: Karta Losu `KEY` (`THE KEY`, rz. 7, Czarna). Karta daje **+1 klucz** do licznika; sama niczego nie otwiera.
2. Licznik `KEYS n` w prawym panelu i na mapie. **Jeden rodzaj Klucza** – o tym, na co idzie, decyduje gracz przy użyciu.
3. Użycie (D1): klik `KEYS n` w panelu albo kłódki na mapie → okno wyboru z 2–3 opcjami:
   - `OPEN · WORKSHOP` / `OPEN · CHAPEL` – otwiera wybrane zamknięte pomieszczenie do końca życia (opcja widoczna tylko dla pomieszczeń jeszcze zamkniętych);
   - `+1 SLOT` – +1 Gniazdo do końca życia (zawsze dostępne; może przekroczyć limit Gniazd z perków, ale nie liczbę miejsc na posadzce – `03`);
   - `+1 YEAR` – **tylko** gdy gracz nie chce żadnego z powyższych (trzecia opcja, zawsze widoczna, ale podrzędna – mniejszy przycisk).
   Klik kłódki na mapie otwiera to samo okno z podświetloną opcją tego pomieszczenia.
4. Następne życie: pomieszczenia zamknięte od nowa, Gniazda wracają do bazy (chyba że perk).
5. Gdy oba pomieszczenia otwarte: w oknie zostają `+1 SLOT` i `+1 YEAR`. Karta `KEY` **nie zamienia się** w `+1 YEAR` – zawsze daje klucz.
6. Perki: Chapel Key (zbieg Kreślarz+Ofiary) otwiera Kaplicę od startu; Warsztat od startu – perk w gałęzi Maszyn (do dopisania, ROBOCZE: zamiast/obok Careful Hands – zgłoszone).
7. Klucz jest zużywany dopiero po potwierdzeniu wyboru; Esc w oknie wyboru nie zużywa klucza.

### 2.4 Kaplica – Pokój Ofiary (Z5)

| Część | EN | Piasek teraz | Kara do końca życia | W kodzie |
| --- | --- | --- | --- | --- |
| Palec | FINGER | +0:36 | budowa Maszyn ×1,25 (koszt budowy i schematu – waluty i Złom; piasek też) | `machine_cost_mult` 1.25 |
| Ucho | EAR | +0:45 | Passa spada po 3 s zamiast 4 | `streak_window_s` 3 |
| Oko | EYE | +1:03 | Dusze dają mniej piasku: Okup, Odkupienie, Zegarmistrz w Chórze ×0,5 (ROBOCZE) | `souls_to_sand_mult` 0.5 |
| Dłoń | HAND | +1:30 | −1 miejsce pomocnika | `helper_slots` −1 |

Każda część **raz na życie**; karta pokazuje piasek i karę w liczbach „przed → po” przed `GIVE`. Plakietka kary w HUD (ikona z tooltipem). Krew ograniczona: ikony z opatrunkiem, bez rozbryzgu. Kaplica **nie daje lat** w MVP (Lata 3.6 „2–3 lata” – ROBOCZE: nie; zgłoszone).

### 2.5 Lada Demona (Z6, Z7, C6, L3)

Pauza `counter`. Demon na środku, po lewej Krew, po prawej Dusze, na ladzie Lata. Klik przedmiotu → demon mówi, karta z ceną, `BUY`. Wszystkie ceny liczbami przed zakupem (F9).

| Dział | Pozycja | EN | Waluta | Efekt | Cena | Limit / wzrost |
| --- | --- | --- | --- | --- | --- | --- |
| Krew | Upust | BLEED OUT | Krew | +0:15 | 10% posiadanej (min 25) | +5 pp za zakup |
| Krew | Danina | TRIBUTE | Krew | +2 lata | 20% posiadanej (min 150) | +10 pp za zakup, max 5/życie |
| Krew | Szał | FRENZY | Krew | wybrana Maszyna 50% szybciej przez 0:30 | 40 | ta sama Maszyna: odświeża; różne Maszyny: osobno |
| Krew | Kwarc | QUARTZ | Krew | +1 Kwarc | 75 | oferta 2 szt. (Kwarc/Granat), odnawia się co 5:00 |
| Krew | Kat do wynajęcia | EXECUTIONER FOR HIRE | Krew | pomocnik | 100 | ×1,5 za każdy najem |
| Dusze | Okup | RANSOM | Dusze | piasek 5% wolniej | 25 / 50 / 100 | max 3 (−15%); Cichy Piasek ma własny limit −4% (D8c) |
| Dusze | Łaska | GRACE | Dusze | Próby +20 pkt przeżycia przez 0:30 | 40 | odświeża |
| Dusze | Granat | GARNET | Dusze | +1 Granat | 150 | jw. oferta |
| Dusze | Spowiednik do wynajęcia | CONFESSOR FOR HIRE | Dusze | pomocnik | 100 | ×1,5 |
| Lata | Pieczęć | THE SEAL | Lata | blokuje najbliższe Kajdany (próg mija bez kary); przy progu z 2 Kajdanami blokuje **jedne z dwóch** – gracz wybiera które (D24) | 5 (D24) | nie działa na Ostatnie Kajdany; jedna aktywna naraz |
| Lata | Zerwanie Kajdan | BREAK THE SHACKLE | Lata | zdejmuje jedne wybrane aktywne Kajdany | 12 | nie Ostatnie |
| Lata | Ostatnia Szansa | LAST CHANCE | Lata | przy 0:00 wracasz z 1:00 | 12 | raz na życie (perk: 2); dostępna też w alarmie z panelu |
| Lata | Reroll oferty schematów | – | Lata | na ekranie oferty (`ScreenDemonOffer`), nie na Ladzie | 3, +1 za użycie (ROBOCZE) | – |

Mnożniki cen: Lichwa (Kajdany) +25%; Demon Pamięta +25% przez 1:00; Krąg VI: ceny w latach +25%. Loaded Help – poza MVP (D2); Łaska bez zniżki perkowej.

Boosty działają **na czas** (Szał, Łaska): żeton pod klepsydrą z licznikiem; licznik stoi w pauzie.

---

## 3. Przypadki brzegowe i interakcje

- **Taca pełna, spalane najstarsze = Klepsydra Naznaczonego:** +2 lata automatycznie (zgodnie z zasadą). Gracz dostaje toast `TRAY FULL · HOURGLASS BURNT · +2 YEARS`.
- **Talia spalona automatycznie:** darmowa Koperta czeka jako żeton `FREE ENVELOPE` w zakładce `ENVELOPES` do użycia (ROBOCZE).
- **Różaniec spalony automatycznie przy pustym Chórze:** efekt przepada (toast `ROSARY BURNT · NO ONE TO FREE`) – ROBOCZE; alternatywa: żeton do użycia później.
- **Hak zdjęty:** Trofeum wraca na tacę? **Nie** – „zdejmij i spal” to jedna akcja (Hak → Piec). Nie ma zdjęcia bez spalenia.
- **+5% a Niewinny/Szczególny zabity:** liczy się normalnie.
- **Pieczęć kupiona, a próg daje 2 Kajdany (75%):** Pieczęć blokuje **jedne z dwóch** – na ekranie Kajdan gracz wybiera, które Kajdany zdjąć Pieczęcią, drugie przyjmuje normalnie (D24).
- **Zerwanie Kajdan przy 0 aktywnych:** nieaktywne.
- **Danina przy 150 Krwi (min):** 20% = 30 → min 150 → cena 150 (cała Krew). Wymaga ≥ 150.
- **Upust/Danina a Demon Pamięta:** procent ×1,25.
- **Oferta kryształów a kupienie obu:** puste do odnowienia (`NEW IN 3:12`).
- **Lada w alarmie:** dostępna (pauza), Ostatnia Szansa widoczna na ladzie i w panelu – ten sam zakup.
- **Kaplica otwarta perkiem + karta KEY:** w oknie wyboru `OPEN · WORKSHOP`, `+1 SLOT`, `+1 YEAR`; drugi KEY (wszystko otwarte) → `+1 SLOT` albo `+1 YEAR` (D1).
- **Klucz a Gniazda na limicie z perków:** `+1 SLOT` działa ponad limit perkowy; blokuje tylko fizyczny brak miejsca na posadzce (15) – wtedy opcja wyszarzona z powodem `FLOOR FULL`.
- **Warsztat a Palec z Kaplicy:** mnożniki się składają (×1,25 × 0,85 ≈ ×1,06 na piasek); Palec dotyczy też walut i Złomu, Warsztat tylko piasku (D14b).
- **Złomowisko a Pakt Master's Workshop:** `BUILT` od startu, przycisk `BUILD` znika.
- **Oko a Okup kupiony przed Okiem:** mnożnik 0,5 działa na tempo od chwili oddania (Okup −15% → −7,5%) – ROBOCZE; prostsza alternatywa: Oko dotyczy tylko przyszłych efektów. Zgłoszone.
- **Dłoń przy 2/2 pomocnikach:** nikt nie znika (`07`).
- **Esc na Ladzie w trakcie animacji demona:** zamyka natychmiast.

---

## 4. Na ekranie

- **Piwnica:** `+1 TROPHY` nad Maszyną (klik → otwiera Hakownię); przycisk Zaplecza (zakładka `ROOMS`) z licznikiem Trofeów i czerwonym wykrzyknikiem przy specjalnym do obejrzenia i przy rzadkim na Progu.
- **Mapa Zaplecza** (`ScreenBackroom`): plan pomieszczeń w stylu Piwnicy; Chór, Alembik, Hakownia+Piec, Złomowisko (`BUILD` z ceną / `+5 IN 0:42`), Warsztat i Kaplica jako ciemne sylwetki z kłódką (`USE A KEY` / `LOCKED · NEED A KEY`), Próg z czekającymi, licznik `KEYS 1` (klik → okno wyboru Klucza, D1; `13` §UI).
- **Hakownia** (`RoomHooks`): belka z Hakami (`HOOKS 2/2 · +10%` – suma 2 powieszonych × 5%, puste mocowania z ceną `50 BLOOD`), taca `TRAY 3/4` z Trofeami (specjalne z wykrzyknikiem i tooltipem efektu), Piec z płomieniem; klik Trofeum → `HANG` / `BURN · +0:20`; klik powieszonego → `UNHOOK & BURN`.
- **Kaplica** (`RoomChapel`): ołtarz z 4 kartami części (`FINGER · +0:36 · BUILD ×1.25`), `GIVE`; oddane karty wyszarzone; animacja krótka, krew na ołtarzu (`_reduced`: opatrunek).
- **Warsztat** (`RoomWorkshop`): bez własnego ekranu – po otwarciu obiekt na mapie z plakietką `BUILD −15% SAND` i tooltipem „koszt budowy Maszyn w piasku −15% do końca życia” (D14b); w HUD mały żeton przy `SLOTS`/koszcie budowy (jak plakietki Kaplicy, ale „dobra”).
- **Okno wyboru Klucza** (`KeyChoicePopup`, D1): tytuł `USE A KEY · KEYS n`, 2–3 opcje w rzędzie (`OPEN · WORKSHOP`, `OPEN · CHAPEL`, `+1 SLOT`), pod nimi mniejszy `+1 YEAR`; `CANCEL`/Esc bez zużycia klucza; czas płynie (to Zaplecze/Piwnica).
- **Lada** (`ScreenDemonCounter`): `TIME PAUSED`, demon za ladą (reaguje spojrzeniem na klik przedmiotu), trzy strefy, karta przedmiotu z ceną i `BUY`; ceny w latach w osobnym kolorze (L6); pozycje niedostępne wyszarzone z powodem (`MAX`, `NEED 12 YEARS`, `CLOSED`).
- **Prawy panel:** `HOOKS 1/2`, `TRAY 3/4`, `KEYS 0`; żetony boostów pod klepsydrą (`FRENZY 0:21`, `GRACE 0:08`); plakietki kar Kaplicy.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `TrophyDef` (`id`: `tooth/mask/lock/watch/hammer/purse/deck/rosary/marked_hourglass`, `name_key`, `is_special`, `can_hang`, `burn_effect: Dictionary`, `icon`); `RoomDef` (`id`, `kind`: `start/build/key`, `build_cost`, `upgrades: Array`); `CounterItemDef` (`id`, `section`: `blood/souls/years`, `currency`, `price_mode`: `fixed/table/percent_owned`, `price`, `prices`, `price_pct`, `price_min`, `price_step_pp`, `growth_mult`, `max_buys`, `cooldown_s`, `effect`) |
| Stan | `GameState.tray: Array[TrophyInstance]` (max 4), `hooks: Array[TrophyInstance or null]`, `hooks_total` 2, `rooms_open: Dictionary[room → bool]`, `keys: int`, `chapel_given: Array[StringName]`, `counter_buys: Dictionary[item → int]`, `counter_cooldowns: Dictionary`, `seal_active: bool`, `free_envelope_tokens: int` |
| Systemy | `TrophySystem` (`drop`, `hang`, `burn`, `auto_burn`), `BackroomSystem` (pomieszczenia, klucze, Kaplica), `CounterSystem` (ceny, zakupy, oferta kryształów, boosty) |
| Staty | `hook_blood_add` 0.05 × n, `machine_cost_mult`, `build_sand_mult` (Warsztat 0.85 – D14b), `slots_total` (+1 za Klucz – D1), `streak_window_s`, `souls_to_sand_mult`, `helper_slots`, `price_mult_all` (Lichwa, Demon Pamięta), `years_price_mult` (Krąg VI) |
| Sygnały | `trophy_dropped(uid, def_id, machine_id)`, `trophy_hung(uid, hook_index)`, `trophy_burnt(uid, effect, auto)`, `tray_overflow(burnt_uid)`, `hook_bought(count)`, `room_built(room)`, `room_unlocked(room, by)` (`key`/`perk`), `key_gained`, `key_used(target)` (`target`: `room_id` / `slot` / `year`), `chapel_given(part, sand, penalty)`, `counter_opened`, `counter_bought(item, price, currency)`, `counter_offer_refreshed(items)`, `boost_started(id, duration)`, `boost_ended(id)`, `seal_bought`, `seal_consumed(stage)`, `shackle_broken(id)`, `years_wagered(stake, won, payout)` |
| GameAPI | `decide({type:"trophy", uid, action:"hang"|"burn"|"unhook_burn"})`, `decide({type:"buy_hook"})`, `decide({type:"build_room", room})`, `decide({type:"use_key", target})` (`target` ∈ {`workshop`, `chapel`, `"slot"`, `"year"`}; odmowy: `no_key`, `not_locked`, `floor_full`) – D1, `decide({type:"chapel_give", part})`, `decide({type:"buy_counter", item, target})`, `decide({type:"wager_years", stake})` |
| Dane | `data/trophies/*.tres` ×9, `data/backroom/{choir,alembic,hook_room,scrapyard,workshop,chapel}.tres`, `data/counter/*.tres` ×13 |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsze Trofeum | `tutorial_seen.first_trophy` | „He left something behind. Hang it for a taste of every kill, or burn it for twenty seconds. It's waiting in the back.” / „Coś po nim zostało. Powieś – posmak każdego zabójstwa; spal – dwadzieścia sekund. Czeka na zapleczu.” |
| Pierwsze specjalne Trofeum | `tutorial_seen.special_trophy` | „Now that's a keepsake. Burn it and see what the man was worth.” / „To dopiero pamiątka. Spal i zobacz, ile był wart.” |
| Pierwsze `TRAY FULL` | `tutorial_seen.tray_full` | „Tray's full. The oldest went into the fire. Tidy up or I will.” / „Taca pełna. Najstarsze poszło w ogień. Sprzątaj albo ja to zrobię.” |
| Pierwsze otwarcie Zaplecza | `tutorial_seen.rooms` | „The back rooms. Time doesn't stop here, so don't dawdle.” / „Zaplecze. Czas tu nie staje, więc nie zwlekaj.” |
| Pierwsza otwarta Lada | `tutorial_seen.counter` | „My counter. Blood on the left, souls on the right, years on the glass. Everything has a price. Everything.” / „Moja lada. Krew po lewej, Dusze po prawej, lata na szkle. Wszystko ma cenę. Wszystko.” |
| Pierwszy klucz | `tutorial_seen.key` | „A key. It opens a door back there – or makes room for one more machine. Your choice.” / „Klucz. Otwiera drzwi na zapleczu – albo robi miejsce na jeszcze jedną Maszynę. Twój wybór.” |
| Pierwszy otwarty Warsztat | `tutorial_seen.workshop` | „The workshop. Every machine you build from now on costs less sand.” / „Warsztat. Każda Maszyna, którą od teraz zbudujesz, kosztuje mniej piasku.” |
| Pierwsza Kaplica | `tutorial_seen.chapel` | „The chapel. Give a piece of yourself for time. The piece doesn't grow back.” / „Kaplica. Oddaj kawałek siebie za czas. Kawałek nie odrośnie.” |
| Pierwsza Danina | `tutorial_seen.tribute` | „Blood for years. Generous of me. The next one costs more.” / „Krew za lata. Hojne z mojej strony. Następna kosztuje więcej.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `trophy_hang_vs_burn` | > 85% jedna opcja |
| `tray_overflow_share` – ile Trofeów spalonych automatycznie | > 50% (gracz nie zagląda) |
| `hook_value_s` – zysk z Haka vs +0:20 | Hak nigdy się nie zwraca przed śmiercią w życiach < 5 min |
| `room_visit_interval_s` | > 3 min między wizytami (Zaplecze zapomniane) |
| `scrapyard_build_minute` | zawsze < 2:00 (obowiązkowy) |
| `key_usage_share` (Warsztat / Kaplica / `+1 SLOT` / `+1 YEAR`) | > 80% jedno; `+1 YEAR` > 10% (gracz nie chce niczego – reszta za słaba) |
| `workshop_sand_saved_s` – piasek zaoszczędzony przez Warsztat do śmierci | < 0:30 w życiach > 8 min (Warsztat nie wart klucza) |
| `chapel_give_share`, `chapel_death_delay_s` | Kaplica używana w > 80% żyć (za tania) / nigdy |
| `counter_item_buy_share[id]` | pozycja < 2% zakupów (martwa) |
| `tribute_years_share` | Danina > 25% lat w krwawym runie (L2: ≤ 10% Progu naraz, ale suma 5×2 = 10 lat OK) |
| `price_ui_vs_code` | różnica (F9) |

---

## 8. Poza MVP / odrzucone

- Sala Prób, Archiwum (Kronika) – wypadają (Z3).
- Pokoje Ołtarz/Rzeźnia/Cele/Konfesjonał ze strefami Wagi – poza MVP.
- Kuźnia, Kostnica – poza MVP (S6).
- Wymiana Krew ↔ Dusze na Ladzie – poza MVP (K5).
- Lakowa Koperta jako nagroda za Szczególnych – poza MVP.
- Gra z Demonem – poza MVP.
- Haki +10% – zastąpione +5%.
- Efekt zabitego Szczególnego „od razu” – zastąpiony Trofeum.
- Kaplica za lata – ROBOCZE nie w MVP.
- Mechanizm – usunięty z gry (D14, D14c); Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).
- Warsztat produkujący Mechanizm / Złom (5 / min) – zastąpione zniżką piasku −15% (D14b).
- Wariant „Klucz tylko do pomieszczenia” i osobna karta „+1 Gniazdo rz. 7” – zastąpione jednym Kluczem z wyborem (D1).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Trofea, taca 4, Haki +5%, Piec +0:20, Haki 2→5 | Z1 |
| Specjalne Trofea | Z2 |
| Zaplecze: 3 rodzaje, czas płynie, Złomowisko `BUILD` | Z3 |
| Klucz uniwersalny, perki otwierające | Z4 |
| Jeden Klucz z wyborem: pomieszczenie / +1 Gniazdo / (+1 rok gdy gracz nie chce żadnego); `use_key(target)` | D1 |
| Kaplica: 4 części | Z5 |
| Lada: działy, boosty na czas | Z6 |
| Danina, Krwawa Godzina | Z7 |
| Czas na Ladzie: Upust, Okup | C6 |
| Kryształy na Ladzie | M8 |
| Chór, Alembik od startu | P2, P3 |
| Najem pomocników | P5 |
| Klepsydra Naznaczonego | O6 |
| Ostatnia Szansa, Pieczęć, Zerwanie, reroll | L3 |
| Ruletka o lata poza MVP | D9 |
| Pieczęć 5 lat, jedne z dwóch Kajdan | D24 |
| Jedna część: Złom; Mechanizm usunięty | D14, D14c |
| Warsztat: koszt budowy Maszyn w piasku −15% do końca życia | D14b |
| Blizna ze spalenia specjalnego Trofeum (ROBOCZE) | D6 |
