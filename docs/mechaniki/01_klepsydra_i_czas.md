# 01 · Klepsydra i czas

**Stan na:** 31.10.2026 (M1) · **Kanon:** `../DECYZJE.md` F5, C1–C6, L3, Z1, Z5, E2, E6, B2 (Klepsydra), D8c, D9, D14b, D25, D43, D54
**Kamień:** M1 (zaimplementowane: piasek, pauzy, tempo, Zatrzymana Klepsydra, +1 s z limitem, alarm, `sand_out` → koniec życia; Upust/Okup – M4, Borrowed Minute – M3 ✓, Ostatnia Szansa – M9) · status: zaimplementowana (M1, Borrowed Minute M3)
**Źródła:** Koncept v2 §2; Krew i Dusze v3 2.3, 4.2; Lata v3 3.1, 4.1; Kolejka v3 §1, §7, §8; Koperty v2 §2, 4.4; Perki §4 (gałąź Klepsydra); Schematy 2.1; Agenci (skill „Implementacja w Godocie” – Klepsydra i pauza).
**Liczby robocze** – `data/balance.json → hourglass`, `data/stats.json` (owner `hourglass`), `data/counter/*.tres` (M4).

---

## 1. Idea w jednym akapicie

Klepsydra to jednocześnie **zegar życia i waluta** (wariant C, F5). Piasek spada stale w tempie `sand_rate` = 1 s/s (modyfikowane Okupem, Łaskami, Kajdanami, Pośpiechem, postacią). Gracz płaci piaskiem za budowę, schematy, Czarną Kopertę i rekrutację, a odzyskuje go z zabójstw (+1 s, z limitem), z Trofeów, z Lady (Upust), z Lombardu Ciała (części ciała, D249) i z kart. Piasek **stoi** tylko w menu (Esc), na modalu samouczka, na nakładkach Lat (Kajdany, Scena Demona, koniec gry) i w debugu – zawsze przez stos pauz `Hourglass.push_pause(reason)`. **Czas leci zawsze** na ekranach decyzji: Budowa, Lada, Stół kreślarski, oferta schematu, drzewko Maszyny, stół Koperty (D237, 14.11.2026). Poniżej 30 s włącza się **alarm**; przy 0 piasku życie się kończy – chyba że gracz ma perk Borrowed Minute albo kupi **Ostatnią Szansę** za 12 lat (raz na życie). Zabójstwa nigdy nie dają więcej czasu, niż ucieka: najwyżej spowalniają upływ o ¼.

---

## 2. Zasady szczegółowe

### 2.1 Parametry bazowe

| Parametr | W kodzie | Wartość | Źródło |
| --- | --- | --- | --- |
| Piasek na start | `start_sand` | **600 s** (10:00) – ROBOCZE; stat 60–900 | D238 (14.11.2026, zastępuje C4 180 s) |
| Tempo | `sand_rate` | **1,0 s/s** | F5 |
| Próg alarmu | `alarm_threshold_s` | **30 s** | C5 |
| Minimalny piasek po karcie/klauzuli | `curse_floor_s` | **5 s** | E2 |
| Dodatek za zabójstwo | `kill_sand_bonus_s` | **+1 s** | C3 |
| Limit dodatku z zabójstw | `kill_sand_cap_per_min_s` | **15 s na 60 s** (okno przesuwne) | C3 |
| Czas Ostatniej Szansy | `last_chance_sand_s` | **60 s** | L3 |
| Cena Ostatniej Szansy | `last_chance_years` | **12 lat**, raz na życie | L3 |
| Borrowed Minute (perk III Klepsydry) | `borrowed_minute_s` | **60 s**, raz na życie | Perki |
| Krótszy Lont (Kajdany) | – | alarm od 60 s, Ostatnia Szansa daje 30 s | Lata 5.5 |

Tempo końcowe (kod M1): `Hourglass.rate() = stat(sand_rate_mult) × Π push_rate_mult(...)`; stat liczony wzorem `perki/00` §5.3 (D43: mnożniki efektów się **dodają** jako odchylenia od 1, warstwy się mnożą). Dawny opis: `sand_drain_per_sec = sand_rate × Π mult`, gdzie mnożniki: Okup (−5% każdy, do 3), Cichy Piasek (−2%, własny limit −4% za 2 Łaski, niezależny od Okupu – D8c), Slow Grains (perk, −5%), Hazardzista (postać, +5%), Pośpiech (×2 przez 0:15), Ciężki Piasek (Kajdany ×1,2), Pęknięta Klepsydra (Ostatnie Kajdany ×1,5), Pact of Flesh (+10%), Klatka Wstydu (−20% przez 10 s). **Mnożniki się mnożą** w `Stats` (`(default + Σ add) × Π mult`), poza limitem Okup+Cichy Piasek, który jest przycięty do −15% jako jedna grupa `ransom_group`.

### 2.2 Stos pauz

