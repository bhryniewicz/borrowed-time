# Ataki Maszyn wg klasy – kontrakt

Autor (01.01.2027): każda klasa Maszyn ma mieć własne animacje ataku, „a nie, że wszystkie rzucamy jakiś piorun”. Wygląd: gładkie matowe bryły z konturem
(`mat_b2`), barwy przygaszone, jasne tylko jądra światła. Bez cudzych projektów, nazw i sprzętu z filmów i gier.
Zmieniamy tylko obraz: obrażenia, zasięg, czasy, `hit_frame`, dźwięki i figury Maszyn (`../machines_mat/`) zostają.

## Kto czego dotyka

| Klasa (`family`) | Maszyny | Własne katalogi | Stany `fx_trap_*`, które klasa przerysowuje |
| --- | --- | --- | --- |
| `tesla` | fear_condenser, sacred_light, sigil_projector, penance_clock | `machine_attacks/tesla/` | bolt, bolt_hit, beam, beam_hit, shield, slow |
| `mech` (średniowieczna) | horn_crusher, salt_pump, exorcism_bell, relic_mill | `machine_attacks/mech/` | salt, bell, weak |
| `ecto` (widmowa) | resonance_cage, mist_compressor, soul_separator, ecto_still | `machine_attacks/ecto/` | cage_back, cage_front, soul |
| `seal` (pieczęcie) | seal_generator, cleansing_furnace, curse_splitter, sin_archive | `machine_attacks/seal/` | immune |

- Źródła: `art/v3/three/machine_attacks/<klasa>/<efekt>/`, pliki gry: `assets/sprites/v3/machine_attacks/<klasa>/`, dobór: `data/machine_attack_fx/<id Maszyny>.json`.
  Wspólne dla klasy taśmy i kroki: `data/machine_attack_fx/<family>.json`. Nowa klasa = nowy katalog i plik, bez zmian w kodzie.
- `_wspolne/`, `scripts/ui/machine_attacks/_*.gd`, `trap_fx.gd`, `_wspolne.json` są wspólne – brakuje czegoś, zgłoś; własny ruch piszesz w
  `scripts/ui/machine_attacks/<id Maszyny>.gd` (krok `script`).
- Manifest `data/assets.json` rusza się tylko przy stanach `fx_trap_*` (niżej).

## Wybór efektu

Plik Maszyny → czego w nim brak, z pliku klasy (`tapes` się sumują) → bez `strike` zostaje stary efekt z `TrapFx`. Pola pliku:

- `strike` – kroki po zdarzeniu `trap_effect` (klatka `hit_frame` Maszyny). Cele: trafione stwory w kolejności uderzenia, a przy naprawie i pieczęciach – Maszyny.
  Gdy żaden trafiony stwór nie ma jeszcze figury (uderzenie w chwili wejścia), hub czeka na nią do `figure_wait_s` (`_wspolne.json`).
- `kill` – kroki po śmierci dowolnego stwora (nie od zaklęcia); cel = zabity. Dla sin_archive.
- `aura` – `{"every_s": 3, "targets": "machines" | "victims", "steps": [...]}` dla Maszyn działających stale (sigil_projector, penance_clock, relic_mill,
  mist_compressor, curse_splitter). Te Maszyny nie mają `trap_effect`. Ma być cicho: co 3–5 s, mało i nisko.
- `tapes` – `nazwa: {texture, frame_w, frame_h, frames, cols?, fps, anchor, still, scale?, reach?, filter}`; gotowy wpis wypisuje `tasma.py --gra`.

