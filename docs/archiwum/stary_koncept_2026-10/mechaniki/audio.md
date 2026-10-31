# Dźwięk i muzyka (`audio`)
Status: zaimplementowana
Zakłada: D-091; szyny budowane w kodzie (decyzja autora 2026-10-28, bez `default_bus_layout.tres`)
Źródło: brief `docs/briefy/2026-10-27-m9.md` (AC4) · pliki: `assets/sfx/README.md`, `assets/music/README.md`

## Decyzja gracza
Mechanika tła – gracz reguluje tylko głośności (Master / Muzyka / SFX) i tryb krwi.

## Jak działa (dla gracza)
Każde ważne zdarzenie ma dźwięk: tykanie i syrena alarmu, mechanizmy pułapek, śmierć, papier koperty, karty, hazard. Muzyka zmienia się z sytuacją: menu, Piwnica, napięcie przy alarmie, hazard, Między życiami. Przy krwi ograniczonej krzyki są zastąpione stłumionymi wersjami.

## Reguły (dla kodu)
1. Szyny `Master`, `Music`, `SFX` (wysyłka do Master) tworzy `AudioBuses.ensure()`; głośności ustawia `Settings.apply()` (liniowo → dB; 0 = mute).
2. Mapa w danych: `data/audio/audio_map.tres` (`AudioMap`). Pliki: `assets/sfx/<id>.wav`, `assets/music/<id>.ogg`.
3. Brak pliku = cisza; ostrzeżenie raz na plik, tylko w buildzie debug i poza testami. `sfx_played(id, has_stream)` idzie zawsze.
4. Headless (testy, harness, zrzuty): `silent = true` – bez odtwarzania (inaczej AudioServer trzyma zasoby do wyjścia), logika i sygnały bez zmian.
5. Krew ograniczona: id z `gore_sfx` (`kill`, `sacrifice`) → `<id>_reduced`; wersja pełna nigdy nie gra.
6. Ten sam id nie częściej niż `sfx_min_interval`; pula `sfx_voices` odtwarzaczy (round robin).
7. SFX w pętli (`looping_sfx`: `alarm`) na osobnym odtwarzaczu; gaśnie na `alarm_ended`, `life_ended`, `life_abandoned`.
8. Pętle muzyki ustawiane w kodzie przy wczytaniu (bez zależności od `.import`): `loop` dla wszystkich poza `music_no_loop` (`intro`), `loop_offset` z `music_loop_offset`.
9. Głos demona: wariant `demon_speak_<1..3>` z hasha linijki (ta sama linijka = ten sam głos). **Bez `Rng`** – dźwięk nie może zmieniać losowań rozgrywki.

## Mapa SFX
| Sygnał | SFX |
| --- | --- |
| alarm_started | alarm (pętla) |
| sand_changed w alarmie | tick (co pełną sekundę piasku) |
| sand_changed z powodem innym niż drain/start_life/debug, \|Δ\| ≥ `sand_sfx_min_delta` | sand_gain / sand_loss |
| trap_built, trap_dismantled | build |
| trap_hit | trap_<TrapDef.id> (pendulum / trapdoor / scale), brak pliku → build |
| victim_died | kill / kill_reduced |
| victim_survived | survive |
| soul_sold | soul_sell |
| envelope_opened | envelope_open |
| card_drawn | card_flip; rzadkość ≥ `card_rare_min` → card_rare |
| bet_placed | roulette → drum_spin, demon_game → wheel_tick, trial_bet / last_chance → dice_roll |
| bet_resolved | roulette: przegrana → gunshot, wygrana → drum_click; inne → lose / win |
| last_chance_used | win / lose |
| backfire | backfire |
| demon_spoke | demon_speak_1..3 |
| conversion_progressed | convert |
| helper_joined | helper_join |
| trap_repaired | repair |
| part_sacrificed | sacrifice / sacrifice_reduced |
| life_ended | death |
| perk_bought | perk_buy |
| key_unlocked | key_unlock |
| tutorial_shown | tutorial_pop |
| (UI) | ui_click, ui_hover, ui_back; wheel_tick przy każdym ticku animacji koła |

## Muzyka
| Stan | Utwór |
| --- | --- |
| flow `intro` | intro (bez pętli) |
| flow `menu` | menu |
| flow `between_lives` / `life_settled` | between_lives |
| życie, otwarte okno hazardu (`gamble_opened`…`gamble_closed`) | gamble |
| życie, alarm | tension |
| życie | cellar |
Przejście: crossfade `music_fade` s.

## Parametry
| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| sfx_min_interval | 0.05 s | AudioMap | nie |
| sfx_voices | 8 | AudioMap | nie |
| music_fade | 1.5 s | AudioMap | nie |
| card_rare_min | 4 | AudioMap | nie |
| sand_sfx_min_delta | 5 s piasku | AudioMap | nie |
| music_loop_offset | menu 0, cellar 4.8, tension 3.429, between_lives 0, gamble 3.84 | data/audio/audio_map.tres | nie |

## Potrzeby UI (dla Grafika)
Przyciski: `Audio.play_sfx(&"ui_click")`, najechanie `&"ui_hover"`, wstecz `&"ui_back"`. Animacja Koła Demona: `&"wheel_tick"` przy każdym ticku. Suwaki głośności → `Settings.set_value(&"master_volume" | &"music_volume" | &"sfx_volume", v)`.

## Testy
- [x] `test_audio.gd`: każdy SFX z listy na właściwym sygnale (atrapa `sfx_played`), warianty `*_reduced`, dźwięk pułapki, rzadkość karty, głos demona, zysk/strata piasku bez dźwięku odpływu, tykanie i śmierć, pętla alarmu, dławienie, brak pliku = cisza, muzyka wg stanu (hazard > alarm), pętle muzyki z mapy.
- [x] `test_settings_roundtrip.gd`: szyny istnieją, wysyłają do Master i regulują głośność.

## Otwarte pytania
- Brak.
