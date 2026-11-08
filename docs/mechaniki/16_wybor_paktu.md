# 16 · Wybór Paktu (`ScreenPactChoice`, od Kręgu V)

**Stan na:** 08.11.2026 · **Kanon:** `../DECYZJE.md` L5 (Krąg V: jeden aktywny Pakt), D13 (osobny ekran na samym początku gry), D13b (ekran zaprojektowany i dodany do paczki), D13c (1 Pakt – ekran pomijany), B1–B6 (Drzewo Blizn), D11 (demon roboczy), D29 (`CONTINUE`)
**Kamień:** M11 (logika: `ScarTreeSystem.pact_choice_needed/active_pacts`, akcja `pact_choose`, `pact_chosen` – zaimplementowane; ekran `ScreenPactChoice` – Grafik)
**Źródła:** Lata v3 (Kręgi, L5); Perki – Drzewo Blizn §4 (trzy Pakty, ceny); Piwnica v4 §5 (dolny pasek z demonem – wzór dymka); system designu: Drzewo Blizn HD (pieczęć Paktu, dither skóry), Wybór postaci HD (układ „duże okno + przyciski”). Układ ekranu: `../grafika/03_ekrany.md` §19; komponent `PactCard`: `../grafika/02_komponenty.md` #31a; makieta: `../grafika/makiety_html/ScreenPactChoice.html` (grafik, równolegle z tą paczką); zrzut: `../grafika/assets/Ekrany_zrzuty/ScreenPactChoice.png` (po makiecie).
**Liczby robocze** (teksty kwestii, progi Analityka). Dane: `data/circles/circle_5.tres` (`one_active_pact`), `Meta.active_pact`.

---

## 1. Idea w jednym akapicie

Do Kręgu IV wszystkie wyryte Pakty Drzewa Blizn działają naraz – razem z cenami. **Od Kręgu V** gracz może mieć **tylko jeden aktywny Pakt** (L5). Wybiera go na osobnym ekranie **`ScreenPactChoice` na samym początku gry** – po menu, przed wyborem postaci (D13) – i ten wybór obowiązuje **całą grę na tym Kręgu**, a nie jedno życie. Ekran pokazuje do trzech wyrytych Paktów (Pact of Hours, Pact of Flesh, Pact of the Flock) jako duże karty z nazwą, trzema gałęziami, efektem, **ceną** w ramce `scab` i pieczęcią, oraz przycisk **`NO PACT`** – grę bez Paktu i bez żadnej ceny. Wybór podświetla kartę, `SEAL THE PACT` potwierdza, demon rzuca jedną kwestię z dolnego paska. Gdy gracz ma 0 Paktów, ekran jest pomijany; gdy ma dokładnie 1 – też pomijany, a ten Pakt włącza się sam (D13c); poniżej Kręgu V w ogóle go nie ma. Piasek na tym ekranie nie płynie, bo nie ma jeszcze życia.

---

## 2. Zasady szczegółowe

### 2.1 Kiedy ekran się pojawia (D13, D13b)

| Warunek | Wartość | Skutek |
| --- | --- | --- |
| Krąg | Krąg następnego życia (`GameAPI.next_circle()` = `Meta.circle_unlocked`; runner `--circle` → `forced_circle`) z `circles.json one_active_pact = true` (dziedziczone od Kręgu V; brak pola → `scar_tree.one_active_pact_from_circle`) | poniżej – ekranu nie ma, działają **wszystkie** wyryte Pakty |
| Wyryte Pakty | `ScarTreeSystem.carved_pacts().size() >= 2` (perki z `branch == pact` w `Meta.perks_owned`, kolejność `scar_tree.pact_order`) | przy 0 – ekran **pomijany**, żaden Pakt; przy 1 – **pomijany**, ten Pakt działa sam (D13c) |
| Wybór na Kręgu | `Meta.pact_circle == Krąg` (ustawia `pact_choose`) i wybrany Pakt nadal wyryty | inaczej ekran przy następnym `next_life` (`ScarTreeSystem.pact_choice_needed`) |
| Moment | `next_life` (BEGIN LIFE / start gry; od M12 po `MainMenu`), **przed** `ScreenCharacterSelect`; `begin_life` stoi (`why pact_choice`), dopóki wybór czeka | raz na grę na tym Kręgu |
| `CONTINUE` (D29) | wznowienie zapisanego życia | ekranu **nie ma** – `active_pact` jest w zapisie |
| Między życiami | `ScreenLifeSummary → ScreenScarTree → BEGIN LIFE` | ekranu **nie ma** – wybór trwa (D13: „na samym początku gry”, nie co życie) |
| Reset Drzewa Blizn / Pakt już niewyryty | `reset_tree` | `active_pact = &""`, `pact_circle = 0`; ekran pojawi się **ponownie przy następnym `next_life`**, jeśli gracz ma ≥ 2 Pakty; przy 1 Pakcie włącza się on sam (D13c) |
| Nowy Krąg (po `NEW CIRCLE UNLOCKED`) | `Meta.circle_unlocked += 1` | `pact_circle` ≠ Krąg → na Kręgu V+ ekran przy następnym starcie (poprzedni wybór zaznaczony – `active_pact` zostaje do nowego wyboru) |