| Krok `kind` | Co robi | Pola |
| --- | --- | --- |
| `place` | taśma w punkcie `at` (domyślnie `chest`) | `hold_s` = pętla tyle sekund, `face` = odbicie, gdy cel jest po lewej |
| `fly` | lot `from` → `to` | `time_s`, `arc_px`, `ease` (>1 przyspiesza, np. spadający stempel), `turn` (obrót po torze), `spin` (obroty/s) |
| `span` | taśma rozciągnięta od–do (łuk prądu) | `thin` [min, max] grubości; `reach` taśmy = px od kotwicy do celu (domyślnie do końca klatki) |
| `beam` | kafel powtarzany od–do, idzie za celem (wiązka, łańcuch, wstęga) | `grow_s` wysuwa, `reel_s` zwija, `tip` = taśma końcówki; bez `hold_s` trzyma do następnego uderzenia i się nie dubluje |
| `script` | `scripts/ui/machine_attacks/<script>.gd`, `extends Control`, pole `var cast := {}` (`hub`, `machine`, `targets`, `step`, `cfg`, `still`); sam się zwalnia | zwykle z `each: "cast"` |

Wspólne pola: `tape` (nazwa albo lista wariantów na zmianę), `each` `target` (każdy cel) lub `cast` (raz, na pierwszym celu), `delay_s`, `step_s` (dodatkowo × numer
celu), `layer` `ground` (pod Maszynami) / `back` (za stworami i Maszynami) / `over`, `follow`, `fade_s`, `from_off` / `to_off` [x, y] (dla `place` – `from_off`), `blend: "add"`
(tylko jądra światła), `fit_h` + `fit_max` (większy cel = większa taśma; bossowie), `motion_only` (znika przy „Ogranicz ruch”), `after` (krok po trafieniu, bez limitu opóźnienia).
Punkty: `muzzle`, `base`, `body` Maszyny; `chest`, `feet`, `head` celu; `prev` = pierś poprzedniego celu (dla pierwszego: wylot). Spadanie z góry: `from: "feet"`, `from_off: [0, -160]`.

Zasady:
- Obrażenia padają w chwili zdarzenia, więc pierwszy dotyk najpóźniej po `max_lag_s` (0.2 s) – test tego pilnuje. Dolot 0.10–0.18 s, reszta dzieje się po trafieniu.
- Całość krótsza niż odstęp uderzeń Maszyny (sacred_light 0.5 s, cleansing_furnace 1 s i cała sala, ecto_still 1 s, reszta od 2 s). Częste = małe.
- „Ogranicz ruch”: loty i aury znikają, reszta stoi na `still` – ta klatka ma sama pokazać trafienie.
- Świat ≈ 1:1 z ekranem, więc rysuj taśmy w rozmiarze docelowym (`scale` 1). Maszyna ma 120 px. Środek sali ma zostać czytelny: efekt nie zakrywa pasków życia.
- Zieleń tylko `ecto`. Prąd (`volt`) tylko `tesla`. `mech` bez światła i prądu. `seal` – lak, papier, rozgrzane żelazo.

## Taśmy

```
export THREE_DIR=<pakiet three>      # tylko dla brył
cd art/v3/three/machine_attacks; T="python3 -B _wspolne/tasma.py <klasa>/<efekt> <wynik>"
$T [nazwa:0,3]                       # próba → <wynik>/kl/; DALEJ=1 pomija gotowe
$T --plansza=<plik.png>              # obejrzyj ×1 i ×3
$T --gra                             # taśmy do gry i wpis `tapes`
godot --headless --path . --import   # z katalogu repo, przez wspólną blokadę
```

Dwa źródła (szczegóły w nagłówku `tasma.py`):
- **Bryły** (bełt, hak, stempel, dzwon): `figure.js` (`REST`, `pose`, `build(taśma, klatka) → { L: [{ pos, idx, a, b: [materiał, część, 0, 0] }] }`), `ruch.js`, `mat.json`
  jak u bossów (`../boss_figures/MAT.md`) + pole `tasmy`. 32 px kadru = 1 jednostka, `kadr` [szer., wys., zero x, zero y], ok. 0.5 s na klatkę plus farba.
  `pos` bez indeksów (`toNonIndexed()`), `a` = 4 liczby na wierzchołek (mogą być zera).
- **Energia i płaskie rzeczy** (łuk, wiązka, dym, lak, druk): `rysuj.py` + `farba.py` – 2–3 równe tony, kontur 2–3 px, poświata jednym tonem. Kafel `beam` musi się
  zapętlać w x. Dotykanie brzegu kadru jest dobre tylko na końcach `span` i `beam`.

