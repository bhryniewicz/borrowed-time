# Ekran: Wybór Paktu (`scenes/screens/pact_choice/pact_choice.tscn`, `scripts/ui/pact_choice_screen.gd`)
Źródło: 03_ekrany §19, makieta systemu `views/ScreenPactChoice.html` (zrzuty `ScreenPactChoice.png`, `ScreenPactChoice_nopact.png`); DECYZJE D13, D13b, D13c, L5; `mechaniki/16_wybor_paktu.md`; API.md §2.6 (`next_life`, `pact_choose`), §3.z (`pact_chosen`).
Kiedy: na początku gry na Kręgu ≥ V przy ≥ 2 wyrytych Paktach i braku wyboru na tym Kręgu – decyduje logika (`next_life` → `screen_opened {id: pact_choice}`), ekran tylko pokazuje. Poza życiem – piasek nie istnieje, bez `PausedBadge`.
Stan: **w grze M11 (08.11.2026)** – prawdziwy stan (probe `pact`, `pact_flesh`, `pact_none`, `pact_two`). Zaślepka wyboru za gracza w `main.gd` zdjęta.

## Układ (px ekranu 1920×1080 – jak makieta)
| Strefa | Położenie | Treść |
| --- | --- | --- |
| Tło | cały ekran | jedna tekstura 640×360 ×3 generowana z `Pal` przy otwarciu: `void`, ziarno `void-2`, tarcza zegara 60 kresek `wall-seam` (co 5. dłuższa i grubsza, promień ≈ 690–740 px, środek 960×560), winieta ditherem `ink` przy krawędziach (3 gęstości) – bez alfy |
| Rama | krawędzie | 4 px `ink` + 2 px `panel` |
| Górny pasek | y 24, x 40 / prawa 40 | `CIRCLE V` (znak Kręgu `icon_circle` ×1, `PanelChipScab`), `LIFE n` (neutralny `PanelChipPanel`); po prawej `PACTS CARVED k / 3` (neutralny), `SCARS n` (scab) |
| Tytuł | y 104 | `CHOOSE YOUR PACT` 64 `alarm` z cieniem `scab` 4; podtytuł y 186 Body `bone-shade` |
| Karty | rząd od y 252, odstęp 40, wyśrodkowany (1–3 karty) | `PactCard` 480×600 (`scenes/ui/components/pact_card.tscn`) – tylko wyryte, kolejność `start_flow.carved_pacts` |
| Przyciski | y 884, wyśrodkowane, odstęp 28 | `NO PACT · NO PRICE` (`ButtonSecondary`; wybrany – `ButtonPrimary`) i `SEAL THE PACT` (`ButtonPrimary` ze znakiem `icon_pact_seal_mark` ×3) – nieaktywny do wyboru; przy NO PACT: `CONTINUE WITHOUT A PACT` (`ButtonSecondary`) |
| Demon | lewy dół (40, dół 24) | `demon_portrait` ×3 w `PanelAvatar` + `PanelSpeech` (`THE DEMON` `blood`, kwestia `LabelSpeech`) – najpierw `pact_choice_first` (samouczek, raz na grę), po najechaniu / wyborze `PACT_SAY_<ID>` / `PACT_SAY_NONE` |
| Klawisze | prawy dół | `Q E CHOOSE · ENTER SEAL · N NO PACT` (`PanelKeycap`) |

## PactCard
Pieczęć `pact_seal_<id>` 24×24 ×3 (ośmiokąt z kolcami `scab`, sześciokąt `blood`, znak: klepsydra / maska / kaptur z aureolą `grace`), nazwa Plaque 32 `bone`, `PACT · THREE PATHS MEET` (16 flesh), 3 plakietki gałęzi `PanelBranchTag` z kwadracikiem `Pal.BRANCH` (gałęzie perków wymaganych przez Pakt – `scar_tree.nodes[].requires`), `WHAT IT GIVES` + efekt (Body `bone`), cena `PanelPactPrice` (ink 4, scab 4) z `THE PRICE · ALWAYS` `alarm` + tekst `bone-shade`, stopka (linia `panel` 3) `CLICK TO CHOOSE` `flesh-dark` / `CHOSEN · SEAL IT BELOW` `alarm`. Stany: `PanelPactCard` (panel 3) / najechana `PanelPactCardHover` (blood 3) / wybrana `PanelPactCardSel` (alarm 3 + scab 3) + kropkowana obwódka `alarm` 3 px 14 px na zewnątrz, uniesienie 12 px (bez uniesienia przy `reduce_motion`). Liczby w tekstach – `desc_args` z danych (UI nic nie liczy).

Efekt i cena: klucz `<PERK>_PRICE` (jak w `PerkTooltip`), gdy istnieje; dziś opis Paktu jest jednym zdaniem „…; price: …” – ekran dzieli go na `; ` (TODO Q-206: osobne klucze `PERK_PACT_*_GIVES` / `_PRICE` u Projektanta).

## Akcje i klawisze
Klik w kartę / ← → (Q E) w kółko po kartach i NO PACT / N = NO PACT (przełącznik) → zaznaczenie (UI); Enter lub przycisk → `pact_choose {pact: id | ""}` (enabled z `available_actions`). Esc – nic (menu M12). Po wyborze logika zamyka ekran (`screen_closed`) i otwiera wybór postaci albo startuje życie.

## Nieaktualne w makiecie / różnice
Makieta startuje z zaznaczonym Paktem – gra bez zaznaczenia (`SEAL THE PACT` nieaktywny do wyboru, AC M11). `GAME 7 · LIFE 1` → `LIFE n` (numer gry nie istnieje w danych). Plakietki gałęzi i cena z danych, nie z makiety. Animacja pieczęci lakowej przy `SEAL` – do zrobienia (Animator, opcjonalnie).

## Stany
nic nie wybrane / wybrany Pakt / NO PACT / 2 karty (wyśrodkowane) / ogranicz ruch (karta się nie unosi) / krew ograniczona – bez zmian (ekran nie ma krwi; ramki `scab`).
