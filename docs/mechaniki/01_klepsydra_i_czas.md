# 01 · Klepsydra i czas

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` F5, C1–C6, L3, Z1, Z5, E2, E6, B2 (Klepsydra), D8c, D9, D14b, D25
**Źródła:** Koncept v2 §2; Krew i Dusze v3 2.3, 4.2; Lata v3 3.1, 4.1; Kolejka v3 §1, §7, §8; Koperty v2 §2, 4.4; Perki §4 (gałąź Klepsydra); Schematy 2.1; Agenci (skill „Implementacja w Godocie” – Klepsydra i pauza).
**Liczby robocze** – `data/balance.json`, `data/counter/*.tres`.

---

## 1. Idea w jednym akapicie

Klepsydra to jednocześnie **zegar życia i waluta** (wariant C, F5). Piasek spada stale w tempie `sand_rate` = 1 s/s (modyfikowane Okupem, Łaskami, Kajdanami, Pośpiechem, postacią). Gracz płaci piaskiem za budowę, schematy, Czarną Kopertę i rekrutację, a odzyskuje go z zabójstw (+1 s, z limitem), z Trofeów, z Lady (Upust), z Kaplicy i z kart. Piasek **stoi** tylko na ekranach decyzji, zawsze przez stos pauz `Hourglass.push_pause(reason)`. Poniżej 30 s włącza się **alarm**; przy 0 piasku życie się kończy – chyba że gracz ma perk Borrowed Minute albo kupi **Ostatnią Szansę** za 12 lat (raz na życie). Zabójstwa nigdy nie dają więcej czasu, niż ucieka: najwyżej spowalniają upływ o ¼.

---

## 2. Zasady szczegółowe

### 2.1 Parametry bazowe

| Parametr | W kodzie | Wartość | Źródło |
| --- | --- | --- | --- |
| Piasek na start | `start_sand` | **180 s** (3:00) | C4 |
| Tempo | `sand_rate` | **1,0 s/s** | F5 |
| Próg alarmu | `alarm_threshold_s` | **30 s** | C5 |
| Minimalny piasek po karcie/klauzuli | `curse_floor_s` | **5 s** | E2 |
| Dodatek za zabójstwo | `kill_sand_bonus_s` | **+1 s** | C3 |
| Limit dodatku z zabójstw | `kill_sand_cap_per_min_s` | **15 s na 60 s** (okno przesuwne) | C3 |
| Czas Ostatniej Szansy | `last_chance_sand_s` | **60 s** | L3 |
| Cena Ostatniej Szansy | `last_chance_years` | **12 lat**, raz na życie | L3 |
| Borrowed Minute (perk III Klepsydry) | `borrowed_minute_s` | **60 s**, raz na życie | Perki |
| Krótszy Lont (Kajdany) | – | alarm od 60 s, Ostatnia Szansa daje 30 s | Lata 5.5 |

Tempo końcowe: `sand_drain_per_sec = sand_rate × Π mult`, gdzie mnożniki: Okup (−5% każdy, do 3), Cichy Piasek (−2%, własny limit −4% za 2 Łaski, niezależny od Okupu – D8c), Slow Grains (perk, −5%), Hazardzista (postać, +5%), Pośpiech (×2 przez 0:15), Ciężki Piasek (Kajdany ×1,2), Pęknięta Klepsydra (Ostatnie Kajdany ×1,5), Pact of Flesh (+10%), Klatka Wstydu (−20% przez 10 s). **Mnożniki się mnożą** w `Stats` (`(default + Σ add) × Π mult`), poza limitem Okup+Cichy Piasek, który jest przycięty do −15% jako jedna grupa `ransom_group`.

### 2.2 Stos pauz

- `Hourglass.push_pause(reason: StringName) -> void`, `Hourglass.pop_pause(reason: StringName) -> void`. Powód można wepchnąć raz; drugi push tego samego powodu jest ignorowany z `push_warning`.
- Piasek, Lata z czasu, timery Maszyn, fal, efektów na czas, Alembiku, Chóru, utrzymania pomocników i ofert demona **stoją**, gdy stos niepusty.
- Lista powodów MVP: `build`, `drafting`, `envelope`, `counter`, `shackles`, `offer`, `demon_scene`, `upgrade_tree`, `menu`, `tutorial_modal` (tylko ekrany, które i tak pauzują – T2).
- Na Kręgu III `drafting` **nie** pauzuje (C2): `Hourglass` sprawdza `DB.balance.get_value("years.circle_rules")[circle].drafting_pauses`.
- Zaplecze i pomieszczenia **nie** pauzują (Z3).
- `decision_pause_s` (limit pauzy) = 0 w MVP (wyłączony).

### 2.3 Źródła piasku

| Źródło | Ile | Ograniczenie | Plik |
| --- | --- | --- | --- |
| Start życia | 180 s | + Sand Reserve +30 s, Deep Reserve +60 s; Pact of Hours −60 s | – |
| Zabójstwo (każde, też „nic” z ofiary jednej waluty) | +1 s | max 15 s w każdym oknie 60 s | `02` |
| Spalone Trofeum zwykłe | +20 s | taca max 4; auto-spalenie przy pełnej tacy też daje +20 s | `08` |
| Zegar (Trofeum Zegarmistrza) | +30 s | po spaleniu | `08` |
| Upust (Lada) | +15 s | 10% posiadanej Krwi (min 25), każdy kolejny +5 pp | `08` |
| Zegarmistrz w Chórze | +5 s co 60 s | jedno miejsce Szczególnego | `06` |
| Kwarc w Pokucie | +3 s za ofiarę | tylko ta Maszyna | `04` |
| Odkupienie (Łaska) | +3 s za Ocalonego | max 2 sztuki | `10` |
| Kaplica – Palec / Ucho / Oko / Dłoń | +36 / +45 / +63 / +90 s | każda część raz na życie, kara do końca życia | `08` |
| Karty: Ziarenka / Garść / Pożyczona Godzina | +10 / +30 / +180 s | – | `10` |
| Zatrzymana Klepsydra | piasek stoi 45 s (Maszyny pracują) | – | `10` |
| Pożyczka u Demona (Pakt) | +120 s teraz, −150 s po 3:00 | spłata nie zabija (floor 5 s) | `10` |
| Clockwork Heart (zbieg perków) | +10 s za zbudowaną Maszynę | – | perki |
| Pact of Hours | pierwsze zabójstwo każdej Maszyny zatrzymuje piasek na 15 s | – | perki |
| Borrowed Minute | +60 s przy 0 | raz na życie, przed Ostatnią Szansą | perki |
| Ostatnia Szansa | +60 s przy 0 | 12 lat, raz na życie; One More Chance: 2 razy | `11` |

### 2.4 Odpływy piasku

| Odpływ | Ile | Uwagi |
| --- | --- | --- |
| Upływ | 1 s/s × mnożniki | zawsze, poza pauzą |
| Budowa Maszyny tier I | Wyrok 0:15, Pokuta 0:20, Próba 0:20; **Warsztat otwarty: −15% piasku** na każdą budowę do końca życia (`build_sand_mult` 0.85 – D14b; składa się z Palcem ×1,25) | `03`, `08` |
| Schemat tier I / II / III | 0:30 / 1:00–1:30 / 3:00 | `09` |
| Koperta: Szara / Czerwona / Popielata / Czarna | 0:05 / 0:10 / 0:10 / 2:00 (+0:30 za każdą kolejną) | `10` |
| Rekrutacja Ocalonego | 0:15 (Kapłan w Chórze: 0; Quick Conversion −20%) | `07` |
| Utrzymanie Spowiednika | **5 s co 30 s** (ROBOCZE, symetria z Katem) | `07` |
| Drzewko Maszyny | 10–300 s za węzeł (ceny wykładnicze) | U1, D3 |
| Ulepszenie Złomowiska | – (Krew + Dusze) | – |
| Słój Krwi – odbicie | −15 s | `03`, `15` |
| Onyks w Wyroku – odbicie 5% | −10 s | `04` |
| Karty złe: Sypki Piasek / Głód Demona | −10 / −60 s | floor 5 s |
| Pośpiech | tempo ×2 przez 15 s | – |
| Pokuta w Kaplicy „Oko” | Dusze dają mniej piasku: Okup i Odkupienie działają w 50% (ROBOCZE) | `08` |

### 2.5 +1 s za zabójstwo – algorytm

```
on victim_killed:
    window = kills_sand_log w ostatnich 60 s czasu życia (bez pauz)
    granted = sum(window)
    if granted < kill_sand_cap_per_min_s:
        add = min(kill_sand_bonus_s, cap - granted)
        Hourglass.add_sand(add, &"kill_bonus")
        kills_sand_log.append({t: life_time_s, amount: add})
```

- Liczy się każde zabójstwo w każdej Maszynie, także z „nic” (ofiara jednej waluty w złej Maszynie – O3) i także przy Serii (3 zabójstwa = 3 s, w limicie).
- HUD pokazuje przy klepsydrze `+1` przy każdym dodaniu; gdy limit wyczerpany, `+0 · CAP`.

### 2.6 Alarm

- Przejście `sand < alarm_threshold_s` emituje `alarm_entered` **raz**; powrót ≥ próg emituje `alarm_exited`. Kolejne wejście emituje ponownie.
- Efekty: rama i żarówki `alarm`, tablica `LAST GRAINS`, tykanie głośniej, przycisk **`LAST CHANCE · 12 YEARS`** pojawia się w prawym panelu pod klepsydrą (aktywny tylko gdy `years ≥ 12` i `last_chance_used == false`).
- Demon mówi przy pierwszym alarmie w grze (samouczek) i potem przy każdym alarmie krótko („Słyszysz? To twoje ostatnie ziarna.” – max raz na życie).

### 2.7 Zero piasku – kolejność

1. `sand <= 0` i stos pauz pusty.
2. Jeśli perk **Borrowed Minute** i nieużyty w tym życiu → `sand = 60`, `borrowed_minute_used = true`, sygnał `borrowed_minute_used`. Gra toczy się dalej.
3. W przeciwnym razie, jeśli gracz **wcześniej** kliknął `LAST CHANCE` (zakup w alarmie, pauza `counter` nie jest wymagana – przycisk działa natychmiast): piasek nie spada poniżej 0, zamiast tego `sand = 60`, `years −= 12`, `last_chance_used = true`. **Decyzja projektowa (ROBOCZE):** Ostatnia Szansa jest kupowana **w alarmie, przed zerem**, a wchodzi w życie w momencie zera („przy 0:00 wracasz z 1:00” – Lata 4.1). Gracz może ją kupić w dowolnym momencie alarmu; jeśli nie zdąży, umiera.
4. W przeciwnym razie, jeśli Lata osiągnęły 100% Progu po raz pierwszy, a Scena Demona jeszcze się nie odbyła → najpierw **Scena Demona** (piasek stoi), po niej śmierć (D25: najpierw Ostatnia Szansa, jeśli jej nie ma – Scena, potem śmierć).
5. W przeciwnym razie `life_ended(life_index, survived_s, &"sand_out")`.

Kolejność Borrowed Minute → Ostatnia Szansa: najpierw darmowa minuta (perk), potem płatna. Obie mogą zadziałać w jednym życiu (łącznie +2:00).

### 2.8 Upust i Okup (Lada Demona, dział Czas)

| Pozycja | Waluta | Efekt | Cena | Wzrost | Limit |
| --- | --- | --- | --- | --- | --- |
| **Upust** (`bleed_out`) | Krew | +0:15 natychmiast | 10% posiadanej Krwi, min 25 | +5 pp za każdy zakup w życiu (10, 15, 20…%) | brak; po 10 zakupach 55% |
| **Okup** (`ransom`) | Dusze | piasek 5% wolniej do końca życia | 25 / 50 / 100 Dusz | wg tabeli | max 3 zakupy = −15%; Cichy Piasek ma własny limit −4% (D8c) |

Przykład Upustu: 300 Krwi, trzeci zakup → 20% = 60 Krwi za 15 s. Cena zawsze zaokrąglana w górę do wielokrotności 5.

### 2.9 Postęp życia i czas

`life_time_s` (czas życia bez pauz) steruje: falami (co 15 s), ofertą Drobnego Druku (5:00, co 10:00), ofertą schematu (5:00, co 10:00), postępem wyceny (×1,25 co 5:00, K4), tempem Lat z czasu (1/1,5/2 na min w 0–10/10–20/20+), odnawianiem oferty kryształów na Ladzie (co 5:00). Drobny Druk i oferta schematu w tej samej minucie: **oferta schematu ma pierwszeństwo**, Drobny Druk czeka 0:30 (ROBOCZE; W2 „dwóch ofert naraz nie ma”).

---

## 3. Przypadki brzegowe i interakcje

- **Zatrzymana Klepsydra (karta) vs pauza:** to nie pauza, tylko `sand_rate_mult = 0` na 45 s – Maszyny, fale, Lata z czasu idą dalej. Licznik karty stoi w prawdziwej pauzie.
- **Pośpiech + Zatrzymana Klepsydra:** 0 × 2 = 0; piasek stoi.
- **Limit +15 s/min a Seria 3 w Wielkim Kołowrocie:** 3 s naraz; licznik okna rośnie szybciej – krwawy run z Tłumem 4 uderza w limit po 15 zabójstwach na minutę.
- **Okup przy pełnym limicie:** pozycja wyszarzona `MAX −15%`. Cichy Piasek ma osobny limit (2 Łaski = −4%, D8c), więc dalej może wypaść w Popielatej, dopóki nie ma 2 sztuk.
- **Ostatnia Szansa bez 12 lat:** przycisk widoczny, nieaktywny, tooltip `NEED 12 YEARS`. Po Scenie Demona dalej dostępna.
- **Krótszy Lont (Kajdany):** alarm od 60 s, Ostatnia Szansa daje 30 s zamiast 60.
- **Hazardzista (postać):** `sand_rate_mult` 1,05 – stały, liczy się poza grupą Okupu.
- **Pokuta „Oko” z Kaplicy:** efekty czasu z Dusz (Okup, Odkupienie, Zegarmistrz) ×0,5 (ROBOCZE – źródło mówi tylko „Dusze dają mniej piasku”).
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
- **`PausedBadge`** `TIME PAUSED` na każdej nakładce z pauzą; tło w paski `pause-stripe`.
- **Lada Demona, dział Czas:** Upust z ceną `60 BLOOD (20%)`, Okup `50 SOULS · −5% (2/3)`.

---

## 5. Dane i kod

| Element | Nazwa | Opis |
| --- | --- | --- |
| Autoload | `Hourglass` | `tick()` (z `Run.tick()`, bez `_process`): `Run.sand_ticks -= EffectSystem.stat(&"sand_drain_per_sec")` na tick (w tickach), gdy stos pusty; `life_time_s` liczony w tickach |
| Metody | `push_pause(reason)`, `pop_pause(reason)`, `is_paused() -> bool`, `pause_reasons() -> Array[StringName]` | |
| `Hourglass` / `Run` | `spend_sand(amount, reason) -> bool`, `add_sand(amount, reason)`, `sand: float`, `life_time_s: float`, `last_chance_used: bool`, `borrowed_minute_used: bool`, `kills_sand_log: Array` | nigdy nie zmieniać `sand` bezpośrednio |
| Staty | `sand_drain_per_sec` (default 1.0, min 0, max 5), `ransom_group_mult` (min 0.85), `kill_sand_bonus_s`, `kill_sand_cap_per_min_s`, `alarm_threshold_s`, `start_sand` | `data/stats.json` |
| Sygnały EventBus | `sand_changed(sand, delta, reason)`, `sand_spent(amount, reason)`, `sand_added(amount, reason)`, `alarm_entered`, `alarm_exited`, `pause_pushed(reason)`, `pause_popped(reason)`, `kill_sand_capped`, `borrowed_minute_used`, `last_chance_used`, `life_ended(life_index, survived_s, cause)` | czas przeszły |
| GameAPI | `decide({id: "counter_buy", params: {item_id: "bleed_out"}})`, `decide({id: "counter_buy", params: {item_id: "ransom"}})`, `decide({id: "last_chance", params: {}})` (D45, SLOWNIK §10) | `available_actions()` zwraca cenę i czy stać |
| Dane Lady | `data/counter/bleed_out.tres` (`CounterItemDef`: `id`, `currency`, `price_mode` = `percent_owned`, `price_pct` 10, `price_min` 25, `price_step_pp` 5, `effect`), `data/counter/ransom.tres` (`price_mode` = `table`, `prices` [25,50,100], `max_buys` 3) | propozycja |
| Zapis | `Run` → `life_time_s`, `sand`, flagi | w MVP opcjonalny |

---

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

---

## 8. Poza MVP / odrzucone

- „Ostatnia Szansa: wszystko albo nic na Blizny” (Koncept v2 §9) – zastąpione przez 12 lat (sekcja 3 DECYZJE.md).
- Dłuższe/krótsze pauzy decyzyjne jako ulepszenie – poza MVP.
- `decision_pause_s` z auto-wymuszeniem domyślnego wyboru – zaimplementowane w `Hourglass`, ale wyłączone w MVP.
- Czas leci przy Stole kreślarskim – Krąg III (C2).
- Pokój Ofiary za lata (Lata 3.6) – ROBOCZE 2–3 lata; w MVP Kaplica daje tylko piasek (Z5), lata z Kaplicy do decyzji – zapis w KOLEJKA.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Klepsydra = czas i waluta, 1 s/s, alarm 30 s, 0 = koniec | F5 |
| Gdzie piasek stoi, stos pauz | C1 |
| Stół kreślarski: pauza w MVP, Krąg III bez | C2 |
| +1 s za zabójstwo, limit 0:15/min | C3 |
| Start 3:00 | C4 |
| Alarm: rama, `LAST GRAINS`, Ostatnia Szansa za Lata | C5 |
| Upust, Okup, Trofea +0:20 | C6 |
| Ostatnia Szansa 12 lat raz na życie | L3 |
| Przekleństwo nie zabija (floor 0:05) | E2 |
| Efekty na czas stoją w pauzie | E6 |
| Perki Klepsydry (Sand Reserve, Slow Grains, Borrowed Minute, Deep Reserve) | B2 |
| Ruletka o lata – poza MVP (`POZA_MVP.md` P2) | D9 |
| 0 piasku: Ostatnia Szansa → Scena → śmierć | D25 |
| Cichy Piasek własny limit −4% | D8c |
