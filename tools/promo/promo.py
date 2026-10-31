#!/usr/bin/env python3
"""Materiały promocyjne z nagrań gry: momenty, screeny, klipy (pion + poziom) z okładkami i opisem.

Nic nie publikuje. Jeden klip = jeden folder promo/clips/<data>_<slug>/:
  <slug>_vertical.mp4, <slug>_wide.mp4, <slug>_cover_vertical.png, <slug>_cover_wide.png, opis.md, meta.json.
Wszystko inne (moments/, shots/, nagranie źródłowe, .import) usuwa `clean` – hook Stop robi to sam.

  python3 tools/promo/promo.py init
  python3 tools/promo/promo.py capture --scene res://scenes/x.tscn --seconds 15 --name pulapka_01
  python3 tools/promo/promo.py probe   promo/raw/x.mp4
  python3 tools/promo/promo.py moments promo/raw/x.mp4 [--len 7] [--top 6] [--events promo/raw/x.events.jsonl]
  python3 tools/promo/promo.py shots   promo/raw/x.mp4 [--at 3.2,8.5] [--count 16]
  python3 tools/promo/promo.py clip    promo/raw/x.mp4 --slug ruletka-0-03 --start 3.0 --end 10.5 [--cover-at 7.2] [--hook "TEXT"] [--kind short] [--idea "…"] [--mode focus|wide] [--focus-x 0.5] [--speed 1] [--no-card] [--mute]
  python3 tools/promo/promo.py list
  python3 tools/promo/promo.py check [--hook]
  python3 tools/promo/promo.py clean [--dry-run] [--keep-raw]

Gra renderuje natywnie w 1920×1080 (BASE, D27; świat ×3 na siatce 640×360); nagranie powinno mieć 1920×1080
(albo jego wielokrotność). Klip schodzi do BASE (nearest) i jest kadrowany bez skalowania (pion „focus” ×1);
tryb „wide” w pionie skaluje ×2/3 (piksel świata ×3 → ×2, nadal całkowity).
"""
import argparse, datetime, json, os, re, shutil, subprocess, sys, tempfile

ROOT = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
PROMO = os.path.join(ROOT, "promo")
CFG_PATH = os.path.join(PROMO, "config.json")
BASE_W, BASE_H = 1920, 1080

# ffmpeg z filtrem drawtext (napisy, plansza końcowa): brew install ffmpeg-full (keg-only, nie jest w PATH)
for _d in (os.environ.get("PROMO_FFMPEG_DIR", ""), "/opt/homebrew/opt/ffmpeg-full/bin", "/usr/local/opt/ffmpeg-full/bin"):
    if _d and os.path.exists(os.path.join(_d, "ffmpeg")):
        os.environ["PATH"] = _d + os.pathsep + os.environ.get("PATH", "")
        break

DEFAULT_CFG = {
    "game_name": "",
    "link": {"label": "YouTube", "url": ""},
    "cta": ["WISHLIST SOON", "LINK IN BIO"],
    "languages": ["en", "pl"],
    "hashtags": {
        "tiktok": ["#indiegame", "#pixelart", "#gamedev", "#roguelike"],
        "instagram": ["#indiegame", "#pixelart", "#gamedev", "#indiedev", "#godotengine"],
        "youtube": ["#indiegame", "#pixelart", "#shorts"]
    },
    "gore_in_promo": "reduced",
    "font": "",
    "godot": "",
    "fps": 30,
    "endcard_seconds": 1.5
}

FORMATS = {"vertical": (1080, 1920), "feed": (1080, 1350), "wide": (1920, 1080)}


# ---------- helpers ----------
def die(msg, code=1):
    print("BŁĄD: " + msg, file=sys.stderr)
    sys.exit(code)


def rel(p):
    try:
        return os.path.relpath(p, ROOT)
    except ValueError:
        return p


def load_cfg():
    cfg = json.loads(json.dumps(DEFAULT_CFG))
    if os.path.exists(CFG_PATH):
        with open(CFG_PATH, encoding="utf-8") as f:
            user = json.load(f)
        for k, v in user.items():
            if isinstance(v, dict) and isinstance(cfg.get(k), dict):
                cfg[k].update(v)
            else:
                cfg[k] = v
    return cfg


