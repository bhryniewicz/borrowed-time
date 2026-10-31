---
name: katalog-efektow
description: "Kontrakt między logiką a zawartością w „Borrowed Time” – rejestr statów data/stats.json (bazy w data/balance.json), katalog typów efektów data/effects_catalog.json ze statusem planned/implemented, wykonanie przez EffectSystem i warstwę StatLayer, wzór wartości statu, źródła modyfikatorów (perki, karty, Kajdany, postacie, Łaski, kryształy, Kaplica), procedura zamawiania (Projektant → Mechanik) i dodawania. Używaj przy pisaniu danych perków/kart/Kajdan/postaci i przy dodawaniu statów lub typów efektów w kodzie."
---

# Rejestr statów i katalog efektów

Perki, Karty Losu, Kajdany, Łaski, Pakty, postacie, kryształy, kary z Kaplicy i węzły drzewka Maszyny **nie mają własnego kodu**. To listy efektów (`effects: Array[Dictionary]` w ich `.tres`), które wykonuje `EffectSystem` na statach z rejestru.

| Klocek | Plik (kontrakt) | Kod | Kto dopisuje |
| --- | --- | --- | --- |
| **Stat** – liczba, którą coś może zmienić | `data/stats.json` (baza: `data/balance.json`) | `StatLayer` w `scripts/systems/effect_system.gd`; system czyta `EffectSystem.stat(&"id")` | Mechanik (Projektant zamawia) |
| **Typ efektu** – co efekt umie zrobić | `data/effects_catalog.json` | `EffectSystem.apply_effect(effect, source)` | Mechanik; wpis `planned` może dopisać Projektant, gdy kamień mu to zleca (M0–M1) |

Pełna lista proponowanych statów: `docs/perki/00_zasady_projektowania_perkow.md` §4. Typy efektów i zasady składania: tamże §5. Pliki `data/stats.json` i `data/effects_catalog.json` należą do Mechanika (ZESPOL.md).

## `data/stats.json`

```json
{"_schema": {"id": "string", "default": "number", "min": null, "max": null,
             "kind": "mult|add|flag", "owner": "system", "note": "string"},
 "stats": [
   {"id": "start_sand", "default": 180, "min": 60, "max": 600, "kind": "add",
    "owner": "hourglass", "note": "C4 · ROBOCZE"},
   {"id": "sand_rate_mult", "default": 1.0, "min": 0.5, "max": 2.0, "kind": "mult",
    "owner": "hourglass", "note": "F5"}
 ]}
```
- Nazwy: `snake_case`, końcówki `_mult` (domyślnie 1.0), `_add`, `_pct` (0–1), `_s` (sekundy), `_start`, `_cap` (twardy limit – nigdy nie zmieniany efektem). Kanon nazw i zakazane warianty: `SLOWNIK.md` §12.
- `owner` = system, który stat czyta (np. `hourglass`, `chute`, `resolve`). `note` = źródło + `ROBOCZE`, gdy wartość niezatwierdzona.
- `default` zgodny z `balance.json` (walidator `DB.validate()` to sprawdza); postać może nadpisać bazę.

## `data/effects_catalog.json`

```json
{"_schema": {"id": "string", "kind": "stat_mod|instant|event_hook|flag", "params": [],
             "status": "planned|implemented", "owner": "system", "milestone": "Mxx", "note": ""},
 "effects": [
   {"id": "stat_mod", "kind": "stat_mod", "params": ["stat", "op", "value", "duration_s?", "charges?"],
    "status": "implemented", "owner": "effect", "milestone": "M1", "note": "add/mult na stat z rejestru"},
   {"id": "add_sand_instant", "kind": "instant", "params": ["value"],
    "status": "implemented", "owner": "hourglass", "milestone": "M1", "note": "Hourglass.add_sand"},
   {"id": "stop_sand_timed", "kind": "stat_mod", "params": ["duration_s"],
    "status": "planned", "owner": "hourglass", "milestone": "M8", "note": "to nie pauza – Maszyny pracują"}
 ]}
```
- `id` typów zgodne z plikiem kamienia (M1: `stat_mod`, `add_sand_instant`, `sand_rate_mult_timed`, `stop_sand_timed`; M3: `add_sand_start`, `add_scrap_start`, `extra_life_minute_once`, `event_hook`, `flag_set`…).
- Semantyka typów z `perki/00` §5.1: `add`, `mult`, `flag`, `grant_on_life_start`, `instant`, `timed`, `charges`, `once_per_life`, `trigger`, `delayed`, `set`. Rozjazd nazwy typu między kamieniem a `perki/00` → wpis w `KOLEJKA.md` do Kustosza; w kodzie jedna nazwa, druga jako alias w katalogu (`note`).
- Efekt w danych zawartości: `{"type": "<id typu>", "stat": "...", "value": ..., ...}` – tylko parametry z `params` danego typu.

## Statusy

