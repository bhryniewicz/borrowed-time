---
name: animacja-pixel
description: "Proces tworzenia animacji pixel art do gry o demonie czasu i utrzymywania sekcji „Animacje” (oraz grupy zasobów Animations) w systemie designu „Borrowed Time” - zasady ruchu (idle, akcja, uderzenie, przytrzymanie), format klatek art/anim/<postać>/<id>.json w literach palety, budowa taśm PNG, GIF-ów i SpriteFrames narzędziem tools/art/anim.py, wariant ograniczonej krwi, zakotwiczenie kadru, integracja z Godotem (AnimatedSprite2D, hit_frame) i publikacja do systemu designu (wpis w sekcji narzędziem tools/art/anim_ds.py, nigdy jako komponent). Używaj przy każdej nowej lub zmienionej animacji postaci, pułapki albo efektu."
---

# Animacja pixel art

## Zasady ruchu

1. **Najpierw poza bazowa.** Animację zaczynasz od statycznego sprite'a z systemu designu (komponenty i zasoby: Postacie, Maszyna…; siatka w `GRIDS` w `components/bundle.js`) albo z `art/src/` w grze. Klatka 1 każdej animacji = poza bazowa, ostatnia klatka akcji wraca do niej – przejścia między animacjami nie skaczą.
2. **Jeden kadr na postać.** Wszystkie animacje jednej postaci mają ten sam rozmiar klatki i stopy w tym samym miejscu. Jeśli nowa animacja wymaga większego kadru (np. zamach toporem), powiększ kadr wszystkich animacji tej postaci i przebuduj je.
3. **Idle:** 4–6 klatek, 6 fps, pętla. Ruch 1 px (oddech: tułów opada, nogi stoją), mrugnięcie najwyżej raz na pętlę, jako najkrótsza klatka.
4. **Akcja (cios, pułapka):** 12 fps, bez pętli. Rytm: przygotowanie (zamach, przysiad; dłużej, 3 tiki) → cięcie (1 klatka, smuga `bone-shade` po torze ruchu) → **uderzenie** (`hit_frame`, 2 tiki) → przytrzymanie (3–4 tiki) → powrót do pozy bazowej. Czasy klatek w `durations`, nie przez duplikowanie klatek.
5. **Czytelność w 1×.** Narzędzie (topór, łańcuch) zawsze ma obrys 1 px `void`. Ostrza i krawędzie przyciągnięte do osi – piksele mają być ostre, bez „schodków” po obrocie. Bez interpolacji, obrotów, rozmyć i półprzezroczystości.
6. **Krew:** rozprysk `alarm`/`blood` tylko w klatce uderzenia i przytrzymania, plama `blood`/`scab` zostaje na podłodze. Każda animacja z krwią ma wariant `…_reduced` z identycznym ruchem i czasami, bez rozprysku (narzędzie odrzuci wariant reduced z więcej niż 4 pikselami `R` w klatce).
7. **Efekty silnika, nie pikseli:** hit-stop, shake i błysk robi gra na sygnale klatki uderzenia – nie rysuj drgań kadru w klatkach.
8. **Nie kopiuj** znaków rozpoznawczych „Piły” ani cudzych animacji.

## Litery palety (te same co w systemie designu)

`V` void (obrys), `v` void-2, `A` panel, `a` ash-light, `B` bone, `b` bone-shade, `F` flesh, `f` flesh-dark, `R` alarm, `r` blood, `D` scab, `.` przezroczyste.

## Format źródła

`art/anim/<rzecz>/<id>.json` (id: `<rzecz>_<animacja>`, np. `executioner_execute`). `<rzecz>` to postać albo mechanizm (`executioner`, `machine`, …) – to samo słowo jest w polu `character` i jest nazwą folderu w grupie zasobów Animations:

```json
{
  "id": "executioner_execute", "character": "executioner", "animation": "execute",
  "out": "assets/anim/executioner/executioner_execute.png",
  "fps": 12, "loop": false,
  "durations": [2, 3, 3, 1, 2, 4, 3, 3],
  "hit_frame": 4,
  "gore": "full",
  "frames": [["...28 znaków...", "..."], ["klatka 2"]],
  "title": "Execute",
  "note": "Klatki 1–3 zamach, 4 cięcie, 5 uderzenie, 6–8 powrót."
}
```

