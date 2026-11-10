# 14 · Samouczki – głos demona

**Stan na:** 08.11.2026 · **Kamień:** M1 (stub), M12 (pełny – zaimplementowane: logika M12, §10.2) · status: zaimplementowana · **Kanon:** `../DECYZJE.md` T1, T2, W2, W4, H1, C4, F13, D1, D5b, D7, D11, D13b, D14, D14b
**Źródła:** Piwnica v4 §5; Koncept v2 §2, §10; Plan implementacji M9 („samouczek w głosie demona”); Postacie §1; Perki §2; Analityk dec. 12; pozostałe pliki `mechaniki/` (sekcje „Samouczek” – ten plik je zbiera i porządkuje).
**Teksty EN = na ekranie (`locale/strings.csv`, klucze `TUT_*` – konwencja M0 §5; dawne `tut.*`), PL = tłumaczenie. Wszystkie kwestie robocze, do redakcji; imię i głos demona robocze zostają – D11 („THE DEMON”).**

---

## 1. Idea w jednym akapicie

Samouczek prowadzi **głos demona** w dymku na dolnym pasku Piwnicy. Nie ma osobnego trybu, okien „kliknij tutaj” ani blokowania gry: każda kwestia pada **raz na całą grę** przy **pierwszym pojawieniu się** nowej rzeczy (pierwsza fala, Maszyna, łup, Trofeum, Ocalony, Koperta, karta w Ręce, Lada, Zaplecze, Schematy, Kajdany, alarm, śmierć, Blizny, Drzewo Blizn, postać…) i niczego nie zatrzymuje poza ekranami, które i tak pauzują. Do kwestii dochodzi **podświetlenie** elementu (ramka `bone` pulsująca 2 klatki, do pierwszego kliknięcia albo 10 s) i w razie potrzeby **odsłonięcie** zakładki lub przycisku, który do tej pory był ukryty. Pierwsze życie jest celowo krótkie (ok. 3 min) i uczy pętli: fala → Maszyna → łup → alarm → śmierć → Blizny → perk. Drugie i trzecie życie stopniowo odsłaniają resztę. Flaga `Meta.tutorial_flags[<id>]` zapisuje każdą kwestię; ustawienie `skip_tutorial` ustawia wszystkie flagi naraz i odsłania wszystkie zakładki.

---

## 2. Zasady szczegółowe

### 2.1 Zasady ogólne (T1, T2)

| Zasada | Ustalenie |
| --- | --- |
| Nośnik | `DemonSystem.say(line_id, kind = tutorial)` → awatar + dymek na dolnym pasku (W2); dłuższe kwestie na ekranach decyzji jako dymek na tym ekranie |
| Raz na całą grę | `Meta.tutorial_flags[id] = true` ustawiane **po wyświetleniu** (nie po wyzwoleniu); zapis w `user://save.json` (`Save`) |
| Nie blokuje | brak pauzy, brak „kliknij, żeby kontynuować”; dymek 5–6 s (czas rzeczywisty), klik zamyka |
| Kolejka | jedna kwestia naraz; oferta demona ma pierwszeństwo; niewyświetlona kwestia czeka w `speech_queue` max 30 s, potem wraca do puli (flaga nie ustawiona) |
| Podświetlenie | `TutorialSystem.highlight(node_path, until_click := true, ttl_s := 10)` – ramka `bone` 2 px pulsująca; max 1 naraz |
| Odsłanianie | zakładki/przyciski ukryte do pierwszego warunku (`tab_unlocked(tab)`); po odsłonięciu widoczne na zawsze (`Meta.ui_unlocked[]` – pole dochodzi w M12) |
| Pomiń samouczek | Ustawienia → `SKIP TUTORIAL` (domyślnie off): ustawia wszystkie `tutorial_seen.* = true` i `ui_unlocked = all`; odwracalne (`RESET TUTORIAL` czyści flagi) |
| Język | EN na ekranie, PL przez `tr()`; klucze `tut.<id>` |
| Nie zdradza | Sceny Demona, zawartości Kopert, szans ukrytych |
| Ton | krótko, złośliwie, bez wykrzykników; 1 linia (max 2); demon oszukuje w słowach, nigdy w liczbach |

### 2.2 Pierwsze trzy życia – co jest widoczne

| Element | Życie 1 | Życie 2 | Życie 3+ |
| --- | --- | --- | --- |
| Zsyp, pierścienie, Maszyna startowa, klepsydra, Krew/Dusze, `LIFE n` | widoczne | | |
| Zakładka `MACHINES` + `DRAFTING TABLE` | odsłania się przy ≥ 15 Krwi lub Dusz (ok. 0:40) | | |
| Zakładka `ENVELOPES` | odsłania się przy ≥ 25 Krwi (ok. 1:30) – **cel życia 1: jedna Szara** | | |
| Lata (`YEARS`) | widoczne, pierwsza kwestia w 1:00 | | |
| Alarm, `LAST CHANCE` | alarm tak; przycisk Ostatniej Szansy **ukryty** (nie ma 12 lat) | pokazany, gdy `years ≥ 12` po raz pierwszy | |
| Zakładka `ROOMS` | ukryta | odsłania się przy pierwszym Trofeum **lub** pierwszym Ocalonym **lub** 60 Krwi + 15 Dusz (Złomowisko) | |
| Zakładka `CRYSTALS` | ukryta | ukryta | odsłania się przy pierwszym krysztale (Alembik/Koperta/Lada/perk) |
| Zakładka `HELPERS` | ukryta | ukryta | przy pierwszym Ocalonym z aktywnym `RECRUIT` **lub** 100 Krwi/Dusz |
| Zakładka `DEMON` (Lada) | ukryta | odsłania się przy pierwszym alarmie z ≥ 25 Krwi **lub** w 3:00 | |
| Zsyp: `RING 40` | ukryte mocowania | widoczne od 40 Krwi | |
| Waga | ukryta | widoczna od 2:00 życia | |
| Drobny Druk, oferta schematu | **nie przychodzą** (życie krótsze niż 5:00 i flaga `life_index == 1`) | normalnie (5:00) | |
| Kajdany | niemożliwe (25 lat) | możliwe (rzadko) | |
| Ekran wyboru postaci | brak (H1) | brak, dopóki brak odblokowania | po odblokowaniu Rzeźnika (po 2 życiach) → od życia 3 |
| Drzewo Blizn | po śmierci, z podświetleniem perka I Klepsydry | | |
| Drzewko Maszyny (`ScreenUpgradeTree`) | ukryte | ukryte | od życia 3 (treść wg `perki/02`, D3) |

Odsłonięcie zakładki = animacja wsunięcia + kwestia demona + podświetlenie. Warunki „lub” – pierwszy spełniony.

### 2.3 Lista „pierwszych razów” – pełny scenariusz

Kolumny: id flagi (`tutorial_seen.<id>`), warunek wyzwolenia (sygnał EventBus), kwestia EN / PL, co podświetlić / odsłonić, typowe życie.

