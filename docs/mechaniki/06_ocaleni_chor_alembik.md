# 06 · Ocaleni, Chór i Alembik

**Stan na:** 28.10.2026 · **Kanon:** `../DECYZJE.md` P1–P5, P7, K1, M7–M8, Z2, Z3, O5, D6, D10, D23, sekcja 3 („Ocalony”, „Nawrócenie”)
**Źródła:** Kolejka ofiar v3 §5, §9; Krew i Dusze v3 2.4–2.6, 3.2; Maszyny v3 §5–§6; Koperty v2 (Łaski, Zgaszona Świeca); Lata v3 5.5 (Zimne Cele); Perki §4 (Mercy Ledger, One Stays); Piwnica v4 §7.
**Liczby robocze**, `data/backroom/choir.tres`, `data/backroom/alembic.tres`.

---

## 1. Idea w jednym akapicie

**Ocalony** (`survivor`) to człowiek, który przeżył Maszynę i został przy niej: z wygranej Próby (30/40/60%), z Pokuty tier II/III (5/10%) albo z Opalu. Decyzja zapada **przy Maszynie** na karcie z trzema przyciskami: **CHÓR** (`CHOIR` – +5 Dusz co 20 s do końca życia), **ALEMBIK** (`ALEMBIC` – ok. 3:00 sączenia, kryształ albo Dusze ×3) i **REKRUTUJ** (`RECRUIT` – 0:15 piasku, od razu Kat albo Spowiednik). Zwykły Ocalony bez decyzji po **15 s** sam idzie do Chóru; rzadcy (Niewinny, Szczególni) czekają **30 s** i przechodzą na **Próg** Zaplecza – o nich zawsze decyduje gracz. Karta nie blokuje Maszyny. **Nie ma Celi ani Wypuszczenia; nie ma paska Nawrócenia.** Chór ma 3 miejsca na start (max 7) i osobne miejsce dla Szczególnego, który zamiast Dusz daje własny efekt. Alembik ma 1 kocioł na start (max 3) i tabelę losowań zależną od tego, kto się sączy.

---

## 2. Zasady szczegółowe

### 2.1 Skąd Ocalony (K1)

| Źródło | Szansa |
| --- | --- |
| Próba tier I / II / III – przeżycie | 30% / 40% / 60% |
| Pokuta tier II / III | 5% / 10% |
| Komora Oddechu (Pokuta III) | 10% (= tier III) |
| Opal w Pokucie | +15 pkt |
| Opal w Próbie | ×2 |
| Mercy Ledger (zbieg perków) | +10 pkt |
| Pact of the Flock | ×1,5 |
| Niewinny po przeżyciu (Próba lub Pokuta) | **zawsze** |
| Szczególny po przeżyciu | **zawsze** (ROBOCZE, patrz `02` §3) |
| Kat przy Próbie | nie zmienia szansy na Ocalonego |
| Spowiednik przy Próbie | nie zmienia szansy na Ocalonego (tylko przeżycie) |

Szansa na Ocalonego liczona **po** przeżyciu; cap 95%.

### 2.2 Karta przy Maszynie (P1)

| Element | Zasada |
| --- | --- |
| Pojawienie | Ocalony staje obok Maszyny (sprite 20×32 lub 32×48 rzadki), nad nim karta `SurvivorCard` z 3 przyciskami |
| Timer zwykłego | `TO THE CHOIR IN 0:15` (pasek `grace`); po 0 → Chór automatycznie |
| Timer rzadkiego | `WAITING 0:30` z czerwonym pulsem; po 0 → **Próg** na Zapleczu (bez automatycznej decyzji) |
| Chór pełny (zwykły, timer 0) | → wolny kocioł Alembiku; gdy i ten zajęty → Próg (przycisk Zaplecza pokazuje licznik `THRESHOLD 2`) |
| Blokowanie Maszyny | **nie** – Maszyna może od razu brać następną ofiarę; karta wisi obok |
| Kilka Ocalonych naraz | każdy ma własną kartę; karty układają się w rząd obok Maszyny (max 3 widoczne, reszta jako `+n`) |
| Pomocnik przy Maszynie | nie decyduje; automat robi tylko domyślny krok (Chór po 15 s) – P7 |
| Pauza | timery kart stoją w pauzie |
| Śmierć gracza | Ocaleni na kartach i na Progu przepadają |

