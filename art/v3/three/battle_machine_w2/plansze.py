from sklad import *
f16, f24_, f32 = (font("BTSilkscreenPL", n) for n in (16, 24, 32)); body = font("SpecialElite-Regular", 24); Z = ("0",) * 3
t = lambda n: tuple(int(q) for q in T(n))
old = Image.fromarray(OLD.astype(np.uint8))
def txt(im, xy, s, f, c="bone", a="lt", w_=None, lh=28):
    d = ImageDraw.Draw(im); d.fontmode = "L" if f.getname()[0].startswith("Special") else "1"
    lines = [s]
    if w_:
        lines, cur = [], ""
        for q in s.split():
            if d.textlength((cur + " " + q).strip(), font=f) > w_: lines.append(cur); cur = q
            else: cur = (cur + " " + q).strip()
        lines.append(cur)
    for i, l in enumerate(lines): d.text((xy[0], xy[1] + i * lh), l, font=f, fill=t(c), anchor=a)
    return len(lines)
idle = panel(IDLE, purged=5); trio = panel(TRIO, win=1, active=("bolt",), purged=8, plaque="PIORUNY")
unlit = panel(IDLE, nums=Z, runes=False, light=0.0)
idle.resize((W * 2, H * 2), 0).save(OUT / "w2_panel_x2.png")
trio.resize((W * 2, H * 2), 0).save(OUT / "w2_trojka_zaklecie.png")
k = Image.fromarray(SHOT.astype(np.uint8)); k.paste(idle, (1401, 0)); k.save(OUT / "w2_caly_kadr.png")
s = Image.new("RGB", (W * 2 + 24, H + 48), t("void")); txt(s, (W // 2, 12), "DZISIAJ", f24_, a="mt"); txt(s, (W + 24 + W // 2, 12), "BITEWNY – OŁTARZ EGZORCYSTY", f24_, a="mt")
s.paste(old, (0, 48)); s.paste(idle, (W + 24, 48)); s.save(OUT / "w2_obok_dzisiejszego.png")
# symbole
INFO = [("bolt", "PIORUNY", "Trzy pioruny biją w trzy najsilniejsze demony na mapie."),
        ("rain", "DESZCZ KRWI", "Przez 6 s pada krew: rani wszystkie demony, a każdy zabity w deszczu daje podwójną Krew."),
        ("time", "NADGODZINA", "Zegar dostaje +20 s i staje na 3 s."),
        ("bell", "DZWON EGZORCYSTY", "Uderzenie ogłusza wszystkie demony na 3 s; bossa spowalnia o połowę."),
        ("evict", "NAKAZ EKSMISJI", "Najsilniejszy demon wraca pod wejście, a boss traci 10% życia."),
        ("censer", "KADZIDŁO", "Przez 8 s dym łaski osłania Maszyny: biją 2× szybciej.")]
cw, ch = 28 * 18 + 96, 28 * 18 + 230
s = Image.new("RGB", (cw * 3, ch * 2), t("void"))
for i, (k, nm, ds) in enumerate(INFO):
    x, y = i % 3 * cw, i // 3 * ch
    d = ImageDraw.Draw(s); d.rectangle((x + 24, y + 24, x + cw - 24, y + 24 + 28 * 18 + 24), fill=t("panel"), outline=t("ink"), width=4)
    im = Image.fromarray(SYM[k]).resize((504, 504), 0); s.paste(im, (x + 48, y + 36), im)
    sm = Image.fromarray(SYM[k]).resize((84, 84), 0); s.paste(sm, (x + cw - 116, y + 34 + 28 * 18 + 24), sm)
    txt(s, (x + 24, y + 572), nm, f32); txt(s, (x + 24, y + 616), ds, font("SpecialElite-Regular", 27), "bone-shade", w_=cw - 170, lh=32)
s.save(OUT / "w2_symbole_x6.png")
# PRZEMIANA: bębny odwracają się, krąg światła odsłania ołtarz, mensa wjeżdża od dołu, świece i runy na końcu
OS = [["soul", "hourglass", "key"], ["crown", "hourglass", "crown"], ["blood", "soul", "soul"]]
osym = [[np.array(Image.open(ROOT / f"assets/ui/reels/sym_{c}.png").convert("RGBA"))[1::3, 1::3] for c in r] for r in OS]
Y_, X_ = np.mgrid[0:H, 0:W]; RR = np.hypot(X_ // 3 * 3 - 259, Y_ // 3 * 3 - 405)
def reels(im, syms, sq, col):  # kolumny odwracają się kolejno od lewej; sq – spłaszczenie kolumn
    d = ImageDraw.Draw(im)
    for c in range(3):
        if sq[c] is None: continue
        for r in range(3):
            d.rectangle((SLOTX[c], SLOTY[r], SLOTX[c] + 86, SLOTY[r] + 98), fill=t("void-deep"))
            q = tile((syms if col[c] else osym)[r][c], squash=sq[c]); im.paste(q, (SLOTX[c], SLOTY[r]), q)
def morph(new, rad, dy, sq, col, hide=False):
    o = np.array(old).astype(float); n = np.array(new).astype(float)
    m = (RR < rad) & (Y_ < 812); o[m] = n[m]
    e = np.clip(1 - abs(RR - rad) / 30, 0, 1) * (Y_ < 812) * (rad > 0) * (rad < 760)
    a = np.clip(np.round(e * 4 + up(np.tile(B4, (150, 80)))[:H, :W]), 0, 4) / 4
    o = o * (1 - a[..., None] * .8) + (T("grace") if rad < 760 else 0) * a[..., None] * .8
    core = (abs(RR - rad) < 4) & (Y_ < 812) & (rad > 0) & (rad < 760); o[core] = T("bone")
    if dy is not None:  # ołtarz wysuwa się z posadzki, zakładki zapadają się przed nim
        o[812 + dy:] = n[812:H - dy] if dy else n[812:]
        if dy: o[806 + dy:812 + dy] = T("ink")
    im = Image.fromarray(o.round().astype(np.uint8)); reels(im, IDLE, sq, col); return im
runes3 = panel(IDLE, runes=.45, light=.55, purged=0, nums=Z)
K = [("0,00 s", "Róg demonów: wajcha szarpie sama, bębny ruszają", morph(unlit, 0, None, (None,) * 3, (0, 0, 0))),
     ("0,15 s", "Tabliczki obracają się kolumnami (jak przy kręceniu), z okna rusza krąg światła", morph(unlit, 170, 200, (.18, .55, .85), (1, 0, 0))),
     ("0,35 s", "Krąg światła odsłania ołtarz w miejscu chorągwi; spod posadzki wjeżdża arkada zaklęć i zakrywa zakładki", morph(unlit, 300, 110, (.8, .3, .4), (1, 1, 0))),
     ("0,55 s", "Tabliczki stoją już bitewną stroną; mensa dosuwa się z hukiem (pył)", morph(unlit, 520, 24, (None, None, .8), (1, 1, 1))),
     ("0,70 s", "Zapalają się świece, a runy fali czerwienieją po kolei, zgodnie z zegarem", runes3),
     ("0,90 s", "Gotowe – można kręcić. Od 0,55 s wajcha już działa, więc gracz nie czeka", panel(IDLE, purged=0, nums=Z))]
g = 24; s = Image.new("RGB", ((W + g) * 6 + g, H + 250), t("void"))
for i, (tm, ds, im) in enumerate(K):
    x = g + i * (W + g); txt(s, (x, 20), f"{i + 1} · {tm}", f32); s.paste(im, (x, 66)); txt(s, (x, H + 78), ds, body, "bone-shade", w_=W, lh=28)
txt(s, (g, H + 196), "POWRÓT 0,60 S: ŚWIECE GASNĄ (DYM) 0,10 · ARKADA OPADA, ZAKŁADKI WRACAJĄ 0,30 · KRĄG ŚWIATŁA ZAMYKA SIĘ DO OKNA, TABLICZKI ODWRACAJĄ SIĘ 0,60 · OGRANICZ RUCH: PRZENIKANIE 0,15 S BEZ OBROTÓW", f24_, "flesh")
s.save(OUT / "w2_przemiana_klatki.png")
