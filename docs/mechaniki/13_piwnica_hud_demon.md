# 13 · Piwnica, HUD i demon

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` F3, F4, F13, W1–W4, C5, K3, L6, E4, O1, O8, M1, M12, P1, Z1, T1, D1, D11, D13, D14, D14b, D18, D27
**Źródła:** Piwnica v4 (28.10) §1–§8 + dopisek; Maszyny v3 §2; Kolejka v3 §3–§5, §9; Krew i Dusze v3 §6–§7; Lata v3 §9; Koperty v2 §7–§8; system designu (README, `ScreenCellarChute.html`).
**Pozycje w px z makiety Full HD 1920×1080; piksel grafiki ×3 (siatka 640×360), Maszyny i karty ×2.**

---

## 1. Idea w jednym akapicie

Piwnica (`ScreenCellar`) to ekran, na którym gracz spędza całe życie; czas płynie tu bez przerwy. Układ v4: **rama** z rurami i żarówkami i **tablicą stanu** u góry; **ściana** (ok. 180 px) z **Zsypem** po lewej i **pierścieniami**, przy których stoją ofiary; **posadzka** z Maszynami na niewidocznej siatce 5×3; **dolny pasek** z przyciskiem Ręki i – tylko przy dialogu lub ofercie – małym awatarem demona z dymkiem; **prawy panel 372 px** z klepsydrą, tempem, paskiem `KILLS`, żetonami efektów, Krwią z Passą, Duszami z Chórem, siatką zasobów 3×2, Wagą i sześcioma zakładkami `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON`. Demon **nie stoi na ekranie**: mówi przy samouczku (raz na całą grę), nowych Kajdanach, końcu czasu i rzadko o kierunku runu; przy ofertach ma przycisk z paskiem czasu. Zasada: wszystko z zewnątrz wchodzi przez ścianę, posadzka należy do gracza.

---

## 2. Zasady szczegółowe

### 2.1 Strefy ekranu (W1)

| Strefa | Pozycja / rozmiar (px) | Zawartość | Komponenty |
| --- | --- | --- | --- |
| Rama | wokół pola gry; pole gry **1512×1056**, panel **372** (1512+372 = 1884 + marginesy ramy = 1920) | rury `flesh-dark`, żarówki `bone`, łańcuchy; alarm → `alarm` | `CellarFrame`, `Bulb` |
| Tablica stanu | góra ramy, środek, Silkscreen 32 | nastrój demona (`HUNGRY`, `INTRIGUED`, `UNDECIDED`); alarm → `LAST GRAINS`; etap Niepokoju → `THE DEMON IS WARY` | `StatusBoard` |
| Ściana | góra pola gry, ok. **180 px** wysokości, listwa i cień u dołu | Zsyp (lewy koniec), pasek fali, pierścienie co **140 px**, ofiary, puste mocowania `RING 40` | `Wall`, `Chute`, `WaveMeter`, `Ring`, `Damned`, `ValueTag` |
| Posadzka | środek pola gry, kafle 3/4, rynny z krwią | Maszyny na siatce **kolumny co 160, rzędy co 180**, 3×5 = 15; pierwszy rząd pod ofiarami; pomocnicy; Ocaleni z kartami; znaczniki | `Floor`, `Machine`, `CycleMeter`, `LootPopup`, `SurvivorCard`, `TrophyMarker`, `Helper`, `BloodStain` |
| Pas wolny | ok. **80 px** nad dolnym paskiem | nic (żeby dymek i Ręka nie zasłaniały Maszyn) | – |
| Dolny pasek | dół pola gry, wysokość ok. 100 px | od lewej: `HAND n/m`, awatar demona 84×84, dymek do 700 px, przycisk oferty | `HandButton`, `DemonAvatar`, `DemonSpeech`, `OfferButton` |
| Prawy panel | **372 px** po prawej, pełna wysokość | sekcja 2.3 | `SidePanel` |

### 2.2 Ściana, Zsyp, pierścienie, posadzka – skrót (pełne w `05`, `03`)

- Zsyp klikalny (tooltip: fala, Tłum/Sito, rzadcy, Naznaczeni, mnożnik wyceny). czerwony timer fali (D216: bez `NEXT WAVE`) → `FALLING +2`; przy pełnych pierścieniach nadwyżka przepada – szary licznik `−N` nad Zsypem (`run.chute.lost`, zdarzenie `wave_lost` – D204, Z07; `CHUTE FULL · 3 WAITING` usunięte).
- Ofiara: sprite 40×64 (zwykły) / 64×96 (rzadki); plakietka nad głową; klik = tooltip + wybór; rzadcy z poświatą `alarm`.
- Maszyna 96×96; nad nią pasek cyklu, łup, `PULL!`, `START`, `BLOCKED 0:20`, `+1 TROPHY`; karta Ocalonego obok; pomocnik obok; kryształ na bryle. Ruch tylko przy pracy.
- Zabójstwo nie zostawia plam ani rozbryzgu (D270; dawne `BloodStain`/`gore_splash` usunięte); łup = `icon_kill` + `+N` Krwi w dymku nad Maszyną.

### 2.3 Prawy panel – od góry (W1, Piwnica v4 §7)

| # | Blok | Zawartość | Komponent |
| --- | --- | --- | --- |
| 1 | Klepsydra | sprite 64 px, timer `2:47` (styl `Timer`), tempo `1.0 S/S`, `LIFE 3`; alarm: `hourglass_alarm`, ramka `alarm`; `+1` za zabójstwo | `HourglassHud` |
| 2 | Lata | `YEARS 47 / 100`, pasek z kreskami 25/50/75/90 (przekreślone zaliczone), ikona Pieczęci | `YearsMeter` |
| 3 | Pasek `KILLS` | licznik zabójstw w życiu + Passa (`STREAK ×1.45`, 20 kresek) | `KillsBar`, `StreakMeter` |
| 4 | Żetony efektów | boony/klątwy z licznikami, Pakty (`DEMON'S LOAN −2:30 IN 2:59`), Łaski (stałe), Kajdany (ikony 24×24 ×2, Ostatnie 48), plakietki kar Lombardu Ciała (żeton na sztukę, D249), `MARKED +1 IN 0:22`, `FRENZY 0:21` | `EffectToken`, `ShackleIcon`, `ChapelBadge` |
| 5 | Krew | kafel: ikona kropli, liczba; pod spodem Passa | `ResourceTile blood` |
| 6 | Dusze | kafel: płomyk `grace`, liczba; pod spodem `CHOIR 4 · +20 / 20s` z licznikiem | `ResourceTile souls` |
| 7 | Zasoby 3×2 | `SCRAP 12`, `CRYSTALS 2`, `SLOTS 5/8`, `HELPERS 1/2`, `HOOKS 1/2 · TRAY 2/4`, `KEYS 0` (bez Mechanizmu – D14; Krew, Dusze i Lata mają własne kafle 2/5/6; ROBOCZE układ). **`KEYS n` jest klikalny** przy n ≥ 1: klik → okno wyboru Klucza `KeyChoicePopup` (D1) z 2–3 opcjami: `OPEN · WORKSHOP` / `OPEN · CHAPEL` (tylko zamknięte), `+1 SLOT` (zawsze; `FLOOR FULL` gdy 15 miejsc zajętych), poniżej mniejszy `+1 YEAR`; `CANCEL`/Esc bez zużycia; czas płynie. Kafel `SLOTS` po Kluczu `+1 SLOT` pokazuje np. `SLOTS 5/9 (+1 KEY)` w tooltipie; po otwarciu Warsztatu obok `SLOTS` mały żeton `−15% SAND` (D14b) | `ResourceCounter` ×6, `KeyChoicePopup` |
| 8 | Waga | `THE SCALES`: szalki, `BLOODY · 68%`, tagi `KILL 62% · GAMBLE 24% · SPARE 14%`, `NEXT SHACKLE AT 50` | `ScalesWidget` |
| 9 | Zakładki | `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON` (aktywna `void-2`/tekst `alarm`, nieaktywna `void`/`flesh-dark`); wykrzyknik na `ROOMS` przy specjalnym Trofeum / rzadkim na Progu | `ShopTabs` |
| 10 | Lista zakładki | zawartość niżej | `TabContent` |
| 11 | Alarm | przycisk `LAST CHANCE · 12 YEARS` (tylko w alarmie) | `DangerButton` |

