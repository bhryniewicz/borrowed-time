---
name: symulacja
description: "Proces pracy Analityka „Borrowed Time” – pętla regresja → hipoteza → scenariusz → symulacja (do 10 sesji naraz) → analiza → propozycja → weryfikacja, analiza papierowa przed silnikiem, format scenariusza YAML w sim/scenariusze/, typy scenariuszy, boty i ich strojenie, metryki z dziennika zdarzeń, tryby szybki/dokładny i szacunek czasu, lista kontrolna, wymagania „gotowości do symulacji” wobec kodu gry i rozwój silnika razem z grą (sim/KATALOG.md, sim/stan_silnika.json). Używaj przy każdym pytaniu o balans całej gry, strategie, hazard, progresję i przy starcie sesji Analityka."
---

# Symulacja

## Pętla pracy

```
(regresja, jeśli gra się zmieniła) → hipoteza → scenariusz → symulacja (≤ 10 sesji naraz)
   → analiza → propozycja → symulacja weryfikująca → wynik w konsoli
                                                     → raport HTML tylko na prośbę (skill raport)
```

1. **Regresja na start.** Porównaj grę z `sim/stan_silnika.json` (commit `git rev-parse HEAD` + `git status` dla niezacommitowanych zmian, sumy `shasum` plików w `data/`, statusy w `docs/mechaniki/EFEKTY.md`, „Zrobione” w `docs/STAN.md`). Zmiana → zestaw `sim/scenariusze/regresja/` w trybie szybkim; w konsoli tylko różnice i nowe ostrzeżenia. Bez zmian → pomiń. Faza 0: zamiast regresji krótki przegląd papierowy zmienionych plików.
2. **Hipoteza** z polecenia autora albo z listy kontrolnej (niżej). Zapisz ją z kryterium sukcesu.
3. **Scenariusz** – plik YAML (format niżej). Piszesz go sam.
4. **Symulacja** – do 10 sesji naraz, każda z własnym seedem.
5. **Analiza** – porównanie z celami (`docs/DECYZJE.md`, skill `balans`, `tools/harness/sim_targets.json`) i z poprzednimi wynikami; szukasz dominujących strategii, martwych elementów, zastojów.
6. **Propozycja** – plik, pole, teraz → proponowane.
7. **Weryfikacja** – ten sam scenariusz z proponowaną zmianą (nadpisanie w pamięci). Zostaje tylko, gdy wynik się poprawia i regresja nie pokazuje nowych ostrzeżeń.
8. **Wynik** – konsola + `sim/wyniki/<YYYY-MM-DD>-<nazwa>/`. Prośby → `docs/KOLEJKA.md`, propozycje → `docs/DECYZJE.md` „Propozycje”.

Nigdy nie edytujesz `data/`, `scripts/`, `tools/harness/`.

## Faza 0: analiza papierowa

Dopóki nie ma silnika, liczysz wprost z danych i dokumentów. Dobre pytania papierowe:

| Pytanie | Skąd liczby |
| --- | --- |
| Suma kosztów drzewa Blizn vs Blizny na życie → ile żyć do tieru II/III, czy są ponad 2 życia bez zakupu | `data/perks/*.tres`, `Balance.scars_per_minute`, `scar_mult`, cele długości życia |
| EV i rozrzut hazardu (Ruletka, Gra z Demonem, Koperty, Próba) | `data/gamble/`, `data/envelopes/`, `data/cards/` (wagi), `Balance.*`, `docs/mechaniki/gamble.md`, `trap_trial.md` |
| Dochód piasku vs odpływ (czy życie się kończy) | `Balance` (`soul_sand_value`, `victim_interval_s`, tempo), `data/traps/`, `data/parts/` |
| Skok mocy jednego perka (> 1,8×?) | modyfikatory w `data/perks/` × wzory z `docs/mechaniki/` |
| Czy misja 100 lat mieści się w 6–10 h | wzór Lat z `between_lives.md` / `KONCEPT.md` × długość życia |
| Czy rozkład rzadkości kart zgadza się z wagami | `data/envelopes/`, `data/cards/` |

Jako orientację możesz uruchomić `python3 tools/harness/balance_sim.py --lives 20 --json` (model uproszczony – oznaczaj wyniki „model”). Pokazuj rachunek krok po kroku w `podsumowanie.md`, żeby autor mógł go sprawdzić. Odczyt `.tres`: zwykły tekst (`grep`/`Read`) albo eksport `.godot/harness/data.json` (robi go `python3 tools/harness/harness.py dane`).

## Silnik (faza 1, po MVP)

**Prawdziwa logika gry w `godot --headless`**, bez osobnego modelu zasad w Pythonie. Każda zmiana w grze od razu jest w symulacji.

Układ (propozycja do potwierdzenia przy budowie):
```
tools/sim/
  run.py            # CLI: python3 tools/sim/run.py sim/scenariusze/<plik>.yaml [--tryb dokladny]
  runner.gd         # SceneTree headless: wczytuje systemy, nadpisania, profil meta, gra N sesji po kolei
  bots/*.gd         # profile botów (GDScript – wołają te same funkcje co UI)
  metrics.py        # metryki z zdarzenia.jsonl → dane.csv
  tune.py           # strojenie parametrów botów (ewolucyjne)
  report.py         # generator raportu (skill raport)
```