def palette():
    pal = {"void": "#1b1a1d", "void-2": "#24232a", "panel": "#353441", "bone": "#f3d8d8", "flesh": "#b18b8b", "alarm": "#ef1a1a"}
    p = os.path.join(ROOT, "art", "palette.json")
    if os.path.exists(p):
        try:
            data = json.load(open(p, encoding="utf-8"))
            cols = data.get("colors", data)
            if isinstance(cols, dict):
                for k, v in cols.items():
                    val = v.get("hex") if isinstance(v, dict) else v
                    if isinstance(val, str) and val.startswith("#") and k in pal:
                        pal[k] = val
            elif isinstance(cols, list):
                for c in cols:
                    if isinstance(c, dict) and c.get("name") in pal and str(c.get("hex", c.get("value", ""))).startswith("#"):
                        pal[c["name"]] = c.get("hex", c.get("value"))
        except Exception:
            pass
    return pal


def ffcolor(hexs):
    return "0x" + hexs.lstrip("#")


def find_font(cfg):
    cands = []
    if cfg.get("font"):
        cands.append(os.path.join(ROOT, cfg["font"]) if not os.path.isabs(cfg["font"]) else cfg["font"])
    for d in ("assets/fonts", "assets/font", "fonts"):
        dd = os.path.join(ROOT, d)
        if os.path.isdir(dd):
            for fn in sorted(os.listdir(dd)):
                if fn.lower().endswith((".ttf", ".otf")) and "silkscreen" in fn.lower():
                    cands.append(os.path.join(dd, fn))
            for fn in sorted(os.listdir(dd)):
                if fn.lower().endswith((".ttf", ".otf")):
                    cands.append(os.path.join(dd, fn))
    for c in cands:
        if os.path.exists(c):
            return c
    return None


def run(cmd, quiet=True):
    r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        tail = "\n".join(r.stderr.strip().splitlines()[-15:])
        die("polecenie nie powiodło się:\n  " + " ".join(cmd[:6]) + " …\n" + tail)
    return r


def need_ffmpeg():
    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        die("brak ffmpeg/ffprobe w PATH. Zainstaluj ffmpeg (Windows: winget install ffmpeg; macOS: brew install ffmpeg-full – z drawtext do napisów).")


def probe(video):
    need_ffmpeg()
    if not os.path.exists(video):
        die("nie ma pliku " + video)
    r = run(["ffprobe", "-v", "error", "-show_entries", "stream=codec_type,width,height,r_frame_rate:format=duration", "-of", "json", video])
    d = json.loads(r.stdout)
    v = next((s for s in d["streams"] if s["codec_type"] == "video"), None)
    if not v:
        die("plik nie ma ścieżki wideo: " + video)
    num, den = (v.get("r_frame_rate") or "30/1").split("/")
    fps = float(num) / float(den or 1) if float(den or 1) else 30.0
    info = {"width": int(v["width"]), "height": int(v["height"]), "fps": round(fps, 3),
            "duration": float(d.get("format", {}).get("duration", 0) or 0),
            "audio": any(s["codec_type"] == "audio" for s in d["streams"])}
    s = info["width"] / BASE_W
    info["scale"] = s
    info["pixel_perfect"] = abs(s - round(s)) < 1e-6 and abs(info["height"] / BASE_H - s) < 1e-6
    return info


def stem(p):
    return os.path.splitext(os.path.basename(p))[0]


def ts(t):
    return ("%.2f" % t).replace(".", "_")