Przyciski:

| Przycisk | EN | Warunek aktywności | Efekt |
| --- | --- | --- | --- |
| CHÓR | `CHOIR` | wolne miejsce w Chórze (Szczególny: wolne miejsce Szczególnego) | dołącza natychmiast |
| ALEMBIK | `ALEMBIC · 3:00` | wolny kocioł | zaczyna sączenie; na przycisku szanse w liczbach (`45% ×3 SOULS · 30% QUARTZ…`) |
| REKRUTUJ | `RECRUIT · 0:15` | wolne miejsce pomocnika i ≥ 15 s piasku; **nieaktywny dla Szczególnych** (`CAN'T BE RECRUITED`) | drugi krok: wybór `EXECUTIONER` / `CONFESSOR`, potem pomocnik staje przy wskazanej Maszynie (`07`) |

### 2.3 Chór (P2)

| | Wartość |
| --- | --- |
| Zwykły Ocalony | **+5 Dusz co 20 s** do końca życia |
| Niewinny | **+15 Dusz co 20 s** i nic więcej (D10) |
| Miejsca zwykłe | start **3**; kolejne za Dusze **50 / 100 / 150 / 200** (max **7**) |
| Miejsca Szczególnych | osobne, start **1**; więcej z perków (poza MVP) |
| Ciepła Cela → **Ciepły Chór (WARM CHOIR)** (Łaska, przemianowana) | +1 miejsce zwykłe (nie podnosi ceny kolejnych); max 2 szt. |
| Zimne Cele → **Zimny Chór (COLD CHOIR)** (Kajdany `spare`) | ROBOCZE: dochód Chóru −30% (zamiast „Nawrócenie wolniej”) |
| Zgaszona Świeca (karta) | jeden losowy zwykły Ocalony **ucieka z Chóru** (miejsce się zwalnia) |
| Rekrutacja z Chóru | klik członka → `RECRUIT` (0:15, wybór klasy); przestaje dawać Dusze |
| Wypłata | co 20 s `life_time_s`, każdy członek osobno od chwili dołączenia; zaokrąglenie: 5 (stałe) |
| Postęp życia ×1,25 | **nie dotyczy** Chóru (stałe +5; ROBOCZE – Dusze skalują się liczbą, nie mnożnikiem, K2) |

Szczególni w Chórze (zamiast Dusz):

| Szczególny | Efekt w Chórze | W kodzie |
| --- | --- | --- |
| Zegarmistrz | +0:05 piasku co 60 s | `choir_clockmaker_sand` |
| Kowal | 5 Złomu co 2 min | `choir_smith_scrap` |
| Lichwiarz | odsetki: 5% posiadanych Dusz co 60 s, max 25 | `choir_usurer_interest` |
| Hazardzista | +5 pkt szansy przeżycia we wszystkich Próbach | `choir_gambler_trial_add` |
| Kapłan | rekrutacja darmowa (0 piasku) | `choir_priest_free_recruit` |

Jedno miejsce Szczególnego = jeden efekt naraz. Drugi Szczególny → Alembik albo Próg.

Dochód: 7 zwykłych = 35 Dusz / 20 s = 105/min – porównywalne z Pokutą tier II; duszny run „skaluje się” Chórem (K2).

### 2.4 Alembik (P3)

| | Wartość |
| --- | --- |
| Kotły | start **1**; drugi **150 Dusz**, trzeci **300** (max 3) |
| Czas sączenia | **3:00** (`alembic_time_s` 180); perki mogą skracać (poza MVP) |
| Dostępność | od startu każdego życia (nie za schemat) |
| Odbiór | po 3:00 kocioł `READY`; klik zbiera wynik; kocioł zajęty do odbioru |
| Pauza | timer stoi |

Tabela losowań (`Rng.stream(&"alembic")`):