`title` i `note` są opcjonalne: to nagłówek i jednozdaniowy opis ruchu we wpisie w sekcji Animacje systemu designu.

Klatki możesz pisać ręcznie albo wygenerować skryptem (pozy z części sprite'a: głowa/tułów/nogi + narzędzie rysowane po kącie). Skrypty generujące trzymaj w `art/anim/<postać>/_gen.py` – wtedy poprawka pozy to zmiana jednej liczby i ponowne uruchomienie.

## Narzędzie

```
python3 tools/art/anim.py build art/anim/<postać>/<id>.json    # taśma PNG + art/previews/<id>.gif + <id>_sheet.png
python3 tools/art/anim.py tres <postać>                         # assets/anim/<postać>/<postać>.tres (SpriteFrames, wszystkie animacje)
python3 tools/art/anim.py check                                 # walidacja wszystkich źródeł
python3 tools/art/anim_ds.py files <json>...                     # art/previews/<id>_ds.gif + <id>_ds_strip.png – pliki dla systemu designu
python3 tools/art/anim_ds.py apply <Animacje.md> <json>... [--group "Kat"]   # wpis w sekcji Animacje
```

**Zawsze obejrzyj** `art/previews/<id>_sheet.png` narzędziem Read (klatka uderzenia w czerwonej ramce) i popraw, aż: sylwetka czyta się w każdej klatce, narzędzie jest widoczne, ruch ma przygotowanie i powrót, kadr nie ucina niczego. GIF jest dla autora.

## Godot

- `assets/anim/<postać>/<postać>.tres` → `AnimatedSprite2D.sprite_frames`; nazwy animacji = pole `animation` (`idle`, `execute`, `execute_reduced`).
- Wybór wariantu krwi: gra odtwarza `<animacja>_reduced`, gdy ustawienie krwi jest ograniczone (jeśli projekt ma helper `AssetDb.gore()` albo podobny – użyj go).
- Moment uderzenia: `frame_changed` → `if frame == hit_frame` → zdarzenie gry (śmierć ofiary, hit-stop, shake, plama). Numer `hit_frame` dopisz do wpisu animacji w `art/manifest.json`. Jeśli logika gry potrzebuje nowego sygnału, zamów go u mechanika w `docs/KOLEJKA.md` – nie pisz logiki gry.
- Wpis w `art/manifest.json`: `{"path": "assets/anim/<postać>/<id>.png", "size": [w, h], "frames": n, "fps": …, "hit_frame": …, "category": "Animacje", "status": "placeholder", "source": "art/anim/<postać>/<id>.json"}`. Po akceptacji autora `status: final`.

## System designu – sekcja „Animacje”

Link do systemu: `docs/grafika/DESIGN_SYSTEM.md`. Format plików systemu opisuje jego `SKILL.md` (odczytaj go narzędziem Artifact z `path: "SKILL.md"`) – jest nadrzędny w sprawach formatu.

### Jak system jest podzielony (stan od 22.10.2026)

| Część systemu | Co w niej jest | Kto zmienia |
| --- | --- | --- |
| Components | wszystko **statycznie** (pierwsza klatka, `paused`) – postacie, zębatki, węzły | grafik |
| sekcja **Animacje** (`project/Animacje.md`) | ruch: dla każdej animacji GIF, tabela i taśma klatek z numerami i tikami, pogrupowane według rzeczy (``## Kat · `executioner/` ``, ``## Maszyna · `machine/` ``) + zasady ruchu | **Ty** |
| grupa zasobów **Animations** | `<rzecz>/<id>.gif` (podgląd) i `<rzecz>/<id>.png` (taśma gry 1×) dla każdej animacji | **Ty** |
| sekcja **Views** (`project/Views.md`) | całe ekrany jako obrazy | grafik |

**Animacji nigdy nie dodajesz jako komponentu** i nie zmieniasz komponentów, `bundle.js` ani `index.d.ts`. Obiekt `ANIM_GRIDS` w bundlu jest pozostałością (nic go nie pokazuje) – nie dopisuj do niego. Jeśli podgląd jakiegoś komponentu się rusza, poproś grafika w `docs/KOLEJKA.md`, żeby był statyczny (`paused`).

### Synchronizacja – po każdej nowej lub zmienionej animacji, w tej samej sesji

1. `python3 tools/art/ds_sync.py status --scope anim` – lista zmian w animacjach od ostatniej synchronizacji.
2. Pliki do systemu: `python3 tools/art/anim_ds.py files art/anim/<rzecz>/<id>.json …` → `art/previews/<id>_ds.gif` i taśma gry `assets/anim/<rzecz>/<id>.png`. **Obejrzyj** `art/previews/<id>_ds_strip.png` narzędziem Read.
3. Odczytaj z systemu jednym wywołaniem (`paths`): `project/design-system.json`, `project/Animacje.md`, `project/assets/Animations/README.md`. Skopiuj `Animacje.md` do scratchpadu jako `<dir>/project/Animacje.md`. **Przed publikacją zrób też jeden odczyt całego artefaktu (`action: "read"` tylko z `url`, bez `path`/`paths`)** – sam odczyt plików nie wystarcza i pierwsza publikacja zostaje odrzucona („nie widziałeś najnowszej wersji”).
4. Wpis w sekcji: `python3 tools/art/anim_ds.py apply <dir>/project/Animacje.md art/anim/<rzecz>/<id>.json …`. Istniejący wpis tej animacji podmienia, nowy dopisuje w części swojej rzeczy; nowa rzecz dostaje część ``## <Nazwa> · `<rzecz>/` `` (`--group "Spowiednik"`). Gdy narzędzie ostrzega o rozmiarze (>180 KB), przenieś jedną rzecz do osobnej sekcji `<dir>/project/Animacje-<rzecz>.md` (pierwsza linia `# Animacje · <Nazwa>`) i zostaw w `Animacje.md` jedno zdanie odsyłające. Zasady ruchu w sekcji zmieniasz tylko na prośbę autora.
5. Zasoby: wyślij `art/previews/<id>_ds.gif` i `assets/anim/<rzecz>/<id>.png` do systemu (`Artifact` `publish`, `url`, `asset: true`, `file_paths`). W indeksie w `assetGroups.Animations.files` dopisz/podmień rekordy pod kluczami `<rzecz>/<id>.gif` i `<rzecz>/<id>.png` (`name` = klucz, `blob` = id z wyniku, `size`, `type` `image/gif` / `image/png`), a klucze dopisz parami do `order`. Nowa rzecz: jedno zdanie o folderze w `project/assets/Animations/README.md`. Starych blobów nie usuwasz.
6. Publikacja jednym wywołaniem: `root` = `<dir>`, `files` = `project/Animacje.md` (+ `project/assets/Animations/README.md`, nowe `Animacje-<rzecz>.md`, jeśli zmieniałeś), `file_path` = indeks odczytany ponownie tuż przed publikacją, ze zmienionymi tylko: rekordami Animations i `lastChange` = `{"by": "Barti", "at": <teraz>, "via": "Claude Code · animator", "note": "…"}`. Pozostałe klucze indeksu zostają tak, jak je odczytałeś.
7. `python3 tools/art/ds_sync.py snapshot --scope anim --note "<co zsynchronizowano>"` – punkt odniesienia + wiersz w dzienniku.

Publikacja odrzucona, bo ktoś zapisał w międzyczasie → odczytaj pliki ponownie, nanieś zmianę raz jeszcze (ponowne `apply` na świeżej kopii), opublikuj raz; drugie odrzucenie → zgłoś autorowi. Nie usuwaj assetów bez prośby autora.

## Raport

Tabela: animacja, klatki, fps, pętla, klatka uderzenia, warianty krwi, pliki. Pod tabelą: ścieżki podglądów (`art/previews/…_sheet.png`, `.gif`), co zmieniono w systemie designu (wpisy w sekcji Animacje, pliki w `Animations/<rzecz>/`), prośby do kolejki (np. sygnał uderzenia dla mechanika), pytania o styl ruchu do autora.
