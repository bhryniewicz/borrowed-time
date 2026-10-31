# Samouczki (`tutorial`)
Status: zaimplementowana (logika; dymek po stronie Grafika)
Zakłada: D-091; dymek pauzuje piasek (decyzja autora 2026-10-28)
Źródło: brief `docs/briefy/2026-10-27-m9.md` (AC3)

## Decyzja gracza
Mechanika tła – gracz tylko czyta dymek i zamyka go albo wyłącza wszystkie („pomiń samouczki”).

## Jak działa (dla gracza)
W ważnych momentach pierwszego kontaktu (pierwsza budowa, ofiara, Próba, Dusza, alarm, śmierć, Koperta, Ocalały, hazard) demon wtrąca krótki komentarz. Piasek stoi, dopóki dymek jest otwarty. Każdy pojawia się raz na całą grę; NOWA GRA przywraca je. W ustawieniach można je wyłączyć.

## Reguły (dla kodu)
1. Kroki = pliki `data/tutorials/<id>.tres` (`TutorialDef`): `trigger` (sygnał `Events`), `condition`, `text_key`, `pauses_sand`, `priority`.
2. `TutorialSystem` łączy każdy `trigger` z `Events` (ładunek sygnału pomijany, warunek czyta stan).
3. Wyzwolenie ignorowane, gdy: `enabled == false`, `Meta.tutorials_skipped`, krok obejrzany, już pokazywany lub w kolejce, warunek niespełniony.
4. Jeden dymek naraz; reszta w kolejce wg `priority` (mniejszy = wcześniej), potem id.
5. Pokazanie: `push_pause(&"tutorial")` (gdy `pauses_sand` i życie trwa), `Events.tutorial_shown(id, text_key)`.
6. `dismiss()`: `Meta.mark_tutorial_seen`, `pop_pause`, `Save.save_game()`, `tutorial_closed`, następny z kolejki.
7. `life_abandoned` / `meta_loaded` → `clear()` (zamyka bez oznaczania, czyści kolejkę).
8. W testach GUT `enabled = false` domyślnie (test samouczków włącza go sam).

## Kroki
| id | trigger | warunek | pauza | priority | tekst |
| --- | --- | --- | --- | --- | --- |
| first_build | build_opened | – | tak | 10 | TUT_FIRST_BUILD |
| first_victim | queue_changed | kolejka niepusta | tak | 20 | TUT_FIRST_VICTIM |
| first_trial | trial_opened | – | tak | 10 | TUT_FIRST_TRIAL |
| first_soul | souls_changed | `Run.souls > 0` | tak | 30 | TUT_FIRST_SOUL |
| alarm | alarm_started | – | tak | 5 | TUT_ALARM |
| first_death | life_settled | – | nie (życie skończone) | 10 | TUT_FIRST_DEATH |
| first_envelope | envelope_opened | – | tak | 10 | TUT_FIRST_ENVELOPE |
| first_survivor | survivor_added | – | tak | 15 | TUT_FIRST_SURVIVOR |
| first_gamble | gamble_opened | – | tak | 10 | TUT_FIRST_GAMBLE |

## Parametry
Brak liczb balansu (priorytety to kolejność UI, w danych).

## Przypadki brzegowe
- Dymek nad otwartym oknem (Próba, Koperta, hazard): pauza `&"tutorial"` dokłada się do stosu; okno działa dalej pod dymkiem.
- Kilka wyzwoleń naraz (np. alarm w trakcie dymka budowy) → kolejka, pauza trzyma się do ostatniego.
- Wyjście z gry z otwartym dymkiem → nieobejrzany, pokaże się w następnym życiu.

## Potrzeby UI (dla Grafika)
Dymek demona na `Events.tutorial_shown(id, text_key)` z `tr(text_key)`, przycisk zamknięcia → `TutorialSystem.dismiss()`, opcjonalnie „pomiń wszystkie” → `skip_all()`. Znika na `tutorial_closed`. Przełącznik w ustawieniach → `set_skipped(bool)` (stan: `Meta.tutorials_skipped`). Dźwięk `tutorial_pop` gra `Audio` sam.

## Testy
- [x] `test_tutorials.gd`: każdy krok dokładnie raz; warunki; flaga przeżywa zapis; `skip_all` wyłącza wszystkie; pauza i jej zdjęcie; kolejka wg priority; `first_death` bez pauzy; porzucenie zamyka bez oznaczania; dane kompletne i z tekstami.

## Otwarte pytania
- Brak.
