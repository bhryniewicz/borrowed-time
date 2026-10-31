# 12 · Postacie

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` H1–H4, M9, B6, L5, Q12, D13, D13b, D22, D22b, sekcja 3 („Nazwy 12 Maszyn”)
**Źródła:** Postacie (26.10) §1–§7; Maszyny v3 §7 + decyzja seria B; Krew i Dusze v3; Lata v3 §8; Perki dec. 12, 19; Kolejka v3 §6 (rekrutacja → „nawróceni”).
**Liczby robocze**, `data/characters/*.tres`.

---

## 1. Idea w jednym akapicie

Gracz gra **postacią** (`character`). Pierwszy start gry jest **bez ekranu wyboru** – automatycznie **Skazaniec** (THE CONDEMNED), bez plusa i minusa, z Maszyną startową **Skrzynia Kluczy**; nic w interfejsie nie zapowiada innych postaci. Ekran wyboru pojawia się dopiero od startu po **pierwszym odblokowaniu**. W MVP jest **5 postaci**, każda z **jednym plusem i jednym minusem** oraz własną Maszyną startową (seria B): Rzeźnik (Klatka z Piaskiem), Pokutnik (Szklana Ścieżka), Hazardzista (Skrzynia Kluczy), Zegarmistrz (Skrzynia Kluczy + Kat przy niej od startu – D22, D22b). Odblokowanie sprawdza się na `life_settled` (po liczbie żyć i/lub po wymaganiu, `unlock.mode` any/all) i ogłasza pełnoekranową planszą przed Drzewem Blizn. Postać nie zmienia zasad Maszyn, Kopert ani drzewek – tylko modyfikatory. Balans: średnia długość życia każdej postaci ±10% od Skazańca.

---

## 2. Zasady szczegółowe

### 2.1 Postacie MVP (H2)

| Postać | EN | id | Styl | Maszyna startowa (seria B) | Plus | Minus | W kodzie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Skazaniec | THE CONDEMNED | `condemned` | czysty los | **Skrzynia Kluczy** `key_chest` | – | – | – |
| Rzeźnik | THE BUTCHER | `butcher` | Wyroki | **Klatka z Piaskiem** `sand_cage` | Wyroki −15% ceny | Pokuta +15% ceny | `machine_cost_mult_verdict` 0.85, `machine_cost_mult_penance` 1.15 |
| Pokutnik | THE PENITENT | `penitent` | Pokuta | **Szklana Ścieżka** `glass_walk` | Pokuta −15% ceny | Wyroki +15% ceny | `machine_cost_mult_penance` 0.85, `machine_cost_mult_verdict` 1.15 |
| Hazardzista | THE GAMBLER | `gambler` | szczęście | **Skrzynia Kluczy** `key_chest` | +5 pkt szansy na Ocalonego | Klepsydra 5% szybciej | `survivor_chance_add` 5, `sand_rate_mult` 1.05 |
| Zegarmistrz | THE CLOCKMAKER | `clockmaker` | automatyzacja | **Skrzynia Kluczy** `key_chest` (D22b) | startuje z **Katem** przypisanym do Maszyny startowej („Dyby z Katem”) | ręczne akcje 20% wolniej | `start_helper` `executioner`, `manual_action_time_mult` 1.2 |

Mapowanie Maszyn startowych ze starych nazw: Waga→Skrzynia Kluczy, Zapadnia→Klatka z Piaskiem, Dyby→Szklana Ścieżka (sekcja 3 DECYZJE.md).

Uwagi:
- „Ceny” u Rzeźnika/Pokutnika = koszt **schematu i budowy sztuk** (waluty, piasek, Złom; nie kryształ – ROBOCZE).
- „Szansa na Ocalonego +5%” = +5 **pkt** do `survivor_chance` (30→35% w Próbie I; ROBOCZE: pkt, nie mnożnik).
- **Zegarmistrz (D22):** „Samoczynne” Maszyny jako osobny wariant nie istnieją – wszystkie Maszyny serii B są samoczynne (pracują same po położeniu ofiary), ale musi przy nich stać osoba: gracz albo pomocnik. Plus Zegarmistrza = start życia z **Katem** już przypisanym do Maszyny startowej (zajmuje 1 z 2 miejsc pomocników, normalne utrzymanie 5 Krwi / 30 s; przy braku Krwi `UNPAID` jak każdy Kat). Kat obsługuje Wyrok/Próbę, więc Maszyna startowa Zegarmistrza = **Skrzynia Kluczy** (Próba), nie Szklana Ścieżka – potwierdzone (D22b).
- „Ręczne akcje 20% wolniej” = czas wejścia ofiary (`occupied`) i inne ręczne akcje gracza (bez pomocnika) ×1,2 (`manual_action_time_mult`; ROBOCZE interpretacja – nie dotyczy `work_time`).
- Q12: Hazardzista z tańszą Czarną – nie w MVP.

### 2.2 Odblokowanie (H3)

| Postać | Po liczbie żyć (`lives_played`) | Wymaganie | `unlock.mode` |
| --- | --- | --- | --- |
| Skazaniec | od startu | – | – |
| Rzeźnik | **po 2 życiach** | – | – |
| Pokutnik | – | **5 nawróconych łącznie** = 5 rekrutacji Ocalonych (`recruits_total`, przy Maszynie lub z Chóru; najem nie liczy się – ROBOCZE) | – |
| Hazardzista | **po 4 życiach** | **przetrwać 8:00 w jednym życiu** (`best_life_s ≥ 480`) | `any` |
| Zegarmistrz | – | **odzyskać 25 Lat** (`years_peak ≥ 25` w jednym życiu – ROBOCZE: w jednym życiu, bo Lata resetują się; alternatywa: łącznie – zgłoszone) | – |

- Sprawdzane na `life_settled`; postęp celów liczony łącznie ze wszystkich żyć, nie przepada (`MetaState.unlock_progress`).
- Kilka odblokowań naraz = kilka plansz po kolei.
- Zablokowana na ekranie wyboru: czarna sylwetka, `???`, warunki z paskiem postępu.

### 2.3 Przepływ startu (H1)

```
start gry → żadna postać poza Skazańcem odblokowana? → TAK: Piwnica jako Skazaniec (bez ekranu)
                                                      → NIE: ScreenCharacterSelect → BEGIN → Piwnica
koniec życia → ScreenLifeSummary → [ScreenCharacterUnlock × n] → (ScreenScarTree) → jw.
```

Ostatnio wybrana postać zapamiętana (`MetaState.last_character`). `PLAY AS <NAME>` z planszy odblokowania → ekran wyboru z tą postacią zaznaczoną.

### 2.4 Ekran wyboru (H1, Postacie §4) – 1920×1080

| Element | Opis |
| --- | --- |
| Tło | tło wybranej postaci (640×360 ×3), przyciemnione ditherem; zmienia się bez mignięcia |
| Górny pasek | `CHOOSE YOUR CHARACTER`, po prawej `LIFE n`, `SCARS n`, `CIRCLE I` (Lata z poprzedniego życia – ROBOCZE: pokazujemy najlepszy wynik `BEST 47 YEARS`) |
| Okno postaci (1260×884) | wycinek tła, postać na podeście ×3 (384×600), `CHARACTER 3 / 5`, plakietka `NEW`, strzałki (klik, ← →, Q/E), przewijanie w kółko |
| Pas pod postacią | **usunięty** – wybór aktywnego Paktu od Kręgu V to osobny ekran `ScreenPactChoice` na początku gry, przed wyborem postaci (D13, D13b; `16_wybor_paktu.md`); okno postaci bez pasa (grafik skraca okno albo zostawia pustą przestrzeń pod podestem) |
| Prawy panel (520 px), odblokowana | nazwa, motto, tagi stylu i Maszyny startowej, karta plusa, karta minusa (z ikoną), `BEGIN` |
| Prawy panel, zablokowana | `???`, krótka linijka, warunki (`AFTER LIVES 2/4`, `REQUIREMENT 5:12 / 8:00`) z kwadratem i paskiem; przy dwóch: `ANY ONE OF`; `LOCKED` nieaktywny |
| Pod oknem | miniatury głów 60×60 (zablokowane czarne), podpowiedzi klawiszy |
| Demon | nieobecny |
| Pad | ← → / LB RB, A = BEGIN |

### 2.5 Plansza odblokowania (H3, Postacie §5)

- Pełny ekran między rozliczeniem a Drzewem Blizn / Między życiami.
- Tło postaci odbite w poziomie (postać po lewej), dither, snop światła; postać ×4 (512×800) wjeżdża z ciemności (sylwetka → kolor, 7 klatek).
- Okno po prawej: `NEW CHARACTER UNLOCKED`, nazwa 96 px, motto, `GOALS MET` z odhaczonymi celami, Maszyna startowa i styl, karty plusa i minusa, `NOW AVAILABLE IN CHARACTER SELECT`.
- Przyciski: `PLAY AS <NAME>`, `CONTINUE`.
- Plansza nie daje nagrody.

### 2.6 Ekran wyboru Paktu (D13, D13b) – od Kręgu V

- `ScreenPactChoice`: osobny ekran **na samym początku gry** (po menu, przed `ScreenCharacterSelect`), tylko gdy `Meta.circle ≥ 5` i gracz ma ≥ 1 wyryty Pakt w Drzewie Blizn. Przy 0 Paktach pomijany.
- Pokazuje do 3 wyrytych Paktów jako duże karty (`PactCard`: nazwa, 3 gałęzie, efekt, cena w ramce `scab`, pieczęć) i przycisk `NO PACT`; `SEAL THE PACT` potwierdza; demon komentuje jedną kwestią.
- Wybór zapisuje `Meta.active_pact` **na całą grę na tym Kręgu** (nie co życie); pozostałe Pakty i ich ceny nie działają (`11` 2.10). Pełny opis: **`16_wybor_paktu.md`**; makieta `grafika/makiety_html/ScreenPactChoice.html`, układ w `grafika/03` §19.

### 2.7 Balans (H4)

- Średni czas życia każdej postaci **±10%** od Skazańca (ten sam bot, ten sam profil meta).
- Każda postać ma styl, w którym jest najlepsza; żadna nie jest najlepsza we wszystkim.
- Po MVP: postacie „różne” (inna zasada), nie pod styl runu; więcej plusów/minusów raczej dokładamy niż zabieramy.

---

## 3. Przypadki brzegowe i interakcje

- **Rzeźnik a Próby:** bez zmian cen.
- **Rzeźnik a Skrzynia Kluczy:** nie jest startowa – tier I Próby do kupienia za 10+10.
- **Pokutnik a Szczerość/Quick Conversion:** niezależne (Pokutnik nie ma bonusu do rekrutacji).
- **Hazardzista 5% szybciej a Okup:** mnożniki mnożą się: 1,05 × 0,85 = 0,8925.
- **Hazardzista +5 pkt a Opal w Próbie ×2:** (60+5)×2 = cap 95%.
- **Zegarmistrz: startowy Kat a Pact of the Flock / One Stays:** jeśli perk też daje pomocnika na start, oba działają – przy 2 miejscach Zegarmistrz startuje z pełną obsadą (ROBOCZE).
- **Zegarmistrz: zwolnienie startowego Kata:** możliwe (`DISMISS`), bez zwrotu; plus przepada na to życie.
- **Zegarmistrz: rzadcy:** Kat ich nie bierze; gracz kładzie ręcznie (×1,2).
- **Zegarmistrz: inne Maszyny:** ręczne akcje ×1,2, chyba że z pomocnikiem.
- **One Stays (perk) a zmiana postaci:** pomocnik przechodzi niezależnie od postaci.
- **Odblokowanie w życiu, w którym gracz wygrał grę:** plansza po scenie końcowej, przed podsumowaniem? **Po** podsumowaniu (kolejność: koniec gry → `ScreenLifeSummary` → plansze → Drzewo).
- **Zegarmistrz 25 Lat a Scena Demona:** `years_peak` liczy przed cięciem.
- **Pokutnik „5 nawróconych” a Różaniec:** darmowa rekrutacja liczy się.
- **Stary zapis bez postaci:** Skazaniec domyślny, `characters_unlocked = [condemned]`.
- **Perki postaci** – odrzucone (B6); postać nie wpływa na Drzewo Blizn.
- **Krąg V: wybór Paktu** – na `ScreenPactChoice` przed wyborem postaci (`16`); przy 0 wyrytych Paktach ekran pomijany; ekran wyboru postaci nie ma pasa Paktu (D13b).

---

## 4. Na ekranie

- `ScreenCharacterSelect` i `ScreenCharacterUnlock` – jak 2.4–2.5; komponenty: `CharacterPortrait` (128×200 ×3/×4), `CharacterSilhouette` (`void` + krawędź `panel`), `HeadThumb` 60×60 (42 px w pasku), `BoonCard` / `BaneCard` (ikona + 1 linia), `UnlockGoalRow` (rodzaj, kwadrat, pasek postępu), `BackgroundDither`.
- Tła (640×360, podłoga od y=292): Skazaniec – cela; Rzeźnik – rzeźnia; Pokutnik – kaplica z witrażem; Hazardzista – jaskinia hazardu; Zegarmistrz – warsztat z tarczą zegara; `bg-locked.png`.
- Pliki: `char-<id>.png`, `char-<id>-locked.png`, `bg-<id>.png`. Tylko paleta, bez przezroczystości, światło z góry-lewej, obrys 1 px `void`.
- Rozmiary z makiety zostają; docelowe grafiki o wiele dokładniejsze.
- W Piwnicy postać nie jest widoczna (gracz = ręka/kursor); HUD: `LIFE n` i w tooltipie klepsydry `THE BUTCHER`.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasób | `CharacterDef` (`id`, `name_key`, `name_en`, `motto_key`, `style_tag`, `start_machine: StringName`, `modifiers: Array[Dictionary]` (efekty z katalogu: `cost_mult` per rodzina, `survivor_chance_add`, `sand_rate_mult`, `start_helper`, `manual_action_time_mult`), `unlock: UnlockDef` {`lives: int`, `goal: GoalDef`, `mode`: `any`/`all`}, `background`, `portrait`, `silhouette`, `boon_icon`, `bane_icon`) |
| Walidator | każda postać poza `condemned` ma dokładnie 1 plus i 1 minus; `start_machine` istnieje w `data/machines/` |
| Stan meta | `MetaState.characters_unlocked: Array[StringName]`, `last_character`, `lives_played: int`, `unlock_progress: Dictionary` {`recruits_total`, `best_life_s`, `best_years_peak`} |
| Stan życia | `GameState.character_id` |
| System | `CharacterSystem` (`apply_modifiers(character)` na `life_started`, `place_start_machine`, `track_progress`, `check_unlocks` na `life_settled`) |
| Sygnały | `character_selected(id)`, `character_unlocked(id)`, `unlock_progress_changed(key, value)` |
| GameAPI | `decide({type:"select_character", id})`, `decide({type:"unlock_continue"})`, `decide({type:"unlock_play_as", id})`; `GameAPI.load_meta({characters_unlocked, lives_played, …})` |
| Dane | `data/characters/{condemned,butcher,penitent,gambler,clockmaker}.tres`; słownik: `character`, `character_id`, `boon`, `bane`, `unlock_goal` |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy ekran wyboru postaci (po pierwszym odblokowaniu) | `tutorial_seen.character_select` | (bez demona na ekranie – podpis pod oknem) EN: *„Others want a turn. Pick who dies this time.”* / PL: „Inni też chcą swoją kolej. Wybierz, kto umrze tym razem.” |
| Pierwsza plansza odblokowania | `tutorial_seen.character_unlock` | – (plansza sama tłumaczy: `NEW CHARACTER UNLOCKED · NOW AVAILABLE IN CHARACTER SELECT`) |
| Pierwsze życie Zegarmistrza | `tutorial_seen.clockmaker_start` | „You brought your own hands. Slow ones – but the big man by the chest doesn't tire.” / „Przyniosłeś własne ręce. Wolne – ale ten duży przy skrzyni się nie męczy.” (D22, D22b) |
| Pierwsze życie Hazardzisty | `tutorial_seen.gambler_sand` | „Your sand runs a little faster. Luck costs.” / „Twój piasek leci trochę szybciej. Szczęście kosztuje.” |

W pierwszym życiu gracz nie wie, że postacie istnieją (H1) – żadnej kwestii o postaciach.

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `life_length_by_character` vs Skazaniec | poza ±10% |
| macierz postać × bot (`krwawy/duszny/pół na pół/hazardzista/optymalizator`) | jedna postać najlepsza we wszystkich stylach; postać bez stylu, w którym jest najlepsza |
| `unlock_life_index[id]` – w którym życiu odblokowana | Pokutnik > 12 żyć (5 rekrutacji za trudne) / Zegarmistrz nigdy w 25 życiach |
| `character_pick_share` po odblokowaniu wszystkich | jedna > 60% u optymalizatora |
| `clockmaker_helper_share` – % ofiar położonych przez pomocników u Zegarmistrza | > 90% (gra sama) |
| `butcher_penance_use` | Rzeźnik buduje Pokutę równie często jak Skazaniec (minus bez znaczenia) |

---

## 8. Poza MVP / odrzucone

- Perki postaci – odrzucone (B6).
- Postacie z plusem/minusem w latach (Lichwiarz: Kajdany od 15%; Pokutnik: lata z czasu −25%) – nie w MVP (Q12).
- Hazardzista z tańszą Czarną – nie w MVP.
- Postacie „różne” (inna zasada gry) – po MVP.
- Zmniejszenie elementów ekranu wyboru – odrzucone.
- Serce Demona (Maszyna bez osoby) – poza MVP; „Samoczynne” jako flaga Maszyny / `auto_pull` / `auto_loot_penalty` – nieaktualne (D22, D22b).
- Pas `FREE SPACE · TBD` pod postacią jako miejsce wyboru Paktu – nieaktualne (D13, D13b).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Pierwszy start bez wyboru, Skazaniec | H1 |
| 5 postaci, plusy/minusy, Maszyny startowe seria B | H2 |
| Odblokowania, `unlock.mode`, `life_settled`, plansza | H3 |
| Balans ±10% | H4 |
| Nazwy Maszyn seria B | M9 |
| Perki postaci odrzucone | B6 |
| Pakt od Kręgu V: osobny ekran `ScreenPactChoice` na początku gry, wybór na całą grę na Kręgu | L5, D13, D13b |
| Zegarmistrz: Skrzynia Kluczy + Kat na start, ręczne akcje 20% wolniej | D22, D22b |
| Czarna u Hazardzisty, lata u postaci | Q12 |