Szybkość:
- bez grafiki i klatek – ticki tak szybko, jak pozwala CPU,
- jeden proces Godota gra wiele sesji po kolei (start Godota jest drogi),
- procesów naraz: `min(10, liczba_rdzeni - 1)`,
- profil meta z wejścia zamiast grania 20 żyć od zera,
- wyniki spływają na bieżąco (pasek postępu: sesje gotowe / wszystkie, ETA).

Szacunek czasu: zmierz 3–5 pierwszych sesji, ekstrapoluj. > 10 min → mniej sesji albo pytanie do autora. Kampanie zawsze z szacunkiem przed startem.

| Tryb | Sesji na wariant | Kiedy |
| --- | --- | --- |
| szybki (domyślny) | 30–50 | wykrywanie dużych problemów, regresja |
| dokładny | 200+ | małe różnice, hazard z dużym rozrzutem; tylko na prośbę |

### Wymagania wobec kodu gry („gotowość do symulacji”)

Bez nich silnik nie zadziała. Brak → prośba do Mechanika (Q w `KOLEJKA.md`), element w katalogu dostaje status `nie do zmierzenia`.

1. **Logika oddzielona od ekranu** – systemy działają bez scen UI, UI tylko słucha sygnałów `Events`.
2. **Stały krok czasu** – logika w tickach niezależnych od klatek (`Hourglass` da się przewijać).
3. **Powtarzalność** – cała losowość przez `Rng` z seedem, osobny strumień na system (ofiary, Ruletka, Koperty…).
4. **Interfejs decyzji** – każdy wybór gracza = jedno wywołanie (np. `GameAPI.decide(action)`), to samo dla UI i bota.
5. **Lista akcji** – `available_actions()` zwraca, co gracz może teraz zrobić i za ile (bot nie oszukuje).
6. **Dziennik zdarzeń** – `Events` może zapisywać każde zdarzenie z czasem do pliku (JSONL).
7. **Nadpisywanie wartości** – każde pole `Balance` i danych nadpisywalne na starcie bez edycji plików (warstwa modyfikatorów `Run.stat()`).
8. **Stan meta z wejścia** – `Meta.from_dict()` z profilu (Blizny, perki, odblokowania).

## Scenariusze

Plik `sim/scenariusze/<nazwa>.yaml`. Szablon: `sim/scenariusze/_szablon.yaml`.

```yaml
nazwa: ruletka-wyplata-sweep
hipoteza: "Ruletka przy wypłacie ×2,5 jest lepsza niż Próba dla każdego bota"
kryterium: "max_style_share ≤ 0,60 przy zachowaniu life_5_s w celu"
typ: sweep                  # sweep | ab | macierz | kampania | stres | regresja | eksploracja
nadpisania:                 # ścieżka: <plik danych bez .tres>.<pole>  albo  balance.<pole>
  gamble/roulette.payout_mult: [1.8, 2.0, 2.2, 2.5, 2.8]
postacie: [skazaniec, hazardzista]
boty: [krwawy, duszny, hazardzista, optymalizator]
meta: { profil: konto-srednie }   # nowe | konto-srednie | konto-pozne | z-pliku: sim/profile_meta/<x>.json
trudnosc: podstawowa
tryb: szybki                # szybki | dokladny
seedy: auto                 # auto | [lista]
zycia_na_sesje: 1           # kampania: do finału Lat albo max N żyć
metryki: [dlugosc_zycia, udzial_pulapek, lata_na_minute, wariancja_krwi]
cele: [life_5_s, max_style_share]
```

Ścieżki nadpisań i nazwy postaci/elementów bierz z gry (`docs/SLOWNIK.md`, `data/`), nie z przykładu.

| Typ | Pytanie | Przykład |
| --- | --- | --- |
| sweep | Jak zmienia się gra, gdy jedna liczba rośnie? | koszt perka od 20 do 80 Blizn |
| ab | Czy zmiana pomaga? | stary vs nowy koszt perka |
| macierz | Czy wszystkie kombinacje są grywalne? | postać × bot × trudność |
| kampania | Jak wygląda cała gra? | nowe konto do 100 lat |
| stres | Czy da się grę zepsuć? | same Ruletki, 0 ocaleń, max wymiana walut |
| regresja | Czy coś się popsuło? | zestaw `sim/scenariusze/regresja/` |
| eksploracja | Czego nie przewidzieliśmy? | losowe wartości w zakresach `@export_range` |

**Zestaw regresji** (`sim/scenariusze/regresja/`): kilkanaście małych scenariuszy pokrywających całą grę (każda postać, każdy styl, wczesne i późne konto, jedna krótka kampania), zawsze szybki, całość w kilka minut. Nowy system/postać → dopisujesz scenariusz.

