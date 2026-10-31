#!/usr/bin/env python3
"""Prosty tracker chiptune (biblioteka standardowa + ffmpeg do OGG).

  python3 tools/audio/music.py cellar            # jeden utwór
  python3 tools/audio/music.py --all             # wszystko z tools/audio/src/music/
  python3 tools/audio/music.py --preview         # lista: id, opis, długość, punkt pętli
  python3 tools/audio/music.py cellar --wav-to-assets   # zostaw też .wav w assets/music

Opis: tools/audio/src/music/<id>.json
Wynik: assets/music/<id>.ogg (Vorbis, stereo 44.1 kHz) + WAV roboczy w
tools/audio/build/music/<id>.wav (lub w assets/music z --wav-to-assets).
Format JSON i ustawienie pętli w Godocie – tools/audio/README.md.
"""
import argparse
import json
import math
import shutil
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import synth  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools" / "audio" / "src" / "music"
OUT = ROOT / "assets" / "music"
BUILD = ROOT / "tools" / "audio" / "build" / "music"
CHANNELS = ("pulse1", "pulse2", "triangle", "noise")
DEFAULT_PAN = {"pulse1": -0.25, "pulse2": 0.25, "triangle": 0.0, "noise": 0.1}


def parse_order_item(item):
    """'A', 'A+3', 'A-5' -> (nazwa, transpozycja)."""
    for sign in ("+", "-"):
        if sign in item[1:]:
            k = item.rindex(sign)
            return item[:k], int(item[k:])
    return item, 0


def channel_tokens(song, pname, ch, depth=0):
    pat = song["patterns"][pname]
    s = pat.get(ch)
    if s is None:
        return None
    if isinstance(s, list):
        s = " ".join(s)
    s = s.strip()
    if s.startswith("@"):
        if depth > 8:
            raise ValueError("pętla odwołań @ w " + pname)
        return channel_tokens(song, s[1:].strip(), ch, depth + 1)
    return [t for t in s.replace("|", " ").split() if t]


def pattern_rows(song, pname):
    pat = song["patterns"][pname]
    if "rows" in pat:
        return int(pat["rows"])
    n = 0
    for ch in CHANNELS:
        t = channel_tokens(song, pname, ch)
        if t:
            n = max(n, len(t))
    return n or int(song.get("rows_per_bar", 16))


def build_events(song):
    """Zwraca (zdarzenia, liczba_wierszy, wiersz_pętli).

    Zdarzenie: (kanał, wiersz_start, długość_w_wierszach, instrument, częstotliwość, głośność)
    '.' przedłuża nutę (także przez granicę wzorca), '-' albo '=' wycisza.
    """
    order = song["order"]
    loop_idx = int(song.get("loop_to", 0))
    streams = {ch: [] for ch in CHANNELS}  # (wiersz, token, transpozycja)
    row = 0
    loop_row = 0
    for oi, item in enumerate(order):
        name, tr = parse_order_item(item)
        if oi == loop_idx:
            loop_row = row
        rows = pattern_rows(song, name)
        for ch in CHANNELS:
            toks = channel_tokens(song, name, ch)
            if not toks:
                streams[ch].append((row, "-", 0))
                continue
            for r in range(rows):
                streams[ch].append((row + r, toks[r % len(toks)], tr))
        row += rows
    total_rows = row
    events = []
    chcfg = song.get("channels", {})
    for ch in CHANNELS:
        cfg = chcfg.get(ch, {})
        kit = cfg.get("kit", {})
        default_inst = cfg.get("instrument")
        base_tr = int(cfg.get("transpose", 0))
        cur = None
        for r, tok, tr in streams[ch]:
            if tok == ".":
                if cur is not None:
                    cur[2] += 1
                continue
            if cur is not None:
                events.append(tuple(cur))
                cur = None
            if tok in ("-", "="):
                continue
            vol = 1.0
            if "@" in tok:
                tok, v = tok.split("@", 1)
                vol = float(v)
            inst = default_inst
            if ":" in tok:
                tok, inst = tok.split(":", 1)
            if tok in kit:
                k = kit[tok]
                inst = k.get("instrument", inst)
                freq = synth.note_to_freq(k.get("note", "C4"))
                vol *= float(k.get("volume", 1.0))
            else:
                freq = synth.note_to_freq(tok) * 2.0 ** ((tr + base_tr) / 12.0)
            if inst is None:
                raise ValueError("kanał %s: brak instrumentu dla '%s'" % (ch, tok))
            cur = [ch, r, 1, inst, freq, vol]
        if cur is not None:
            events.append(tuple(cur))
    return events, total_rows, loop_row


