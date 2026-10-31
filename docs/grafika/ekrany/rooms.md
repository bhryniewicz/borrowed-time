# Ekran: Pomieszczenia, Kaplica (Pokój Ofiary), Sala Prób, Archiwum, kary w HUD (M8)
Źródło: KONCEPT §10, D-084, D-040, `docs/mechaniki/rooms.md`, `API.md` (Rooms, SacrificeSystem), Q-061
Pauza: tylko Kaplica – `SacrificeSystem.open_room()` / `close_room()` (`&"sacrifice"`). Sala Prób i Archiwum bez pauzy (wiedza).

## Zakładka POMIESZCZENIA (Piwnica, prawy panel)
- Nowy przycisk `Side/Rooms` (wariant `Tab`, ta sama `ButtonGroup`) pod siatką 2×2: Side (8,120), 144×15. Nachodzi na górny pas `Offers`; lista ofert przesunięta w dół o 15 px, `Offers.clip_contents = true`. Gdy lista się nie mieści: przewijanie o całą pozycję (pierwsza widoczna nigdy nie jest ucięta, pozycje częściowo widoczne u dołu są ukryte), przyciski góra/dół 67×11 na dole panelu (y 214, trójkąty BONE, wyłączone ASH-LIGHT), kółko myszy, pasek 2 px SAND przy prawej krawędzi. Węzły `cellar.tscn` bez zmian.
- 4 wiersze 136×40 (`Rooms.ROOMS`): slot 20×20 z ikoną `ui_icon_room_*` (zamknięte – sylwetka ASH), nazwa (`Rooms.name_key`), kłódka `ui_icon_lock_{closed,open}` w prawym górnym rogu.
  - Otwarte (ramka SAND): stan „OTWARTE” / Kaplica „ODDANE n / 4”, przycisk WEJDŹ (klik w cały wiersz też). Tooltip: `Rooms.desc_key`.
  - Zamknięte (ramka ASH): „SKĄD KLUCZ” + źródła z `Rooms.key_sources` („PERK 60 [Blizna]”, „KARTA”); pełne nazwy w tooltipie.
- Odświeżanie: `Events.key_unlocked`, `sacrifice_changed`.
- WEJDŹ: Warsztat → `AutomationPanel.focus_workshop()` (linia etapu 5 + mrugnięcie ramki BONE; `reduce_motion` – bez mrugania), Kaplica → `ChapelPanel`, Sala Prób → `TrialRoomPanel`, Archiwum → `ChroniclePanel`.

## Kaplica – Pokój Ofiary (`scripts/ui/chapel_panel.gd`, CanvasLayer 15, panel 464×344 nad sceną)
| Element | Dane | Akcja |
| --- | --- | --- |
| 4 karty 106×262 | `SacrificeSystem.parts()` | – |
| Ikona ×2 w ramce 38×38 | `SacrificeDef.icon_for(Settings.blood_full)` | – |
| PIASEK TERAZ (Heading) | `sand_for(id)` | – |
| KARA DO ŚMIERCI | `penalty_key` + `penalty_of(id)` „przed > po” | – |
| ODDAJ <CZĘŚĆ> (Button kosztu) | `block_reason(id)`; tekst `SACRIFICE_BLOCK_*` nad przyciskiem | `SacrificeSystem.sacrifice(id)` |
| ODDANE (pieczęć SCAB/BONE-SHADE) | `is_taken(id)` | – |
| WYJDŹ | – | `close_room()` |

Opis do 6 linii (cały opis oka), kara do 3 linii z wielokropkiem; pełny opis i kara w tooltipie karty. Etykiety PIASEK TERAZ / KARA DO ŚMIERCI ciasnym Silkscreen z wielokropkiem (EN „PENALTY TILL DEATH”).
Stany: przed decyzją / zablokowane (powód) / ODDANE / krew ograniczona.
Juice po `part_sacrificed`: krew pełna – rozbryzg `sacrifice_splash` ×2 na ikonie (zostaje do końca życia), hit-stop 80 ms i wstrząs karty 1 px; krew ograniczona – bez krwi: ikona opatrunku (`icon_reduced`), błysk ramki BONE, napis OPATRZONE. `reduce_motion`: bez wstrząsu, jedno przytrzymanie ramki. W HUD „+0:36” (BONE).

## Sala Prób (`scripts/ui/trial_room_panel.gd`)
Tablica: wiersze = grzechy (tabliczki), kolumny = Próby (ikona + nazwa), komórka 48×18 „NN%” z `Rooms.trial_room_rows()` (zaokrąglenie jak `trial_chance_percent`); SIN MATCH – BLOOD + obrys ALARM (jak tabliczka). Pod spodem „KOLEJKA W TWOICH PRÓBACH”: tabliczka grzechu ofiary + „GN. n” + komórka szansy z `queue_trial_preview()`. Odświeżanie: `queue_changed`, `nest_changed`, `key_unlocked`.

## Archiwum
`ChroniclePanel.show_panel()` działa tylko przy `Rooms.is_unlocked(&"archive")`. W zakładce KOPERTY przycisk Kroniki bez klucza jest zablokowany: kłódka + „KLUCZ DO ARCHIWUM”, tooltip skąd klucz. Kronika: przy > 20 kartach 3 kolumny (wiersze węższe, nazwy przycinane).

## Plakietki kar w HUD
Rząd plakietek 12×10 (SCAB, kontur VOID, mini ikona `sacrifice_<id>_mini` 8×8 bez krwi – ta sama w obu trybach) na dolnej krawędzi HUD: Side (48,56). Tooltip: „PALEC: Budowa pułapek droższa. (1 > 1,25)”. Odświeżanie: `sacrifice_changed`, `life_started`.

## Ekran 09
- `PerkState.KEY_OWNED`: tło SCAB, ramka BONE-SHADE, ikona normalna, linia „Z KARTY”; szczegóły „KLUCZ Z KARTY – PERK NIEPOTRZEBNY…”. Niekupowalny.
- Odnogi `LifeSystem.perk_extras(rodzic)`: kafelek poziomy 120×34 (`PerkCell.compact`) w panelu Pokoju Ofiary, pod kolumną rodzica (Okaleczony zysk pod KLUCZE / AUTOMATY). Szczegóły: „ODNOGA: KLUCZ DO KAPLICY”, zablokowany – „NAJPIERW KUP: KLUCZ DO KAPLICY”.
- Panel Pokoju Ofiary: „OTWARTY” (Klucz do Kaplicy) albo „ZABLOKOWANY” (`Rooms.is_unlocked`), stare pigułki PALEC/OKO z M5 usunięte (liczby nieaktualne).

## Zrzuty
`tests/scenes/m8_{rooms_locked,rooms_open,chapel_before,chapel_after,chapel_after_limited,trial_room,archive_locked,archive_open,wounds,between_extras}_shot.tscn`.