Zawartość zakładek:

| Zakładka | Zawartość | Pauza |
| --- | --- | --- |
| `MACHINES` | przycisk `DRAFTING TABLE` (→ Stół, pauza); lista odblokowanych schematów (`MachineCard`: ikona, nazwa EN, rodzina/tier/Gniazda/czas, koszt, `BUILT 2`, `BUILD`/`NO SLOTS`/`MISSING…`); klik `BUILD` → `ScreenBuildMachine` (pauza) | Stół i budowa: tak |
| `CRYSTALS` | 4 kafle kryształów z liczbą, tooltip per rodzina, `SOCKET` → tryb wyboru Maszyny; skrót oferty Lady | nie |
| `HELPERS` | lista pomocników (`HelperCard`: klasa, Maszyna, status, utrzymanie, `MOVE`, `DISMISS`), `HIRE EXECUTIONER 100 BLOOD` / `HIRE CONFESSOR 100 SOULS` (otwiera Ladę), `+1 SLOT · SCAR TREE PERK` | najem: Lada (tak) |
| `ENVELOPES` | 4 Koperty z cenami, `FREE ENVELOPE ×1`, `REROLL 1/1`; klik = zakup → stół (pauza) | otwieranie: tak |
| `ROOMS` | przycisk `GO TO THE BACK ROOMS` + skrót stanu (`CHOIR 4/3+1`, `ALEMBIC 1:48`, `TRAY 2/4 !`, `THRESHOLD 1`, `KEYS 0`) → `ScreenBackroom` | nie |
| `DEMON` | przycisk `GO TO THE COUNTER` + skrót (`BLEED OUT 60 BLOOD`, `RANSOM 50 SOULS 1/3`, `QUARTZ 75 · GARNET 150 · NEW IN 3:12`) → `ScreenDemonCounter` | Lada: tak |