| # | id | Warunek | EN / PL | Podświetl / odsłoń | Życie |
| --- | --- | --- | --- | --- | --- |
| 1 | `welcome` | `life_started` (life_index 1) | *Three minutes of sand. Make them count – or make them bleed.* / Trzy minuty piasku. Wykorzystaj je – albo wykrwaw. | klepsydra | 1 |
| 2 | `first_wave` | `wave_dropped` (pierwsza) | *Fresh ones. Click a sinner, then click a machine. The rest is their problem.* / Świeżutcy. Kliknij grzesznika, potem Maszynę. Reszta to ich problem. | pierwsza ofiara, potem Maszyna startowa | 1 |
| 3 | `first_machine` | `victim_selected` (pierwszy raz) | *That chest? One key fits. Put someone in and let them guess.* / Ta skrzynia? Pasuje jeden klucz. Wsadź kogoś i niech zgaduje. | Skrzynia Kluczy | 1 |
| 4 | `first_blood` | `blood_changed` delta > 0 (pierwszy) | *Blood. Spend it fast – it was never meant to sit still.* / Krew. Wydawaj szybko – nie po to płynie, żeby stać. | kafel Krwi | 1 |
| 5 | `first_souls` | `souls_changed` delta > 0 | *A soul. Slower than blood, but it keeps. Souls build things that last.* / Dusza. Wolniejsza niż krew, ale się trzyma. Dusze budują to, co trwa. | kafel Dusz | 1 |
| 6 | `kill_sand` | `sand_added` reason `kill_bonus` | *Every death buys you a grain. Don't get greedy – the glass has a limit.* / Każda śmierć kupuje ziarenko. Nie bądź chciwy – klepsydra ma limit. | `+1` przy klepsydrze | 1 |
| 7 | `drafting` | `tab_unlocked(machines)` (≥ 15 waluty) | *My drawings. The bottom row is yours for a price. The rest you'll have to earn – or beg me for.* / Moje rysunki. Dolny rząd jest twój za cenę. Resztę musisz zasłużyć – albo mnie o nią prosić. | odsłoń `MACHINES`, podświetl `DRAFTING TABLE` | 1 |
| 8 | `pause` | `pause_pushed` (pierwsza, dowolny powód) | *Time stands still while you think. It won't wait while you act.* / Czas stoi, gdy myślisz. Nie poczeka, gdy działasz. | `PausedBadge` | 1 |
| 9 | `scrap` | `parts_changed(scrap)` > 0 | *Scrap. Springs, chains, teeth. Every machine wants some.* / Złom. Sprężyny, łańcuchy, zęby. Każda Maszyna chce trochę. | licznik Złomu | 1 |
| 10 | `build` | `machine_built` (pierwsza zbudowana) | *A new toy. It takes slots – you have four. Spend them wisely.* / Nowa zabawka. Zajmuje Gniazda – masz cztery. Wydawaj mądrze. | `SLOTS 2/4` | 1 |
| 11 | `envelope` | `tab_unlocked(envelopes)` (≥ 25 Krwi) | *Sealed. Could be scrap, could be sand, could be a little curse. Tear it open.* / Zapieczętowana. Może Złom, może piasek, może mała klątwa. Rozerwij. | odsłoń `ENVELOPES`, podświetl Szarą | 1 |
| 12 | `first_year` | `years_changed` ≥ 1 | *A year back. Ninety-nine to go. Don't do the math – it's depressing.* / Rok z powrotem. Zostało dziewięćdziesiąt dziewięć. Nie licz – to przygnębiające. | `YEARS 1/100` | 1 |
| 13 | `sin_match` | `loot_paid` z `sin_match` | *Pride into the Maiden. Poetic. Also fifty percent more blood.* (tekst z `{sin}`, `{machine}`) / Pycha do Panny. Poetycko. I pięćdziesiąt procent więcej krwi. | `SIN MATCH` | 1–2 |
| 14 | `alarm` | `alarm_entered` (pierwszy) | *Hear that? Last grains. The counter is open, if you have something to sell.* / Słyszysz? Ostatnie ziarna. Lada jest otwarta, jeśli masz co sprzedać. | odsłoń `DEMON` (jeśli ≥ 25 Krwi), podświetl | 1 |
| 15 | `death` | `life_ended` (pierwsza) | *And that's that. Don't worry – you'll be back. They always come back.* / I po wszystkim. Nie martw się – wrócisz. Zawsze wracają. | – (przejście do podsumowania) | 1 |
| 16 | `scars` | `ScreenLifeSummary` (pierwszy) – dymek na ekranie | *Scars. The only thing you keep. Spend them on the tree – they don't wash off.* / Blizny. Jedyne, co zachowasz. Wydaj na drzewie – nie zmywają się. | `SCAR TREE · N to spend` | 1 |
| 17 | `scar_tree` | `ScreenScarTree` (pierwszy) – dymek | *Carve where it hurts least. Or most. The first cut is always the glass.* / Rzeźb tam, gdzie boli najmniej. Albo najbardziej. Pierwsze cięcie to zawsze klepsydra. | węzeł Sand Reserve (8 Blizn – P-080 A) | 1 |
| 18 | `nothing` | `loot_nothing` | *That one had nothing for this machine. Read the tag next time.* / Ten nie miał nic dla tej Maszyny. Następnym razem czytaj plakietkę. | plakietka ofiary jednej waluty | 1–2 |
| 19 | `single_currency` | `victim_arrived` ofiara `contrite`/`hardened` (pierwsza) | *Crossed-out soul. Nothing to save there – only blood. Pick the right machine.* / Przekreślona dusza. Nie ma czego ratować – tylko krew. Wybierz dobrą Maszynę. | plakietka | 1–2 |
| 20 | `streak` | `streak_changed` ≥ 3 | *Keep them coming. Hesitate and the streak dies with them.* / Nie przerywaj. Zawahasz się – Passa umrze razem z nimi. | pasek Passy | 2 |
| 21 | `idle` | `machine_idle_long` (pierwszy) | *It's hungry. So am I.* / Jest głodna. Ja też. | `PULL!` | 2 |
| 22 | `first_trophy` | `trophy_dropped` (pierwsze) | *He left something behind. Hang it for a taste of every kill, or burn it for twenty seconds. It's waiting in the back.* / Coś po nim zostało. Powieś – posmak każdego zabójstwa; spal – dwadzieścia sekund. Czeka na zapleczu. | odsłoń `ROOMS`, podświetl `+1 TROPHY` | 2 |
| 23 | `rooms` | `ScreenBackroom` (pierwsze) | *The back rooms. Time doesn't stop here, so don't dawdle.* / Zaplecze. Czas tu nie staje, więc nie zwlekaj. | Hakownia | 2 |
| 24 | `first_survivor` | `survivor_spawned` (pierwszy) | *He lived. Now he's yours. Choir sings for souls, the alembic boils him down, or recruit him – fifteen seconds of your sand.* / Przeżył. Teraz jest twój. Chór śpiewa za Dusze, Alembik go wygotuje, albo zrekrutuj – piętnaście sekund twojego piasku. | karta Ocalonego; odsłoń `ROOMS` i `HELPERS` | 2 |
| 25 | `auto_choir` | `survivor_auto_choir` | *Too slow. He joined the choir on his own. They do that.* / Za wolno. Sam poszedł do Chóru. Tak robią. | kafel Dusz (`CHOIR`) | 2 |
| 26 | `counter` | `counter_opened` (pierwsze) – dymek na Ladzie | *My counter. Blood on the left, souls on the right, years on the glass. Everything has a price. Everything.* / Moja lada. Krew po lewej, Dusze po prawej, lata na szkle. Wszystko ma cenę. Wszystko. | Upust | 2 |
| 27 | `hand` | `card_to_hand` (pierwsza) | *That one keeps. Bottom-left pocket. Click it when the moment's right – it plays itself.* / Ta zostaje. Lewa dolna kieszeń. Kliknij, gdy przyjdzie pora – zagra się sama. | `HAND 1/2` | 2 |
| 28 | `bad_card` | `card_revealed` `is_bad` (pierwsza) | *Oh dear. It passes. Nothing from an envelope lasts – not even that.* / Ojej. Minie. Nic z Koperty nie trwa – nawet to. | żeton klątwy | 2 |
| 29 | `crowd` | `chute_upgraded(crowd)` lub pierwszy klik `RING 40` | *More rings, more meat, cheaper meat. A butcher's bargain.* / Więcej pierścieni, więcej mięsa, tańsze mięso. Rzeźnicki układ. | mocowanie `RING` | 2 |
| 30 | `sift` | pierwszy tooltip Zsypu z `SIFT` aktywnym | *Fewer, finer sinners. Patience pays in souls.* / Mniej grzeszników, ale lepszych. Cierpliwość płaci duszami. | tooltip Zsypu | 2–3 |
| 31 | `goal_met` | `goal_met` (pierwszy) | *Thirty through the verdicts. The ink's dry on the next two.* (`{n}` = cel tier II 30 – D5b, `{family}`) / Trzydziestu przez Wyroki. Tusz wysechł na następnych dwóch. | `DRAFTING TABLE` | 2–3 |
| 32 | `rare` | `rare_spawned` (pierwszy) | *Oh, that one's special. Your helpers won't touch him. Your call.* / O, ten jest szczególny. Pomocnicy go nie tkną. Twoja decyzja. | ofiara | 2 |
| 33 | `marked` | `marked_spawned` (pierwszy) | *See the hourglass on his tag? He's carrying years. Yours, once.* / Widzisz klepsydrę na plakietce? Niesie lata. Kiedyś twoje. | plakietka | 2 |
| 34 | `first_helper` | `helper_recruited` lub `helper_hired` | *Your first pair of hands. Point him at a machine – he'll feed it what fits. Nothing rare, nothing wrong. Those are yours.* / Pierwsza para rąk. Wskaż mu Maszynę – nakarmi ją tym, co pasuje. Nic rzadkiego, nic złego. To twoje. | odsłoń `HELPERS`, tryb wyboru Maszyny | 2–3 |
| 35 | `helper_waiting` | `helper_status_changed(waiting)` > 10 s | *He's idle. Nothing on the wall suits him. Change the machine or change the crowd.* / Stoi. Nic na ścianie mu nie pasuje. Zmień Maszynę albo zmień tłum. | pomocnik | 3 |
| 36 | `upkeep` | `helper_upkeep_paid` (Kat, pierwszy) | *Executioners drink. Five blood every half minute – keep him wet or he stops.* / Kaci piją. Pięć Krwi co pół minuty – pój go, bo stanie. | `HelperCard` | 3 |
| 37 | `crystal` | `crystal_gained` (pierwszy) | *A crystal. What it does depends on where you put it. Choose a machine – or a drawing.* / Kryształ. Co robi, zależy, gdzie go włożysz. Wybierz Maszynę – albo rysunek. | odsłoń `CRYSTALS` | 3 |
| 38 | `socketed` | `crystal_socketed` (pierwszy) | *It's in. It stays in. Tear the machine down and it shatters.* / Siedzi. Zostaje. Rozbierzesz Maszynę – pęknie. | Maszyna | 3 |
| 39 | `alembic_ready` | `alembic_finished` (pierwszy) | *The alembic's done. Go see what's left of him.* / Alembik skończył. Idź zobacz, co z niego zostało. | `ROOMS !` | 3 |
| 40 | `fine_print` | `fine_print_offered` (pierwszy) | *Just a signature. The good one's face up. The other… well. Count the seals.* / Tylko podpis. Dobra leży odkryta. Druga… cóż. Policz pieczęcie. | przycisk `FINE PRINT` | 2–3 |
| 41 | `offer` | `offer_available` (pierwsza) | *I drew something for you. Three to choose from, no questions asked. Twenty seconds.* / Narysowałem coś dla ciebie. Trzy do wyboru, bez pytań. Dwadzieścia sekund. | przycisk `A DRAWING FOR YOU` | 2–3 |
| 42 | `life_progress` | `life_progress_tick` (pierwszy, 5:00) | *Five minutes in. They're worth more now – so are your mistakes.* / Pięć minut. Teraz są warci więcej – twoje błędy też. | plakietki | 2–3 |
| 43 | `shackles` | `unrest_stage_entered(1)` (pierwszy) | *A quarter of the way. That makes me… uneasy. Pick your chain – all three fit.* / Ćwierć drogi. To mnie… niepokoi. Wybierz łańcuch – każdy pasuje. | ekran wyboru | 3+ |
| 44 | `years_price` | `counter_opened` z Latami ≥ 1 (pierwszy) | *Yes, I take years. They're the only coin you can't earn back from a corpse.* / Tak, biorę lata. To jedyna moneta, której nie odzyskasz z trupa. | dział Lat | 3+ |
| 45 | `last_chance` | `alarm_entered` z `years ≥ 12` (pierwszy) | *Twelve years for one more minute. Fair? Nothing here is.* / Dwanaście lat za jedną minutę. Uczciwie? Tu nic nie jest. | `LAST CHANCE` | 3+ |
| 46 | `key` | `key_gained` (pierwszy) | *A key. It opens a door back there – or makes room for one more machine. Your choice.* / Klucz. Otwiera drzwi na zapleczu – albo robi miejsce na jeszcze jedną Maszynę. Twój wybór. (D1) | `KEYS 1`, kłódki | 3+ |
| 46a | `workshop` | `room_unlocked(workshop)` | *The workshop. Every machine you build and every schematic you buy from now on costs less sand.* / Warsztat. Każda Maszyna, którą od teraz zbudujesz, i każdy schemat, który kupisz, kosztuje mniej piasku. (D14b, P-036) | plakietka `−15% SAND` | 3+ |
| 47 | `chapel` | `room_unlocked(chapel)` | *The chapel. Give a piece of yourself for time. The piece doesn't grow back.* / Kaplica. Oddaj kawałek siebie za czas. Kawałek nie odrośnie. | ołtarz | 3+ |
| 48 | `tray_full` | `tray_overflow` (pierwszy) | *Tray's full. The oldest went into the fire. Tidy up or I will.* / Taca pełna. Najstarsze poszło w ogień. Sprzątaj albo ja to zrobię. | `TRAY 4/4` | 3+ |
| 49 | `special_trophy` | `trophy_dropped` specjalne (pierwsze) | *Now that's a keepsake. Burn it and see what the man was worth.* / To dopiero pamiątka. Spal i zobacz, ile był wart. | `+1 TROPHY !` | 3+ |
| 50 | `series` | `machine_built` z tagiem Seria (pierwsza) | *This one feeds on crowds. Fill it, or press START and waste the room.* / Ta karmi się tłumem. Napełnij ją albo wciśnij START i zmarnuj miejsce. | `START` | 3+ |
| 51 | `dismantle` | `machine_dismantled` (pierwsza) | *Half the scrap back. The crystal? Gone. I did warn you.* / Połowa Złomu wraca. Kryształ? Przepadł. Ostrzegałem. | – | 3+ |
| 52 | `ash` | `envelope_opened(ash)` (pierwsza) | *Three graces, one choice, and the price is written on the card. No tricks. This time.* / Trzy Łaski, jeden wybór, a cena wypisana na karcie. Bez sztuczek. Tym razem. | karty | 3+ |
| 53 | `black` | `envelope_bought(black)` (pierwsza) | *Two minutes of your life for one card. Don't look at me like that – you bought it.* / Dwie minuty twojego życia za jedną kartę. Nie patrz tak na mnie – sam kupiłeś. | Koperta | 3+ |
| 54 | `hand_full` | `hand_full_discard` (pierwszy) | *Pockets are full. Something has to burn.* / Kieszenie pełne. Coś musi spłonąć. | rząd kart | 3+ |
| 55 | `rare_survivor` | `survivor_spawned` kind ≠ normal (pierwszy) | *That one won't wander off to sing. Decide – or find him on the threshold.* / Ten sam nie pójdzie śpiewać. Zdecyduj – albo znajdź go na Progu. | karta `WAITING 0:30` | 3+ |
| 56 | `choir_full` | Chór pełny przy nowym Ocalonym (pierwszy) | *No room in the choir. Buy a seat, or let the next one boil.* / Brak miejsca w Chórze. Kup miejsce albo niech następny się gotuje. | `SEATS 3/3` | 3+ |
| 57 | `tribute` | `tribute_paid` (pierwsza) | *Blood for years. Generous of me. The next one costs more.* / Krew za lata. Hojne z mojej strony. Następna kosztuje więcej. | – | 3+ |
| 58 | `seal` | `seal_bought` (pierwsza) | *Sealed. The next time I reach for you, my hand will slip. Once.* / Zapieczętowane. Następnym razem, gdy po ciebie sięgnę, ręka mi się omsknie. Raz. | ikona Pieczęci | 3+ |
| 59 | `known_silhouette` | `drafting_opened` z ≥ 1 `locked_known` (pierwszy raz) | *You remember this one. I don't give it back. Earn it again.* / Pamiętasz tę. Nie oddam jej. Zasłuż jeszcze raz. | sylwetka | 2 |
| 60 | `crystal_cost` | tooltip węzła z kryształem w cenie (pierwszy) | *This one wants a crystal. Spend it here, or keep it for a machine. Not both.* / Ten chce kryształu. Wydaj tu albo zachowaj dla Maszyny. Nie oba. | węzeł | 3+ |
| 61 | `scales` | pierwszy komentarz do runu (2. życie+, 2:00) | *The scales. They don't judge – I do. They just show me where to look.* / Waga. Nie osądza – ja osądzam. Ona tylko pokazuje, gdzie patrzeć. | Waga | 2 |
| 62 | `character_select` | `ScreenCharacterSelect` (pierwszy) – podpis | *Others want a turn. Pick who dies this time.* / Inni też chcą swoją kolej. Wybierz, kto umrze tym razem. | strzałki | 3+ |
| 63 | `clockmaker_auto` / `gambler_sand` | `life_started` daną postacią (pierwszy) | patrz `12` | – | wg postaci |
| 63a | `pact_choice_first` | `ScreenPactChoice` (pierwszy raz, Krąg V+) – dymek na dolnym pasku ekranu | *Five circles down and you still think you can bargain. Pick one promise. Only one holds.* / Pięć Kręgów za tobą, a wciąż myślisz, że możesz się targować. Wybierz jedną obietnicę. Tylko jedna się trzyma. (`16`) | karty Paktów | Krąg V |
| 64 | `upgrade_tree` | `ScreenUpgradeTree` (pierwszy) | *The machine behind the machines. Sand in, gears out. Nothing survives the night.* / Maszyna za Maszynami. Piasek do środka, zębatki na zewnątrz. Nic nie przetrwa nocy. | hub | 3+ |
| 65 | `confessor_trial`, `hire`, `chute_full`, `counter_crystals`, `panel` | wg plików `01`–`13` | – | – | 2–3 |