def add_into(buf, off, seg):
    end = off + len(seg)
    if end > len(buf):
        seg = seg[: len(buf) - off]
        end = len(buf)
    buf[off:end] = [a + b for a, b in zip(buf[off:end], seg)]


def render_song(song, sr=synth.SR, verbose=False):
    bpm = float(song["bpm"])
    rpb = float(song.get("rows_per_beat", 4))
    row_s = 60.0 / bpm / rpb
    events, total_rows, loop_row = build_events(song)
    insts = song["instruments"]
    length = int(round(total_rows * row_s * sr))
    tail = int(float(song.get("tail", 4.0)) * sr)
    bufs = {ch: [0.0] * (length + tail) for ch in CHANNELS}
    cache = {}
    t0 = time.time()
    for ch, r, nrows, iname, freq, vol in events:
        p = insts[iname]
        gate = int(round(nrows * row_s * sr))
        if "max_gate" in p:
            gate = min(gate, int(float(p["max_gate"]) * sr))
        key = (iname, round(freq, 3), gate)
        seg = cache.get(key)
        if seg is None:
            seg = synth.render_voice(p, freq, n_gate=gate, sr=sr, seed=len(cache) + 1)
            if p.get("lpf"):
                seg = synth.lowpass1(seg, p["lpf"], sr)
            if p.get("hpf"):
                seg = synth.highpass1(seg, p["hpf"], sr)
            cache[key] = seg
        if vol != 1.0:
            seg = [x * vol for x in seg]
        add_into(bufs[ch], int(round(r * row_s * sr)), seg)
    if verbose:
        print("   nuty: %d, unikalne głosy: %d, %.1fs" % (len(events), len(cache), time.time() - t0))
    # miks stereo z panoramą (prawo równej mocy)
    chcfg = song.get("channels", {})
    gl, gr = [], []
    srcs = []
    for ch in CHANNELS:
        cfg = chcfg.get(ch, {})
        v = float(cfg.get("volume", 1.0))
        pan = float(cfg.get("pan", DEFAULT_PAN[ch]))
        a = (pan + 1.0) * math.pi / 4.0
        gl.append(v * math.cos(a) * 1.4142)
        gr.append(v * math.sin(a) * 1.4142)
        srcs.append(bufs[ch])
    L = [a * gl[0] + b * gl[1] + c * gl[2] + d * gl[3] for a, b, c, d in zip(*srcs)]
    R = [a * gr[0] + b * gr[1] + c * gr[2] + d * gr[3] for a, b, c, d in zip(*srcs)]
    del bufs, srcs
    # łagodny low-pass, żeby kwadraty nie kłuły
    lpf = float(song.get("lpf", 8000))
    if lpf:
        L = synth.lowpass1(L, lpf, sr, passes=2)
        R = synth.lowpass1(R, lpf, sr, passes=2)
    L = synth.highpass1(L, 30.0, sr)
    R = synth.highpass1(R, 30.0, sr)
    e = song.get("echo")
    if e:
        d = float(e.get("beats", 0.75)) * 60.0 / bpm
        fb, mx, dmp = float(e.get("feedback", 0.3)), float(e.get("mix", 0.25)), float(e.get("damp", 0.4))
        L = synth.echo(L, d, fb, mx, sr, dmp, tail=False)
        R = synth.echo(R, d * float(e.get("spread", 1.5)), fb, mx, sr, dmp, tail=False)
    loop = bool(song.get("loop", True))
    if loop:
        ls = int(round(loop_row * row_s * sr))
        span = length - ls
        for ch in (L, R):
            for i in range(length, len(ch)):
                ch[ls + (i - length) % span] += ch[i]
        L, R = L[:length], R[:length]
    else:
        L = synth.trim_tail(L, -70.0, sr)
        R = R[: len(L)]
        synth.fade(L, 0.0, 0.05, sr)
        synth.fade(R, 0.0, 0.05, sr)
    # normalizacja: szczyt do peak_db (domyślnie -1 dBFS), ale nie głośniej niż rms_db
    # (domyślnie -17 dBFS RMS), żeby utwory miały podobną głośność między sobą
    pk = max(synth.peak(L), synth.peak(R), 1e-9)
    g = 10.0 ** (float(song.get("peak_db", -1.0)) / 20.0) / pk
    rms = math.sqrt((sum(x * x for x in L) + sum(x * x for x in R)) / max(1, 2 * len(L)))
    if rms > 1e-9 and song.get("rms_db", -17.0) is not None:
        g = min(g, 10.0 ** (float(song.get("rms_db", -17.0)) / 20.0) / rms)
    L = [x * g for x in L]
    R = [x * g for x in R]
    return L, R, loop_row * row_s if loop else None