Decyzja robocza (kustosz, 29.10): wybór **przy każdym starcie gry na Kręgu V+, nie co życie** – zgodnie z literą D13. Wariant „przy każdym życiu” odłożony (sekcja 8); Analityk mierzy, czy gracze chcieliby zmieniać Pakt częściej (sekcja 7).

### 2.2 Co pokazuje

| Element | Zasada |
| --- | --- |
| Karty | **tylko wyryte** Pakty, do 3, w stałej kolejności: Pact of Hours · Pact of Flesh · Pact of the Flock; niewyrytych **nie pokazujemy** (ani jako sylwetek, ani `???`) |
| Treść karty (`PactCard`) | nazwa EN; 3 ikony gałęzi, których IV poziom Pakt wymaga (`REQUIRES IV OF`); efekt (2–3 linie, liczby wg `perki/01` §4); **cena** w ramce `scab` z nagłówkiem `PRICE`; pieczęć (ośmiokąt z 8 kolcami jak węzeł Paktu w Drzewie Blizn); pigułka `CARVED` |
| `NO PACT` | osobny przycisk pod kartami: gra **bez Paktu i bez ceny** – żaden `price_effects` nie działa |
| `SEAL THE PACT` | aktywny dopiero po wyborze karty albo `NO PACT`; przy `NO PACT` napis `GO WITHOUT` |
| Demon | dolny pasek jak w Piwnicy (awatar + dymek), **1 kwestia** naraz: domyślna przy wejściu, po najechaniu/wyborze karty kwestia tego Paktu, przy `NO PACT` własna; EN na ekranie, PL przez `tr()` |
| Górny pasek | `CIRCLE V · CHOOSE YOUR PACT` (numer Kręgu rzymski), po prawej `SCARS n`, `PACTS CARVED k / 3` |

### 2.3 Co robi wybór

| Wybór | `Meta.active_pact` | Efekty Paktów w życiu | Ceny Paktów |
| --- | --- | --- | --- |
| Pakt X | `&"pact_x"` | tylko X | tylko cena X |
| `NO PACT` | `&""` | żadne | żadne |
| (Krąg < V) | ignorowane | wszystkie wyryte | wszystkie |

`ScarTreeSystem.active_pacts()` zwraca `[Meta.active_pact]` albo `[]` na Kręgu V+, a wszystkie wyryte poniżej (`perki/01` §5). `PerkSystem.apply` nakłada `effects` i `price_effects` tylko dla aktywnych. Kolejność nakładania bez zmian: postać → perki → `grant_on_life_start` → Pakty.

### 2.4 Stany kart i sterowanie

| Stan | Wygląd (skrót; pełny w `grafika/03` §19) |
| --- | --- |
| dostępny | ramka `scab`, ikony 100 % |
| wybrany | ramka i pieczęć `alarm`, blik `bone`, karta uniesiona o 12 px, tło `panel` |
| niewyryty | **nie jest pokazywany** |

