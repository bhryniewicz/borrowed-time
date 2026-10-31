---
name: ekrany-ui
description: "Jak projektować i budować ekrany oraz HUD „Borrowed Time” w Godocie 4 – ekrany z plansz 06–09 i STYL §8 (Piwnica 480+160, Budowa, Próba, Między życiami, Koperty), szablon specyfikacji ekranu, zasada UI tylko czyta stan i woła intencje, nakładki CanvasLayer pauzujące piasek, HUD klepsydry z alarmem, juice, tryb krwi i ograniczenie ruchu, czytelność i tr(). Używaj przy każdym ekranie, panelu i efekcie wizualnym."
---

# Ekrany i UI

Źródło prawdy: `docs/STYL_GRAFICZNY.md` §8 (ekrany) i §9 (animacje) + plansze `design/styl/plansza/06–09_*.png` (1280×720 – **wymiary dziel przez 2**).

## Ekrany

| Ekran | Scena | Plansza | Pauza | Kamień |
| --- | --- | --- | --- | --- |
| Piwnica (główny) | `scenes/main/cellar.tscn` (jest, M0) | 06 | nie | M0–M2 |
| Budowa pułapki | `scenes/build/build_screen.tscn` | 07 | tak (`&"build"`) | M2 |
| Zabić czy ocalić (Próba) | `scenes/trial/trial_screen.tscn` | 08 | tak (`&"trial"`) | M3 |
| Otwieranie Koperty | `scenes/envelope/envelope_screen.tscn` | 05 (karty) | tak (`&"envelope"`) | M4 |
| Między życiami | `scenes/between_lives/between_lives.tscn` | 09 | – | M5 |
| Ruletka / hazard | `scenes/trial/…` lub `scenes/ui/…` | 04 (bęben) | tak | M7 |
| Menu, ustawienia, ostrzeżenie o treściach | `scenes/ui/` | – | – | M9 |

Przepływ (PLAN §1): `Boot → MainMenu → Cellar` (okna Build/Trial/Envelope jako nakładki `CanvasLayer`, które pauzują piasek) `→ BetweenLives → Cellar`.

## Piwnica – układ (plansza 06, STYL §8)

Lewa część 480 px: portret demona 56×56 + dymek, pasek nastroju; 4 gniazda 112×128 (nagłówek „TYP x / 5”, okno 100×86, nazwa, pasek trwałości; zablokowane „ZABLOKOWANE / +1 GNIAZDO”); dół: DOOR QUEUE, HELPERS, HAND; warstwa `Decals` na plamy. Prawy panel 160 px: HUD (klepsydra ×2, SAND LEFT `Heading`, „x S/S · ŻYCIE n”), 3 liczniki, zakładki (siatka 2×2 `Tab` – P-009), lista ofert. **Nie zmieniaj tego układu** – dokładaj węzły.

## Zasada: UI tylko czyta i prosi

- UI czyta stan z `Hourglass`, `Run`, `Meta`, `Settings` i słucha `Events`.
- Zmienia stan wyłącznie metodami-intencjami z `docs/mechaniki/API.md` (np. `Run.request_build(nest_id, schematic_id)`).
- UI nie liczy reguł (szans, kosztów) – wyświetla to, co policzy system. Potrzebna liczba, której system nie wystawia → prośba do Mechanika, atrapa z `# TODO(Q-NNN)`.
- Teksty tylko przez klucze w `localization/strings.csv` (`Label.text = "KEY"` z auto-tłumaczeniem albo `tr("KEY") % [...]`). Etykiety Silkscreen WIELKIMI LITERAMI.
- Kolory tylko z `Pal` / Theme.

## Szablon specyfikacji ekranu

`docs/grafika/ekrany/<id>.md`:

```markdown
# Ekran: Zabić czy ocalić (`trial_screen`)
Źródło: KONCEPT §5 Próba, STYL §8 „08”, plansza 08, docs/mechaniki/trial.md
Pauza: tak – Hourglass.push_pause(&"trial") przy otwarciu, pop_pause przy zamknięciu

## Układ (640×360, wymiary z planszy /2)
Szkic ASCII albo zrzut.

## Elementy
| Element | Węzeł | Wariant Theme | Dane (skąd) | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Szansa przeżycia | ProgressBar | DeathBar | ResolveSystem.survival_chance(nest) | – | – |
| HELP | Button | (domyślny) | koszt: ResolveSystem.help_cost() | ResolveSystem.request_help(nest) | – |
| PULL THE LEVER | Button | DangerButton | – | ResolveSystem.request_pull(nest) | – |

## Stany
domyślny / brak piasku na pomoc / rozstrzygnięcie / krew ograniczona

## Momenty i juice
- Wynik: 0,5 s napięcia, potem wynik; śmierć → hit-stop + shake 1–2 px + plama (tylko blood_full).

## Brakujące API
- Q-… : …
```

## Klepsydra (HUD)

- Sprite `board/hourglass` ×2; w alarmie (`Events.alarm_started`) → `board/hourglassAlarm`, czas w ALARM, ramka HUD ALARM (`HudFrame` w cellar.tscn), pulsowanie 2 klatki ~4 FPS. `alarm_ended` cofa.
- Czas `mm:ss` (`Heading`), pod spodem tempo i numer życia.
- Pauza: mała ikonka/napis pauzy.
- Zmiany piasku: wyskakujące „+40 s” (BONE) i „−30 s” (ALARM), ~0,6 s w górę – całe piksele.

## Juice – dawki

| Moment | Efekt |
| --- | --- |
| Wyrok (śmierć) | hit-stop 60–100 ms, shake 1–2 px, plama `stain1–3` na `Decals`, sprite `*Used` |
| Przeżycie Próby | rozbłysk BONE na postaci, bez shake |
| Odbicie Ruletki | shake 3 px, klepsydra mruga ALARM, duże „−X s” |
| Rzadka karta | drganie Koperty, ramka rzadkości `Pal.FATE_FRAME`, rzadkość 7: `demonic_holo.gdshader` |
| Zakup perka | ikonka „wbija się”, 3 klatki iskier |

Zasady: shake tylko o całe piksele; `Settings.reduce_motion` wyłącza shake i ogranicza ruch; `Settings.blood_full == false` wyłącza plamy, rozpryski i cząsteczki krwi, śmierć → wyciemnienie.

## Czytelność

- Tekst w natywnych rozmiarach (Silkscreen 8/16, Pixelify 11 – D-027) – bez skalowania ułamkowego. Sprawdzaj, czy etykieta mieści się w panelu (zrzut).
- Kolor nie jest jedynym nośnikiem informacji: alarm = kolor + puls + dźwięk; szansa = liczba, nie tylko pasek.
- Każda liczba hazardu (szansa, wypłata, ryzyko) widoczna przed potwierdzeniem (KONCEPT §9).

## Weryfikacja

`godot --path . --write-movie <scratchpad>/shot.png --fixed-fps 5 --quit-after 3` → `shot00000002.png` (640×360) → obejrzyj narzędziem Read obok planszy. Do zrzutu konkretnego ekranu: tymczasowa scena testowa w `tests/scenes/` ustawiająca stan, uruchamiana `godot --path . <scena> --write-movie …`.