Łącznie ok. **70 kwestii**; każda z `once_per_game = true`.

### 2.4 Pierwsze życie – scenariusz minuta po minucie (T2, ~3:00)

| Czas | Co się dzieje | Kwestie |
| --- | --- | --- |
| 0:00 | Piwnica, Skrzynia Kluczy, 3:00 piasku; panel bez zakładek (tylko klepsydra, Krew 0, Dusze 0, `YEARS 0/100`) | 1 `welcome` |
| 0:01 | fala 2 ofiar | 2 `first_wave`, 3 `first_machine` (po kliknięciu ofiary) |
| 0:08 | pierwszy wynik Próby (50%): Krew 20 lub Dusze 20 (po ×2) | 4 / 5, 6 `kill_sand` |
| 0:15 | fala 2; druga ofiara w Skrzyni | – |
| 0:40 | ≥ 15 waluty → zakładka `MACHINES` | 7 `drafting`; po wejściu 8 `pause` |
| 0:45 | gracz kupuje schemat Klatki z Piaskiem (15 Krwi) **albo** Szklanej Ścieżki (15 Dusz) i buduje sztukę za piasek – **tier I nie kosztuje Złomu** (D14; `first_life_free_scrap` niepotrzebne) | 10 `build`; 9 `scrap` dopiero po pierwszej Kopercie |
| 1:00 | 1 rok | 12 `first_year` |
| 1:30 | 25 Krwi → `ENVELOPES`, Szara | 11 `envelope`; po otwarciu 27/28 jeśli trafi |
| 2:00–2:30 | gracz ma 2 Maszyny, ok. 8 ofiar przetworzonych; Krew ~60 | 13 `sin_match` jeśli trafi (brak tagu Grzech w tier I – więc nie), 18/19 jeśli trafi |
| 2:30 | alarm (< 30 s) – gracz może kupić Upust za 25 Krwi? ROBOCZE: Lada odsłania się w alarmie, Upust +0:15 raz | 14 `alarm` |
| ~3:10 | śmierć | 15 `death` |
| podsumowanie | Blizny ok. 8–12 (3 min × 1 + lata 3 × 0,5 + premie „first kill”, „first build”) – wystarcza na Sand Reserve (8 – P-080 A, D191; było 4) | 16 `scars`, 17 `scar_tree` |

