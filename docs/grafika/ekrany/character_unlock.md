# Ekran: Plansza odblokowania postaci (`scenes/screens/character_unlock/character_unlock.tscn`, `scripts/ui/character_unlock_screen.gd`)
Źródło: 03_ekrany §11, makieta systemu `views/ScreenCharacterUnlock.html` (komponenty `UnlockBanner`, `UnlockGoal`, `CharacterMod`, `CharacterPortrait`), zrzut `assets/Ekrany_zrzuty/plansza_odblokowania_hd_1920_1080.png`; DECYZJE H3; `mechaniki/12_postacie.md` §3; API.md §2.6 (`continue_unlock`, `play_as`), §3.z (`character_unlocked`).
Kiedy: po rozliczeniu życia, **przed** podsumowaniem (`GameAPI.between_screen == character_unlock`, kolejka `start_flow.unlocks_pending`; dwie postacie naraz = dwie plansze po kolei). Bez demona, bez piasku.
Stan: **w grze M11 (08.11.2026)** – prawdziwy stan (probe `tests/scenes/m11_screens_probe` – `unlock`, `unlock_two`).

> **v6 (15.11.2026, polecenie autora) – układ niżej jest nieaktualny.** Plansza wygląda jak wybór postaci v6 (`character_select.md`; `CharacterUnlockScreen extends CharacterSelectScreen`): tło `bg_char_<id>` + winieta `char_select_dim`, tytuł `+ NEW CHARACTER UNLOCKED +` 48 (plusy `blood`) na (56, 48), postać 448×700 na (421, 196) z cieniem, bez chevronów, pasek głów `head_char_*` (nowa w ramce `alarm`, bez klików), prawy panel 630: imię 56, opis (`CHAR_<ID>_DESC` / motto), `■ CONDITION MET` + kafle spełnionych celów (tryb `all` – wszystkie), BOON / BANE; przy dole `PLAY AS <NAME>` (`blood`, tekst 32→20, by zmieścił się w 530) nad `CONTINUE` (`panel`), oba 530×84. Bez żetonów LIFE/Blizn, okna, podestu, snopu, rzędu miniatur z licznikiem, `STARTS WITH`. Wjazd: klatki `char_<id>_unlock_enter` (od 15.11 przenikanie `char_<id>_locked` → `char_<id>` v6, 7 klatek; `_reduced` dla Skazańca, Rzeźnika, Pokutnika) podmieniane na postaci; `reduce_motion` – od razu w kolorze.

## Układ (px ekranu 1920×1080)
| Strefa | Położenie | Treść |
| --- | --- | --- |
| Tło | cały ekran | `bg_char_<id>` ×3 odbite w poziomie (`flip_h`), dither `void` ×3 |
| Snop światła | (192, 0) 600×1080 | `unlock_light_cone` 200×360 ×3 – `bone-shade` z ditheru (algorytm `Rays` makiety, bez alfy) |
| Postać | x 236, stopy na podeście, dół 24 px | `char_<id>` ×4 = 512×800 (krew ograniczona: `_reduced`), podest `PanelPlinth` 400×22 |
| Żetony | (40, 36) | `LIFE n · ENDED` (klepsydra), `+n` Blizn (`summary.scars_gained`) – `PanelChipScab` |
| Okno | (860, 120) szer. 980, wys. z treści, `PanelCharWin` | `UnlockBanner` (`PanelBanner` bone, ink 4, cień 8; `+ NEW CHARACTER UNLOCKED +`, krzyżyki `blood`, Plaque 32) nachodzi 30 px na górną krawędź; nazwa 96 `bone` z cieniem `scab` 6 (PL / długie – 64); motto (Body); karta `PanelCharMod`: `GOALS MET` + odhaczone `UnlockGoalRow` (kwadrat `bone`), linia `panel` 3, `STARTS WITH` + Maszyna startowa (`art_id` ×1) + nazwa 24, `STYLE` + tag z kropką rodziny; dwie `BoonCard` obok siebie (odstęp 18); `NOW AVAILABLE IN CHARACTER SELECT` (Title 24); przyciski 72 px `PLAY AS <NAME>` (`ButtonPrimary`) i `CONTINUE` (`ButtonSecondary`) |

Nieaktualne w makiecie: `CONDITION MET` → `GOALS MET` (AC M11), `TRAPDOOR` jako Maszyna startowa (H2 → seria B: Klatka z Piaskiem / Szklana Ścieżka / Skrzynia Kluczy), tytuły plusa/minusa 24 px (gra: jedno zdanie z danych).

## Akcje
`PLAY AS <NAME>` → `play_as {character}`; `CONTINUE` / Enter / Esc → `continue_unlock`. Router zamyka planszę na `screen_closed {id: character_unlock}` i otwiera następną albo podsumowanie.

## Ruch – hook Animatora
`play_enter()`: gdy w manifeście jest wpis `char_<id>_unlock_enter` z `spriteframes` (7 kl., sylwetka → kolor, kadr 128×200), `UiAnim` gra go na węźle `Portrait` (×4); bez taśmy albo przy `Settings.reduce_motion` – postać od razu w kolorze. Węzeł `Portrait` (`TextureRect`) i `UiAnim` są gotowe – Animator dodaje tylko taśmę i wpis.

## Stany
domyślny / dwie plansze (kolejka) / krew ograniczona (`_reduced` tła Rzeźni i postaci) / ogranicz ruch (bez wjazdu).