Klawisze: `←` `→` (i `Q` `E`) przesuwają wybór po kartach i `NO PACT` (w kółko); `Enter` = `SEAL THE PACT`; `Esc` = powrót do menu bez zapisu. Mysz: klik karty = wybór, drugi klik tej samej = potwierdzenie (ROBOCZE: tak, jak dwuklik w Wyborze postaci). Pad: ← → / LB RB, A = SEAL, B = menu.

### 2.5 Czas

Ekran jest **poza życiem**: piasek nie istnieje, Lata z czasu nie płyną, nie ma `PausedBadge` ani `Hourglass.push_pause` (nie ma czego pauzować). Jedyny licznik to czas rzeczywisty dymka demona (4–6 s, potem dymek znika, demon zostaje).

---

## 3. Przypadki brzegowe i interakcje

- **Gracz ma 1 wyryty Pakt:** ekran **jest pomijany** – jedyny Pakt włącza się automatycznie (D13c, 29.10). Ekran pokazuje się tylko przy **≥ 2** wyrytych Paktach. (Wcześniejsza wersja robocza: pokazywać z opcją `NO PACT` – nieaktualna; Analityk mierzy, czy gracze wtedy w ogóle wybierają `NO PACT`).
- **Gracz ma 3 Pakty i Drugą Szansę (One More Chance):** Druga Szansa to szczyt, nie Pakt – działa niezależnie od wyboru; jej wymaganie „2 Pakty” sprawdza **wyryte**, nie aktywne.
- **Pact of the Flock a Zegarmistrz:** aktywny Flock daje pomocnika na start, Zegarmistrz Kata – oba działają (`12` §3); na Kręgu V z `NO PACT` Zegarmistrz nadal ma Kata.
- **Pact of the Flock – wybór klasy pomocnika:** wybór Kat/Spowiednik pozostaje tam, gdzie był (Drzewo Blizn / przed życiem), nie na tym ekranie.
- **Esc na ekranie:** powrót do menu; `active_pact` bez zmian (poprzedni wybór z tej gry albo `&""`); przy następnym `NEW GAME` ekran wraca.
- **`skip_tutorial`:** nie dotyczy ekranu (to nie samouczek), wyłącza tylko kwestię `pact_choice_first`.
- **Wybór Paktu a wybór postaci:** niezależne; postać nie zmienia listy Paktów.
- **Zapis w trakcie ekranu:** nie ma zapisu – ekran jest przed życiem; wyjście z gry = jak Esc.
- **Krąg V odblokowany, ale gracz wraca na niższy Krąg** (wybór Kręgu – M12, po MVP): `one_active_pact` czytane z `CircleDef` aktualnego Kręgu, więc poniżej V ekranu nie ma i działają wszystkie.
- **Reset drzewa między życiami na Kręgu V:** `active_pact` i `pact_circle` zerowane od razu (`perki/01` §5); ekran wraca przy następnym `BEGIN LIFE` (`next_life`), gdy gracz znów ma ≥ 2 Pakty (kamień M11 §7 p. 7, test `test_screen_returns_after_tree_reset`; dawny wariant „do końca gry bez Paktu” – nieaktualny). Przy 1 wyrytym działa on sam.
- **Wyrycie drugiego Paktu na Kręgu V (przy 1 działającym samym):** `pact_circle` nie był ustawiony (auto ≠ wybór) → ekran przy następnym `next_life`.
- **Krew ograniczona:** ramki `scab` bez `blood`; pieczęć bez kropel.
- **„Ogranicz ruch”:** karta nie unosi się, zmienia tylko ramkę; demon nie wsuwa się, stoi.

---

## 4. Na ekranie

Pełny układ: `../grafika/03_ekrany.md` §19. Skrót: 1920×1080, tło `void` z ditherem skóry jak Drzewo Blizn, górny pasek `CIRCLE V · CHOOSE YOUR PACT`, rząd do 3 kart `PactCard` 480×600 po środku (odstęp 40), pod nimi `NO PACT` (drugorzędny, 320×72) i `SEAL THE PACT` (główny, 480×88), dolny pasek 132 px z demonem i dymkiem oraz podpowiedziami klawiszy. Makieta: `../grafika/makiety_html/ScreenPactChoice.html`; zrzut: `../grafika/assets/Ekrany_zrzuty/ScreenPactChoice.png`. Komponenty: `PactCard` (nowy), `Panel`, `Button`, `ButtonSecondary`, `Tag`, `DemonSpeech`, `BackgroundDither`; pieczęć i ikony gałęzi z Drzewa Blizn (`ICON24`).