Cel: gracz rozumie pętlę i kupuje pierwszy perk. Życie 2 (ok. 4–5 min): Trofeum/Ocalony, Zaplecze, Lada, Ręka, Passa. Życie 3 (6–8 min): pomocnik, kryształ, oferta, Drobny Druk, Rzeźnik odblokowany → ekran wyboru.

### 2.5 Kwestie nie-samouczkowe demona (dla kompletu)

| Rodzaj | Kiedy | Przykład |
| --- | --- | --- |
| Kajdany (każde) | `shackle_offered` | *Twenty-five years. I feel that. Here – pick your chain.* / Dwadzieścia pięć lat. Czuję to. Proszę – wybierz łańcuch. (tekst z `{years}`) |
| Alarm (każde życie, raz) | `alarm_entered` | *Last grains.* / Ostatnie ziarna. |
| Śmierć (każda) | `life_ended` | losowo z puli 5: *Again.* / Znowu. · *Shorter than last time.* / Krócej niż ostatnio. … |
| Komentarz do runu | wg Wagi, co ≥ 3 min | `13` 2.4 |
| Koperta (rodzaj) | na stole | *Grey. How modest.* / Szara. Jak skromnie. |
| Lada (przedmiot) | klik przedmiotu | *Bleed out? Fifteen seconds. Cheap, for now.* |
| Scena, koniec gry | `11` 2.9 | |

---

## 3. Przypadki brzegowe i interakcje