- `Hourglass.push_pause(reason: StringName) -> void`, `Hourglass.pop_pause(reason: StringName) -> void`. **Licznik per powód** (M1 §7.4): dwa `push` tego samego powodu wymagają dwóch `pop`; `pop` bez pauzy = `push_warning`, bez zmian. Powód spoza listy = `push_warning`, pauza działa.
- Pauza zatrzymuje w `Run.tick()` wszystkie systemy poza `DemonSystem` i `TutorialSystem` (dymki dialogów znikają, samouczek odlicza – AC M1); `Run.tick_count` płynie, `Run.life_time_ticks` stoi.
- Piasek, Lata z czasu, timery Maszyn, fal, efektów na czas, Alembiku, Chóru, utrzymania pomocników i ofert demona **stoją**, gdy stos niepusty.
- Lista powodów (`Hourglass.PAUSE_REASONS`, **D237 – 14.11.2026, czas leci zawsze**): `shackles`, `demon_scene`, `game_end` (nakładki Lat, `YearsSystem`), `menu` (Esc, `GameMenu`), `tutorial_modal` (T2) + `debug` (F3). Powody `build`, `drafting`, `envelope`, `counter`, `offer`, `upgrade_tree` **usunięte**.
- Ekrany decyzji **nie** pauzują (D237): `open_build`, `open_counter`, `open_drafting`, `open_offer`, `open_upgrade_tree`, sesja Koperty (`buy_envelope` / stół Drobnego Druku) – tylko `screen_opened` / `screen_closed`, bez `pause_changed`. `GameAPI` nie ma już listy `PAUSING_SCREENS` ani `screen_pauses()`; `ScreenRouter` też nie pauzuje. Zaplecze i pomieszczenia jak dotąd bez pauzy (Z3).
- Reguła Kręgu III „Stół bez pauzy” (C2, pole `circles.json → drafting_no_pause`) **bez efektu od D237** – pole zostaje w danych do decyzji autora o treści zasady Kręgu III (`CIRCLE_3_RULE`).
- Wczytanie zapisu życia sprzed D237: `Save.apply_run_dict` woła `Hourglass.drop_unknown_pauses()` – pauzy spoza listy (np. `build`) znikają; zapis nie ma już pola `state.game_api.paused_screens`.
- `decision_pause_s` (limit pauzy) = 0 w MVP (wyłączony).

### 2.3 Źródła piasku

| Źródło | Ile | Ograniczenie | Plik |
| --- | --- | --- | --- |
| Start życia | 600 s (10:00, D238) | + Sand Reserve +30 s, Deep Reserve +60 s; Pact of Hours −60 s | – |
| Zabójstwo (każde, też „nic” z ofiary jednej waluty) | +1 s | max 15 s w każdym oknie 60 s | `02` |
| Spalone Trofeum zwykłe | +20 s | taca max 4; auto-spalenie przy pełnej tacy też daje +20 s | `08` |
| Zegar (Trofeum Zegarmistrza) | +30 s | po spaleniu | `08` |
| Upust (Lada) | +15 s | 10% posiadanej Krwi (min 25), każdy kolejny +5 pp | `08` |
| Zegarmistrz w Chórze | +5 s co 60 s | jedno miejsce Szczególnego | `06` |
| Kwarc w Pokucie | +3 s za ofiarę, w limicie C3 zabójstw (P-051 A) | tylko ta Maszyna | `04` |
| Odkupienie (Łaska) | +3 s za Ocalonego | max 2 sztuki | `10` |
| Lombard Ciała (D249) – Palec ×4 / Ucho ×2 / Oko ×2 / Dłoń ×2 / Noga ×2 / Głowa | +30 / +45 / +60 / +90 / +120 / +600 s za sztukę (pierwsza część × `sacrifice_first_sand_mult`) | każda sztuka raz na życie, kary sumują się do końca życia; Głowa jako ostatnia = śmierć `body_gone` | `08` |
| Karty: Ziarenka / Garść / Pożyczona Godzina | +10 / +30 / +180 s | – | `10` |
| Zatrzymana Klepsydra | piasek stoi 45 s (Maszyny pracują) | – | `10` |
| Pożyczka u Demona (Pakt) | +120 s teraz, −150 s po 3:00 | spłata nie zabija (floor 5 s) | `10` |
| Clockwork Heart (zbieg perków) | +10 s za zbudowaną Maszynę | – | perki |
| Pact of Hours | pierwsze zabójstwo każdej Maszyny zatrzymuje piasek na 15 s | – | perki |
| Borrowed Minute | +60 s przy 0 | raz na życie, przed Ostatnią Szansą | perki |
| Ostatnia Szansa | +60 s przy 0 | 12 lat, raz na życie; One More Chance: 2 razy | `11` |
| **D256 T1** Fiolka Godziny (Lada) | +30 s | 100 Krwi ×1,5^n, max 6 na życie | `08` |
| **D256 T2** Knot Duszy (Lada) | +30 s | 60 Dusz ×1,5^n, max 6 | `08` |
| **D256 T3** Nadpłata Daniny | +10 s | 2× kwota Daniny, max 6 | `17` |
| **D256 T4** Godzina na Kredyt (Lada) | +60 s | 0 Krwi + dług: 2 Daniny +50%; max 2, nie w trakcie długu | `08`, `17` |
| **D256 T5** Hymn Chóru (węzeł drzewka) | +15 s za Ocalonego w Chórze | stat `choir_join_sand_uses` (10) | `06`, `03` |
| **D256 T6** Długa Noc (karta `pact`) | +180 s + dług 2 Daniny +50% | 1 w talii | `10`, `17` |
| **D256 T7** Klepsydra z Popiołu (perk Blizn) | +10 s za spalone Trofeum | stat `trophy_burn_bonus_uses` (5) | `08` |

