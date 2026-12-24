# Sztandar nazwy ekranu – malowana tkanina (24.12.2026)

three.js = aparat poza grą. `scene.js` buduje bordowy płat ze skośnymi fałdami, strzępami i nitkami (1566×171 px ekranu,
render ×2, duże miękkie światło z lewej-góry); `pack.py` maluje go pędzlami z `../transitions/paint.py`, sprowadza do
barw sztandarów ramy panelu i zapisuje `assets/ui/banner/`.

```
THREE_DIR=<pakiet three> node render.mjs --out=/tmp/banner && python3 pack.py /tmp/banner && godot --headless --import
```

W grze rysuje go `scripts/ui/banner_cloth.gd` (wszystkie sztandary: `ScreenBanner`, `ScreenBannerBig`,
`ScreenBannerCenter`). `banner-cloth-left.png` – osobny lewy koniec sztandaru wyśrodkowanego.