Teksty na ekranie (EN, klucze `tr()`):

| Klucz | EN |
| --- | --- |
| `UI_PACT_TITLE_FMT` | `CIRCLE {circle} · CHOOSE YOUR PACT` |
| `UI_PACT_CARVED_FMT` | `PACTS CARVED {k} / 3` |
| `UI_PACT_REQUIRES` | `REQUIRES IV OF` |
| `UI_PACT_PRICE` | `PRICE` |
| `UI_PACT_CARVED` | `CARVED` |
| `UI_NO_PACT` | `NO PACT · NO PRICE` |
| `UI_SEAL_THE_PACT` | `SEAL THE PACT` |
| `UI_GO_WITHOUT` | `GO WITHOUT` |
| `UI_PACT_HINTS` | `← → SELECT · ENTER SEAL · ESC MENU` |

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Scena | `scenes/pact_choice/pact_choice.tscn` + `pact_choice.gd` (`ScreenPactChoice`); komponent `scenes/ui/components/pact_card.tscn` (`PactCard`: `pact: PerkDef`, `selected: bool`, sygnał `selected(id)`) |
| Stan routera | `&"pact_choice"` (między `&"menu"` a `&"character_select"` / `&"cellar"`) |
| Warunek wejścia | `Meta.circle >= 5 and ScarTreeSystem.carved_pacts().size() >= 1` (`DB.circle(Meta.circle).one_active_pact`) |
| Meta | `Meta.active_pact: StringName` (`&""` = brak Paktu; zapisywane w `user://meta.cfg` i w zapisie życia) |
| Dane Kręgów | `data/circles/circle_5.tres` … `circle_7.tres`: `one_active_pact = true` (dziedziczone) |
| Dane Paktów | `data/perks/pact_of_hours.tres`, `pact_of_flesh.tres`, `pact_of_the_flock.tres` (`branch = pact`, `effects`, `price_effects`, `icon`, `requires` ×3) – bez zmian; karta czyta `name_key`, `desc_key`, `price_key`, `requires` → ikony gałęzi |
| GameAPI | `decide({id: "pact_choose", params: {pact: "<id>" | ""}})` (`""` albo `null` = `NO PACT`); niewyryty Pakt nie jest na liście (`not_available`); bez oczekującego wyboru – `{pact: ""}` z `why no_pact_choice`. Wejście: `decide({id: "next_life"})` → `between_screen = pact_choice` (M11 – kod) |
| `available_actions()` | gdy `pact_choice_needed`: `pact_choose` per wyryty Pakt (kolejność kart) + `{pact: ""}`; `preview {perk, effects, price_effects, name_key, circle}` – bot czyta efekty i cenę z `preview` |
| Sygnały | `screen_opened {id: pact_choice}` (wejście – zamiast `pact_choice_shown`; `carved` w `snapshot.start_flow.carved_pacts`), `pact_chosen {pact, circle, carved, auto}` (`""` przy `NO PACT`), `screen_closed {id: pact_choice}`; `pact_choice_cancelled` (Esc → menu) – M12 (menu) |
| Systemy | `ScarTreeSystem.one_pact_rule(circle)`, `carved_pacts()`, `pact_choice_needed(circle)`, `active_pacts(circle)` (poniżej V – wszystkie; od V – `[active_pact]` gdy wyryty, jedyny wyryty bez wyboru – sam (D13c), inaczej `[]`); `EffectSystem.apply_life_start` (filtruje `effects` i `price_effects` Paktów przez `active_pacts()`); `main.gd` (router) pokazuje ekran na `screen_opened {id: pact_choice}` |
| Demon | `DemonSystem.say(&"pact_choice_first")` raz na grę; kwestie per Pakt `demon.pact_say.<id>` i `demon.pact_say.none` (`DemonLineDef`, `kind: tutorial`/`run_comment`, bez `once_per_game` dla kwestii per Pakt) |
| Dziennik (`events.jsonl`) | `screen_opened {id: pact_choice}`, `pact_chosen {pact, circle, carved, auto}`, `life_started.pacts` (Pakty działające w życiu) |