# ---------- init ----------
def cmd_init(a):
    for d in ("raw", "clips"):
        os.makedirs(os.path.join(PROMO, d), exist_ok=True)
    open(os.path.join(PROMO, ".gdignore"), "a").close()  # Godot nie importuje promo/ (bez plików .import)
    if not os.path.exists(CFG_PATH):
        json.dump(DEFAULT_CFG, open(CFG_PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        print("utworzono", rel(CFG_PATH))
    for name, body in (("POMYSLY.md", "# Pomysły na materiały\n\nJeden pomysł = jedna linia: `- [ ] <haczyk> · <co pokazać> · <format>`.\n\n"),
                       ("DZIENNIK.md", "# Dziennik materiałów\n\nPo publikacji (robi autor) dopisz wyniki, żeby wiedzieć, co działa.\n\n| Data | Wersja robocza | Platforma | Wyświetlenia | Obejrzane do końca | Komentarze | Wnioski |\n| --- | --- | --- | --- | --- | --- | --- |\n")):
        p = os.path.join(PROMO, name)
        if not os.path.exists(p):
            open(p, "w", encoding="utf-8").write(body)
            print("utworzono", rel(p))
    gi = os.path.join(PROMO, ".gitignore")
    if not os.path.exists(gi):
        open(gi, "w").write("raw/*\n!raw/.gitkeep\nclips/**/*.mp4\nshots/\nmoments/\n")
    open(os.path.join(PROMO, "raw", ".gitkeep"), "a").close()
    print("promo/ gotowe. Surowe nagrania wrzucaj do promo/raw/.")


# ---------- capture ----------
def cmd_capture(a):
    cfg = load_cfg()
    godot = a.godot or os.environ.get("GODOT") or cfg.get("godot") or shutil.which("godot") or shutil.which("godot4")
    if not godot:
        die("nie znam ścieżki do Godota. Ustaw zmienną GODOT, pole \"godot\" w promo/config.json albo --godot <ścieżka>.\n"
            "Albo nagraj ręcznie (OBS / Win+Alt+R) i wrzuć plik do promo/raw/.")
    os.makedirs(os.path.join(PROMO, "raw"), exist_ok=True)
    out = os.path.join(PROMO, "raw", (a.name or stem(a.scene)) + ".avi")
    frames = int(round(a.seconds * a.fps))
    cmd = [godot, "--path", ROOT, "--write-movie", out, "--fixed-fps", str(a.fps), "--quit-after", str(frames)]
    if a.resolution:
        cmd += ["--resolution", a.resolution]
    cmd.append(a.scene)
    cmd += a.extra or []
    print("uruchamiam:", " ".join(cmd))
    r = subprocess.run(cmd)
    if r.returncode != 0 or not os.path.exists(out):
        die("Godot nie zapisał nagrania (kod %s)." % r.returncode)
    print("nagranie:", rel(out))
    ev = os.path.join(PROMO, "raw", (a.name or stem(a.scene)) + ".events.jsonl")
    if os.path.exists(ev):
        print("zdarzenia:", rel(ev))


# ---------- moments ----------
def scene_scores(video):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", video, "-an", "-vf", "select='gte(scene,0)',metadata=print:file=-", "-f", "null", "-"],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    pts, out = None, []
    for line in r.stdout.splitlines():
        m = re.search(r"pts_time:([\d.]+)", line)
        if m:
            pts = float(m.group(1))
        m = re.search(r"lavfi\.scene_score=([\d.]+)", line)
        if m and pts is not None:
            out.append((pts, float(m.group(1))))
    return out


def load_events(path):
    ev = []
    if path and os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            line = line.strip()
            if not line:
                continue
            try:
                e = json.loads(line)
                ev.append({"t": float(e["t"]), "type": e.get("type", "event"), "w": float(e.get("weight", 3))})
            except Exception:
                pass
    return ev


def cmd_moments(a):
    info = probe(a.video)
    dur = info["duration"]
    L = min(a.len, dur)
    scores = scene_scores(a.video)
    evpath = a.events or os.path.splitext(a.video)[0] + ".events.jsonl"
    events = load_events(evpath)
    cands = []
    step = 0.25
    t = 0.0
    while t + L <= dur + 1e-6:
        motion = sum(s for (p, s) in scores if t <= p < t + L)
        evs = [e for e in events if t + 0.5 <= e["t"] <= t + L - 0.8]
        cands.append({"start": round(t, 2), "end": round(t + L, 2), "motion": round(motion, 3),
                      "events": [e["type"] for e in evs], "score": round(motion + sum(e["w"] for e in evs), 3)})
        t += step
    for e in events:  # okno ustawione tak, żeby zdarzenie było w ~60% klipu (haczyk przed, wynik po)
        s = max(0.0, min(dur - L, e["t"] - L * 0.6))
        evs = [x for x in events if s + 0.5 <= x["t"] <= s + L - 0.8]
        motion = sum(sc for (p, sc) in scores if s <= p < s + L)
        cands.append({"start": round(s, 2), "end": round(s + L, 2), "motion": round(motion, 3), "events": [x["type"] for x in evs],
                      "score": round(motion + sum(x["w"] for x in evs) + 0.5, 3), "anchor": e["type"]})
    cands.sort(key=lambda c: -c["score"])
    picked = []
    for c in cands:
        if all(c["end"] <= p["start"] or c["start"] >= p["end"] for p in picked):
            picked.append(c)
        if len(picked) >= a.top:
            break
    picked.sort(key=lambda c: c["start"])
    os.makedirs(os.path.join(PROMO, "moments"), exist_ok=True)
    out = os.path.join(PROMO, "moments", stem(a.video) + ".json")
    json.dump({"video": rel(a.video), "info": info, "events_file": rel(evpath) if events else None, "moments": picked},
              open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("%s · %.1f s · %dx%d (%s)" % (rel(a.video), dur, info["width"], info["height"],
                                       "pixel-perfect ×%g" % info["scale"] if info["pixel_perfect"] else "NIE jest wielokrotnością 1920×1080"))
    if not events:
        print("(bez pliku zdarzeń – ranking tylko po ruchu w kadrze; z grą, która zapisuje .events.jsonl, wyniki są dużo lepsze)")
    for i, c in enumerate(picked, 1):
        print("  %d. %6.2f–%6.2f s  ruch %.2f  %s" % (i, c["start"], c["end"], c["motion"], ", ".join(c["events"]) or ""))
    print("zapisano", rel(out))


# ---------- shots ----------
def extract_frame(video, t, out, info, k=1):
    vf = "scale=%d:%d:flags=neighbor,scale=%d:%d:flags=neighbor" % (BASE_W, BASE_H, BASE_W * k, BASE_H * k) if info["pixel_perfect"] else "null"
    run(["ffmpeg", "-hide_banner", "-y", "-ss", "%.3f" % t, "-i", video, "-frames:v", "1", "-vf", vf, out])


def contact_sheet(items, out, cols=4, tw=320):
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        print("(brak Pillow – bez arkusza; pip install pillow)")
        return
    pal = palette()
    ims = [Image.open(p) for p, _ in items]
    th = int(tw * ims[0].height / ims[0].width)
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (tw + 8) + 8, rows * (th + 24) + 8), pal["void"])
    d = ImageDraw.Draw(sheet)
    for i, (im, (_, label)) in enumerate(zip(ims, items)):
        x, y = 8 + (i % cols) * (tw + 8), 8 + (i // cols) * (th + 24)
        sheet.paste(im.resize((tw, th), Image.NEAREST), (x, y))
        d.text((x + 2, y + th + 4), label, fill=pal["bone"])
    sheet.save(out)


def cmd_shots(a):
    info = probe(a.video)
    times = []
    if a.at:
        times = [float(x) for x in a.at.split(",") if x.strip()]
    else:
        mj = os.path.join(PROMO, "moments", stem(a.video) + ".json")
        if os.path.exists(mj):
            for m in json.load(open(mj, encoding="utf-8"))["moments"]:
                for f in (0.35, 0.6, 0.85):
                    times.append(m["start"] + (m["end"] - m["start"]) * f)
        if not times:
            n = a.count
            times = [info["duration"] * (i + 0.5) / n for i in range(n)]
    times = sorted(set(round(t, 2) for t in times if 0 <= t < info["duration"]))[: a.count * 3]
    d = os.path.join(PROMO, "shots", stem(a.video))
    os.makedirs(d, exist_ok=True)
    items = []
    for i, t in enumerate(times, 1):
        p = os.path.join(d, "%03d_t%s.png" % (i, ts(t)))
        extract_frame(a.video, t, p, info)
        items.append((p, "#%02d  %.2fs" % (i, t)))
    sheet = os.path.join(d, "sheet.png")
    contact_sheet(items, sheet)
    print("%d klatek (%s) w %s" % (len(items), "×3 = 1920×1080" if info["pixel_perfect"] else "rozmiar oryginału", rel(d)))
    print("arkusz do obejrzenia:", rel(sheet))


# ---------- clip / cover ----------
def text_file(tmp, name, text):
    p = os.path.join(tmp, name)
    open(p, "w", encoding="utf-8").write(text)
    return p.replace("\\", "/").replace(":", "\\:")


def layout(fmt, mode, info, focus_x):
    W, H = FORMATS[fmt]
    s = info["scale"] if info["pixel_perfect"] else None
    if fmt == "wide":
        return W, H, None, (BASE_W, BASE_H, 1), (0, 0)
    if mode == "focus":
        bw, bh, k = 1080, 1080, 1
    else:
        bw, bh, k = 1620, 1080, 2 / 3  # piksel świata ×3 → ×2
    x = int(round(focus_x * (BASE_W - bw)))
    crop = (bw, bh, x)
    vh = int(round(bh * k))
    y = (H - vh) // 2 if fmt == "feed" else int(H * 0.22)
    return W, H, crop, (bw, bh, k), (0, y)


def video_chain(info, fmt, mode, focus_x, hook, font, tmp, pal, speed):
    W, H, crop, (bw, bh, k), (ox, oy) = layout(fmt, mode, info, focus_x)
    if not info["pixel_perfect"]:
        print("UWAGA: nagranie nie jest wielokrotnością 1920×1080 – skaluję do 1920×1080 (piksele mogą być nierówne). Nagrywaj w 1920×1080.")
    f = ["scale=%d:%d:flags=neighbor" % (BASE_W, BASE_H)]
    if crop:
        f.append("crop=%d:%d:%d:0" % (crop[0], crop[1], crop[2]))
    sw, sh = int(round(bw * k)), int(round(bh * k))
    f.append("scale=%d:%d:flags=neighbor" % (sw, sh))
    if (sw, sh) != (W, H):
        f.append("pad=%d:%d:%d:%d:color=%s" % (W, H, ox, oy, ffcolor(pal["void"])))
    if hook and font:
        tf = text_file(tmp, "hook.txt", hook.upper())
        fs = 64 if fmt != "wide" else 56
        y = "%d" % max(40, oy // 2 - fs // 2) if fmt != "wide" else "60"
        f.append("drawtext=fontfile='%s':textfile='%s':fontsize=%d:fontcolor=%s:shadowcolor=black:shadowx=6:shadowy=6:x=(w-text_w)/2:y=%s"
                 % (font.replace("\\", "/").replace(":", "\\:"), tf, fs, ffcolor(pal["bone"]), y))
    elif hook:
        print("UWAGA: brak czcionki (assets/fonts/*.ttf albo \"font\" w config) – haczyk tylko w opisie, nie na wideo.")
    if speed != 1:
        f.append("setpts=PTS/%g" % speed)
    return W, H, f


def card_chain(W, H, cfg, font, tmp, pal, fps, secs):
    f = ["color=c=%s:s=%dx%d:d=%g:r=%d" % (ffcolor(pal["void"]), W, H, secs, fps)]
    lines = [cfg.get("game_name", "").upper()] if cfg.get("game_name") else []
    lines += [str(x).upper() for x in cfg.get("cta", [])]
    for i, line in enumerate(lines):
        tf = text_file(tmp, "card%d.txt" % i, line)
        fs = 88 if i == 0 and cfg.get("game_name") else 56
        col = pal["bone"] if i == 0 else pal["flesh"]
        y = "(h/2)-%d+%d" % (len(lines) * 50, i * 110)
        f.append("drawtext=fontfile='%s':textfile='%s':fontsize=%d:fontcolor=%s:shadowcolor=black:shadowx=6:shadowy=6:x=(w-text_w)/2:y=%s"
                 % (font.replace("\\", "/").replace(":", "\\:"), tf, fs, ffcolor(col), y))
    return f


def render_clip(video, info, cfg, pal, font, fmt, a, out):
    fps = a.fps or cfg.get("fps", 30)
    start, end = max(0.0, a.start), min(a.end, info["duration"] or a.end)
    if end <= start:
        die("--end musi być większe niż --start")
    dur = (end - start) / a.speed
    if fmt != "wide" and dur > 60:
        print("UWAGA: %.1f s – dla Shorts/Reels/TikTok celuj w 7–20 s." % dur)
    card = (not a.no_card) and font is not None and cfg.get("endcard_seconds", 1.5) > 0
    if not a.no_card and font is None:
        print("UWAGA: brak czcionki – klip bez planszy końcowej.")
    with tempfile.TemporaryDirectory() as tmp:
        W, H, vf = video_chain(info, fmt, a.mode, a.focus_x, a.hook, font, tmp, pal, a.speed)
        graph = ["[0:v]" + ",".join(vf + ["fps=%d" % fps, "format=yuv420p", "setsar=1"]) + "[mv]"]
        if info["audio"] and not a.mute:
            af = "[0:a]aresample=44100,aformat=channel_layouts=stereo"
            if a.speed != 1:
                af += ",atempo=%g" % max(0.5, min(2.0, a.speed))
            graph.append(af + ",atrim=0:%g,asetpts=PTS-STARTPTS[ma]" % dur)
        else:
            graph.append("anullsrc=r=44100:cl=stereo,atrim=0:%g[ma]" % dur)
        if card:
            secs = cfg.get("endcard_seconds", 1.5)
            graph.append(",".join(card_chain(W, H, cfg, font, tmp, pal, fps, secs) + ["format=yuv420p", "setsar=1"]) + "[cv]")
            graph.append("anullsrc=r=44100:cl=stereo,atrim=0:%g[ca]" % secs)
            graph.append("[mv][ma][cv][ca]concat=n=2:v=1:a=1[v][a]")
        else:
            graph.append("[mv]null[v]")
            graph.append("[ma]anull[a]")
        cmd = ["ffmpeg", "-hide_banner", "-y", "-ss", "%.3f" % start, "-t", "%.3f" % (end - start), "-i", video,
               "-filter_complex", ";".join(graph), "-map", "[v]", "-map", "[a]",
               "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-tune", "animation", "-pix_fmt", "yuv420p",
               "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", out]
        run(cmd)
    o = probe(out)
    print("klip: %s · %dx%d · %.1f s%s" % (rel(out), o["width"], o["height"], o["duration"], " · z planszą końcową" if card else ""))


def render_cover(video, info, pal, font, fmt, a, at, out):
    with tempfile.TemporaryDirectory() as tmp:
        W, H, vf = video_chain(info, fmt, a.mode, a.focus_x, a.hook, font, tmp, pal, 1)
        run(["ffmpeg", "-hide_banner", "-y", "-ss", "%.3f" % at, "-i", video, "-frames:v", "1", "-vf", ",".join(vf), out])
    print("okładka:", rel(out), "(%dx%d)" % (W, H))


# ---------- clip folder ----------
DRAFT_TMPL = """# {slug}

**Status:** DRAFT – wersja robocza, nie publikować bez akceptacji autora
**Rodzaj:** {kind}
**Utworzono:** {date}
**Źródło:** {source} (usuwane przez `clean`)

## Pliki

{files}

## Haczyk (napis na ekranie, pierwsza sekunda)

{hook}

## TikTok

**Opis:** TODO
**Hashtagi:** {ht_tiktok}

## Instagram Reels

**Opis:** TODO
**Hashtagi:** {ht_instagram}

## YouTube Shorts

**Tytuł:** TODO
**Opis:** TODO
**Hashtagi:** {ht_youtube}

## Link

{link}

## Dlaczego to może zadziałać

TODO

## Do sprawdzenia przez autora

- [ ] Krew: wariant ograniczony czy pełny (domyślnie w promo: {gore})
- [ ] Brak spoilerów i treści, których gra jeszcze nie ma
- [ ] Teksty na ekranie czytelne na telefonie
- [ ] Akceptuję do publikacji
"""




CLIP_FORMATS = ("vertical", "wide")


def clip_dirs():
    cd = os.path.join(PROMO, "clips")
    if not os.path.isdir(cd):
        return []
    return [os.path.join(cd, n) for n in sorted(os.listdir(cd)) if os.path.exists(os.path.join(cd, n, "meta.json"))]


def cmd_clip(a):
    """Jeden klip = jeden folder: wersja pionowa i pozioma + 2 okładki + opis.md + meta.json."""
    if not re.match(r"^[a-z0-9][a-z0-9\-]*$", a.slug):
        die("--slug: małe litery, cyfry i myślniki, np. ruletka-0-03")
    cfg = load_cfg()
    info = probe(a.video)
    pal = palette()
    font = a.font or find_font(cfg)
    cd = os.path.join(PROMO, "clips")
    existing = [d for d in clip_dirs() if os.path.basename(d).split("_", 1)[-1] == a.slug]
    date = datetime.date.today().isoformat()
    folder = existing[0] if existing else os.path.join(cd, "%s_%s" % (date, a.slug))
    os.makedirs(folder, exist_ok=True)
    cover_at = a.cover_at if a.cover_at is not None else a.start + (a.end - a.start) * 0.6
    files = []
    for fmt in CLIP_FORMATS:
        v = "%s_%s.mp4" % (a.slug, fmt)
        c = "%s_cover_%s.png" % (a.slug, fmt)
        render_clip(a.video, info, cfg, pal, font, fmt, a, os.path.join(folder, v))
        render_cover(a.video, info, pal, font, fmt, a, cover_at, os.path.join(folder, c))
        files += [v, c]
    source = rel(os.path.abspath(a.video))
    mp = os.path.join(folder, "meta.json")
    meta = json.load(open(mp, encoding="utf-8")) if os.path.exists(mp) else {}
    link = cfg.get("link", {})
    meta.update({"slug": a.slug, "kind": a.kind, "status": meta.get("status", "draft"), "created": meta.get("created", date),
                 "source": source, "start": a.start, "end": a.end, "cover_at": round(cover_at, 2), "files": files,
                 "hook": a.hook, "link": link.get("url") or None})
    json.dump(meta, open(mp, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    op = os.path.join(folder, "opis.md")
    if not os.path.exists(op):  # przy ponownym cięciu opis zostaje
        link_txt = "%s: %s" % (link.get("label", "Link"), link.get("url")) if link.get("url") else "%s: [LINK DO UZUPEŁNIENIA w promo/config.json]" % link.get("label", "Link")
        ht = cfg.get("hashtags", {})
        listing = "\n".join("- %s: `%s`" % (k, f) for k, f in zip(("pion 1080×1920", "okładka pion", "poziom 1920×1080", "okładka poziom"), files))
        body = DRAFT_TMPL.format(slug=a.slug, kind=a.kind, date=meta["created"], source=source, files=listing,
                                 hook=a.hook or "TODO", ht_tiktok=" ".join(ht.get("tiktok", [])), ht_instagram=" ".join(ht.get("instagram", [])),
                                 ht_youtube=" ".join(ht.get("youtube", [])), link=link_txt, gore=cfg.get("gore_in_promo", "reduced"))
        if a.idea:
            body = body.replace("## Dlaczego to może zadziałać\n\nTODO", "## Dlaczego to może zadziałać\n\n" + a.idea)
        open(op, "w", encoding="utf-8").write(body)
    print("folder klipu:", rel(folder))
    print("uzupełnij TODO w", rel(op), "· potem `clean` usunie pliki robocze i nagranie źródłowe")


def cmd_list(a):
    rows = []
    for f in clip_dirs():
        m = json.load(open(os.path.join(f, "meta.json"), encoding="utf-8"))
        op = os.path.join(f, "opis.md")
        n = open(op, encoding="utf-8").read().count("TODO") if os.path.exists(op) else 0
        rows.append((os.path.basename(f), m.get("status", "?"), m.get("kind", ""), n))
    if not rows:
        print("brak klipów")
    for r in rows:
        print("  %-40s %-9s %-8s %s" % (r[0], r[1], r[2], ("TODO ×%d" % r[3]) if r[3] else "kompletny"))


# ---------- check ----------
def cmd_check(a):
    cfg = load_cfg()
    problems, notes = [], []
    if True:
        for f in clip_dirs():
            name = os.path.basename(f)
            mp = os.path.join(f, "meta.json")
            m = json.load(open(mp, encoding="utf-8"))
            if m.get("status") != "draft":
                continue
            body = open(os.path.join(f, "opis.md"), encoding="utf-8").read() if os.path.exists(os.path.join(f, "opis.md")) else ""
            if not body:
                problems.append("%s: brak opis.md" % name)
            n = body.count("TODO")
            if n:
                problems.append("%s: %d× TODO w opis.md" % (name, n))
            for fn in m.get("files", []):
                if not os.path.exists(os.path.join(f, fn)):
                    problems.append("%s: brak pliku %s" % (name, fn))
                elif fn.endswith(".mp4") and shutil.which("ffprobe"):
                    o = probe(os.path.join(f, fn))
                    want = (1920, 1080) if fn.endswith("_wide.mp4") else (1080, 1920)
                    if (o["width"], o["height"]) != want:
                        problems.append("%s: %s ma %dx%d, powinno %dx%d" % (name, fn, o["width"], o["height"], want[0], want[1]))
                    if not fn.endswith("_wide.mp4") and o["duration"] > 60:
                        notes.append("%s: %s trwa %.0f s (Shorts max 60 s; najlepiej 7–20 s)" % (name, fn, o["duration"]))
    if not (cfg.get("link") or {}).get("url"):
        notes.append("brak linku w promo/config.json (link.url) – wersje robocze mają miejsce do uzupełnienia")
    for n in notes:
        print("uwaga:", n)
    if problems:
        msg = "Klipy nie są kompletne:\n- " + "\n- ".join(problems) + "\nUzupełnij je albo oznacz w meta.json status \"porzucona\", zanim skończysz."
        if a.hook:
            print(msg, file=sys.stderr)
            sys.exit(2)
        print(msg)
        sys.exit(1)
    print("klipy OK")


# ---------- clean ----------
KEEP_ROOT = {"config.json", "POMYSLY.md", "DZIENNIK.md", ".gitignore", ".gdignore", "raw", "clips"}


def _rm(p, dry):
    print(("  [dry] " if dry else "  usuwam ") + rel(p))
    if not dry:
        shutil.rmtree(p) if os.path.isdir(p) else os.remove(p)


def cmd_clean(a):
    """Zostawia w promo/ tylko foldery klipów (2 filmy + 2 okładki + opis + meta), config, POMYSLY, DZIENNIK."""
    dry = a.dry_run
    if not os.path.isdir(PROMO):
        return
    open(os.path.join(PROMO, ".gdignore"), "a").close()
    for n in sorted(os.listdir(PROMO)):  # moments/, shots/, drafts/ i inne pliki robocze
        if n not in KEEP_ROOT:
            _rm(os.path.join(PROMO, n), dry)
    cd = os.path.join(PROMO, "clips")
    keep_dirs = set(clip_dirs())
    sources = set()
    if os.path.isdir(cd):
        for n in sorted(os.listdir(cd)):
            p = os.path.join(cd, n)
            if p not in keep_dirs:  # luźne klipy/okładki poza folderem klipu
                _rm(p, dry)
                continue
            m = json.load(open(os.path.join(p, "meta.json"), encoding="utf-8"))
            keep = set(m.get("files", [])) | {"opis.md", "meta.json"}
            for fn in sorted(os.listdir(p)):
                if fn not in keep:
                    _rm(os.path.join(p, fn), dry)
            op = os.path.join(p, "opis.md")
            done = os.path.exists(op) and "TODO" not in open(op, encoding="utf-8").read()
            if m.get("source") and done:
                sources.add(stem(m["source"]))
    rd = os.path.join(PROMO, "raw")
    if os.path.isdir(rd) and not a.keep_raw:  # nagranie, z którego jest gotowy klip (+ .avi, .events.jsonl itd.)
        for fn in sorted(os.listdir(rd)):
            if fn != ".gitkeep" and fn.split(".", 1)[0] in sources:
                _rm(os.path.join(rd, fn), dry)
    print("promo/ posprzątane" + (" (dry-run)" if dry else ""))


def cmd_hook_stop(a):
    try:
        data = json.load(sys.stdin)
    except Exception:
        data = {}
    if data.get("stop_hook_active"):
        sys.exit(0)
    a.hook = True
    cmd_check(a)  # przy błędach kończy się kodem 2 i nic nie usuwa
    a.dry_run, a.keep_raw = False, False
    cmd_clean(a)


def cmd_probe(a):
    print(json.dumps(probe(a.video), indent=2))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("init")
    c = sub.add_parser("capture"); c.add_argument("--scene", required=True); c.add_argument("--seconds", type=float, default=15); c.add_argument("--fps", type=int, default=60)
    c.add_argument("--name"); c.add_argument("--godot"); c.add_argument("--resolution", default="1280x720"); c.add_argument("extra", nargs="*")
    c = sub.add_parser("probe"); c.add_argument("video")
    c = sub.add_parser("moments"); c.add_argument("video"); c.add_argument("--len", type=float, default=7); c.add_argument("--top", type=int, default=6); c.add_argument("--events")
    c = sub.add_parser("shots"); c.add_argument("video"); c.add_argument("--at"); c.add_argument("--count", type=int, default=16)
    c = sub.add_parser("clip"); c.add_argument("video"); c.add_argument("--slug", required=True)
    c.add_argument("--start", type=float, required=True); c.add_argument("--end", type=float, required=True); c.add_argument("--cover-at", type=float)
    c.add_argument("--kind", choices=["tiktok", "reel", "short", "post", "youtube"], default="short"); c.add_argument("--idea")
    c.add_argument("--speed", type=float, default=1.0); c.add_argument("--no-card", action="store_true"); c.add_argument("--mute", action="store_true"); c.add_argument("--fps", type=int)
    c.add_argument("--mode", choices=["focus", "wide"], default="wide"); c.add_argument("--focus-x", type=float, default=0.5); c.add_argument("--hook"); c.add_argument("--font")
    sub.add_parser("list")
    c = sub.add_parser("clean"); c.add_argument("--dry-run", action="store_true"); c.add_argument("--keep-raw", action="store_true")
    c = sub.add_parser("check"); c.add_argument("--hook", action="store_true")
    sub.add_parser("hook-stop")
    a = p.parse_args()
    {"init": cmd_init, "capture": cmd_capture, "probe": cmd_probe, "moments": cmd_moments, "shots": cmd_shots, "clip": cmd_clip,
     "list": cmd_list, "clean": cmd_clean, "check": cmd_check, "hook-stop": cmd_hook_stop}[a.cmd](a)


if __name__ == "__main__":
    main()