- **Warunek spełniony w pauzie** (np. `first_blood` nie – ale `pause`): kwestie przypisane do ekranu z pauzą wyświetlają się na nim; inne czekają na powrót do Piwnicy (kolejka 30 s).
- **Dwa warunki naraz** (pierwsza fala + pierwsza Maszyna): kolejno, 2 s przerwy.
- **Gracz zamyka dymek klikiem przed końcem:** flaga ustawiona (wyświetlono).
- **Gracz umiera, zanim kwestia z kolejki się wyświetliła:** flaga nie ustawiona; pojawi się w następnym życiu przy ponownym warunku.
- **Zakładka odsłonięta, kwestia pominięta (skip):** zakładki wszystkie widoczne od razu.
- **Reset Drzewa Blizn / nowa gra+ (Krąg II):** flagi samouczka **zostają** (raz na całą grę = na konto); `RESET TUTORIAL` w ustawieniach czyści ręcznie.
- **Oferta a kwestia samouczka o ofercie:** kwestia `offer` jest tą samą kwestią co dymek oferty (nie dubluje).
- **Hazardzista/Zegarmistrz w pierwszym życiu:** niemożliwe (Skazaniec).
- **Życie 1 bez Złomu:** nie jest problemem – tier I kosztuje tylko piasek (D14).
- **Drobny Druk w życiu 1:** wyłączony flagą `life_index == 1` (życie i tak < 5:00; zabezpieczenie na Sand Reserve + Ostatnią Szansę – niemożliwe w życiu 1).
- **Ukryte zakładki a GameAPI:** `available_actions()` **zawiera** akcje ukrytych zakładek (boty nie potrzebują samouczka); ukrycie dotyczy tylko UI. Symulator startuje z `skip_tutorial = true`.
- **Podświetlenie a „ogranicz ruch”:** ramka statyczna bez pulsu.
- **Krew ograniczona:** teksty bez zmian (słowa „krew” zostają – to nazwa waluty).
- **Lokalizacja:** PL tłumaczy długość ±20%; dymek łamie na 2 linie.

---

## 4. Na ekranie

- Dymek demona (`DemonSpeech`) na dolnym pasku; na ekranach z pauzą – ten sam komponent w dolnej części nakładki.
- Podświetlenie: `TutorialHighlight` – ramka `bone` 2 px wokół węzła UI, puls 2 klatki (12 fps co 6 klatek), znika po kliknięciu lub 10 s.
- Odsłanianie zakładki: zakładka wsuwa się z prawej (3 klatki), krótki błysk `bone`.
- Ustawienia: przełącznik `SKIP TUTORIAL` i przycisk `RESET TUTORIAL` (ekran Ustawień – do przeróbki na HD, W4).
- Komponent „Dymek samouczka” z systemu designu (640×360) – do przeróbki na HD; docelowo tożsamy z `DemonSpeech`.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasób | `TutorialStepDef` (`id`, `trigger_event: StringName`, `trigger_filter: Dictionary` (np. `{is_bad: true}`, `{min_value: 3}`), `line_id` → `DemonLineDef`, `highlight_path`, `unlock_tab`, `screen`: `cellar`/`any`/`<screen>`, `min_life_index` 1, `priority` 0) – `data/tutorial/steps/*.tres` ×~70 |
| Stan meta | `Meta.tutorial_flags: Dictionary[String → bool]` (od M0), `Meta.ui_unlocked: Array[StringName]` (M12) (`tab_machines`, `tab_envelopes`, `tab_rooms`, `tab_crystals`, `tab_helpers`, `tab_demon`, `ring_slots`, `scales`, `last_chance`, `upgrade_tree`) |
| Ustawienia | `Settings.skip_tutorial: bool` |
| System | `TutorialSystem` (autoload lub system): subskrybuje `EventBus` wg `trigger_event`, sprawdza filtr i flagę, woła `DemonSystem.say`, `highlight`, `unlock_tab`; `reset_all()`, `skip_all()` |
| Sygnały | `tutorial_step_shown(id)`, `tutorial_step_queued(id)`, `tab_unlocked(tab)`, `highlight_started(path)`, `highlight_ended(path)` |
| GameAPI | brak akcji (samouczek jest pasywny); symulator ładuje profil z flagami przez `--meta=plik.json` → `Meta.load_from_dict({tutorial_flags: …})` |
| Lokalizacja | `locale/strings.csv`: `tut.welcome`, `tut.first_wave`, … (EN, PL) |
| Balans | `data/balance.json`: `tutorial_speech_ttl_s` 6, `tutorial_queue_ttl_s` 30, `tutorial_highlight_ttl_s` 10, `fine_print_min_life` 2, `run_comment_min_life` 2 |

---

## 6. Samouczek

Ten plik jest samouczkiem. Zasada nadrzędna: **każda nowa mechanika dopisana do gry dostaje jeden wiersz w tabeli 2.3** (id, warunek, kwestia EN/PL, podświetlenie, życie) i plik `data/tutorial/steps/<id>.tres`. Właściciel: mechanik (treść), grafik (podświetlenia), kustosz (spójność z `DECYZJE.md`).

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `life1_length_s` (bot `nowicjusz`) | poza 2:30–4:00 |
| `life1_actions` – czy bot nowicjusz kupuje Maszynę i Kopertę w życiu 1 | < 80% sesji |
| `life1_scars` | < 4 (nie stać na pierwszy perk) |
| `tutorial_steps_by_life3` – ile z ~70 kwestii wyświetlonych do końca życia 3 | < 35 (gra odsłania się za wolno) / > 60 (za szybko) |
| `step_never_shown[id]` w 25 życiach | kwestia nigdy niewyzwolona (martwy warunek) |
| `step_lost_in_queue_share` | > 5% |
| `tab_first_use_life[tab]` | zakładka pierwszy raz użyta > 2 życia po odsłonięciu |
| `skip_tutorial_parity` – wynik bota z i bez samouczka | różnica > 10% (ukryte zakładki ograniczają grę) |

---

## 8. Poza MVP / odrzucone

- Osobny tryb samouczka, okna modalne, strzałki „kliknij tutaj” – odrzucone (T1).
- Pauza na czas samouczka – nie (T2).
- Głos aktora – po MVP (D11: robocze zostaje); w MVP tekst + dźwięk „mruknięcia”.
- Samouczek per postać poza 1 kwestią – później.
- Pad / podpowiedzi klawiszy – poza MVP.
- Dymek samouczka 640×360 – do przeróbki (W4).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Głos demona, raz na całą grę | T1 |
| Nie blokuje, pierwsze życie ~3 min, pętla | T2 |
| Demon na dolnym pasku, pierwszeństwo oferty | W2 |
| Ekrany do przeróbki na HD | W4 |
| Pierwszy start bez wyboru postaci | H1 |
| Start 3:00 | C4 |
| Teksty EN, PL przez `tr()` | F13 |
| Cele długości życia (zatwierdzone na teraz) | D7 |
| Imię i głos demona robocze | D11 |
| Tier I bez Złomu | D14 |

---

## 10. Implementacja – rejestr flag (dopisuje Mechanik)

Stan M1: `TutorialSystem` (`scripts/systems/tutorial_system.gd`, instancja `Run.tutorial`) i `DemonSystem` (`Run.demon`). Obowiązują **T1** (każda kwestia raz na całą grę) i **T2** (nie blokuje gry ani piasku).

