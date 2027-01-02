"""Wspólne narzędzia ożywiania ilustracji (LivingArt, scripts/ui/living_art.gd). Opis krok po kroku: README.md obok.
Ilustracji NIE zmienia – tylko czyta; zapisuje nowe pliki obok niej i dopisuje ich wpisy w data/assets.json.

W generatorze ilustracji (gen_<nazwa>.py):  from kit import *;  P = Picture("<id>"); P.cut(...); ...; P.save()
Z linii poleceń (z katalogu gry):
  python3 art/v3/living_art/kit.py siatka <id> <plik.png> [x y szer wys]   – powiększony wycinek z siatką współrzędnych
  python3 art/v3/living_art/kit.py arkusz <katalog>                        – zrzuty z katalogu na jednym arkuszu.png
  python3 art/v3/living_art/kit.py wspolne                                 – wspólne kłęby i drobiny (już zrobione)
"""
import fcntl
import glob
import json
import os
import sys

import cv2
import numpy as np

OUT_SCALE = 0.5  # mapy mają pół rozmiaru ilustracji
MANIFEST = "data/assets.json"
COMMON = "assets/sprites/v3/living_art/"
NOTES = {
    "depth": "R głębia (jasne = bliżej), G rytm (0 oddech, 0.5 kołysanie, 1 płomień), B świecące pole",
    "move": "RG kierunek i siła ruchu (128 = stoi), B faza",
    "light": "R mgła płynąca w górę, G mgła płynąca w bok, B poświata tła",
    "smoke": "gdzie widać dym: R pełno, G razy `out` źródła",
    "rig": "R nr części (·40), G luz w stawie 0, B luz w dalszych",
    "plate": "ilustracja z domalowanym tłem pod wycinkami",
    "puffs": "4 malowane kłęby dymu",
}


# --- drobne ---
def blur(m, s):
    return cv2.GaussianBlur(np.float32(m), (0, 0), s) if s > 0 else m


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def near(mask, px):
    """1 w masce, gładko do 0 w odległości px."""
    return 1 - smooth(0, px, cv2.distanceTransform(np.uint8(mask < 0.5) * 255, cv2.DIST_L2, 5))


def inner(mask, px):
    """0 na brzegu maski, gładko do 1 w głębi px od brzegu."""
    return smooth(0, px, cv2.distanceTransform(np.uint8(mask > 0.5), cv2.DIST_L2, 5))


def grown(mask, px):
    """Maska powiększona (px > 0) albo zmniejszona (px < 0) o tyle pikseli."""
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * abs(px) + 1,) * 2)
    m = np.uint8(mask > 0.5)
    return np.float32(cv2.dilate(m, k) if px > 0 else cv2.erode(m, k))