**Wspólna ścieżka i limit zabójstw (D228, D256 – Mechanik 15.11.2026).** Piasek wchodzi tylko przez `Hourglass.add_sand` (zdarzenie `sand_added {source}`) albo `Hourglass.add_kill_sand` (to samo + okno limitu `kill_bonus_cap_s_per_min`). **W limicie zabójstw** (strumienie, które rosną z tempem gry): bazowe +1 s za zabójstwo, perki z `event_hook` na `hourglass.kill_capped_events` (P-026), podwójny łup `double_cycle_sand_s`, Kwarc w Pokucie (`crystals.quartz_penance_capped`), Piec (`trophies.burn_kill_capped`), Krew → piasek `blood_to_sand_s` (Z10). **Poza limitem** – wlewy skończone, każdy z twardym sufitem na życie: start, Upust (cena rosnąca), Lombard Ciała (sztuki raz), Ostatnia Szansa / Borrowed Minute (raz), karty (talia), Różaniec (fallback), oraz T1–T7 (limity zakupów/ładunków wyżej, razem ≤ ok. 15:20 przy pełnym wykupie). Żaden z T1–T7 nie zmienia `sand_rate_mult` ani nie omija capów Próby/Ocalonego. Gdyby Analityk zobaczył saldo > 0 w stosie – pierwsza dźwignia to wzrost ceny (×1,5 → ×1,7) albo limit (6 → 4), nie limit zabójstw.

### 2.4 Odpływy piasku

| Odpływ | Ile | Uwagi |
| --- | --- | --- |
| Upływ | 1 s/s × mnożniki | zawsze, poza pauzą |
| Budowa Maszyny tier I | Wyrok 0:15, Pokuta 0:20, Próba 0:20; **Warsztat otwarty: −15% piasku** na każdą budowę do końca życia (`build_sand_mult` 0.85 – D14b; składa się z Palcem ×1,25) | `03`, `08` |
| Schemat tier I / II / III | 0:30 / 1:00–1:30 / 3:00 | `09` |
| Koperta: Szara / Czerwona / Popielata / Czarna | 0:05 / 0:10 / 0:10 / 2:00 (+0:30 za każdą kolejną) | `10` |
| Rekrutacja Ocalonego | 0:15 (Kapłan w Chórze: 0; Quick Recruit −20%) | `07` |
| Utrzymanie Spowiednika | **5 s co 30 s** (ROBOCZE, symetria z Katem) | `07` |
| Drzewko Maszyny | 10–300 s za węzeł (ceny wykładnicze) | U1, D3 |
| Ulepszenie Złomowiska | – (Krew + Dusze) | – |
| Słój Krwi – odbicie | −15 s | `03`, `15` |
| Onyks w Wyroku – odbicie 5% | −10 s | `04` |
| Karty złe: Sypki Piasek / Głód Demona | −10 / −60 s | floor 5 s |
| Pośpiech | tempo ×2 przez 15 s | – |
| Oko z Lombardu Ciała (D249) | Okup −25% siły za oko (2 oczy ×0,5; ROBOCZE) | `08` |

### 2.5 +1 s za zabójstwo – algorytm

```
Hourglass.kill_bonus() -> float          # woła ResolveSystem przy każdym zabójstwie (M2)
    return add_kill_sand(stat(kill_bonus_s), &"kill")

Hourglass.add_kill_sand(amount_s, source) -> float   # każdy piasek „za zabójstwo” (P-026)
    usuń z okna wpisy, dla których life_time_ticks − t >= s_to_ticks(hourglass.kill_bonus_window_s)   # 60 s bez pauz
    given = Σ okno
    allowed = min(amount_s, stat(kill_bonus_cap_s_per_min) − given)
    allowed <= 0 → emit kill_bonus_capped {given_s, cap_s, source, requested_s}; return 0
    okno.append({t: life_time_ticks, s: allowed, source}); add_sand(s_to_ticks(allowed), source); return allowed
```