Reguły dla kodu:
1. Lista kwestii: `data/tutorial.json → entries[]`: `{flag, key, event, delay_s, match?, milestone}` (`event` = sygnał `EventBus`, `match` = pola payloadu, które muszą się zgadzać). `DB.validate()` sprawdza: flaga unikalna, `key` w `locale/strings.csv`, `event` ma sygnał. **M5 (Q-108):** opcjonalne `args` = spec liczb `{nazwa: [źródło, format]}` jak `desc_args` (`TextFmt`, API.md §1) – np. `TUT_FIRST_OFFER` „{ttl} seconds” ze `schematics.offer_ttl_s`; `TutorialSystem.text_args(entry)` → `demon.say(..., args)` i `tutorial_shown.args`; `DB.validate()` pilnuje, że każde `{x}` w EN/PL ma wpis w `args` (wpisy z `target` – ekrany między życiami – na razie bez `args`). (Odstępstwo od M1 §5: zamiast napisu `"when": "life_started+1s"` – pola `event` + `delay_s`; `balance.json → tutorial.first_speech_delay_s` zbędne.)
2. `TutorialSystem._init` łączy się z sygnałami z listy; `dispose()` odłącza (nowe życie = nowe systemy).
3. Zdarzenie → jeśli flaga niewidziana i `match` pasuje: `delay_s = 0` → `trigger(flag)` od razu, inaczej wpis `pending {flag, at_tick = tick_count + s_to_ticks(delay_s)}`; `tick()` (także w pauzie – T2) wyzwala dojrzałe.
4. `trigger(flag)`: flaga w `Meta.tutorial_flags[flag] = true` od razu (zapis przy `life_settled`), `DemonSystem.say(&"tutorial", key, tutorial.speech_ttl_s)`, zdarzenie `tutorial_shown {flag, key}`. Druga próba → nic (`false`).
5. `skip_all()` ustawia wszystkie flagi z listy i czyści `pending` (ustawienie „pomiń samouczek” – M12).
6. Dymek z życia, które skończyło się `sand_out` (np. `TUT_FIRST_DEATH`), przechodzi na następne życie (`DemonSystem.hand_over()` – M2), przed `DEMON_LIFE_RESTART`. Q-034b (M2): w starym życiu kończy się `demon_speech_ended {reason: carried}`, w nowym wraca `demon_speech {carried: true}` – to zamierzone (gracz widzi kwestię po restarcie), metryki „dymki na życie” liczą tylko `carried == false`; `tutorial_shown` pada raz.

| Flaga (`Meta.tutorial_flags`) | Kwestia (klucz `TUT_*`) | Wyzwalacz (zdarzenie `EventBus`) | Kamień |
| --- | --- | --- | --- |
| `FIRST_SAND` | `TUT_FIRST_SAND` – „Every grain is yours. Spend them well, or don't – they fall either way.” | `life_started` + 1 s gry (`delay_s` 1, ROBOCZE) | M1 |
| `FIRST_ALARM` | `TUT_FIRST_ALARM` – „Hear that? That's the last of you.” | `alarm_started` | M1 |
| `FIRST_DEATH` | `TUT_FIRST_DEATH` – „The sand ran out. It always does.” | `life_ended` z `reason = sand_out` | M1 |
| `FIRST_WAVE` | `TUT_FIRST_WAVE` – „Fresh ones. Pick one, then pick where it goes.” | `victim_arrived` + 2 s (ROBOCZE – po `FIRST_SAND`) | M2 |
| `FIRST_PLACE` | `TUT_FIRST_PLACE` – „Now the machine does the rest. You just watch.” | `machine_cycle_started` | M2 |
| `FIRST_LOOT` | `TUT_FIRST_LOOT` – „Blood buys now. Souls buy later. You'll need both.” | `currency_changed` z `source = machine` | M2 |
| `FIRST_BUILD` | `TUT_FIRST_BUILD` – „More machines, more mouths. Mind your sand.” | `machine_built` z `free = false` | M2 |
| `FIRST_TRIAL_RESULT` | `TUT_FIRST_TRIAL_RESULT` – „Fifty-fifty. I never lie in numbers.” | `trial_resolved` | M2 |
| `FIRST_STREAK` | `TUT_FIRST_STREAK` – „Keep them coming. Blood likes a rhythm.” | `streak_changed` z `level = 3` | M2 |
| `FULL_FLOOR` | `TUT_FULL_FLOOR` – „They'll wait. They have nowhere else to go.” | `chute_full` | M2 |

Nie-samouczkowa kwestia M1: `DEMON_LIFE_RESTART` – „Again. Life {n}.” (`LifeSystem.after_life_started()`, od 2. życia, `args {n}`).

### 10.2 M12 – kolejka z priorytetem, podświetlenie, TUTORIAL OFF / RESET (reguły dla kodu)

Stan M12: `TutorialSystem` pełny (`scripts/systems/tutorial_system.gd`), dane `data/tutorial.json` (73 wpisów; kamień chciał ~72 – nowe `FIRST_MENU`, `FIRST_SETTINGS_BLOOD` pominięte zgodnie z kamieniem §10, bo demon nie mówi w menu). Wpis: `{flag, key, event, delay_s, match?, target?, args?, priority, screen, hint_target, skippable, once_per}`.

1. **Zgłoszenie:** zdarzenie `event` z pasującym `match`, flaga niewidziana, `Settings.tutorial_skip == false`, kwestii nie ma jeszcze w kolejce. `delay_s = 0` i (priorytet ≥ `tutorial.immediate_priority` 20 **albo** można pokazać teraz) → `trigger()` od razu. Inaczej wpis `{flag, at_tick = tick + delay, priority, seq}` w `pending` → `tutorial_queued {flag, priority, delay_s, queued}`.
2. **Można pokazać teraz:** demon nie mówi i nie ma kolejki (`DemonSystem.current` i `queue` puste – oferta ma pierwszeństwo, W2; max 1 dymek), menu pauzy zamknięte (`Hourglass.is_paused_by(&"menu") == false`), ekran zgodny z `screen`: `any` – zawsze; `cellar` – Piwnica bez ekranu i nakładki; `<id>` – ten ekran decyzji (`Run.screen()` albo nakładka Lat). Wpisy `screen_opened {id}` mają `screen = id` (kwestia na tym ekranie).
3. **`tick()` (także w pauzie – T2):** przeterminowane (czekają od dojrzenia dłużej niż `tutorial.queue_ttl_s` 30 s) → `tutorial_dropped {reason: expired}` (flaga **nie** ustawiona – kwestia wróci przy następnym zdarzeniu). Gdy można pokazać – jedna kwestia na tick: najwyższy `priority`, przy równym – najwcześniej zgłoszona.
4. **Limit:** najwyżej `tutorial.queue_max` (3) w kolejce; nadmiar – przepada najsłabsza (najniższy priorytet, przy równym najstarsza) → `tutorial_dropped {reason: queue_full}`.
5. **Pokazanie (`trigger`)**: flaga `Meta.tutorial_flags[flag] = true` **przy pokazaniu** (nie przy zgłoszeniu), `DemonSystem.say(tutorial, key, tutorial.speech_ttl_s, args)`, `tutorial_shown {flag, key, args, priority, hint_target, skippable, life, seen}`; gdy `hint_target != ""` – `tutorial_hint {flag, target, ttl_s = tutorial.hint_pulse_s}` (UI podświetla element ramką `bone` 2 klatki do kliknięcia albo 10 s; „ogranicz ruch” – ramka statyczna).
6. **TUTORIAL OFF** (`Settings.tutorial_skip`, akcja `skip_tutorial`): nic nie jest zgłaszane ani pokazywane, flagi **nie** są zapisywane, kolejka czyszczona (`tutorial_dropped {reason: skipped}`), bieżący dymek samouczka zamknięty; `trigger_meta` (ekrany między życiami) zwraca `""`. `skip_all()` (ustawia wszystkie flagi) zostaje tylko dla profili symulacji/testów.
7. **RESET TUTORIAL** (akcja `reset_tutorial`): `Meta.tutorial_flags = {}`, `tutorial_skip = false`, `Save.save_meta()`, `tutorial_reset {cleared}`.
8. `TutorialSystem.is_first_life()` = `Meta.lives_played == 0`; `seen_count()`; `run.tutorial` w snapshot: `{pending: [{flag, priority, wait_s}], shown_in_life, seen, skip, first_life}`.
9. Kolejka samouczka jest częścią zapisu życia w toku (`SaveCodec` – pola `pending`, `seq`, `shown_in_life`).
10. `skippable` (wszystkie `true`) – klik zamyka dymek (`dismiss_speech`); `once_per` – tylko `game` (T1, walidator).