| Status | Znaczenie | Co wolno Projektantowi |
| --- | --- | --- |
| `planned` | typ zaprojektowany, kodu brak; ma `milestone` | użyć w `data/` z `PerkDef.status = waiting_for_effect` (perk widoczny, efekt nie działa – M3) albo trzymać projekt w `docs/perki/` |
| `implemented` | kod w `EffectSystem` + test GUT | używać normalnie |

`EffectSystem.apply_effect` ignoruje typ `planned`/nieznany z **jednym** `push_warning` na typ (nie co tick). Nieznany stat = błąd `DB.validate()` (harness `dane`).

## EffectSystem i StatLayer

- `StatLayer`: `base` z `stats.json`/`balance.json`, `mods: Array[{stat, kind, value, source, until_tick, charges}]`.
- API (finalizowane w M1/M3, opis w `API.md`): `EffectSystem.stat(id) -> float`, `add_mod(stat, kind, value, source, duration_ticks := 0, charges := 0)`, `remove_source(source)`, `remove_all(source_prefix)`, `apply_effect(effect: Dictionary, source: StringName)`, `apply_life_start()`, `has_flag(f)`, `reset()`.
- `source` zawsze z prefiksem: `perk:<id>`, `card:<id>`, `shackle:<id>`, `character:<id>`, `blessing:<id>`, `crystal:<id>@<machine>`, `sacrifice:<part>`, `node:<id>`, `pact:<id>`. Dzięki temu `remove_source` i `EffectChip` w HUD wiedzą, skąd co jest.
- Start życia: `EffectSystem.reset()` → `apply_life_start()` (perki z `Meta.perks_owned`, aktywne Pakty + `price_effects` wg `Meta.active_pact` od Kręgu V, postać, Kajdany) → systemy czytają staty.
- `timed` liczy się w tickach „płynących” – stoi w pauzie (E6). `timed`/`charges` z tej samej karty odświeżają licznik, z różnych źródeł się sumują (perki/00 §5.2).
- Hooki (`trigger`, `once_per_life`): `EffectSystem` łączy się z `EventBus` w `_init()`; licznik `once_per_life` zerowany na `life_started`.
- Każda zmiana aktywnych efektów na czas/ładunki emituje zdarzenie z `source` i `stat` (nazwa ustalana w `API.md` najpóźniej z `EffectChip` w M8) – UI (żetony) i Analityk to czytają.

## Wzór wartości statu

```
value(stat) = clamp((base + Σ add) × (1 + Σ pct_bonus) × Π layer_mult, min, max)
```
Źródło: `perki/00` §5.3 („jednoznaczny, dla mechanika i Analityka”). `pct_bonus` = mnożniki efektów zamienione na odchylenie od 1 i **dodane** (E6); `layer_mult` – tylko mnożniki warstwowe wymienione tam z nazwy (Próba ×2, postęp życia ×1.25/5 min, Tłum × Sito, czas pracy Niewinnego/Szczególnego). `*_cap` stosuje się zawsze, po wzorze. Gdy kamień podaje prostszy wzór (M1: `base × Π mult + Σ add`), obowiązuje §5.3 – rozjazd zgłoś Kustoszowi w `KOLEJKA.md`; test GUT pokrywa przykład z §5.3 (Krew 36,6 → 35).

## Zamawianie (Projektant → Mechanik)

1. Sprawdź, czy da się złożyć z istniejących klocków (`stat_mod` na istniejącym stacie zamiast nowego typu).
2. Jeśli nie – prośba w `docs/KOLEJKA.md`: id statu/typu, parametry z typami, kiedy działa (zdarzenie, czas, ładunki), kto czyta, przykład wpisu w `.tres`, kamień, w którym jest potrzebny.
3. Mechanik dopisuje wpis `planned` (z `milestone`); perk/karta może czekać jako `waiting_for_effect`.

## Dodawanie (Mechanik)

1. Stat: wpis w `stats.json` + baza w `balance.json` + odczyt `EffectSystem.stat(&"id")` w systemie-właścicielu. Typ: wpis `planned` w `effects_catalog.json`.
2. Kod w `EffectSystem` (albo w systemie, gdy typ to akcja systemu, np. `add_sand_instant` → `Hourglass.add_sand`) + test GUT `tests/unit/test_effect_system.gd` (lub `test_effect_<id>.gd`): zastosowanie, wygaśnięcie, `remove_source`, pauza (dla `timed`), clamp i `*_cap`.
3. Status → `implemented`; prośba w `KOLEJKA.md` → zamknięta; nowe zdarzenia/staty → `API.md`; nowe nazwy → prośba do Kustosza o `SLOWNIK.md`.
4. Daj znać Analitykowi (raport kamienia): nowy stat = nowa dźwignia do `--override` i sweepów.

## Sprawdzanie

```
python3 tools/harness/harness.py dane
```
Plus odczyt `data/stats.json`, `data/effects_catalog.json` i statusów `PerkDef.status` w `data/perks/`.
