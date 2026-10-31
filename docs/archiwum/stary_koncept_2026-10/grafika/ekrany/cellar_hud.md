# Ekran: Piwnica – HUD prawego panelu (`cellar` → `Side/Hud` + liczniki)
Źródło: KONCEPT §2 (Czas), STYL §3 (zasady 1–2), §5, §8 „06”, §9 (Alarm < 30 s), plansza 06, docs/mechaniki/hourglass.md, API.md
Pauza: nie (ekran sam nie pauzuje; tylko pokazuje stan stosu pauz `Hourglass`)
Kamień: M1 · Skrypt: `scripts/ui/cellar.gd` · Scena: `scenes/main/cellar.tscn` (układ bez zmian)

## Układ (640×360, wymiary z planszy /2)

```
Side (x 480..640)
+-----------------------------------------+  y 8
| Hud 144×52 (InnerPanel) [HudFrame 1 px] |
| +------+  ZOSTAŁO PIASKU   (Caption)    |  y 14
| | ⌛×2 |  03:00             (Heading 16) |  y 24
| |28×42 |  1 S/S · ŻYCIE 1   (Caption)    |  y 46
| +------+                                |
+-----------------------------------------+  y 60
[Souls 46×16] [Blood 46×16] [Scars 46×16]     y 66..82
[Tabs 2×2 ...]                                y 90
```

## Elementy
| Element | Węzeł | Wariant Theme | Dane (skąd) | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Klepsydra | `%HourglassIcon` TextureRect 28×42 (×2) | – | `Hourglass.is_alarm()` | – | `board/hourglass`, w alarmie `board/hourglassAlarm` (`hourglass_alarm_texture`) |
| Ramka alarmu | `%HudFrame` ReferenceRect 1 px | – | `Hourglass.is_alarm()` | – | kolor `Pal.ALARM` / puls `Pal.BLOOD` |
| SAND LEFT | `SandCaption` Label | Caption | klucz `SAND_LEFT` | – | – |
| Czas | `%SandTime` Label | Heading | `Hourglass.sand` → `mm:ss` (ceil) na `Events.sand_changed` | – | – |
| Tempo · życie | `%RateLife` Label | Caption | `tr("SAND_RATE_LIFE") % [Hourglass.effective_rate(), Run.current_life()]`; w pauzie `tr("HUD_PAUSED")` | – | – |
| Dusze | `Side/Souls/Value` | Caption (BONE) | `Run.souls` | – | `board/soul` |
| Krew | `Side/Blood/Value` | Caption (BONE) | `Run.blood` | – | `board/blood` |
| Blizny | `Side/Scars/Value` | Caption (BONE) | `Meta.scars` | – | `board/scar` |
| Puls alarmu | `AlarmPulse` Timer (tworzony w kodzie, 0,25 s) | – | – | – | – |

Tempo formatowane bez zbędnych zer: `1` / `1.5` / `1.25` (2 miejsca, separator kropka – jak na planszy).

## Stany
| Stan | Warunek | Klepsydra | HudFrame | SandTime | RateLife |
| --- | --- | --- | --- | --- | --- |
| domyślny | brak alarmu, brak pauzy | `hourglass` | ukryta | BONE (Theme Heading) | `1 S/S · ŻYCIE 1` |
| alarm | `is_alarm()` i brak pauzy | `hourglassAlarm` | widoczna, puls ALARM ↔ BLOOD co 0,25 s | ALARM (stały) | tempo · życie |
| alarm + ogranicz ruch | `Settings.reduce_motion` | `hourglassAlarm` | widoczna, stała ALARM | ALARM | tempo · życie |
| pauza | `is_paused()` | bez zmian | bez zmian (ukryta) | SAND (przygaszony) | `PAUZA` / `PAUSED` |
| alarm + pauza | oba | `hourglassAlarm` | widoczna, stała ALARM (puls stoi – piasek stoi) | SAND | `PAUZA` |
| koniec życia | `is_life_over()` | `hourglassAlarm` (sand 0 < próg) | jak alarm | `00:00` ALARM | tempo bazowe `sand_rate × time_mult()` (effective_rate = 0) |

Stan liczony zawsze od nowa z `Hourglass.is_alarm()` / `is_paused()` / `Settings.reduce_motion` (funkcja `_update_hud_state`) – sygnały `alarm_started`, `alarm_ended`, `pause_changed`, `Settings.changed` tylko ją wyzwalają, więc stan początkowy i powrót są symetryczne.

Kolor nie jest jedynym nośnikiem: alarm = kolor + zmiana sprite'a + ramka + puls; pauza = kolor + napis.

## Momenty i juice
- Alarm: puls 2 stany, ~4 FPS, całe stany bez przejść (Timer, nie Tween). Drganie HUD 1 px – M9 (poza zakresem M1).
- `+40 s` / `−30 s` wyskakujące – M2+ (gdy pojawią się koszty/nagrody).
- Animacja przesypu piasku (STYL §9) – brak grafiki, sprite statyczny.

## Weryfikacja
- Zrzuty: `godot --path . --write-movie <scratch>/m1_normal.png --fixed-fps 5 --quit-after 3`
- Alarm / pauza / oba: `tests/scenes/hud_alarm_shot.tscn`, `hud_pause_shot.tscn`, `hud_alarm_pause_shot.tscn` (skrypt `tests/scenes/hud_shot.gd`, `mode`), uruchamiane `godot --path . res://tests/scenes/<scena> --write-movie …`.

## Do decyzji autora
- **Q6 (wygląd pauzy):** wdrożona rekomendacja Reżysera – `SandTime` w SAND + `PAUZA` w miejscu tempa (numer życia w pauzie znika). Alternatywa: osobny klucz `PAUZA · ŻYCIE %d`.
- Puls alarmu ALARM ↔ BLOOD na ramce (czas stale ALARM dla czytelności). Alternatywa: miganie ramki widoczna/ukryta.
- Font: w `ŻYCIE` nad `Z` nie widać kropki w 640×360 (Silkscreen/fallback) – do sprawdzenia przy fontach.

## Brakujące API
- ~~Q-003~~ zamknięte w M2: liczniki na `Events.souls_changed` / `blood_changed` / `scars_changed`.

## M7: hazard w Piwnicy
Przycisk Ostatniej Szansy (na podłodze przy prawej kolumnie, puls ALARM/BLOOD), oferta Gry z Demonem pod dymkiem, juice odbicia (plakietka „-X S”, mruganie klepsydry ALARM, wstrząs 3 px) i „+X S” po wygranej – opis w `docs/grafika/ekrany/gamble.md`.