Priorytety ROBOCZE: 20 – alarm, śmierć, Niepokój, Ostatnia Szansa, Krwawa Godzina (od razu do kolejki demona); 15 – kwestie ekranów decyzji (`screen_opened`); 10 – pozostałe. `hint_target` – id elementów UI (mapowanie id → węzeł robi Grafik): `hourglass`, `chute`, `machine`, `machine_start`, `currency`, `slots`, `streak`, `scars`, `scar_tree_button`, `perk_root`, `counter_item`, `room_map`, `room_workshop`, `chapel_altar`, `tab_crystals`, `tab_rooms`, `tab_helpers`, `keys`, `schematic_row`, `drafting_button`, `build_button`, `offer_button`, `sin_match`, `survivor_card`, `choir`, `alembic`, `helper_card`, `threshold`, `trophy_tray`, `hooks`, `victim`, `chute_mounts`, `years`, `envelope_table`, `effect_chips`, `hand_button`, `fine_print_button`, `shackles`, `seal_icon`, `last_chance_button`, `upgrade_hub`, `character_arrows`, `pact_cards`.

| Flaga | Klucz | Wyzwalacz | Priorytet | Ekran | `hint_target` | Kamień |
| --- | --- | --- | --- | --- | --- | --- |
| `FIRST_SAND` | `TUT_FIRST_SAND` | life_started +1 s | 10 | `any` | `hourglass` | M1 |
| `FIRST_ALARM` | `TUT_FIRST_ALARM` | alarm_started | 20 | `any` | `hourglass` | M1 |
| `FIRST_DEATH` | `TUT_FIRST_DEATH` | life_ended {"reason": "sand_out"} | 20 | `any` | `` | M1 |
| `FIRST_WAVE` | `TUT_FIRST_WAVE` | victim_arrived +2 s | 10 | `any` | `chute` | M2 |
| `FIRST_PLACE` | `TUT_FIRST_PLACE` | machine_cycle_started | 10 | `any` | `machine` | M2 |
| `FIRST_LOOT` | `TUT_FIRST_LOOT` | currency_changed {"source": "machine"} | 10 | `any` | `currency` | M2 |
| `FIRST_BUILD` | `TUT_FIRST_BUILD` | machine_built {"free": "false"} | 10 | `any` | `slots` | M2 |
| `FIRST_TRIAL_RESULT` | `TUT_FIRST_TRIAL_RESULT` | trial_resolved | 10 | `any` | `machine` | M2 |
| `FIRST_STREAK` | `TUT_FIRST_STREAK` | streak_changed {"level": "3"} | 10 | `any` | `streak` | M2 |
| `FULL_FLOOR` | `TUT_FULL_FLOOR` | chute_full | 10 | `any` | `chute` | M2 |
| `FIRST_SUMMARY` | `TUT_FIRST_SUMMARY` | life_settled | 10 | `any` (ekran: life_summary) | `scar_tree_button` | M3 |
| `FIRST_SCAR_TREE` | `TUT_FIRST_SCAR_TREE` | screen_opened {"id": "scar_tree"} | 10 | `any` (ekran: scar_tree) | `perk_root` | M3 |
| `FIRST_PERK` | `TUT_FIRST_PERK` | perk_carved | 10 | `any` (ekran: scar_tree) | `` | M3 |
| `FIRST_SCAR_FOUND` | `TUT_FIRST_SCAR_FOUND` | scar_found | 10 | `any` | `scars` | M3 |
| `FIRST_COUNTER` | `TUT_FIRST_COUNTER` | screen_opened {"id": "counter"} | 15 | `counter` | `counter_item` | M4 |
| `FIRST_BACKROOM` | `TUT_FIRST_BACKROOM` | screen_opened {"id": "backroom"} | 15 | `backroom` | `room_map` | M4 |
| `FIRST_CRYSTAL` | `TUT_FIRST_CRYSTAL` | crystal_gained +1 s | 10 | `any` | `tab_crystals` | M4 |
| `FIRST_KEY` | `TUT_FIRST_KEY` | key_gained | 10 | `any` | `keys` | M4 |
| `FIRST_WORKSHOP` | `TUT_FIRST_WORKSHOP` | room_opened {"room": "workshop"} | 10 | `any` | `room_workshop` | M4 |
| `FIRST_CHAPEL` | `TUT_FIRST_CHAPEL` | screen_opened {"id": "chapel"} | 15 | `chapel` | `chapel_altar` | M4 |
| `FIRST_SACRIFICE` | `TUT_FIRST_SACRIFICE` | body_part_sacrificed | 10 | `any` | `` | M4 |
| `FIRST_RESTOCK` | `TUT_FIRST_RESTOCK` | counter_restocked | 10 | `any` | `counter_item` | M4 |
| `FIRST_DRAFTING` | `TUT_FIRST_DRAFTING` | screen_opened {"id": "drafting"} | 15 | `drafting` | `schematic_row` | M5 |
| `FIRST_GOAL_MET` | `TUT_FIRST_GOAL_MET` | schematic_goal_met {"source": "progress"} | 10 | `any` | `drafting_button` | M5 |
| `FIRST_SCHEMATIC_BOUGHT` | `TUT_FIRST_SCHEMATIC_BOUGHT` | schematic_bought {"source": "buy"} | 10 | `any` | `build_button` | M5 |
| `FIRST_OFFER` | `TUT_FIRST_OFFER` | schematic_offer_shown | 10 | `any` | `offer_button` | M5 |
| `FIRST_SERIES` | `TUT_FIRST_SERIES` | machine_built {"series": true} | 10 | `any` | `machine_start` | M5 |
| `FIRST_SIN_MATCH` | `TUT_FIRST_SIN_MATCH` | victim_placed {"sin_match": true} | 10 | `any` | `sin_match` | M5 |
| `FIRST_TIER3` | `TUT_FIRST_TIER3` | schematic_bought {"tier": 3} | 10 | `any` | `drafting_button` | M5 |
| `FIRST_BACKFIRE` | `TUT_FIRST_BACKFIRE` | machine_backfired | 10 | `any` | `machine` | M5 |
| `FIRST_SURVIVOR` | `TUT_FIRST_SURVIVOR` | survivor_appeared | 10 | `any` | `survivor_card` | M6 |
| `FIRST_AUTO_CHOIR` | `TUT_FIRST_AUTO_CHOIR` | survivor_auto_routed {"to": "choir"} | 10 | `any` | `choir` | M6 |
| `FIRST_CHOIR` | `TUT_FIRST_CHOIR` | choir_joined +1 s | 10 | `any` | `choir` | M6 |
| `FIRST_ALEMBIC` | `TUT_FIRST_ALEMBIC` | alembic_started +1 s | 10 | `any` | `alembic` | M6 |
| `FIRST_ALEMBIC_READY` | `TUT_FIRST_ALEMBIC_READY` | alembic_ready | 10 | `any` | `tab_rooms` | M6 |
| `FIRST_RECRUIT` | `TUT_FIRST_RECRUIT` | helper_recruited +1 s | 10 | `any` | `tab_helpers` | M6 |
| `FIRST_HELPER_WAITING` | `TUT_FIRST_HELPER_WAITING` | helper_waiting {"reason": "no_match"} +10 s | 10 | `any` | `helper_card` | M6 |
| `FIRST_UNPAID` | `TUT_FIRST_UNPAID` | helper_waiting {"reason": "unpaid"} | 10 | `any` | `helper_card` | M6 |
| `FIRST_THRESHOLD` | `TUT_FIRST_THRESHOLD` | survivor_to_threshold | 10 | `any` | `threshold` | M6 |
| `FIRST_HIRE` | `TUT_FIRST_HIRE` | helper_hired +1 s | 10 | `any` | `helper_card` | M6 |
| `FIRST_TROPHY` | `TUT_FIRST_TROPHY` | trophy_added +1 s | 10 | `any` | `trophy_tray` | M7 |
| `FIRST_TRAY_FULL` | `TUT_FIRST_TRAY_FULL` | trophy_auto_burnt | 10 | `any` | `trophy_tray` | M7 |
| `FIRST_SPECIAL_VICTIM` | `TUT_FIRST_SPECIAL_VICTIM` | victim_arrived {"rare_kind": "special"} +1 s | 10 | `any` | `victim` | M7 |
| `FIRST_INNOCENT` | `TUT_FIRST_INNOCENT` | victim_arrived {"rare_kind": "innocent"} +1 s | 10 | `any` | `victim` | M7 |
| `FIRST_MARKED` | `TUT_FIRST_MARKED` | victim_arrived {"marked": true} +1 s | 10 | `any` | `victim` | M7 |
| `FIRST_SPECIAL_TROPHY` | `TUT_FIRST_SPECIAL_TROPHY` | trophy_added {"special": true} +1 s | 10 | `any` | `trophy_tray` | M7 |
| `FIRST_HOOK` | `TUT_FIRST_HOOK` | trophy_hung | 10 | `any` | `hooks` | M7 |
| `FIRST_CROWD` | `TUT_FIRST_CROWD` | chute_upgraded {"path": "crowd"} | 10 | `any` | `chute_mounts` | M7 |
| `FIRST_SIEVE` | `TUT_FIRST_SIEVE` | chute_upgraded {"path": "sieve"} | 10 | `any` | `chute_mounts` | M7 |
| `FIRST_YEARS` | `TUT_FIRST_YEARS` | years_changed +1 s | 10 | `any` | `years` | M7 |
| `FIRST_ENVELOPE_OPEN` | `TUT_FIRST_ENVELOPE_OPEN` | envelope_torn | 10 | `any` | `envelope_table` | M8 |
| `FIRST_BAD_CARD` | `TUT_FIRST_BAD_CARD` | card_revealed {"is_bad": true} +1 s | 10 | `any` | `effect_chips` | M8 |
| `FIRST_HAND_CARD` | `TUT_FIRST_HAND_CARD` | card_to_hand | 10 | `any` | `hand_button` | M8 |
| `FIRST_PLAY_CARD` | `TUT_FIRST_PLAY_CARD` | card_played | 10 | `any` | `hand_button` | M8 |
| `FIRST_ASH` | `TUT_FIRST_ASH` | envelope_torn {"envelope": "ash"} +1 s | 10 | `any` | `envelope_table` | M8 |
| `FIRST_BLACK` | `TUT_FIRST_BLACK` | envelope_torn {"envelope": "black"} +1 s | 10 | `any` | `envelope_table` | M8 |
| `FIRST_FINE_PRINT` | `TUT_FIRST_FINE_PRINT` | fine_print_offered | 10 | `any` | `fine_print_button` | M8 |
| `FIRST_HAND_FULL` | `TUT_FIRST_HAND_FULL` | hand_full | 10 | `any` | `hand_button` | M8 |
| `FIRST_KEY_CARD` | `TUT_FIRST_KEY_CARD` | card_applied {"kind": "key"} +1 s | 10 | `any` | `keys` | M8 |
| `FIRST_BLESSING` | `TUT_FIRST_BLESSING` | card_applied {"timing": "life"} +1 s | 10 | `any` | `effect_chips` | M8 |
| `FIRST_RARITY_7` | `TUT_FIRST_RARITY_7` | card_revealed {"rarity": 7} +1 s | 10 | `any` | `envelope_table` | M8 |
| `FIRST_UNREST` | `TUT_FIRST_UNREST` | unrest_stage {"stage": "1"} | 20 | `any` | `years` | M9 |
| `FIRST_SHACKLE_PICKED` | `TUT_FIRST_SHACKLE_PICKED` | shackle_picked | 10 | `any` | `shackles` | M9 |
| `FIRST_SEAL` | `TUT_FIRST_SEAL` | seal_armed | 10 | `any` | `seal_icon` | M9 |
| `FIRST_BREAK` | `TUT_FIRST_BREAK` | shackle_broken | 10 | `any` | `shackles` | M9 |
| `FIRST_TRIBUTE` | `TUT_FIRST_TRIBUTE` | counter_bought {"item": "tribute"} | 10 | `any` | `counter_item` | M9 |
| `FIRST_BLOOD_HOUR` | `TUT_FIRST_BLOOD_HOUR` | bloody_hour +1 s | 20 | `any` | `hourglass` | M9 |
| `FIRST_LAST_CHANCE` | `TUT_FIRST_LAST_CHANCE` | last_chance_used +1 s | 20 | `any` | `last_chance_button` | M9 |
| `FIRST_UPGRADE_TREE` | `TUT_FIRST_UPGRADE_TREE` | screen_opened {"id": "upgrade_tree"} | 15 | `upgrade_tree` | `upgrade_hub` | M10 |
| `FIRST_UPGRADE_INSTALLED` | `TUT_FIRST_UPGRADE_INSTALLED` | upgrade_installed | 10 | `any` | `upgrade_hub` | M10 |
| `FIRST_KEYSTONE` | `TUT_FIRST_KEYSTONE` | upgrade_installed {"kind": "keystone"} | 10 | `any` | `upgrade_hub` | M10 |
| `FIRST_CHARACTER_SELECT` | `TUT_FIRST_CHARACTER_SELECT` | screen_opened {"id": "character_select"} | 10 | `any` (ekran: character_select) | `character_arrows` | M11 |
| `pact_choice_first` | `TUT_PACT_CHOICE_FIRST` | screen_opened {"id": "pact_choice"} | 10 | `any` (ekran: pact_choice) | `pact_cards` | M11 |

Rozjazd z §2.3 i §5 (stary szkic: `TutorialStepDef` `.tres`, klucze `tut.*`, `Meta.ui_unlocked`, sygnały `tutorial_step_*`, `highlight_started`): obowiązuje stan kodu z tej sekcji – lista w `data/tutorial.json` (M1, Q-108), klucze `TUT_*`, zdarzenia `tutorial_shown`/`tutorial_queued`/`tutorial_dropped`/`tutorial_hint`/`tutorial_reset`. Odsłanianie zakładek (`ui_unlocked`, §2.2) – **nie wdrożone w logice** (UI pokazuje wszystkie zakładki; ROBOCZE, KOLEJKA Q-224 b).

### 10.3 Testy M12

- [x] `tests/unit/test_tutorial_full.gd`: klucze i teksty EN/PL wszystkich flag, kolejka z priorytetem, oferta blokuje samouczek, priorytet natychmiastowy (alarm), TUTORIAL OFF bez zapisu flag, akcja `skip_tutorial`, `reset_tutorial`, raz na grę między życiami, `tutorial_hint`, limit i ttl kolejki, kwestia ekranu czeka na swój ekran, menu pauzy wstrzymuje samouczek.