Pseudokod wejścia:

```
on main_menu_new_game / on new_circle_started:
    if DB.circle(Meta.circle).one_active_pact and carved_pacts().size() >= 1:
        if Meta.active_pact != &"" and Meta.active_pact not in carved_pacts():
            Meta.active_pact = &""          # reset drzewa – Pakt zniknął
        ScreenRouter.go(&"pact_choice")
    else:
        Meta.active_pact = &""              # Krąg < V: ignorowane; 0 Paktów: brak
        ScreenRouter.go(next_after_menu())  # character_select albo cellar

on decide(pact_choose, pact):
    assert state == &"pact_choice"
    if pact != null and pact not in carved_pacts(): return {ok:false, why:"not_carved"}
    Meta.active_pact = pact if pact != null else &""
    emit pact_chosen(Meta.active_pact)
    Meta.save()
    ScreenRouter.go(next_after_menu())
```

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsze wejście na ekran (Krąg V, raz na grę) | `tutorial_seen.pact_choice_first` | „Five circles down and you still think you can bargain. Pick one promise. Only one holds.” / „Pięć Kręgów za tobą, a wciąż myślisz, że możesz się targować. Wybierz jedną obietnicę. Tylko jedna się trzyma.” |

Kwestie kontekstowe (nie samouczek, bez flagi – demon mówi je przy każdym najechaniu/wyborze; ROBOCZE, do redakcji):

| Karta | EN / PL |
| --- | --- |
| Pact of Hours | „Time, cheaper. You'll start each life a minute short. Fair.” / „Czas, taniej. Każde życie zaczniesz o minutę krótsze. Uczciwie.” |
| Pact of Flesh | „Every body pays twice. And the sand runs a little faster. You won't notice. At first.” / „Każde ciało płaci dwa razy. A piasek sypie się odrobinę szybciej. Nie zauważysz. Na początku.” |
| Pact of the Flock | „Help from the first grain. Envelopes cost more, and one ring goes dark.” / „Pomoc od pierwszego ziarnka. Koperty droższe, a jeden pierścień gaśnie.” |
| `NO PACT` | „No promise, no price. Brave. Or cheap.” / „Bez obietnicy, bez ceny. Odważnie. Albo tanio.” |

Dymek: 1 linia (max 2), 4–6 s, klik zamyka; ten sam `DemonSpeech` co w Piwnicy (`13` §2.4). Kwestia samouczka ma pierwszeństwo przed kontekstową przy pierwszym wejściu.

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `pact_pick_share[id]` – udział każdego Paktu i `NO PACT` na Kręgu V+ (zestrojony bot `krwawy`/`duszny`/`pół na pół`) | **jeden Pakt wybierany > 80 %** przez zestrojonego bota **albo nigdy** (0 % przy wyrytym) – Pakt martwy lub obowiązkowy |
| A/B każdy Pakt vs `NO PACT` na Kręgu V: `life_length_s`, `years_peak`, `lives_to_final` | Pakt netto gorszy od `NO PACT` dla stylu, pod który jest zaprojektowany (cena > efekt) – alarm; Pakt lepszy od `NO PACT` dla **wszystkich** stylów – alarm (brak decyzji) |
| `no_pact_share` | > 50 % u botów z 3 wyrytymi Paktami (Pakty za drogie na Kręgu V) |
| `pact_choice_with_one_pact` | nie dotyczy – przy 1 Pakcie ekran pomijany (D13c) |
| `pact_regret` – życia na Kręgu V, w których profil runu (Waga) nie pasuje do aktywnego Paktu | > 40 % (gracz chciałby zmieniać Pakt co życie → wariant z sekcji 8) |
| `pact_choice_time_s` – czas na ekranie | mediana < 3 s (nikt nie czyta) albo > 60 s (nieczytelne) |
| `price_ui_vs_code` | cena na karcie ≠ `price_effects` w danych (F9) |

Boty: parametr `pact_policy` (`fixed:<id>` / `none` / `best_for_style`), macierz Pakt × bot × seed na Kręgu V w `sim/scenariusze/m11_pakty.yaml`; regresja `m11_postacie` dostaje przypadek `circle5_pact_choice`.

