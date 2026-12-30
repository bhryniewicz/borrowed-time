# Archiwum błyszczących pokazów bębna bonusowego (30.12.2026)

Autor wybrał prostszy, matowy wygląd (`mat_b2`); poprzednich animacji nie usuwamy. Gra niczego stąd nie ładuje (`.gdignore`).

- `<nagroda>[_glow].webp/.tres` – taśmy 7 nagród z gry (stan z commita c7f5842): survivor, big_coin, big_souls, big_sand, big_scrap, jackpot, schematic
- `wpisy_manifestu.json` – ich wpisy z `data/assets.json` (także `events` i `show`)
- `wszystkie.mp4`, `plansza_m.png` – nagranie i plansza z gry
- `proby_mat/` – próby matowego demona B1 i B2 (B2 = dzisiejsza taśma `survivor` w grze)

**Przywrócenie:** skopiuj `<nagroda>.webp`, `.tres` i parę `_glow` do `assets/anim/reels_drum_prize/` (nazwy bez zmian, `.import` zostaje),
sprawdź wpis w `data/assets.json` z `wpisy_manifestu.json`, potem `godot --headless --import`.
Nowy render: źródła `art/v3/three/demon_capsule/` i `art/v3/three/bonus_prizes/<nagroda>/` bez presetu `--mat`.
