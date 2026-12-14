# Biblia postaci (Character Philosophy) – postacie, ofiary, pomocnicy, karty, przedmioty, ikony

> **Paleta (D272):** wyłącznie 34 kolory z `docs/grafika/PALETA.md` (+ `bulb-glow`) – innych kolorów w projekcie nie ma.

> **Status:** kanon od 08.12.2026 (D271), uzupełnienie `docs/grafika/BIBLIA.md`. Obowiązuje dla **postaci grywalnych, ofiar, pomocników, demona** oraz – zgodnie z zasadą „karty dziedziczą język postaci” – dla **ilustracji kart, Kopert, przedmiotów i ikon świata**. Postacie są kotwicą: żaden przedmiot, karta ani tło nie może być bardziej szczegółowe niż postać.
>
> Wzorzec: `char_condemned`, `victim_heavy` (postacie/ofiary v6) – kopie w `art/bible/wzorce/postacie/`.
>
> **Wzorzec kart i przedmiotów (decyzja autora 08.12.2026):** `art/bible/wzorce/ilustracje_kart/karty_przedmioty_arkusz.jpeg` – arkusz 19 przedmiotów (wycinki: `art/bible/wzorce/przedmioty/`) (Oiled Gears, Scrap Heap, Butcher's Hook, Quartz, Garnet, Tithe, Whetstone…). Cechy: jeden przedmiot (albo mała grupa) na czarnym tle, miękki malarski pixel art, ciepłe świece jako akcent, zieleń tylko dla łaski/duszy, czerwień dla krwi, przedmiot stoi na kamiennej płycie albo leży na ziemi, brak ramki. Napisy na arkuszu to tylko opis – w grze ilustracja bez tekstu.
>
> **Kolorystyka przedmiotów = kolorystyka gry (decyzja autora 08.12.2026):** przedmioty i karty w gamie tokenów gry (`docs/grafika/tokens.json`: `void`, `panel`, `ash-light`, `flesh`, `flesh-dark`, `bone`, `bone-shade`, `scab`, `blood`, `grace`…) – żeby siedziały w tej samej gamie co UI. W ComfyUI: gama opisana w prompcie i w captions treningowych.

## Ilustracje kart – charakter i styl (decyzja autora 08.12.2026, styl zatwierdzony)

**Charakter (vibe):** mroczny, mistyczny, rytualny. Przedmiot wygląda jak relikwia z piwnicy demona – stary, ciężki, używany od wieków, trochę przeklęty. Cisza i ciemność wokół, światło tylko z jednego źródła (świeca, poświata łaski, żar krwi), które wydobywa przedmiot z mroku. Groza przez sugestię, nie przez dosłowność; piękno przez powściągliwość. Nic wesołego, błyszczącego ani „sklepowego” – to nie ikona z ekwipunku, tylko znalezisko z rytuału.

**Wzorzec stylu:** `art/bible/wzorce/przedmioty/przedmiot_candour_surowy_00003_.png` (Candour przerobiony w ComfyUI) – **tak mają wyglądać wszystkie ilustracje**: bardziej malowane i mniej szczegółowe niż pierwotne wzorce, duże miękkie plamy, widoczne piksele tej wielkości, bez osobnego kroku palety i siatki.

**Kolory:** każda ilustracja zostaje w kolorystyce swojego wzorca z `wzorce/przedmioty/` (np. Candour – zieleń łaski i stare strony, Garnet – krwista czerwień). Zieleń tylko dla łaski/duszy, czerwień dla krwi.

**Styl zatwierdzony przez autora 08.12.2026** („brudny styl, podoba mi się, na tym zostajemy”) – tylko dla **ilustracji kart**; przedmioty dostaną osobne podejście później.

**Jak:** układ ComfyUI `BT - ilustracje` – wzorzec przedmiotu → przerysowanie (`denoise` 0.4) z LoRA pixel-art 0.4 i stylem z IPAdapter (wszystkie wzorce przedmiotów naraz) → wynik 512 px, **1 sztuka na przedmiot**.

## Jak to działa w ComfyUI

- Układy **`BT - postacie`**, **`BT - ilustracje`** (ilustracje kart), **`BT - ikony`** – blok stylu niżej + temat po `TEMAT:`.
- Docelowo LoRA na `wzorce/postacie/`, `wzorce/przedmioty/`, `wzorce/ilustracje_kart/` i LoRA glifów (`RENDER_PIPELINE.md`).
- Odbiór: czytelna sylwetka po zmniejszeniu (klasa, broń, kierunek, stan), twarz minimalna, emocja z pozy, obok wzorca.

### Prompt – postacie

```
painterly pixel art character, small digital painting reduced to pixel art, full body, single figure, strong readable
silhouette, large simple masses, distinct head torso arms legs, minimal face, no facial detail, emotion from posture,
simple clothing with large folds, no ornaments, matte heavy materials, soft broad diffuse light, restrained palette of
deep red, dirty white, charcoal, cold gray, muted brown, desaturated green, visibility through value not saturation,
plain flat light background, isolated, centered
```

### Prompt – karty, przedmioty

```
painterly pixel art game object, isolated single object, silhouette first, simplified symbolic handcrafted object,
large simple masses, heavy carved form, matte materials, soft broad diffuse light, restrained palette of deep red,
dirty white, charcoal, cold gray, muted brown, desaturated green, object resting on a small dark stone slab or ground,
small warm candle as accent, plain pure black background, no frame, no text, readable when downscaled,
dark mystical ritualistic mood, ancient cursed relic from a demon's cellar, single light source revealing the object from darkness,
quiet and ominous, beauty through restraint
```

### Prompt – ikony (glify)

Decyzja autora 08.12.2026: **ikony UI i panelu (kategorie, waluty) to glify.** Glif = **jedna bryła jednym kolorem**: sylwetka, po której od razu wiadomo, co to jest (korona, kaptur, młot…), **bez żadnego detalu w środku** – jak na ekranie gry w panelu, tylko jeszcze prościej. Kolory obecnych ikon panelu są dobre i zostają jako wzór: bryła `stone` `#3e3c47` na tle `void` `#1b1a1d` (najwyżej krawędź `stone-light` `#6a6979`), alarm `blood-dark` `#4a1618`, Krew `blood` `#ac1717`, Dusze `grace-dark` `#4f8a4c` (`PALETA.md`). Duże piksele: wynik 128×128 (albo 256×256), bryła ok. 24–32 pikseli sztuki. Generuje ComfyUI (układ `BT - ikony`): obecna ikona → przerysowanie z LoRA pixel-art → sylwetka z maski → wypełnienie jednym kolorem z palety → zmniejszenie bez rozmywania. Ilustracje przedmiotów na kartach zostają malarskie (prompt wyżej).

```
pixel art icon, simple flat glyph, one solid filled silhouette in a single flat color #3e3c47, no interior details,
no inner lines, no shading, on dark background #1b1a1d, big chunky pixels, bold readable shape, centered
```

Czego unikać (dopisane do wspólnej listy z `BIBLIA.md`):

```
detailed face, realistic anatomy, muscles, individual fingers, embroidery, tiny decorations, accessories, polished metal,
shiny armor, dramatic lighting, cinematic light, separately lit, tiny highlights, high frequency detail, multiple figures,
concept art, painting, inventory illustration
```

---

## Oryginał autora (v1.0)

# CHARACTER PHILOSOPHY

Version 1.0

### Purpose

Characters are the visual anchor of the entire project. Every other asset should adapt to their visual language.

The rendering quality of characters defines the rendering quality of the world.

If a prop or environment appears more detailed than the characters, it has failed.

Characters establish the artistic identity of the game.

### Core Philosophy

Characters are designed for immediate recognition. Silhouette always comes first. Details exist only to reinforce silhouette.

The player should identify every character almost instantly. Recognition should happen before observation.

### Painterly First

Characters should feel painted before becoming pixels. They should never resemble manually constructed sprite art.

Imagine a small digital painting that has been reduced into pixel art.

Forms remain soft. Values remain broad. Pixels remain visible.

### Simplicity

Avoid unnecessary anatomical information. Avoid over-rendering. Avoid realistic muscles. Avoid individually painted fingers. Avoid facial rendering.

Characters communicate through posture. Not through detail.

### Shape Language

Characters are constructed from large readable forms: head, torso, arms, legs. Each should remain visually distinct.

Large masses always dominate. Tiny forms are only accents.

### Faces

Faces should remain minimal. Eyes require only enough information to indicate direction. Nose is mostly suggested through shadow. Mouth is minimal.

Emotion comes primarily from pose. Never from facial rendering.

### Clothing

Clothing supports silhouette. It should not compete with it.

Large folds. Simple layers. Minimal ornamentation. No embroidery. No tiny decorations. No unnecessary accessories.

### Materials

Armor should feel heavy. Not polished. Metal is matte. Leather is worn. Cloth is soft.

Everything should share the same painterly simplification. Avoid rendering different materials using different techniques.

### Palette

Characters use restrained colors: deep reds, dirty whites, charcoal, cold gray, muted browns, desaturated greens.

Avoid vibrant colors. The environment remains dominant. Characters gain visibility through value rather than saturation.

### Lighting

Lighting follows the same philosophy as the world. Soft. Broad. Diffuse. Never cinematic. Never dramatic.

Characters should naturally belong to the environment. They should never appear separately lit.

### Animation

Movement communicates weight. Not speed. Not exaggeration.

Every action should feel deliberate. Characters occupy physical space. Every step should feel grounded.

Avoid cartoon timing. Avoid unnecessary anticipation. Avoid excessive squash and stretch.

### Pixel Rendering

Large pixel clusters. Minimal noise. Soft transitions. Broad values. Visible pixels. Subtle dithering.

Avoid tiny highlights. Avoid high-frequency pixel detail.

Characters should appear handcrafted rather than algorithmically rendered.

### Readability

Every character must remain recognizable at very small sizes.

The player should identify: class, weapon, direction, state – before noticing any decorative detail.

Silhouette is always the highest priority.

### Relationship With The World

Characters are not painted on top of the environment. They belong to it.

They share: the same lighting, the same palette, the same rendering philosophy, the same pixel density, the same artistic language.

The player should believe both were painted by the same hand.

### Final Principle

A successful character is remembered because of its silhouette, posture and presence. Never because of tiny details or technical rendering quality.

Strong shapes create memorable characters. Details only support them.
