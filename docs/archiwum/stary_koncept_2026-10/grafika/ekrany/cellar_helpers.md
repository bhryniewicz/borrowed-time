# Ekran: Piwnica – pomocnicy przy gniazdach, utrzymanie, nierównowaga (M6)
Źródło: KONCEPT §6, `docs/mechaniki/helpers.md` („Potrzeby UI”), Q-041, D-051, D-053 · plansza 06 (układ bez zmian – nowe węzły)
Pauza: nie (pomocnicy działają, gdy piasek płynie)

## Układ (640×360)
```
Scene (480)
 Demon: portret | dymek                         | [AUTOMATYZACJA] (cellar_automation.md)
        nastrój  [ZNUDZONY · DUSZE -25%]  ← Demon lokalnie (64,56), pod dymkiem
 Gniazda 4×112 (y 92..220)
   okno: „PIASEK LECI” u góry (Próba prowadzona), NAPRAW | ROZBIERZ (zepsuta)
   pod panelem (y 222..233): CEL: WAHADŁO I  (etap 6)
 Podłoga y 234..282: sylwetki HD pomocników (32×48 ×1) pod gniazdem ostatniej akcji
 POMOCNICY · n / m : ikony 16×16 (+ Ocaleni) ; y 43: [Krew] -4/MIN  [klepsydra] -6 S/MIN
```

## Elementy
| Element | Węzeł | Wygląd | Dane | Akcja |
| --- | --- | --- | --- | --- |
| Pomocnik przy gnieździe | `Scene/HelperFloor/Helper_<id>` (`HelperFloor`) | `HelperDef.sprite` (HD 32×48) ×1, stopy y 282, do 3 miejsc pod gniazdem (x +10/+44/+76) | `Run.helpers`, gniazdo z `helper_acted(…, nest_id)` (start: indeks % 4) | – |
| Idle (D-053) | ten sam węzeł | sylwetka ASH/VOID + tabliczka `HELPER_NO_BLOOD` / `HELPER_NO_SAND` (VOID-2, ramka ASH-LIGHT, BONE_SHADE) na torsie; tooltip `HELPER_IDLE_TIP` | `HelperSystem.helper_state(id)`, `helper_state_changed` | – |
| Juice akcji | `HelperFloor` + `NestView.flash()` | figura podskakuje 1–2 px (4×50 ms, całe piksele), ramka gniazda BONE 2 px na 80 ms; `reduce_motion` – tylko błysk | `helper_acted` | – |
| Ikony w panelu POMOCNICY | `Scene/Helpers/People` | idle: sylwetka + `board/blood` (Kat) / `ui/ui_icon_sand_small` (Spowiednik) przy ikonie; tooltip z nazwą i brakiem | jw. | – |
| Utrzymanie | `Scene/Helpers/Upkeep` | `board/blood` + `UPKEEP_BLOOD_MIN` (BONE_SHADE), `ui_icon_sand_small` + `UPKEEP_SAND_MIN` (SAND); przy idle danej klasy FLESH-DARK; zero – brak | `HelperSystem.total_upkeep()` | – |
| Zakładka POMOCNICY – wiersz | `_build_people_offers` | „pracuje sam” / `HELPER_NO_*`, „-2/MIN [Krew]” / „-6 S/MIN”, ikona szara przy idle | `helper_state`, `upkeep_per_min(class)` | – |
| Nierównowaga | `Scene/Demon/ImbalanceTag` | `bored`: VOID-2 + ramka SAND, BONE_SHADE „ZNUDZONY · DUSZE -25%”; `angry`: SCAB + ramka ALARM, ALARM „ZŁY · PRZEKLEŃSTWA ×1,5” (zagrożenie – więcej Przekleństw); tooltip z progiem | `HelperSystem.imbalance()`, `imbalance_changed`, staty `imbalance_*` | – |
| Próba prowadzona | `NestView` `SandFlowing` | tabliczka „PIASEK LECI” (VOID-2, ramka SAND, tekst SAND) y 1, tabliczka grzechu niżej (y 15) | `ResolveSystem.is_trial_led(nest)` | klik okna/OSĄDŹ jak dotąd (`open_trial` bez pauzy) |
| Uderzenie Wyroku | `NestView.play_hit()` | błysk BONE + wstrząs sprite'a pułapki 1 px (4×30 ms); `reduce_motion` – tylko błysk. Pełna animacja: M9 | `Events.trap_hit` (tylko `TrapDef.Kind.VERDICT`) | – |

## Stany
working / idle (Kat: brak Krwi; Spowiednik: piasek w alarmie) / nierównowaga brak–bored–angry / Próba prowadzona / krew ograniczona – bez zmian (żaden nowy element nie jest krwią; Krew w ikonie = waluta).

## Ekran 08 – Próba prowadzona
Pigułka czasu: zamiast `BUILD_TIME_PAUSED` („CZAS STOI”) – `TRIAL_SAND_FLOWING` („PIASEK LECI · mm:ss”), VOID-2 + ramka SAND, tekst SAND, czas odlicza na żywo. Obok tabliczki grzechu tag „SPOWIEDNIK +10%” (`confessor_survival_bonus`; liczba już w `trial_chance`).

## Zrzuty
`tests/scenes/m6_cellar_shot.tscn`, `m6_bored_shot.tscn` (3 Katów bez Krwi: ZNUDZONY + idle), `m6_angry_shot.tscn` (3 Spowiedników w alarmie: ZŁY + idle), `m6_trial_shot.tscn`.

## Brakujące API
brak.