---

## 8. Poza MVP / odrzucone

- Wybór Paktu **co życie** (zamiast raz na grę na Kręgu) – odłożone; wraca, jeśli `pact_regret` > 40 % (sekcja 7).
- ~~Pominięcie ekranu przy 1 wyrytym Pakcie – odłożone~~ – zdecydowane: D13c (pomijany, auto-aktywacja).
- Zmiana aktywnego Paktu w trakcie gry (np. z Drzewa Blizn między życiami) – poza MVP; na Kręgu V wybór jest na całą grę (D13b).
- Pas `FREE SPACE · TBD` na ekranie Wyboru postaci jako miejsce wyboru Paktu – **odrzucone** (D13).
- Przycisk `NONE` i `CONTINUE` z pierwszego szkicu – zastąpione `NO PACT` / `SEAL THE PACT`.
- Pokazywanie niewyrytych Paktów jako sylwetek „co mógłbyś mieć” – odrzucone (ekran ma być decyzją, nie reklamą drzewa).
- Ukryte Pakty (E) – odrzucone wcześniej (Perki dec. 9).
- Więcej niż 3 Pakty, Pakty z Lat – poza katalogiem MVP (`10` 2.11).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Krąg V: jeden aktywny Pakt | L5 |
| Osobny ekran na samym początku gry, przed wyborem postaci (nie pas na ekranie postaci) | D13 |
| `ScreenPactChoice` zaprojektowany i w paczce (mechaniki/16, grafika/03 §19, grafika/02 `PactCard`, slownik, M11, makieta) | D13b |
| Wybór na całą grę na Kręgu, nie co życie (interpretacja D13 – ROBOCZE kustosza) | D13, D13b |
| Przy 1 wyrytym Pakcie ekran pomijany, Pakt działa sam | D13c |
| `NO PACT` = bez Paktu i bez ceny | D13b |
| `CONTINUE` nie pokazuje ekranu | D29 |
| Pakty: trzy gałęzie, cena działa zawsze (poniżej V) | B1–B6, Perki §4 |
| Demon roboczy na dolnym pasku | D11, W2 |

---

## 10. Odsyłacze

- Zasady Paktów, efekty i ceny: `../perki/01_drzewo_blizn.md` §4–§5; składanie efektów: `../perki/00_zasady_projektowania_perkow.md`.
- Kręgi i `one_active_pact`: `11_lata_kajdany_final.md` §2.10 (tabela Kręgów).
- Przepływ ekranów: `00_przeglad_petla_gry.md` §2.6; postacie i kolejność modyfikatorów: `12_postacie.md` §2.6.
- Układ i komponenty: `../grafika/03_ekrany.md` §19, `../grafika/02_komponenty.md` #31a (`PactCard`); makieta `../grafika/makiety_html/ScreenPactChoice.html`; zrzut `../grafika/assets/Ekrany_zrzuty/ScreenPactChoice.png`.
- Kamień: `../kamienie_milowe/M11_postacie.md` (zakres, scena, testy, kryteria akceptacji).
- Słownik: `../SLOWNIK.md` §7 (`ScreenPactChoice`, `active_pact`, `pact_choose`, `pact_chosen`).

## 11. Testy (M11, `tests/unit/test_pact_choice.gd`)

- [x] Krąg IV z 2 Paktami – ekranu nie ma, działają wszystkie; Krąg V z 0 – pomijany; z 1 – pomijany, Pakt działa sam (cena Pact of Flesh ×1,1)
- [x] Tylko wyryte na liście (kolejność kart) + `NO PACT`; `begin_life` stoi (`pact_choice`); `next_life` → ekran Paktu → (> 1 postać) wybór postaci
- [x] Wybór trwa przez 3 życia i restart (Meta round-trip); `pact_chosen` z payloadem
- [x] `NO PACT` (`null`/`""`) – ani efekt, ani cena żadnego Paktu; aktywny – tylko jego efekt i cena
- [x] Reset drzewa → ekran wraca; nowy Krąg → wybór od nowa; niewyryty Pakt – `not_available`; `--circle=5` (`forced_circle`)