- **Piasek z perków za zabójstwo liczy się do tego samego limitu** (P-026, decyzja autora 2026-11-02). Efekt `add_sand_instant` wykonany przez `event_hook` na zdarzeniu z `balance.json → hourglass.kill_capped_events` (dziś `["victim_died"]` – np. Turned Glass) idzie przez `add_kill_sand` ze źródłem `perk:<id>`; jawne `kill_capped: true/false` w efekcie nadpisuje regułę. Bazowy `+1 s` jest dodawany przed `victim_died`, więc ma pierwszeństwo; perk dostaje resztę limitu (może częściowo). Pact of Hours (zatrzymanie, nie piasek) i Open Door (więcej fal) limitu nie omijają ani nie zużywają.

- **Piec w limicie (P-050 A, D83 04.11.2026):** spalenie Trofeum (`add_sand_instant` z `data/trophies.json`, zwykłe 10 s, Zegar 15 s – P-052 B, D83, ROBOCZE; wcześniej 20 / 30) idzie przez `add_kill_sand` ze źródłem `trophy:<kind>`, gdy `balance.json → trophies.burn_kill_capped` = true (domyślnie). Kwarc w Pokucie – **też w limicie** (`crystals.quartz_penance_capped` = true, P-051 A, D83 04.11; źródło `crystal:quartz`); nadpisanie `false` przywraca starą zasadę (poza limitem). Podgląd bez skutków (F9): `kill_cap_s()`, `kill_cap_left_s()` (= cap − suma okna, ≥ 0), `kill_sand_preview(amount_s)` (= `min(amount_s, kill_cap_left_s())`, to samo co `add_kill_sand` w tym samym ticku); `kill_bonus_given_s()` pomija wpisy starsze niż okno bez ich usuwania (HUD widzi zwolniony limit od razu).

- Liczy się każde zabójstwo w każdej Maszynie, także z „nic” (ofiara jednej waluty w złej Maszynie – O3) i także przy Serii (3 zabójstwa = 3 s, w limicie).
- HUD pokazuje przy klepsydrze `+1` przy każdym dodaniu; gdy limit wyczerpany, `+0 · CAP`.

### 2.6 Alarm

- Przejście `sand < alarm_threshold_s` (stat) emituje `alarm_started` **raz**; powrót `sand > próg + hourglass.alarm_hysteresis_s` (1 s, ROBOCZE – AC M1 „powyżej 0:31”) emituje `alarm_ended`. Kolejne wejście emituje ponownie. Sprawdzane po każdej zmianie piasku (tick, `add_sand`, `remove_sand`) i na starcie życia. (Dawne nazwy `alarm_entered/alarm_exited` – zastąpione nazwami ze `SLOWNIK.md` §9.)
- Efekty: rama i żarówki `alarm`, tablica `LAST GRAINS`, tykanie głośniej, przycisk **`LAST CHANCE · 12 YEARS`** pojawia się w prawym panelu pod klepsydrą (aktywny tylko gdy `years ≥ 12` i `last_chance_used == false`).
- Demon mówi przy pierwszym alarmie w grze (samouczek) i potem przy każdym alarmie krótko („Słyszysz? To twoje ostatnie ziarna.” – max raz na życie).

### 2.7 Zero piasku – kolejność

1. `sand <= 0` (`Hourglass` emituje `sand_out` raz – ponownie dopiero po dodaniu piasku) i stos pauz pusty: `LifeSystem` (ostatni w `Run.tick()`, stoi w pauzie) sprawdza `Hourglass.is_out()`; zero osiągnięte w pauzie (np. F2) czeka na jej koniec.
2. Hak `LifeSystem.before_death() -> bool` – tu wchodzą kroki 2–4. **M3 (zaimplementowane):** perk **Borrowed Minute** (efekt `extra_life_minute_once {value: 60}`) rejestruje w `EffectSystem` ratunek na start życia; przy zerze `before_death()` bierze pierwszy niezużyty (`take_rescue`) → `Hourglass.add_sand(60 s, &"perk:borrowed_minute")` (piasek **dodany** do 0, nie ustawiony), zdarzenie `borrowed_minute_used {source, amount_s, sand_s, life_time_s, left}`, dymek `DEMON_BORROWED_MINUTE`. Gra toczy się dalej; `sand_out` może paść ponownie. Kilka źródeł tego typu = kilka ratunków (każdy raz na życie). Zero w pauzie czeka na jej koniec (LifeSystem stoi w pauzie).
3. W przeciwnym razie, jeśli gracz **wcześniej** kliknął `LAST CHANCE` (zakup w alarmie, pauza `counter` nie jest wymagana – przycisk działa natychmiast): piasek nie spada poniżej 0, zamiast tego `sand = 60`, `years −= 12`, `last_chance_used = true`. **Decyzja projektowa (ROBOCZE):** Ostatnia Szansa jest kupowana **w alarmie, przed zerem**, a wchodzi w życie w momencie zera („przy 0:00 wracasz z 1:00” – Lata 4.1). Gracz może ją kupić w dowolnym momencie alarmu; jeśli nie zdąży, umiera.
4. W przeciwnym razie, jeśli Lata osiągnęły 100% Progu po raz pierwszy, a Scena Demona jeszcze się nie odbyła → najpierw **Scena Demona** (piasek stoi), po niej śmierć (D25: najpierw Ostatnia Szansa, jeśli jej nie ma – Scena, potem śmierć).
5. W przeciwnym razie `GameAPI.end_life(&"sand_out")` → `life_ended {life, reason, ticks, life_time_s}` → `life_settled`.