Ukrywanie zakładek do pierwszego użycia – `14_samouczki.md` §2.

### 2.4 Dolny pasek i demon (W2)

> **Z11 (D212, 14.11.2026) – reguły dla kodu (zastępują stały dymek, awatar na pasku i `CLICK HIM`):**
> 1. Dymek na środku dołu + mała ikona demona **tylko gdy `run.speech` niepusty**; poza dymkiem nic.
> 2. Kwestie przy zdarzeniach (`DemonSystem.say_event(cause, key)`, `kind: event`): `zone` – nowa strefa Wagi (`scales_changed`, `scales ≠ prev` → `DEMON_ZONE_<BLOODY|SOULFUL|EVEN>`), `rare` – rzadka ofiara przy pierścieniu (`victim_arrived.rare` → `DEMON_RARE_<INNOCENT|SPECIAL>`), `last_minute` – piasek przechodzi poniżej `demon.last_minute_s` 60 (`DEMON_LAST_MINUTE`), `fate_card` – karta Losu zadziałała (`card_applied.ok` → `DEMON_CARD_<GOOD|BAD>`). Każda przyczyna najwyżej co `demon.event_cooldown_s` 20 (ROBOCZE).
> 3. Poza zdarzeniami kwestie rodzajów `demon.gap_kinds` (`dialog`, `comment`) najwyżej raz na `demon.speech_gap_s` 45 s (czas życia; czekają w kolejce). Samouczek i oferty – bez limitu (dźwignia: dopisać `tutorial` do `gap_kinds`; gęstość samouczka – Q-251). ROBOCZE.
> 4. Czas dymka = pisanie (`DemonSystem.type_s`: długość tekstu EN z podstawieniami / `ui.demon_type_cps` 35 zn./s) + `ui.demon_hold_s` 4 s (samouczek: + `tutorial.speech_ttl_s` 4). UI pisze tekst litera po literze w tym samym tempie; klik kończy pisanie (UI) albo zamyka (`dismiss_speech`). Zdarzenie `demon_speech` ma `cause`, `type_s`.
> 5. W logice nie ma licznika kliknięć demona ani `CLICK HIM`. Danina (Z24) używa tego samego dymka – rodzaj `tribute` (`17_danina.md`).