| Kto | Dusze ×3 | Kwarc | Granat | Onyks | Opal |
| --- | --- | --- | --- | --- | --- |
| Zwykły Ocalony | 45% | 30% | 17% | 7% | 1% |
| Szczególny | – | – | 60% | 30% | 10% |
| Niewinny | – | – | – | 70% | 30% |

**Blizna z Alembiku (D6, ROBOCZE):** wynik **Onyks** albo **Opal** daje **z szansą 50% (ROBOCZE, D6b)** dodatkowo **+1 Bliznę** (krótkie `+1` nad kotłem, `Meta.scars += 1` od razu; bez licznika w HUD). To jedno z dwóch bardzo rzadkich źródeł Blizn w trakcie życia (drugie: spalenie specjalnego Trofeum, `08`); wzór Blizn za życie dobiera Analityk po M3.

„Dusze ×3” = 3 × wycena Dusz Ocalonego (Średni 10 → 30; po mnożniku Zsypu i postępu życia z chwili ocalenia – zapisane w `VictimInstance.souls_value`). Wynik losowany **przy odbiorze** czy przy starcie? **ROBOCZE: przy starcie** (zapisany, odporny na reroll; UI pokazuje tylko szanse, nie wynik – F9 mówi o szansach, nie o wyniku).

### 2.5 Próg na Zapleczu

- Lista czekających Ocalonych (rzadcy po 30 s, zwykli przy pełnym Chórze i Alembiku).
- Na mapie Zaplecza: `THRESHOLD · 2 WAITING`; przycisk Zaplecza w Piwnicy (zakładka `ROOMS`) pokazuje licznik i czerwony wykrzyknik przy rzadkim.
- Z Progu: przeciągnij/klik Ocalonego → Chór (wolne miejsce) / Alembik (pusty kocioł) / `RECRUIT`.
- Bez limitu czekania w MVP; bez dochodu podczas czekania.

### 2.6 Rekrutacja (P4, P5) – skrót, pełne w `07`

- Natychmiastowa, **0:15 piasku** (Kapłan w Chórze: 0; Quick Conversion −20% → 0:12; Szczerość/Candour Łaska −20% – sumują się addytywnie: −40% → 0:09).
- Wymaga wolnego miejsca pomocnika (`HELPERS 1/2`).
- Gracz wybiera klasę; nic nie jest losowe.
- Szczególnych nie da się zrekrutować.
- Różaniec (Trofeum Kapłana, spalone): jeden Ocalony z Chóru od razu pomocnikiem za darmo (gracz wybiera, którego i klasę).

---

## 3. Przypadki brzegowe i interakcje

- **Chór pełny, kocioł zajęty, zwykły Ocalony, timer 0:** Próg. Próg nie ma limitu.
- **Timer rzadkiego 30 s a śmierć Maszyny-matki (rozbiórka):** karta zostaje przy miejscu siatki; Ocalony idzie na Próg od razu (ROBOCZE).
- **Rekrutacja bez piasku (< 15 s):** przycisk nieaktywny `NOT ENOUGH SAND`; przy Kapłanie aktywny.
- **Rekrutacja przy pełnych miejscach pomocników:** `HELPERS FULL`; można zwolnić pomocnika (klik pomocnika → `DISMISS`, bez zwrotu) – ROBOCZE.
- **Dłoń z Kaplicy (−1 miejsce pomocnika) przy 2 pomocnikach:** nikt nie znika; nowych nie można rekrutować, dopóki nie zwolni się miejsce poniżej limitu.
- **Lichwiarz odsetki przy 0 Dusz:** 0 (min 0, nie 5).
- **Lichwiarz + Ciepła Cela + Zgaszona Świeca:** Świeca nigdy nie zabiera Szczególnego ani Niewinnego (tylko zwykłego; ROBOCZE).
- **Niewinny w Chórze a Zimny Chór (COLD CHOIR) −30%:** 15 → 10 (zaokr. do 5 w dół).
- **Hazardzista w Chórze a Dwie Strony Monety (50% stałe):** nie działa na te 3 Próby.
- **Kapłan w Chórze a najem na Ladzie:** nie dotyczy (najem to Krew/Dusze).
- **One Stays (perk):** wybrany pomocnik przechodzi do następnego życia – stoi na posadzce od startu bez Maszyny (`UNASSIGNED`).
- **Alembik gotowy przy śmierci:** przepada.
- **Alembik a karta Kruchy Kryształ:** kryształ z Alembiku to „pierwszy zdobyty” → pęka przy włożeniu (nie przy odbiorze).
- **Ocalony z Pokuty przy Serii 3 (Komora Oddechu):** do 3 kart naraz; każda z własnym timerem.
- **Ocalony jednej waluty (Skruszony przeżył Próbę → 40 Dusz + Ocalony; Zatwardziały przeżył → „nic”, bez Ocalonego).**
- **Odkupienie (Łaska) +0:03 za Ocalonego:** w chwili pojawienia się karty, nie w chwili decyzji.