def fill_in(img, hole):
    """Wypełnia dziurę barwą z otoczenia: coraz szersze rozmycie samych znanych pikseli."""
    h, w = img.shape[:2]
    known = np.float32(hole < 0.5)
    out, have = img * known[..., None], known.copy()
    for s in (2, 4, 8, 16, 32, 64, 128, 256):
        both, f = np.dstack([img * known[..., None], known]), max(s // 4, 1)
        both = blur(cv2.resize(both, (w // f, h // f), interpolation=cv2.INTER_AREA), s / f)
        both = cv2.resize(both, (w, h), interpolation=cv2.INTER_LINEAR)
        avg = both[..., :3] / np.maximum(both[..., 3], 1e-5)[..., None]
        take = np.clip(both[..., 3] * 6, 0, 1) * (1 - have)
        out += avg * take[..., None]
        have += take
    return out / np.maximum(have, 1e-5)[..., None]


def columns(img, hole):
    """Pionowe pasy (krawędź szkła, filar, okno) ciągną się przez dziurę: przejście między brzegiem nad i pod nią."""
    out = img.copy()
    h = img.shape[0]
    soft = cv2.GaussianBlur(img, (0, 0), sigmaX=1.0, sigmaY=5)
    for x in np.flatnonzero(hole.max(0) > 0.5):
        ys = np.flatnonzero(hole[:, x] > 0.5)
        for run in np.split(ys, np.flatnonzero(np.diff(ys) > 1) + 1):
            a, b = max(run[0] - 6, 0), min(run[-1] + 6, h - 1)
            if run[0] < 7:
                a = b
            if run[-1] > h - 8:
                b = a
            t = smooth(0, 1, (run - a) / max(b - a, 1))[:, None]
            out[run, x] = soft[a, x] * (1 - t) + soft[b, x] * t
    return out


def rows(img, hole):
    """To samo w poziomie (blat, półka, belka)."""
    return columns(img.transpose(1, 0, 2), hole.T).transpose(1, 0, 2)


def _write(path, img, *args):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    ext = os.path.splitext(path)[1]
    ok, data = cv2.imencode(ext, img, *args)
    assert ok, path
    with open(path + ".tmp", "wb") as f:
        f.write(data.tobytes())
    os.replace(path + ".tmp", path)


def register(entries):
    """Dopisuje albo podmienia TYLKO podane wpisy data/assets.json (pod blokadą, reszta pliku bez zmian)."""
    os.makedirs(".godot", exist_ok=True)
    with open(".godot/living_art_assets.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        text = open(MANIFEST, encoding="utf-8").read()
        before = text
        for after, e in entries:
            block = "\n".join("    " + line for line in json.dumps(e, indent=2, ensure_ascii=False).split("\n"))
            at = text.find('      "id": "%s"' % e["id"])
            if at >= 0:
                a = text.rfind("\n    {", 0, at) + 1
                b = text.index("\n    }", at) + 6
                text = text[:a] + block + text[b:]
            else:
                at = text.index('      "id": "%s"' % after)
                b = text.index("\n    }", at) + 6
                text = text[:b] + ",\n" + block + text[b:]
        json.loads(text)
        if text != before:
            with open(MANIFEST + ".tmp", "w", encoding="utf-8") as f:
                f.write(text)
            os.replace(MANIFEST + ".tmp", MANIFEST)


def make_puffs(seed=7, size=256):
    """Cztery malowane kłęby (2 × 2), jasne od góry, z poszarpanym brzegiem. Barwę daje gra."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size * 2 - 1
    out = []
    for _ in range(4):
        lump, top = np.zeros((size, size), np.float32), np.zeros((size, size), np.float32)
        for _ in range(26):
            t, r0 = rng.uniform(0, 2 * np.pi), 0.55 * np.sqrt(rng.uniform())
            cx, cy, r = np.cos(t) * r0, np.sin(t) * r0 * 0.8, rng.uniform(0.18, 0.36)
            h = np.sqrt(np.clip(1 - ((xx - cx) ** 2 + (yy - cy) ** 2) / r ** 2, 0, 1)) * r
            lit = np.clip(0.55 - (yy - cy) / r * 0.45 - (xx - cx) / r * 0.15, 0, 1)
            top = np.where(h > lump, lit, top)
            lump = np.maximum(lump, h)
        noise = sum(blur(rng.normal(size=(size, size)).astype(np.float32), s) * s for s in (4, 9, 18))
        noise /= noise.std()
        al = smooth(0.02, 0.72, blur(lump, 16) * 1.9 + noise * 0.1) * (1 - smooth(0.38, 0.94, np.hypot(xx, yy)))
        shade = cv2.medianBlur(np.uint8(np.clip(blur(top, 10) + noise * 0.07, 0, 1) * 255), 9)
        al = cv2.medianBlur(np.uint8(al * 255), 7)
        out.append(np.dstack([cv2.GaussianBlur(shade, (0, 0), 1.5)] * 3 + [cv2.GaussianBlur(al, (0, 0), 1.5)]))
    return np.vstack([np.hstack(out[:2]), np.hstack(out[2:])])


class Picture:
    """Jedna ilustracja: kolejne `cut` zdejmują warstwy OD NAJBLIŻSZEJ widza, mapy buduje się metodami, `save` zapisuje."""

    def __init__(self, art_id, seed=7):
        self.id, self.name = art_id, art_id[:-3] if art_id.endswith("_bg") else art_id
        entry = next(e for e in json.load(open(MANIFEST, encoding="utf-8"))["assets"] if e["id"] == art_id)
        self.file, self.category = entry["file"], entry.get("category", "Lada")
        self.base = os.path.join(os.path.dirname(self.file), self.name)
        self.art = np.float32(cv2.imread(self.file, cv2.IMREAD_COLOR))
        self.H, self.W = self.art.shape[:2]
        self.Y, self.X = np.mgrid[0:self.H, 0:self.W].astype(np.float32)
        self.plate = self.art.copy()  # to, co zostaje pod zdjętymi warstwami
        self.layers = []  # (plik, rgb, krycie) od najbliższej
        self.rng = np.random.default_rng(seed)
        path = "data/living_art/%s.json" % art_id
        self.cfg = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
        self.name = self.cfg.get("maps", self.name)  # bossowie: boss_live_<boss>, bo boss_splash_<boss>_depth jest zajęte
        self.base = os.path.join(os.path.dirname(self.file), self.name)
        zero = np.zeros((self.H, self.W), np.float32)
        self.m = {k: zero.copy() for k in ("depth", "rhythm", "glow", "x", "y", "phase", "up", "side", "shine")}
        self.m["depth"] += 0.4
        self.used, self.rig, self.own_puffs, self.room = set(), None, None, None

    # --- maski ---
    def poly(self, *shapes):
        """Maska 0–1 z jednego albo kilku wielokątów [(x, y), …] w px ilustracji."""
        m = np.zeros((self.H, self.W), np.uint8)
        for pts in shapes:
            cv2.fillPoly(m, [np.int32(pts)], 255, cv2.LINE_AA)
        return np.float32(m) / 255

    def line(self, pts, width):
        """Maska grubej łamanej (kabel, łańcuch, wskazówka)."""
        return np.float32(self.line_dist(pts) < width / 2)

    def line_dist(self, pts):
        m = np.full((self.H, self.W), 255, np.uint8)
        cv2.polylines(m, [np.int32(pts)], False, 0, 1)
        return cv2.distanceTransform(m, cv2.DIST_L2, 5)

    def disc(self, x, y, r, r_in=0):
        d = np.hypot(self.X - x, self.Y - y)
        return np.clip(r - d + 0.5, 0, 1) * np.clip(d - r_in + 0.5, 0, 1)

    def dark(self, area, level):
        """Część `area` ciemniejsza niż `level` (0–255, jasność lekko rozmyta): obrys sylwetki na jasnej mgle bez
        klikania punkt po punkcie. Zostaje największy kawałek, małe dziury zalane."""
        L = blur(cv2.cvtColor(np.uint8(self.art), cv2.COLOR_BGR2GRAY), 1.2)
        m = np.uint8((L < level) & (area > 0.5))
        m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
        n, lab, stats, _ = cv2.connectedComponentsWithStats(m, connectivity=8)
        return np.float32(lab == 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])) if n > 1 else np.float32(m)

    def along(self, a, b):
        """0 w punkcie a, 1 w punkcie b (bez przycinania) – rzut na odcinek."""
        d = np.float32(b) - np.float32(a)
        return ((self.X - a[0]) * d[0] + (self.Y - a[1]) * d[1]) / float(d @ d)

    def strokes(self, amp):
        """Plamy pędzla jak w namalowanej mgle."""
        n = sum(blur(self.rng.normal(size=(self.H, self.W)).astype(np.float32), s) * s * a
                for s, a in ((3, 0.5), (7, 0.8), (16, 1.0)))
        return cv2.medianBlur(np.float32(n / n.std()), 5)[..., None] * amp

    # --- wycinki ---
    def _hinge(self, name):
        for l in self.cfg.get("layers", []):
            if l["name"] == name or l.get("file") == name:
                return l.get("hinge")
        return None

    def cut(self, name, shape, avoid=None, behind=None, guide=None, grow=6, soft=2.5, strokes=0.022, edge=3,
            hinge="json", kind="solid", feather=1.0):
        """Zdejmuje wycinek `name` (plik <nazwa>_<name>.png) i domalowuje to, co pod nim. Kolejność: od najbliższego.
        shape  – wielokąt [(x, y), …] albo maska; obrys z zapasem 2–4 px, dokładny brzeg liczy się z jasności
        avoid  – maska: stąd NIE brać barwy tła (np. reszta postaci, gdy pod ręką ma być mgła)
        behind – maska czegoś, co jest pod wycinkiem i ma się pod nim ciągnąć (np. tors pod dłonią, dłoń pod monetą): dziura wewnątrz
                 tej maski wypełnia się jej barwą, reszta barwą spoza niej
        guide  – "columns" (pionowe pasy ciągną się przez dziurę), "rows" (poziome) albo None
        grow   – o ile px dziura jest większa od wycinka; soft – rozmycie domalowanego; strokes – ślad pędzla
        edge   – połowa pasa, w którym szukany jest brzeg (0 = brzeg dokładnie z obrysu, np. ciemne na ciemnym)
        hinge  – [x0, y0, x1, y1] z wpisu w JSON: przy x0,y0 wycinek rozpływa się w obrazie, więc nie ma szwu
        kind   – "solid": zwykły wycinek; "glow": światło (moneta z poświatą, płomień, żar) – zdejmuje tylko to, co
                 jaśniejsze od domalowanego tła, więc poświata jedzie bez ciemnej obwódki; "haze": cień (wskazówka
                 zegara, łańcuch, postać za mgłą) – tylko to, co ciemniejsze, więc miękki brzeg zostaje miękki.
                 Dla glow i haze maska z dużym zapasem; czego różnica nie tłumaczy, zostaje na płycie
        feather – miękkość brzegu z obrysu (px), gdy brzegu nie da się znaleźć z jasności albo edge = 0"""
        m = self.poly(shape) if isinstance(shape, list) else np.float32(shape)
        hole = grown(m, grow)
        skip = hole if avoid is None else np.maximum(hole, avoid)
        lay = {"columns": columns, "rows": rows}.get(guide, lambda img, _: img)
        if behind is None:
            back = lay(fill_in(self.plate, skip), hole)
        else:
            b = np.float32(behind)
            outside = lay(fill_in(self.plate, np.maximum(skip, b)), hole)
            within = lay(fill_in(self.plate, np.maximum(hole, 1 - b)), hole)
            k = blur(b, 2)[..., None]
            back = outside * (1 - k) + within * k
        back = cv2.GaussianBlur(back, (0, 0), soft)
        k = np.maximum(hole, blur(hole, 3))
        fade = np.ones_like(k)
        if hinge == "json":
            hinge = self._hinge(name)
        if hinge:
            t = self.along(hinge[:2], hinge[2:])
            fade, k = smooth(0.0, 0.4, t), k * smooth(0.35, 0.9, t)
        under = self.plate * (1 - k[..., None]) + back * (1 + self.strokes(strokes)) * k[..., None]
        if kind == "solid":
            rgb, a = self._matte(m, back, under, edge, feather)
        else:
            rgb, a, under = self._difference(m, under, kind == "glow", behind)
        a = a * fade
        self.layers.append((name, rgb, a))
        self.plate = np.clip(under, 0, 255)
        return a

    def _matte(self, m, back, under, edge, feather):
        """Krycie brzegu z jasności między tłem a wycinkiem; barwa taka, by w spoczynku wyszedł oryginał."""
        core = grown(m, -max(edge, 1))
        if core.max() < 0.5:
            core = np.float32(m > 0.9)
        ink = fill_in(self.plate, 1 - core)
        gap = back - ink
        if edge > 0:
            a = np.sum((back - self.plate) * gap, -1) / np.maximum(np.sum(gap * gap, -1), 1)
            a = smooth(0.15, 0.85, a) * grown(m, edge)
            weak = 1 - smooth(20, 40, np.linalg.norm(gap, axis=-1))  # ciemne na ciemnym: brzeg z obrysu
            a = np.maximum(a * (1 - weak) + blur(m, feather) * weak, blur(core, 1))
        else:
            a = blur(m, feather)
        col = (self.plate - under * (1 - a[..., None])) / np.maximum(a, 0.02)[..., None]
        trust = smooth(0.55, 0.95, a)[..., None]
        return np.clip(col, 0, 255) * trust + ink * (1 - trust), a

    def _difference(self, m, under, glow, behind):
        """Najmniejsze krycie, które z tła robi obraz przez samo rozjaśnienie (glow) albo ściemnienie."""
        part = np.clip((self.plate - under) * (1 if glow else -1), 0, 255) * inner(grown(m, 4), 8)[..., None]
        if glow and behind is not None:  # dłoń nie wycina w poświacie swojego kształtu: blask ciągnie się przed nią
            hide = grown(behind, 3) * (part.max(-1) < 60)
            over = np.minimum(blur(fill_in(part, hide), 3), self.plate * 0.35) * inner(grown(m, 4), 24)[..., None]
            part = part + (over - part) * blur(hide, 1.5)[..., None]
        a = (part / np.maximum(255 - under if glow else under, 1)).max(-1)
        a = np.where(a < 0.012, 0, a)
        part = part * (a > 0)[..., None] * (1 if glow else -1)
        rgb = under + part / np.maximum(a, 0.012)[..., None]
        left = (self.plate - under - part) / np.maximum(1 - a, 0.05)[..., None]  # reszta różnicy zostaje na płycie
        return np.clip(rgb, 0, 255), a, under + left

    def pieces(self, name, chains, join=None, spread=18):
        """Jeden wycinek z kilkoma palcami/odnogami: mapa `rig` (pole `piece` = numer na liście). Ta sama lista łamanych
        co `chain` w JSON. join: {numer: numer} – odnogi o wspólnej nasadzie nie rozdzierają się w niej."""
        a = next(al for n, _, al in self.layers if n == name)
        own = np.argmin(np.stack([self.line_dist(c) for c in chains]), 0)
        solid = cv2.dilate(np.uint8(a > 0.5), np.ones((3, 3), np.uint8))
        one = own.copy()
        for i, j in (join or {}).items():
            one[own == i] = j
        loose = []
        for same in (one, own):
            seam = (cv2.erode(np.uint8(same), np.ones((3, 3), np.uint8)) != same) & (solid > 0)
            loose.append(smooth(0, spread, cv2.distanceTransform(np.uint8(~seam), cv2.DIST_L2, 5)))
        self.rig = np.dstack([own * 40.0, loose[0] * 255, loose[1] * 255])

    # --- mapy obrazu (to, co zostaje na płycie) ---
    def depth(self, top, bottom, zones, soft=5):
        """Głębia: od `top` u góry do `bottom` na dole kadru, potem kolejne (głębia, maska); 0.4 stoi, 1 = najbliżej."""
        d = top + (bottom - top) * smooth(self.H * 0.3, self.H, self.Y)
        for v, mask in zones:
            d = d * (1 - mask) + v * mask
        self.m["depth"] = blur(d, soft)
        self.used.add("depth")

    def _add_move(self, k, x, y, phase, rhythm):
        pick = k > 0.02
        self.m["x"], self.m["y"] = np.where(pick, x, self.m["x"]), np.where(pick, y, self.m["y"])
        self.m["phase"] = np.where(pick, phase % 1.0, self.m["phase"])
        self.m["rhythm"][near(np.float32(pick), 14) > 0] = rhythm
        self.used.update(("move", "depth"))

    def breathe(self, mask, x, still_y, wide=260, sides=0.35, soft=8, late=0.0, reach=40):
        """Oddech (`breath_px`): maska unosi się i rozszerza na boki od osi `x`; od y = still_y[0] do [1] zanika w dół.
        Obejmij maską także wycięte ramiona i głowę – wycinki oddychają z tej samej mapy."""
        k = blur(near(mask, reach), soft) * (1 - smooth(still_y[0], still_y[1], self.Y))
        self._add_move(k, k * np.clip((self.X - x) / wide, -1, 1) * sides, -k, np.full_like(k, late), 0.0)

    def sway(self, mask, pin, end, x=1.0, y=0.3, waves=0.2, soft=4, reach=10):
        """Kołysanie (`sway_px`): od punktu `pin` (stoi) do `end` (pełne wychylenie x, y); waves – fala wzdłuż."""
        t = self.along(pin, end)
        k = blur(near(mask, reach), soft) * smooth(0, 1, t)
        self._add_move(k, k * x, k * y, np.clip(t, 0, 1) * waves, 0.5)

    def flame(self, mask, base, tip, x=1.0, y=0.5, soft=3, reach=6):
        """Płomień, żar, drżące powietrze (`flame_px`): podstawa stoi, czubek lata."""
        t = self.along(base, tip)
        k = blur(near(mask, reach), soft) * smooth(0, 1, t)
        self._add_move(k, k * x, k * y, np.clip(t, 0, 1) * 0.7, 1.0)

    def mist(self, up=None, side=None, hold=(), low=9, high=22, far=42, dark=0.86):
        """Namalowana mgła płynie w maskach `up` (w górę) i `side` (w bok), ale nie przy konturach (same się znajdują)
        ani w maskach z listy `hold`. Niższe `low`/`high` = więcej konturów, `far` = jak daleko od konturu rusza.
        To, co ciemniejsze od otoczenia niż `dark` (filary, sylwetki), też stoi; 0 wyłącza. Filary, okna i kontury muszą zostać nieruchome."""
        L = cv2.cvtColor(np.uint8(self.plate), cv2.COLOR_BGR2GRAY)
        L = blur(L, 2.2)
        rel = (L + 6) / (blur(L, 60) + 6)
        L = np.uint8(np.clip(100 * (L + 6) / (blur(L, 40) + 6), 0, 255))  # kontrast względem otoczenia: ciemny obraz
        edge = cv2.Canny(L, low, high)
        n, lab, stats, _ = cv2.connectedComponentsWithStats(edge, connectivity=8)
        for i in range(1, n):  # krótkie kreski to pociągnięcia pędzla, nie kontur
            if stats[i, cv2.CC_STAT_AREA] < 60:
                edge[lab == i] = 0
        stop = np.uint8(np.maximum.reduce([np.float32(edge > 0), np.float32(rel < dark)] + [np.float32(h) for h in hold]) > 0.5) * 255
        free = blur(smooth(3, far, cv2.distanceTransform(255 - stop, cv2.DIST_L2, 5)), 4)
        for key, mask in (("up", up), ("side", side)):
            if mask is not None:
                self.m[key] = free * blur(mask, 12)
        self.used.add("light")

    def shine(self, mask, soft=10):
        """Gdzie tło lekko jaśnieje i gaśnie falami (`mist_back`, `shafts`)."""
        self.m["shine"] = blur(mask, soft)
        self.used.add("light")

    def glow(self, mask, soft=3):
        """Świecące pole: pulsuje (`glow`), łapie rozbłysk i krąg uderzenia, w nim lecą bąbelki (`bubbles`)."""
        self.m["glow"] = blur(mask, soft)
        self.used.add("depth")

    def smoke_room(self, *blocks, full=None):
        """Gdzie widać dym i drobiny: wszędzie poza (maska, ile zasłania 0–1). `full` – maska, w której widać go zawsze,
        nawet gdy źródło ma out = 0."""
        g = np.ones((self.H, self.W), np.float32)
        for mask, hide in blocks:
            g = np.minimum(g, 1 - hide * blur(mask, 6))
        self.room = np.dstack([np.zeros_like(g) if full is None else full * 1.0, g, g * 0])

    # --- zapis ---
    def save(self, preview=None, puffs=None):
        """Zapisuje płytę, wycinki i użyte mapy, wpisuje je do data/assets.json; `preview` – katalog na podglądy."""
        rest = self.plate.copy()
        for _, rgb, a in reversed(self.layers):
            rest = rest * (1 - a[..., None]) + rgb * a[..., None]
        gap = np.abs(rest - self.art).max(-1)
        print("zlozenie a oryginal: srednio %.2f, najwiecej %.0f w x,y = %s" % (
            gap.mean(), gap.max(), np.unravel_index(gap.argmax(), gap.shape)[::-1]))
        out, m = [], self.m
        if self.layers:
            self._put(out, "plate", np.uint8(self.plate + 0.5), ".webp", [cv2.IMWRITE_WEBP_QUALITY, 97])
        for name, rgb, a in self.layers:
            ys, xs = np.flatnonzero((a > 0.004).any(1)), np.flatnonzero((a > 0.004).any(0))
            x, y = max(int(xs[0]) - 6, 0), max(int(ys[0]) - 6, 0)
            x1, y1 = min(int(xs[-1]) + 7, self.W), min(int(ys[-1]) + 7, self.H)
            img = np.uint8(np.clip(np.dstack([rgb, a * 255]), 0, 255) + 0.5)[y:y1, x:x1]
            self._put(out, name, img, ".png", box=[x, y, x1 - x, y1 - y])
            print("wycinek %-10s art_box %s" % (name, [x, y, x1 - x, y1 - y]))
        maps = {"depth": (m["depth"], m["rhythm"], m["glow"]), "light": (m["up"], m["side"], m["shine"]),
                "move": (blur(m["x"], 2) * 127 / 255 + 128 / 255, blur(m["y"], 2) * 127 / 255 + 128 / 255,
                         blur(m["phase"], 3))}
        for tag in sorted(self.used):
            self._put(out, tag, self._half(np.dstack(maps[tag]) * 255), ".png")
        if self.room is not None:
            self._put(out, "smoke", self._half(self.room * 255), ".png")
        if self.rig is not None:
            self._put(out, "rig", self._half(self.rig), ".png")
        if puffs is not None:
            self._put(out, "puffs", puffs, ".png")
        register(out)
        if preview:
            self._preview(preview, rest, gap, maps)

    def _half(self, rgb):
        img = cv2.resize(np.float32(rgb[..., ::-1]), None, fx=OUT_SCALE, fy=OUT_SCALE, interpolation=cv2.INTER_AREA)
        return np.uint8(np.clip(img, 0, 255) + 0.5)

    def _put(self, out, tag, img, ext, args=None, box=None):
        path = "%s_%s%s" % (self.base, tag, ext)
        _write(path, img, *([args] if args else []))
        e = {"id": "%s_%s" % (self.name, tag), "file": path, "size": [img.shape[1], img.shape[0]], "scale": 1,
             "frames": 1, "category": self.category, "status": "placeholder",
             "source": "art/v3/living_art/gen_%s.py" % self.name,
             "note": "ożywienie ilustracji (LivingArt): " + NOTES.get(tag, "wycinek z przezroczystością"),
             "display_scale": 1.0, "filter": "linear"}
        if box:
            e["art_box"] = box
        out.append((self.id, e))

    def _preview(self, where, rest, gap, maps):
        os.makedirs(where, exist_ok=True)
        cells = [("oryginal", self.art), ("tlo domalowane pod wycinkami", self.plate), ("zlozone w spoczynku", rest),
                 ("roznica x8", np.dstack([gap * 8] * 3))]
        for name, rgb, a in self.layers:  # wycinek z bliska, w proporcjach kadru
            ys, xs = np.flatnonzero((a > 0.02).any(1)), np.flatnonzero((a > 0.02).any(0))
            h = min(max(ys[-1] - ys[0] + 40, int((xs[-1] - xs[0] + 40) * self.H / self.W)), self.H)
            w = min(int(h * self.W / self.H), self.W)
            y = int(np.clip((ys[0] + ys[-1] - h) // 2, 0, self.H - h))
            x = int(np.clip((xs[0] + xs[-1] - w) // 2, 0, self.W - w))
            img = lift(rgb) * a[..., None] + np.float32([150, 60, 150]) * (1 - a[..., None])
            cells.append(("wycinek " + name, cv2.resize(img[y:y + h, x:x + w], (self.W, self.H))))
        _write(where + "/warstwy.png", sheet([(c, lift(i) if n < 3 else i) for n, (c, i) in enumerate(cells)], 2, 836))
        cells = []
        captions = {"depth": "depth: R glebia  G rytm  B swiecace pole", "move": "move: RG kierunek  B faza",
                    "light": "light: R mgla w gore  G mgla w bok  B poswiata"}
        for tag in sorted(self.used):
            cells.append((captions[tag], np.dstack(maps[tag])[..., ::-1] * 200 + self.art * 0.5))
        if self.room is not None:
            cells.append(("smoke: R pelno  G razy out", self.room[..., ::-1] * 160 + self.art * 0.5))
        if cells:
            _write(where + "/mapy.png", sheet(cells, 2, 836))


def lift(img):
    """Rozjaśnia ciemną ilustrację – tylko do podglądu."""
    return 255 * (np.clip(img, 0, 255) / 255) ** 0.6


def sheet(cells, cols, width):
    out = []
    for cap, img in cells:
        img = np.uint8(np.clip(img, 0, 255))
        img = cv2.resize(img, (width, round(img.shape[0] * width / img.shape[1])), interpolation=cv2.INTER_AREA)
        cv2.putText(img, cap, (10, img.shape[0] - 12), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1, cv2.LINE_AA)
        out.append(img)
    while len(out) % cols:
        out.append(np.zeros_like(out[0]))
    return np.vstack([np.hstack(out[i:i + cols]) for i in range(0, len(out), cols)])


def make_bits():
    """Wspólny arkusz drobin 4 × 2: pyłek, iskra, kropla, krąg rozprysku, dwie kartki, płatek popiołu, miękka poświata."""
    n, big = 128, 512
    yy, xx = np.mgrid[0:big, 0:big].astype(np.float32) / big * 2 - 1
    rng = np.random.default_rng(3)
    one = np.ones_like(xx)

    def poly(pts):
        m = np.zeros((big, big), np.uint8)
        cv2.fillPoly(m, [np.int32((np.float32(pts) + 1) * big / 2)], 255, cv2.LINE_AA)
        return np.float32(m) / 255

    def paper(pts, fold, lines):
        a = poly(pts)
        shade = 0.95 - 0.28 * smooth(-0.05, 0.05, xx * fold[0] + yy * fold[1] - fold[2]) - 0.1 * yy
        for y in lines:
            shade = shade - 0.3 * np.exp(-((yy + 0.12 * xx - y) / 0.022) ** 2) * (np.abs(xx) < 0.42)
        return shade, a

    r = np.hypot(xx, yy)
    flake = np.hypot(xx * 1.2, yy) + 0.16 * blur(rng.normal(size=(big, big)), 40) * 120
    drop = np.hypot(xx / (0.34 * np.clip(0.55 + 0.75 * yy, 0.12, 1)), (yy - 0.1) / 0.72)
    cells = [
        (one, np.exp(-(r / 0.34) ** 2) * 0.9),
        (one, np.exp(-(yy / 0.16) ** 2 - (xx / 0.42) ** 2)),
        (0.75 + 0.5 * np.exp(-((xx + 0.1) ** 2 + (yy - 0.3) ** 2) / 0.01), 1 - smooth(0.85, 1.0, drop)),
        (one, np.exp(-((r - 0.72) / 0.09) ** 2)),
        paper([(-0.62, -0.72), (0.5, -0.8), (0.66, 0.66), (-0.48, 0.78)], (1, 0.5, 0.32), (-0.45, -0.25, -0.05, 0.15)),
        paper([(-0.55, -0.6), (0.3, -0.74), (0.68, -0.5), (0.52, 0.72), (-0.1, 0.62), (-0.7, 0.7)], (-1, 0.7, 0.3),
              (-0.35, -0.12, 0.3)),
        (0.8 + 0.2 * yy, 1 - smooth(0.5, 0.62, flake)),
        (one, np.clip(1 - r, 0, 1) ** 2),
    ]
    out = []
    for shade, a in cells:
        a = a * (1 - smooth(0.92, 0.99, np.maximum(np.abs(xx), np.abs(yy))))
        img = np.dstack([np.clip(shade, 0, 1)] * 3 + [np.clip(a, 0, 1)]) * 255
        out.append(np.uint8(cv2.resize(np.float32(img), (n, n), interpolation=cv2.INTER_AREA) + 0.5))
    return np.vstack([np.hstack(out[:4]), np.hstack(out[4:])])


def _common():
    out = []
    for tag, img, note in (("puffs", cv2.imread("assets/sprites/v3/encounter/encounter_bad_escape_puffs.png", -1),
                            "4 malowane kłęby dymu, 2 × 2"),
                           ("bits", make_bits(), "drobiny 4 × 2: pyłek, iskra, kropla, rozprysk, 2 kartki, popiół, poświata")):
        path = COMMON + "living_art_%s.png" % tag
        _write(path, img)
        out.append(("encounter_bad_escape_puffs", {
            "id": "living_art_" + tag, "file": path, "size": [img.shape[1], img.shape[0]], "scale": 1, "frames": 1,
            "category": "Lada", "status": "placeholder", "source": "art/v3/living_art/kit.py",
            "note": "wspólne dla ożywionych ilustracji (LivingArt): " + note, "display_scale": 1.0, "filter": "linear"}))
    register(out)


def _grid(art_id, path, box):
    P = Picture(art_id)
    x, y, w, h = box or (0, 0, P.W, P.H)
    k = max(1, min(8, int(1680 / w)))
    img = cv2.resize(np.uint8(lift(P.art)[y:y + h, x:x + w]), None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    step = next(s for s in (5, 10, 20, 50, 100) if s * k >= 48)
    for v in range(-(-x // step) * step, x + w, step):
        cv2.line(img, ((v - x) * k, 0), ((v - x) * k, img.shape[0]), (110, 200, 255) if v % (5 * step) == 0 else (90, 90, 90), 1)
        cv2.putText(img, str(v), ((v - x) * k + 2, 12), cv2.FONT_HERSHEY_SIMPLEX, 0.42, (255, 255, 255), 1, cv2.LINE_AA)
    for v in range(-(-y // step) * step, y + h, step):
        cv2.line(img, (0, (v - y) * k), (img.shape[1], (v - y) * k), (110, 200, 255) if v % (5 * step) == 0 else (90, 90, 90), 1)
        cv2.putText(img, str(v), (2, (v - y) * k - 3), cv2.FONT_HERSHEY_SIMPLEX, 0.42, (255, 255, 255), 1, cv2.LINE_AA)
    _write(os.path.abspath(path), img)
    print(path, "skala", k, "siatka co", step, "px")


def _shots(where):
    files = sorted(f for f in glob.glob(where + "/*.png") if os.path.basename(f) != "arkusz.png")
    _write(os.path.abspath(where) + "/arkusz.png", sheet([(os.path.basename(f)[:-4] + " s", cv2.imread(f)) for f in files], 3, 640))


if __name__ == "__main__":
    what, args = (sys.argv[1] if len(sys.argv) > 1 else ""), sys.argv[2:]
    if what == "siatka":
        _grid(args[0], args[1], [int(v) for v in args[2:6]])
    elif what == "arkusz":
        _shots(args[0])
    elif what == "wspolne":
        _common()
    else:
        print(__doc__)