Kolejność Borrowed Minute → Ostatnia Szansa: najpierw darmowa minuta (perk), potem płatna. Obie mogą zadziałać w jednym życiu (łącznie +2:00).

### 2.8 Upust i Okup (Lada Demona, dział Czas)

| Pozycja | Waluta | Efekt | Cena | Wzrost | Limit |
| --- | --- | --- | --- | --- | --- |
| **Upust** (`bleed_out`) | Krew | +0:15 natychmiast | 10% posiadanej Krwi, min 25 | +5 pp za każdy zakup w życiu (10, 15, 20…%) | brak; po 10 zakupach 55% |
| **Okup** (`ransom`) | Dusze | piasek 5% wolniej do końca życia | 25 / 50 / 100 Dusz | wg tabeli | bazowo max 3 zakupy = −15%; `ransom_cap` modyfikowalny, od M10 maks. −40% i 8 stopni (200 / 400 / 800 / 1 200 / 1 600 Dusz – D150, D151); Cichy Piasek ma własny limit −4% (D8c) |

Przykład Upustu: 300 Krwi, trzeci zakup → 20% = 60 Krwi za 15 s. Cena zawsze zaokrąglana w górę do wielokrotności 5.

### 2.9 Postęp życia i czas

`life_time_s` (czas życia bez pauz) steruje: falami (co 15 s), ofertą Drobnego Druku (5:00, co 10:00), ofertą schematu (5:00, co 10:00), postępem wyceny (×1,25 co 5:00, K4), tempem Lat z czasu (1/1,5/2 na min w 0–10/10–20/20+), odnawianiem oferty kryształów na Ladzie (co 5:00). Drobny Druk i oferta schematu w tej samej minucie: **oferta schematu ma pierwszeństwo**, Drobny Druk czeka 0:30 (ROBOCZE; W2 „dwóch ofert naraz nie ma”).

---

## 3. Przypadki brzegowe i interakcje

- **Zatrzymana Klepsydra (karta) vs pauza:** to nie pauza, tylko `Hourglass.stop_for_ticks(n)` (45 s; kolejne karty się sumują) – piasek stoi, Maszyny, fale i efekty na czas idą dalej (`Run.life_time_ticks` płynie), **Lata z czasu stoją** (D54; `Hourglass.years_flowing()` → M9). Licznik zatrzymania stoi w prawdziwej pauzie. Zdarzenia `sand_stopped`, `sand_resumed`.
- **Pośpiech + Zatrzymana Klepsydra:** piasek stoi (zatrzymanie sprawdzane przed tempem); licznik Pośpiechu płynie.
- **Limit +15 s/min a Seria 3 w Wielkim Kołowrocie:** 3 s naraz; licznik okna rośnie szybciej – krwawy run z Tłumem 4 uderza w limit po 15 zabójstwach na minutę.
- **Okup przy pełnym limicie:** pozycja wyszarzona `MAX −15%` (bieżący `ransom_cap`, np. `MAX −40%` po ŁAŃCUCHU OKUPU). Cichy Piasek ma osobny limit (2 Łaski = −4%, D8c), więc dalej może wypaść w Popielatej, dopóki nie ma 2 sztuk.
- **Ostatnia Szansa bez 12 lat:** przycisk widoczny, nieaktywny, tooltip `NEED 12 YEARS`. Po Scenie Demona dalej dostępna.
- **Krótszy Lont (Kajdany):** alarm od 60 s, Ostatnia Szansa daje 30 s zamiast 60.
- **Hazardzista (postać):** `sand_rate_mult` 1,05 – stały, liczy się poza grupą Okupu.
- **Oko z Lombardu Ciała (D249):** `souls_to_sand_mult` ×0,75 za oko (Okup, Odkupienie, Zegarmistrz; ROBOCZE).
- **Pauza podczas pracy Maszyny:** timer Maszyny stoi; animacja zamrożona na klatce.
- **Śmierć z otwartą Ręką:** Ręka to nie pauza – zamyka się, idzie `life_ended`.
- **Kajdany „Złodziej Lat” a pauza:** licznik 2 min stoi w pauzie jak wszystkie timery.
- **Czas w zapisie:** `life_time_s` zapisywany; czas systemowy nie ma znaczenia.
- **Odbicie Słoja Krwi przy 0:10 piasku:** piasek spada do 0 → sekwencja 2.7 (floor 5 s dotyczy tylko kart i klauzul, **nie** odbicia – to świadome ryzyko, F9). Patrz `15_hazard_i_ryzyko.md`.