---

## 4. Na ekranie

- **Piwnica:** Ocalony obok Maszyny, karta `SurvivorCard` 3 przyciski (`CHOIR` ramka `grace`, `ALEMBIC · 3:00`, `RECRUIT · 0:15`), pod kartą pasek `TO THE CHOIR IN 0:12` (`Meter grace`) lub `WAITING 0:30` (`alarm`, puls). Szanse Alembiku jako mały tekst na przycisku. Rzadki: karta z ramką `alarm`, przycisk `RECRUIT` przekreślony.
- **Prawy panel:** kafel Dusz z `CHOIR 4/3+1 · +20 / 20s`; licznik `NEXT +20 IN 0:07`.
- **Zaplecze – Chór** (`RoomChoir`): dwie ławy, członkowie (sprite'y), miejsce Szczególnego z ikoną efektu, dochód `+35 SOULS / 20s`, `SEATS 5/7 · NEXT SEAT 150`, Próg po prawej; klik członka → `RECRUIT`.
- **Zaplecze – Alembik** (`RoomAlembic`): kotły 1–3 (zamknięte z ceną `150 SOULS`), w kotle sprite Ocalonego, pasek `1:48`, tabela szans w liczbach, `READY · COLLECT`, półka zebranych kryształów.
- **Mapa Zaplecza:** Próg z czekającymi (`THRESHOLD 2`), wykrzyknik przy rzadkim.
- Krew ograniczona: bez zmian (Ocaleni nie krwawią).

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `ChoirDef` (`start_seats` 3, `seat_prices` [50,100,150,200], `max_seats` 7, `special_seats` 1, `income_per_member` 5, `income_innocent` 15, `tick_s` 20), `AlembicDef` (`start_cauldrons` 1, `cauldron_prices` [150,300], `time_s` 180, `tables: Dictionary` {`normal`, `special`, `innocent` → wagi}) |
| Stan | `GameState.survivors_pending: Array[SurvivorInstance]` (przy Maszynach), `threshold: Array[SurvivorInstance]`, `choir: Array[SurvivorInstance]`, `choir_special: SurvivorInstance`, `choir_slots`, `cauldrons: Array[Cauldron]` (`survivor`, `started_t`, `result`) |
| `SurvivorInstance` | `uid`, `victim_uid`, `kind`: `normal/innocent/special`, `special_id`, `souls_value`, `machine_instance_id`, `decision_deadline_t`, `location`: `card/threshold/choir/alembic` |
| System | `SurvivorSystem` (karty, timery, auto-Chór, Próg), `BackroomSystem.choir_tick`, `.alembic_tick` |
| Sygnały | `survivor_spawned(uid, machine_id, kind)`, `survivor_decided(uid, choice)`, `survivor_auto_choir(uid)`, `survivor_to_threshold(uid)`, `choir_joined(uid)`, `choir_left(uid, reason)`, `choir_paid(amount)`, `choir_seat_bought(seats)`, `choir_special_effect(special_id, payload)`, `alembic_started(cauldron, uid)`, `alembic_finished(cauldron, result)`, `alembic_collected(cauldron, result)`, `cauldron_bought(count)`, `recruit_done(uid, helper_class)` |
| GameAPI | `decide({type:"survivor", uid, choice:"choir"|"alembic"|"recruit", helper_class, target_machine})`, `decide({type:"buy_choir_seat"})`, `decide({type:"buy_cauldron"})`, `decide({type:"collect_alembic", cauldron})`, `decide({type:"recruit_from_choir", uid, helper_class, target_machine})` |
| Staty | `survivor_chance_add`, `survivor_chance_mult`, `choir_income_mult` (Zimny Chór (COLD CHOIR) 0.7), `choir_slots_add` (Ciepły Chór (WARM CHOIR)), `recruit_cost_mult` (Quick Conversion 0.8, Candour 0.8 – add), `recruit_free` (Kapłan) |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy Ocalony | `tutorial_seen.first_survivor` | „He lived. Now he's yours. Choir sings for souls, the alembic boils him down, or recruit him – fifteen seconds of your sand.” / „Przeżył. Teraz jest twój. Chór śpiewa za Dusze, Alembik go wygotuje, albo zrekrutuj – piętnaście sekund twojego piasku.” |
| Pierwszy auto-Chór (timer 0) | `tutorial_seen.auto_choir` | „Too slow. He joined the choir on his own. They do that.” / „Za wolno. Sam poszedł do Chóru. Tak robią.” |
| Pierwszy rzadki Ocalony | `tutorial_seen.rare_survivor` | „That one won't wander off to sing. Decide – or find him on the threshold.” / „Ten sam nie pójdzie śpiewać. Zdecyduj – albo znajdź go na Progu.” |
| Pierwszy Alembik gotowy | `tutorial_seen.alembic_ready` | „The alembic's done. Go see what's left of him.” / „Alembik skończył. Idź zobacz, co z niego zostało.” |
| Pierwszy Chór pełny | `tutorial_seen.choir_full` | „No room in the choir. Buy a seat, or let the next one boil.” / „Brak miejsca w Chórze. Kup miejsce albo niech następny się gotuje.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `survivor_choice_share` (choir / alembic / recruit / auto) | jedna opcja > 80% u zestrojonego bota; `auto` > 50% u nowicjusza (karta nieczytelna) |
| `choir_income_share` – udział Chóru w Duszach | > 60% (Pokuta bez sensu) lub < 10% (Chór bez sensu) |
| `choir_seat_buy_minute` | miejsca nigdy nie kupowane |
| `alembic_ev` – wartość oczekiwana kotła vs 3 min Chóru | jedna opcja > 3× lepsza |
| `alembic_distribution` | odchylenie > 2 pp |
| `special_in_choir_value[id]` | jeden Szczególny > 3× cenniejszy od innych |
| `threshold_wait_s` | mediana > 90 s (gracz zapomina o Progu) |
| `recruit_cost_effective_s` | zestrojony bot rekrutuje > 6 pomocników na życie (za tanio) |

---

## 8. Poza MVP / odrzucone

- Cela, Wypuszczenie (+150% Dusz) – zastąpione Chórem.
- Pasek Nawrócenia, ucieczka/sabotaż – zniesione (P4).
- Rekrutacja Szczególnych jako unikalnych pomocników – nie (P5).
- Perki skracające Alembik – później.
- Więcej miejsc Szczególnych – z perków, poza MVP.
- Przesłuchanie Ocalonego (schemat zamiast rekrutacji) – poza MVP (Schematy §10).
- Limit czekania na Progu – poza MVP.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Karta przy Maszynie, 15/30 s, Próg | P1 |
| Chór zamiast Celi, miejsca, Szczególni | P2 |
| Alembik: tabela, kotły, od startu | P3 |
| Bez Nawrócenia, rekrutacja 0:15 | P4 |
| Źródła pomocników, Szczególni nie | P5 |
| Pomocnik nie decyduje | P7 |
| Szanse na Ocalonego | K1 |
| Kryształy z Alembiku | M7, M8 |
| Różaniec (Trofeum Kapłana) | Z2 |
| Zaplecze od startu: Chór, Alembik | Z3 |
| Niewinny w Chórze +15 / 20 s, nic więcej | D10 |
| Blizna z Alembiku (Onyks/Opal, ROBOCZE) | D6 |
| Szczególni: Kolejka v3, bez wariantu latowego | D23 |
| Łaski/Kajdany przemianowane pod Chór | sekcja 3 („Nawrócenie”) |