| Element | Zasada |
| --- | --- |
| `HAND n/m` | lewy dolny róg; klik → okno Ręki nad przyciskiem; karty 240×344; `+1 SLOT · SCAR TREE PERK` (2 sloty, max 3 – Deeper Pockets, D18); **klik w kartę = zagranie**; `CLICK · PLAY NOW` / `GOES TO · THE CHUTE` / `SIGNED WITH · THE DEMON`; toast `NAME · PLAYED`; Esc/klik poza zamyka |
| Awatar demona | 84×84 (demon ×3), ramka `scab`, wsuwa się od dołu w 3 klatkach; tylko gdy jest dialog lub oferta; znika po |
| Dymek | `bone`, tekst `void`, nagłówek `THE DEMON` w `blood`, 1 linia (max 2), do 700 px; dialog 4–6 s, klik zamyka |
| Przycisk oferty | `FINE PRINT 0:17` / `A DRAWING FOR YOU 0:17` z paskiem czasu 0:20; klik → ekran oferty (pauza) |
| Kolejka | oferta ma pierwszeństwo przed dialogiem; **dwóch ofert naraz nie ma**; dialogi w kolejce FIFO, max 1 na ekranie |
| Na Zapleczu i Ladzie | demon znika z paska (na Ladzie stoi za ladą) |
| Pełna Ręka | rozstrzyga się na stole Koperty (`10` 2.6), nie w Piwnicy |

Kiedy demon mówi (W2):