---

## 4. Na ekranie

- **Prawy panel, góra** (`HourglassHud`): sprite klepsydry 64 px (×3), timer `m:ss` (Silkscreen, styl `Timer`), pod nim tempo `1.0 S/S` (zmienia się na `0.85 S/S` przy Okupie; przy przyspieszeniu w kolorze `alarm`), `LIFE n`. Alarm: sprite `hourglass_alarm`, ramka `alarm`.
- **Żetony efektów** pod klepsydrą: ikona + licznik (`0:20`, `3×`, `−2:30 IN 2:59`); dobre `bone`, złe `alarm`; Łaski i Klucze jako stałe ikony.
- **Dymek `+1`** przy klepsydrze za zabójstwo; `+0 · CAP` gdy limit.
- **Tablica u góry ramy:** nastrój demona; w alarmie `LAST GRAINS`.
- **Przycisk `LAST CHANCE · 12 YEARS`** (styl `DangerButton`, cena w kolorze Lat) w panelu, tylko w alarmie.
- **`PausedBadge`** `TIME PAUSED` na każdej nakładce z pauzą (menu, Kajdany, Scena, koniec gry, modal samouczka); tło w paski `pause-stripe`. Od D237 ekrany decyzji (Budowa, Lada, Stół, oferta, drzewko, Koperta) **nie** pokazują `TIME PAUSED` – piasek tam leci.
- **Lada Demona, dział Czas:** Upust z ceną `60 BLOOD (20%)`, Okup `50 SOULS · −5% (2/3)`.

---

## 5. Dane i kod

Stan po M1 (kanon kodu: `API.md`). Dawne nazwy z tego pliku (`sand_drain_per_sec`, `kill_sand_bonus_s`, `alarm_entered`, `pause_pushed`) zastąpione – rozjazd nazw statów z `perki/00` §4.1 zgłoszony w `KOLEJKA.md`.

| Element | Nazwa | Opis |
| --- | --- | --- |
| Autoload | `Hourglass` (`scripts/autoload/hourglass.gd`) | `tick()` – pierwszy w `Run.tick()`: pauza → nic; zatrzymanie → odlicza, `life_time_ticks += 1`; inaczej `_acc += rate()`, `sand_ticks -= floor(_acc)` (akumulator ułamków), `life_time_ticks += 1`, `sand_changed` co `1 / tick_display_hz` s, alarm, zero |
| Stan | `Run.sand_ticks` (jedyne źródło; `Hourglass.sand_ticks` to odczyt), `Run.life_time_ticks` | zmiany tylko metodami `Hourglass` |
| Metody | `start_life(ticks)`, `announce()`, `reset()`, `push_pause/pop_pause/is_paused/is_paused_by/pause_reasons`, `rate()`, `push_rate_mult(id, m)/pop_rate_mult(id)`, `stop_for_ticks(n)/stopped_ticks()/is_stopped()/years_flowing()`, `add_sand(ticks, source)`, `remove_sand(ticks, source, floor_ticks := 0) -> int`, `kill_bonus() -> float`, `add_kill_sand(amount_s, source) -> float`, `kill_bonus_given_s()`, `kill_cap_s()`, `kill_cap_left_s()`, `kill_sand_preview(amount_s)` (P-050), `sand_s()`, `is_out()`, `format_mmss(ticks)`, `static format_seconds(s)`, `snapshot()` | sekundy w górę: `2:59.95` → `3:00` |
| Zasada przekleństwa | `CURSE_SOURCES = [&"curse"]` | `remove_sand` ze źródłem `curse` nie schodzi poniżej `curse_floor_s`; gdy piasku już mniej – nic nie zabiera (E2). Inne źródła (np. odbicie Słoja) mogą zabić |
| System | `LifeSystem` (`scripts/systems/life_system.gd`) | `on_life_start()` → `Hourglass.start_life(s_to_ticks(stat(start_sand)))`; `after_life_started()` → dymek `DEMON_LIFE_RESTART {n}` od 2. życia; `tick()` (ostatni) → `before_death()` → `GameAPI.end_life(&"sand_out")` |
| `balance.json → hourglass` | `start_sand` 180, `rate` 1.0, `alarm_threshold_s` 30, `alarm_hysteresis_s` 1, `kill_bonus_s` 1, `kill_bonus_cap_s_per_min` 15, `kill_bonus_window_s` 60, `curse_floor_s` 5, `last_chance_sand_s` 60, `tick_display_hz` 4 | ROBOCZE: `rate`, `alarm_hysteresis_s`, `kill_bonus_window_s`, `tick_display_hz` |
| Staty (`stats.json`, owner `hourglass`, baza z pola `balance`) | `start_sand` (60–600), `sand_rate_mult` (0.5–2.0), `alarm_threshold_s` (15–90), `kill_bonus_s` (0–3), `kill_bonus_cap_s_per_min` (0–30), `last_chance_sand_s` (30–60), `curse_floor_s` (0–30) | czytane `Run.effects.stat(&"id")` |
| Efekty (`effects_catalog.json`) | `stat_mod`, `add_sand_instant` – implemented; `sand_rate_mult_timed`, `stop_sand_timed` (M8), `extra_life_minute_once` (M3) – planned | |
| Zdarzenia | `sand_changed {sand_s, sand_ticks, reason}`, `sand_rate_changed {rate}`, `sand_added {ticks, amount_s, source, sand_s}`, `sand_removed {ticks, amount_s, requested_s, source, sand_s}`, `sand_out {life_time_s}`, `sand_stopped {ticks, remaining_s, fresh}`, `sand_resumed {sand_s}`, `pause_changed {paused, reason, reasons}`, `alarm_started {sand_s, threshold_s}`, `alarm_ended {sand_s, threshold_s}`, `kill_bonus_capped {given_s, cap_s}` | `API.md` §3 |
| Akcje (debug) | `debug_add_sand {s}`, `debug_remove_sand {s}` (`s` = `debug.sand_step_s` 60), `debug_pause`, `debug_end_life` | `kind: debug`, boty ich nie widzą (Q-019b) |
| Akcje (docelowe) | `counter_buy {item_id: bleed_out / ransom}` (M4), `last_chance` (M9) | `available_actions()` zwraca cenę i czy stać |
| Dane Lady | `data/counter/bleed_out.tres`, `ransom.tres` (`CounterItemDef`) | propozycja, M4 |
| Zapis | życie w toku – M12 (D29) | |