## Boty

| Bot | Jak gra |
| --- | --- |
| krwawy | zabija, buduje pod Krew |
| duszny | ocala, buduje pod Dusze i pomocników |
| pol-na-pol | trzyma Wagę Grzechu w środku |
| hazardzista | Ruletka, Zakłady, Koperty – pod wariancję |
| chciwy | odkłada finał, wydaje Lata na ryzyko |
| ostrozny | kupuje tylko to, co bezpiecznie wydłuża życie |
| nowicjusz | sensownie, ale z błędami i opóźnieniami decyzji (piasek leci przy decyzjach bez pauzy?) |
| losowy | losowe legalne decyzje – dolna granica |
| optymalizator | zestrojony pod konfigurację – górna granica |

Każdy bot ma parametry (próg Krwi do drugiej pułapki, minimalna szansa Próby, kiedy finał…). **Strojenie** (faza 2): dla każdej konfiguracji kilka rund krótkich symulacji, zostają najlepsze ustawienia, lekka mutacja, powtórka (prosty algorytm ewolucyjny), w limicie 10 sesji i szacunku czasu. Strategia, która po zestrojeniu wyraźnie bije resztę = gracze ją znajdą i będą grać tylko nią.

## Metryki (z `zdarzenia.jsonl`)

`dlugosc_zycia`, `zycia_bez_zakupu`, `skok_mocy` (stosunek długości życia przed/po zakupie), `udzial_pulapek` / `udzial_perkow` / `udzial_schematow` w zakupach, `przychod_na_gniazdo_min`, `czas_zwrotu`, `krew_dusze_ratio`, `waga_grzechu_rozklad`, `ev_hazardu`, `wariancja_krwi`, `zycia_zakonczone_hazardem`, `lata_na_minute`, `zycia_do_finalu`, `czas_czekania_na_czesci`, `max_style_share`. Nowa metryka → dopisz tu i w `tools/sim/metrics.py`.

## Lista kontrolna (gdy autor nie poda tematu)

- **Dominująca strategia** – styl wygrywa w > 60%?
- **Martwe elementy** – pułapki, perki, schematy, postacie, których zestrojony bot nie wybiera.
- **Obowiązkowe elementy** – coś, co każdy dobry bot kupuje zawsze i najpierw.
- **Skoki mocy** – jeden zakup wydłuża życie > 1,8×.
- **Zastoje** – okresy bez sensownej decyzji, > 2 życia bez zakupu.
- **Nieskończone życie** – dochód piasku ≥ odpływ.
- **Hazard** – uczciwa EV, rozrzut nie zabija runów zbyt często, szansa w UI = kod.
- **Postacie** – każda ma swój styl, żadna nie jest najlepsza we wszystkim.
- **Lata i finał** – ile żyć do finału, jak często bot wchodzi i wygrywa.
- **Drzewa** – kiedy otwiera się perk ze zbiegu gałęzi, czy schemat legendarny jest osiągalny.
- **Części / kryształy** – czy wybór jest prawdziwym wyborem.

## Rozwój silnika razem z grą

Na starcie sesji porównaj grę z `sim/stan_silnika.json`: nowe/zmienione pliki w `data/`, statusy `planned → implemented` w `EFEKTY.md`, nowe akcje w `available_actions()` i sygnały w `Events`, nowe punkty „Zrobione” w `STAN.md`.

Nowy element:
1. Przeczytaj specyfikację (`docs/mechaniki/`, `docs/perki/`, `KONCEPT.md`).
2. Dopisz wiersz do `sim/KATALOG.md` (co, metryka, scenariusz, próg alarmu, status).
3. Brakuje zdarzenia w grze → Q do Mechanika, status `nie do zmierzenia`.
4. Boty: dopisz, jak każdy profil korzysta z nowej akcji, i parametry do strojenia.
5. Pierwszy pomiar: sweep głównej liczby + A/B z najbliższym odpowiednikiem → punkt odniesienia.
6. Mały scenariusz do `sim/scenariusze/regresja/`.
7. Zaktualizuj `sim/stan_silnika.json`, linijka w `docs/balans/LOG.md`.

Element tylko w dokumentach (`planned`) → wpis ze statusem `czeka`, bez kodu. Zasady elementu się zmieniły → kontrole `nieaktualne`, pierwszy pomiar od nowa, starych wyników nie kasujesz.

Statusy w katalogu: `czeka` · `papier` · `nie do zmierzenia` · `aktywne` · `nieaktualne`.

## Wynik w konsoli

```
== ruletka-wyplata-sweep · szybki · 40 sesji/wariant · seedy 1000–1039 ==
wariant          life_5_s (med ± IQR)   max_style_share   ostrzeżenia
payout 2.0       512 ± 60               0,48              –
payout 2.5       790 ± 210              0,71              ⚠ dominacja: hazardzista
Werdykt: 2,5 → 2,2 (weryfikacja: share 0,57, life_5 = 640 s, w celu).
```

Oznaczaj źródło: `[papier]`, `[model]`, `[sim]`.