## Stany (`fx_trap_*`)

Tarcza, niewrażliwość, klatka i znaki nad głową rysuje dalej `TrapFx` ze snapshotu. Podmiana: stary plik i wpis do `art/v3/archiwum_ataki_przed_matem/<klasa>/`, potem
we własnym wpisie manifestu nowe `file`, `size`, `frames`, `fps`, `anchor`, `still`, `filter: "linear"`, `source`. Id zostaje. Nowy plik pod nową nazwą w katalogu klasy.
`bolt`, `beam`, `salt`, `bell`, `soul` przerysowuj tylko, gdy Maszyna ma z nich dalej korzystać – własny `strike` je wyłącza i wtedy starych plików nie ruszamy.

## Sprawdzenie

- `GUT_TESTS=res://tests/scenes/test_machine_attacks.gd` (pliki, taśmy, opóźnienia), `test_roj_traps.gd`, harness `gd` i `grafika`.
- Szybki podgląd jednej Maszyny bez Piwnicy (kilka sekund): `tests/scenes/machine_attack_probe.gd`, wywołanie w nagłówku.
- Film z walki (przy obciążonych rdzeniach kilkanaście minut – tylko na koniec): `tests/scenes/trap_fight_probe.tscn -- --traps=<id,…> --hp=6 --from=330 --to=430 --dir=<katalog>` (klatki WebP); `--fx=<id>:<plik.json>` próbuje
  doboru bez wgrywania go do `data/`; `--rm` = „Ogranicz ruch”.

## Propozycja efektów

| Maszyna | Dziś | Nowy atak |
| --- | --- | --- |
| fear_condenser | pikselowy piorun łańcuchowy | łuk z cewki skaczący po celach (`span` z `prev`, 3 warianty), pierścień wyładowania i iskry sypiące się na posadzkę |
| sacred_light | ta sama niebieska wiązka co piorun | równa wiązka lampy łukowej: cienki jasny rdzeń i skręcona nić plazmy (`beam`), bez zygzaków, żarząca się plamka na celu |
| sigil_projector | sama tarcza | co kilka s iskra pełznie po posadzce do sąsiadów; tarcza = trzy obręcze klatki prądowej |
| penance_clock | sam znak spowolnienia | powolny pierścień pola magnetycznego spod zegara, przy stopach stworów krótkie ogniwa prądu |
| horn_crusher | nic na celu | żelazne szczęki na łańcuchu (`beam` + `tip`): wystrzał, zwarcie, odpryski rogów, zwinięcie |
| salt_pump | rozbryzg soli | bryła soli z katapulty (`fly` z łukiem), rozpada się na odłamki, na posadzce zostaje na chwilę kopczyk |
| exorcism_bell | pikselowa fala | serce dzwonu wychyla się jak wahadło, po posadzce idzie brązowa obręcz, przy stworach podskakują kamyki |
| relic_mill | nic | opiłki i małe ostrza lecą łukiem do sąsiadów |
| resonance_cage | sama klatka | zielona wiązka ssąca z wirem łapie stwora, klatka = śliskie obręcze ektoplazmy |
| mist_compressor | nic | smugi mgły z twarzami duszków wciągane do kompresora |
| soul_separator | duszek przy dobitym | wiązka ssąca, lej pod stopami, duszek wyrwany z ciała wraca do zbiornika |
| ecto_still | nic | pęcherze lecą łukiem do naprawianej Maszyny i pękają na rysach |
| seal_generator | sama tarcza | stempel spada na posadzkę przy Maszynie, odcisk w laku, taśma z drukiem oplata ją na czas niewrażliwości |
| cleansing_furnace | nic na celach | rozgrzane żelazo odciska znak pod każdym stworem, niski płomień; mało i krótko, bo co 1 s na całej sali |
| curse_splitter | nic | czerwona wstęga z lakiem między rozdzielaczem a sąsiadami, napina się co kilka s |
| sin_archive | nic | stempel na zabitym, karta jego akt wraca łukiem do szuflady (`kill`) |