### 5.1 Reguły dla kodu (M1)

1. Start życia (`GameAPI.start_life`): `Hourglass.reset()` → `Run.start()` (nowe systemy) → `effects.apply_life_start()` → `LifeSystem.on_life_start()` (piasek bez zdarzeń) → `life_started {…, start_sand_s}` → `Hourglass.announce()` (`sand_changed reason=life_start`, `sand_rate_changed`, alarm, jeśli start < próg) → `LifeSystem.after_life_started()`.
2. Tick: `Run.tick_count += 1` → `Hourglass.tick()` → systemy w kolejności `effects, demon, tutorial, life` (w pauzie tylko `demon`, `tutorial`). `life` kończy życie w tym samym ticku, w którym piasek doszedł do 0 → życie 600 s = 12 000 ticków dokładnie (D238; wcześniej 180 s).
3. `sand_changed` z `reason: flow` co `s_to_ticks(1 / tick_display_hz)` = 5 ticków płynącego piasku (0,25 s) i przy 0; dodatkowo przy każdym `add_sand`/`remove_sand` (`reason` = źródło) i starcie życia.
4. `rate()` przeliczane co tick; zmiana (także z efektów) → `sand_rate_changed`.
5. Efekty na czas liczą `Run.life_time_ticks` – stoją w pauzie (E6), płyną przy Zatrzymanej Klepsydrze.

## 6. Samouczek

| Moment | Flaga | Kwestia EN / PL |
| --- | --- | --- |
| Pierwsze otwarcie ekranu z pauzą (budowa) | `tutorial_seen.pause` | „Time stands still while you think. It won't wait while you act.” / „Czas stoi, gdy myślisz. Nie poczeka, gdy działasz.” |
| Pierwszy `+1` za zabójstwo | `tutorial_seen.kill_sand` | „Every death buys you a grain. Don't get greedy – the glass has a limit.” / „Każda śmierć kupuje ziarenko. Nie bądź chciwy – klepsydra ma limit.” |
| Pierwszy alarm | `tutorial_seen.alarm` | „Hear that? Last grains. The counter is open, if you have something to sell.” / „Słyszysz? Ostatnie ziarna. Lada jest otwarta, jeśli masz co sprzedać.” |
| Pierwsza śmierć | `tutorial_seen.death` | „And that's that. Don't worry – you'll be back. They always come back.” / „I po wszystkim. Nie martw się – wrócisz. Zawsze wracają.” |
| Pierwszy raz 12 lat w alarmie | `tutorial_seen.last_chance` | „Twelve years for one more minute. Fair? Nothing here is.” / „Dwanaście lat za jedną minutę. Uczciwie? Tu nic nie jest.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm, gdy |
| --- | --- |
| `sand_income_per_min` vs `sand_drain_per_min` (okno 60 s) | dochód ≥ odpływ przez > 60 s |
| `kill_cap_hit_share` – udział minut z wyczerpanym limitem +15 s | > 50% minut w krwawym runie (limit zbyt ciasny lub tempo zabójstw zbyt duże) |
| `bleed_out_buys_per_life`, średnia cena Upustu | Upust kupowany > 8× (Krew zbyt tania) albo 0× (za drogi) |
| `ransom_buy_minute` – minuta pierwszego Okupu | zestrojony bot kupuje 3 Okupy przed 3:00 w każdym runie (obowiązkowy) |
| `last_chance_use_rate`, `last_chance_extra_life_s` | użycie > 80% żyć z 12 latami i średni zysk > 3:00 (za tanie) |
| `pause_share` | > 40% |
| `death_in_alarm_share` – ile śmierci po pierwszym alarmie bez ratunku | < 60% (alarm nie straszy) |
| `alarm_count_per_life` | > 5 (gra „na alarmie”) |
| `life_length_s` (M1: `life_ended.p.life_time_s` albo `t × tick_seconds`) | bot bez akcji ≠ `start_sand` ± 1 s |
| `pause_total_s` (suma odcinków `pause_changed paused=true → false`) | > 0 u bota, który nie pauzuje |
| `sand_added_by_source` (`sand_added.p.source`, `amount_s`) / `sand_removed_by_source` | jedno źródło > 50% dochodu (od M2) |
| `kill_cap_hit_share` (`kill_bonus_capped` / zabójstwa) | jw. wyżej |