def to_ogg(wav, ogg, quality=6):
    ff = shutil.which("ffmpeg")
    if not ff:
        print("   UWAGA: brak ffmpeg – pomijam OGG")
        return False
    # najpierw libvorbis, a gdy go nie ma – natywny (eksperymentalny) koder Vorbis z ffmpeg
    for codec in (["-c:a", "libvorbis"], ["-c:a", "vorbis", "-strict", "-2"]):
        r = subprocess.run([ff, "-y", "-loglevel", "error", "-i", str(wav)] + codec +
                           ["-q:a", str(quality), str(ogg)], capture_output=True, text=True)
        if r.returncode == 0:
            return True
    print("   BŁĄD ffmpeg: " + r.stderr.strip())
    return False


def all_ids():
    return sorted(p.stem for p in SRC.glob("*.json"))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--preview", action="store_true", help="lista utworów bez renderowania")
    ap.add_argument("--wav-to-assets", action="store_true", help="zapisz .wav także w assets/music")
    ap.add_argument("--no-ogg", action="store_true")
    ap.add_argument("--quality", type=int, default=6, help="jakość Vorbis 0-10 (domyślnie 6)")
    a = ap.parse_args(argv)
    ids = all_ids() if (a.all or a.preview) and not a.ids else a.ids
    if not ids:
        ap.print_help()
        return 1
    for sid in ids:
        song = json.loads((SRC / (sid + ".json")).read_text(encoding="utf-8"))
        if a.preview:
            ev, rows, lr = build_events(song)
            row_s = 60.0 / float(song["bpm"]) / float(song.get("rows_per_beat", 4))
            lp = ("pętla od %.3fs" % (lr * row_s)) if song.get("loop", True) else "bez pętli"
            print("%-14s %6.1fs  %-20s %s" % (sid, rows * row_s, lp, song.get("desc", "")))
            continue
        t0 = time.time()
        print(sid)
        L, R, loop_at = render_song(song, verbose=True)
        if any(x != x for x in L) or any(x != x for x in R):
            print("   BŁĄD: NaN")
            return 1
        BUILD.mkdir(parents=True, exist_ok=True)
        wav = (OUT if a.wav_to_assets else BUILD) / (sid + ".wav")
        synth.write_wav(wav, [L, R])
        ln, pk, rms, _ = synth.read_wav_stats(wav)
        msg = "   %.2fs, szczyt %.1f dBFS, RMS %.1f dBFS" % (ln, pk, rms)
        if loop_at is not None:
            msg += ", loop_offset %.3fs" % loop_at
        if not a.no_ogg:
            ogg = OUT / (sid + ".ogg")
            if to_ogg(wav, ogg, a.quality):
                msg += ", ogg %d kB" % (ogg.stat().st_size // 1024)
        print(msg + "  (%.1fs)" % (time.time() - t0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
