# Demony – grafiki zastępcze (decyzja autora 20.12.2026)

Autor: „z tymi demonami dajmy sobie spokój – niech będą, ale nic więcej nie róbmy; trzeba będzie pozmieniać, bo są za słabej jakości (arkusz był za mały, wycięcie nie dało efektu, paleta jest inna). Motyw już znamy, dostosujemy później.”

- W repo zostają jako placeholdery: `fiend_*` (4 duże + 17 z arkusza rang, mają `_idle`) i `fiend2_*` (20 z drugiego arkusza, bez `_idle`). Gra ich nigdzie nie stawia; podgląd: `tests/scenes/fiends_ingame_probe` (`--pack=v2`).
- NIE rozwijać (animacje, obrysy, definicje ofiar, rozjaśnianie), dopóki autor nie da nowych źródeł.
- Sukkub (`victim_succubus`, `special_succubus`) jest pełną ofiarą Szczególną – to zostaje.
- Wniosek techniczny (mój): źródło musi mieć 2–4 postacie na obraz, ok. 300–450 px na postać człekokształtną, ostre piksele, skóra w innym odcieniu niż szaty. Narzędzia gotowe: `art/v3/cut_fiends_20_12.py`, `art/v3/victim_palette.json`, `art/anim_v3/src/victim_idle.py`.