---

## 8. Poza MVP / odrzucone

- „Ostatnia Szansa: wszystko albo nic na Blizny” (Koncept v2 §9) – zastąpione przez 12 lat (sekcja 3 DECYZJE.md).
- Dłuższe/krótsze pauzy decyzyjne jako ulepszenie – poza MVP.
- `decision_pause_s` z auto-wymuszeniem domyślnego wyboru – zaimplementowane w `Hourglass`, ale wyłączone w MVP.
- Czas leci przy Stole kreślarskim – Krąg III (C2).
- Części ciała za lata – nie (D249: Lombard Ciała daje tylko piasek).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Klepsydra = czas i waluta, 1 s/s, alarm 30 s, 0 = koniec | F5 |
| Gdzie piasek stoi, stos pauz | C1 → D237 (czas leci zawsze; pauza: menu, samouczek, Kajdany, Scena, koniec gry, debug) |
| Stół kreślarski: pauza w MVP, Krąg III bez | C2 → **zastąpione D237** (żaden ekran decyzji nie pauzuje) |
| +1 s za zabójstwo, limit 0:15/min | C3 |
| Start 10:00 | D238 (zastępuje C4 3:00) |
| Alarm: rama, `LAST GRAINS`, Ostatnia Szansa za Lata | C5 |
| Upust, Okup, Trofea +0:20 | C6 |
| Ostatnia Szansa 12 lat raz na życie | L3 |
| Przekleństwo nie zabija (floor 0:05) | E2 |
| Efekty na czas stoją w pauzie | E6 |
| Perki Klepsydry (Sand Reserve, Slow Grains, Borrowed Minute, Deep Reserve) | B2 |
| Ruletka o lata – poza MVP (`POZA_MVP.md` P2) | D9 |
| 0 piasku: Ostatnia Szansa → Scena → śmierć | D25 |
| Cichy Piasek własny limit −4% | D8c |
| Zatrzymana Klepsydra zatrzymuje też Lata | D54 |
| Wzór statu `(base + Σ add) × (1 + Σ pct) × Π layer` | D43 |

## 10. Testy (M1)

`tests/unit/test_hourglass.gd`, `test_effect_system.gd`, `test_tutorial_system.gd`, `test_demon_system.gd`, `test_game_api.gd`, `tests/sim/test_headless_life.gd`:
- [x] 20 ticków = 1 s; `sand_changed` co 0,25 s; tempo 0,95 × 2,0 = 1,9; 100 s przy 0,95 → 95 s ± 1 tick
- [x] pauza: dwa powody / ten sam powód dwa razy; piasek i `life_time_ticks` stoją, `tick_count` płynie
- [x] `stop_for_ticks` ≠ pauza (czas życia płynie, `years_flowing() == false`, licznik stoi w pauzie)
- [x] alarm < 30 s, gaśnie > 31 s; raz na życie bez akcji; start poniżej progu → alarm od razu
- [x] `sand_out` raz; zero w pauzie czeka na koniec pauzy; F2 poniżej 0 → 0
- [x] +1 s: 60 zabójstw w minucie → +15 s; okno przesuwa się po 60 s czasu życia, nie liczy pauz
- [x] przekleństwo: 20 s − 60 s → 5 s; przy 3 s nic nie zabiera; inne źródło zabija
- [x] `format_mmss`, `--override hourglass.start_sand=120` → życie 120 s; `start_sand` min 60
- [x] bot losowy: 180 s ± 1, `alarm_started` 1×, bez akcji debug; ten sam seed → ten sam JSONL