| Okazja | Kiedy | Ile razy |
| --- | --- | --- |
| Samouczek | pierwsze pojawienie się nowej rzeczy | raz na całą grę (`tutorial_seen.*`) |
| Nowe Kajdany | przy każdym progu (przed ekranem wyboru) | zawsze |
| Koniec czasu | wejście w alarm; śmierć | max 1 alarm/życie + śmierć |
| Komentarz do runu | wg Wagi (`bloody`: „Widzę krwawą jatkę.” / *„A proper slaughterhouse.”*; `soulful`: „Litość. Jak słodko.” / *„Mercy. How sweet.”*; `balanced`: „Nie możesz się zdecydować?” / *„Can't make up your mind?”*) | najwyżej raz na 3 min (ROBOCZE), nie w pierwszym życiu |
| Oferty | Drobny Druk, oferta schematu | wg timerów |
| Scena Demona, koniec gry | – | w osobnym oknie |

Czego demon nie robi: nie wisi jako portret, **nie jest skrótem do Lady** (zakładka `DEMON`), nie zasłania posadzki, nie komentuje zwykłych zdarzeń (zabójstwo, zakup, karta).

### 2.5 Tablica stanu i alarm (C5)

| Stan | Tablica | Rama / żarówki | Dźwięk |
| --- | --- | --- | --- |
| normalnie | nastrój (`HUNGRY`) | `panel` / `bone` | tykanie |
| etap Niepokoju (chwilowo, 5 s) | `THE DEMON IS WARY` | – | – |
| alarm (< 30 s) | `LAST GRAINS` | `alarm`, żarówki migają 2 klatki | tykanie głośniej |
| Scena Demona | `THE DEMON` | – | – |

### 2.6 Interakcje myszy i klawiatury (O8)

| Akcja | Efekt |
| --- | --- |
| LPM ofiara | wybór (strzałka), Maszyny odpowiadają |
| LPM Maszyna (z wyborem) | położenie ofiary |
| LPM Maszyna (bez wyboru) | dymek / Wnętrze |
| LPM posadzka, PPM, Esc | anuluj wybór; Esc zamyka też Rękę / okna |
| Drag ofiara → Maszyna | równolegle (MVP) |
| LPM `+1 TROPHY` | Hakownia |
| LPM karta Ocalonego | `CHOIR` / `ALEMBIC` / `RECRUIT` |
| LPM kryształ (zakładka) → Maszyna | socket |
| LPM pomocnik | dymek: `MOVE`, `DISMISS` |
| LPM Zsyp / `RING 40` | tooltip / Tłum |
| LPM `KEYS n` (n ≥ 1) | okno wyboru Klucza: pomieszczenie / `+1 SLOT` / `+1 YEAR` (D1) |
| Klawisze (ROBOCZE) | `1–6` zakładki, `H` Ręka, `R` Zaplecze, `D` Lada, `T` Stół, `Esc` menu pauzy, `F1–F3` debug |
| Pad | poza MVP |

### 2.7 Zasady wizualne (F3, F4, system designu)

- Tylko paleta tokenów (`void`, `void-2`, `panel`, `wall-seam`, `ash-light`, `bone`, `bone-shade`, `flesh`, `flesh-dark`, `blood`, `scab`, `alarm`, `grace`, `grace-dark`, `ink`, `bulb-glow`, `pause-stripe`), bez przezroczystości (wyjątek: ikony Drzewa Blizn), światło z góry-lewej, obrys 1 px `void`.
- Fonty: Silkscreen (nagłówki, timer) z fallbackiem Pixelify Sans; teksty EN przez `tr()`.
- Animacje: 12 fps, hit-stop 0,08 s, wstrząs max 1–2 px; „ogranicz ruch” zmienia tylko stany.
- Krew zawsze pełna (D270): brak trybu krwi ograniczonej i wariantów `_reduced`.

---


**M8 (zaimplementowane):** oferty mają typ (`action.type`: `schematic` – domyślnie, `fine_print`); `demon_offer_shown` / `demon_offer_expired {type}`; `withdraw_offers(type)` zdejmuje tylko oferty danego typu; dwie oferty naraz nie występują – Drobny Druk w chwili oferty schematu czeka 0:30 (`envelopes.fine_print_conflict_delay_s`), schemat czeka na koniec Drobnego Druku (pełne ttl – ROBOCZE). Komentarze do runu: co `demon.comment_check_s` (30 s) czasu życia, tylko poza pauzą i bez dymka/oferty, szansa `comment_chance` (0,3, strumień `flavor`), najwcześniej po `comment_every_s` (180 s) od startu i od poprzedniego; klucz `DEMON_RUN_<BLOODY|SOULFUL|EVEN>_<1..3>` wg Wagi → `demon_comment`. Snapshot `run.demon = {offer: {type, left_s, ttl_s} | {}, mood, comments}`. Akcja `open_offer` otwiera ofertę bieżącego typu (Drobny Druk → stół Koperty). Szczegóły: `10_koperty_i_karty.md` §2.13, `API.md` §2.3.

## 3. Przypadki brzegowe i interakcje

- **Dymek samouczka a oferta w tej samej sekundzie:** oferta wypiera dialog; dialog wraca po zamknięciu oferty (kwestia nie przepada – flaga ustawiana dopiero po wyświetleniu).
- **Dymek a pauza:** dymek na ekranie z pauzą (budowa) jest dozwolony tylko dla kwestii przypisanych do tego ekranu; w Piwnicy licznik 4–6 s liczy czas rzeczywisty (nie gry), żeby nie wisiał w nieskończoność.
- **Przycisk oferty a alarm:** oba widoczne; `LAST CHANCE` w panelu, oferta na pasku.
- **Ręka otwarta a fala / zabójstwo:** gra toczy się dalej (nie pauza).
- **15 Maszyn:** `BUILD` → `FLOOR FULL`.
- **Wiele kart Ocalonych:** rząd obok Maszyny, max 3 + `+n`; klik `+n` → lista.
- **Toasty:** jedna kolejka nad przyciskiem Ręki (`PLAYED`, `TRAY FULL…`, `ROSARY BURNT…`), max 3 na ekranie, 3 s każdy.
- **Tooltipy a pauza:** tooltip nie pauzuje.
- **Rozdzielczość inna niż 1920×1080 (D27):** `stretch/mode="canvas_items"`, `aspect="expand"` – gra zawsze na **pełnym ekranie, bez obcinania i bez czarnych pasów**, w jak najlepszej rozdzielczości (priorytet: pełny ekran > idealne całkowite skale). **Integer scale** (×1, ×2 z pasami) jako **opcja w ustawieniach**, domyślnie wyłączona. Test obowiązkowy na 1440p i 4K (M0). Na 720p skala 0,667 jest nieostra – dopuszczalne (poniżej celu).
- **Menu pauzy (Esc):** pauza `menu`; ekrany Menu/Ustawienia/Intro/Menu pauzy/Dymek samouczka – do przeróbki na HD (W4).
- **Tablica a Niepokój a alarm:** alarm ma pierwszeństwo nad etapem.
- **Demon komentuje run w pierwszym życiu:** nie (tylko samouczek).

---

## 4. Na ekranie

Ten plik **jest** opisem ekranu. Odnośniki do makiety: `ScreenCellarChute.html` (Piwnica v4, stan „v4 z Zsypem”), dwa zrzuty: zwykły ekran i otwarta Ręka. Inne ekrany: `ScreenBackroom` + pomieszczenia (`08`), `ScreenDemonCounter` (`08`), `ScreenSchematics`, `ScreenDemonOffer` (`09`), `ScreenEnvelopeOpen` (`10`), `ScreenShackleChoice`, `ScreenDemonScene`, `ScreenGameEnd` (`11`), `ScreenBuildMachine` (`03`), `ScreenUpgradeTree` (U1, treść wg `perki/02` – D3), `ScreenLifeSummary`, `ScreenScarTree` (perki), `ScreenPactChoice` (od Kręgu V, na początku gry, przed wyborem postaci – D13/D13b, `16`; makieta `ScreenPactChoice.html`), `ScreenCharacterSelect`, `ScreenCharacterUnlock` (`12`).

Ekrany **wycofane** (W4): Hazard (Bęben, Trzy Fiolki, Koło Demona, Gra z Demonem), Zabić czy ocalić (`ScreenKillOrSpare`, `BetOption`, `StakeStepper`).

**v3 (autor 09.11.2026) – odczyty dla Piwnicy J4, bez nowych zasad** (`API.md` §4.11): faza demona `run.demon_phase` 1–3 z etapu Niepokoju (`balance.json → demon.phase_by_stage` [1, 1, 2, 2, 3]; Próg osiągnięty → `demon.phase_threshold` 3); `run.cellar_panel` – linie stanu kart BUILD / SCHEMATICS / HELPERS / DEMON / ENVELOPES / PERK TREE, drzwi `BACKROOM n`, `NEXT WAVE`. Makieta pokazuje `TALK` (pomocnicy) i `UPKEEP` (demon) – w mechanice ich nie ma; najbliższe odpowiedniki: utrzymanie pomocnika (`helpers.next.kind: upkeep`) i najbliższe zdarzenie demona (`demon.next.kind`: Drobny Druk / oferta schematu / odnowienie Lady). Schody LEVEL 2 i 3 oferty demona – otwarte pytania autora, nie wdrożone.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Scena | `scenes/main/cellar.tscn` (`ScreenCellar`): `CellarFrame`, `Wall`, `Floor`, `BottomBar`, `SidePanel`; nakładki jako `CanvasLayer` z `Hourglass.push_pause` |
| UI czyta | `GameState`, `MetaState`, `Stats.get_value`, słucha `EventBus`; **emituje intencje** przez `GameAPI.decide` (F11) |
| Demon (M1, kod) | `DemonSystem` (`Run.demon`): `say(kind, key, ttl_s := -1 → ui.demon_hold_s, args := {}, action := {}, cause := "")` (+ czas pisania – Z11) – `kind` ∈ `tutorial`, `dialog`, `offer`, `comment`, `event` (Z11: `say_event(cause, key)`); `dismiss()`, `current`, `queue`, `current_json()`, `mood()` (M1: `neutral`), `carry_over()`, `clear()`; oferta wypiera dialog (wraca na początek kolejki), dwóch ofert naraz nie ma; dialog odlicza ttl także w pauzie, oferta nie; zdarzenia `demon_speech {kind, key, args, ttl_s, queued}`, `demon_speech_ended {kind, key, reason: expired/dismissed/preempted}`; akcja `dismiss_speech`. Plan dalej: `offer(kind, duration_s)`; dane `data/demon/lines.tres` (`DemonLineDef`: `id`, `text_key`, `kind`: `tutorial/shackle/alarm/death/run_comment/offer/scene`, `once_per_game`, `once_per_life`, `cooldown_s`) |
| Sygnały | `demon_said(line_id)`, `demon_speech_closed(line_id)`, `demon_offer_shown(kind, ends_t)`, `demon_offer_hidden(kind, reason)`, `tab_changed(tab)`, `tab_unlocked(tab)`, `toast(text_key, args)`, `victim_selected(uid)`, `selection_cancelled`, `mood_changed(mood)`, `status_board_changed(text_key)` |
| Theme | `assets/theme/main_theme.tres`: `Panel` (`void-2`, border `ink`, wewn. `panel`), `PanelPermanent` (`scab`), `Button`, `ButtonSecondary`, `DangerButton` (`alarm`), `Meter` (`sand`/`blood`/`grace`/`years`), `ShopTabs`, `Label` (`Caption`, `Heading`, `Timer`, `Speech`) |
| Ustawienia | `reduce_motion` (bez `blood_mode`, D270), `volume`, `locale`, `skip_tutorial` → `user://settings.cfg` |
| Balans UI | `data/balance.json`: `ui.demon_hold_s` 4 + `ui.demon_type_cps` 35 (Z11; było `speech_ttl_s` 5), `demon.speech_gap_s` 45, `demon.event_cooldown_s` 20, `demon.last_minute_s` 60, `offer_window_s` 20, `run_comment_cd_s` 180, `toast_ttl_s` 3, `idle_pulse_s` 15 |

---

## 6. Samouczek

Piwnica jest sceną wszystkich kwestii samouczka (`14`). Kwestie dotyczące samego HUD:

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Wejście do Piwnicy, 1. życie | `tutorial_seen.welcome` | „Three minutes of sand. Make them count – or make them bleed.” / „Trzy minuty piasku. Wykorzystaj je – albo wykrwaw.” |
| Pierwsze otwarcie prawego panelu zakładką (dowolną) | `tutorial_seen.panel` | „Everything you own is on the right. Everything you owe is on the glass.” / „Wszystko, co masz, jest po prawej. Wszystko, co jesteś winien – na szkle.” |
| Pierwszy komentarz do runu (2. życie+) | `tutorial_seen.scales` | „The scales. They don't judge – I do. They just show me where to look.” / „Waga. Nie osądza – ja osądzam. Ona tylko pokazuje, gdzie patrzeć.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `clicks_per_min` (bot `nowicjusz` z opóźnieniami) | > 40 potrzebnych do nadążenia bez pomocników (UI za wymagające) |
| `speech_overlap` – dialogi utracone przez kolejkę | > 5% kwestii samouczka nigdy niewyświetlonych |
| `offer_missed_share` | > 60% ofert przepada (0:20 za krótko / przycisk niewidoczny) |
| `tab_usage_share` | zakładka < 2% kliknięć (martwa) |
| `hand_unplayed_at_death` | > 50% kart |
| `ui_vs_code` – każda liczba na ekranie vs stan | różnica (F9) |
| `survivor_card_overflow` | > 3 karty naraz w > 10% minut (posadzka nieczytelna) |

---

## 8. Poza MVP / odrzucone

- Demon jako stały portret, klik w demona = Lada – odrzucone.
- Tryb celowania kart (`HELD`, `PLAY HERE`) – odrzucony.
- Korytarz / widoczna siatka Gniazd – odrzucone.
- Kolejka przy drzwiach – zastąpiona Zsypem.
- Oko Demona w panelu – zastąpione Wagą.
- Przyciski Upustu/Okupu w Piwnicy – przeniesione na Ladę.
- Ekrany Hazard, Zabić czy ocalić – wycofane.
- Menu, Ustawienia, Intro, Menu pauzy, Dymek samouczka w 640×360 – do przeróbki na HD.
- Pad – poza MVP.
- Scena Demona na cały ekran – później.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Full HD, skale ×3/×2 | F3 |
| ~~Suwak krwi, `_reduced`, `BloodStain`~~ | usunięte, D270 |
| Teksty EN, `tr()` | F13 |
| Układ Piwnicy v4 | W1 |
| Demon tylko na dolnym pasku | W2 |
| Nastrój bez kar | W3 |
| Ekrany wycofane, do przeróbki | W4 |
| Alarm na ramie, `LAST GRAINS`, Ostatnia Szansa | C5 |
| Waga jako widok | K3 |
| HUD Lat | L6 |
| Ręka: klik = zagranie, pełna Ręka na stole | E4 |
| Zsyp, pierścienie | O1 |
| Klik ofiary → klik Maszyny | O8 |
| Siatka posadzki | M1 |
| `PULL!`, idle 15 s | M12 |
| Karta Ocalonego przy Maszynie | P1 |
| `+1 TROPHY` | Z1 |
| Samouczek głosem demona | T1 |
| Imię/wygląd demona robocze zostają | D11 |
| Rozdzielczość: `aspect = expand`, integer scale opcja | D27 |
| Ręka 2 sloty, max 3 | D18 |
| HUD bez Mechanizmu | D14 |
| `KEYS n` klikalny → okno wyboru Klucza (pomieszczenie / +1 Gniazdo / +1 rok) | D1 |
| Żeton Warsztatu `−15% SAND` przy `SLOTS` | D14b |
| `ScreenPactChoice` w przepływie ekranów (Krąg V+) | D13, D13b |
