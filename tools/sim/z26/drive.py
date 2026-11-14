"""Z26: uruchamia godot headless z dziennikiem do scratchpada (dzienniki NIE trafiaja do sim/wyniki)."""
import json, os, subprocess, sys, itertools, time, hashlib, glob
from concurrent.futures import ThreadPoolExecutor
ROOT = "/private/tmp/claude-501/-Users-bartoszhryniewicz-Downloads-borrowed-time-plan/2eb126bc-e4d0-4770-bc4b-85a7f276fa46/scratchpad/z26/game"
REPO = "/Users/bartoszhryniewicz/Downloads/borrowed-time-plan"
S = os.path.dirname(os.path.abspath(__file__))
def code_hash():
    h = hashlib.sha1()
    for f in sorted([g for g in glob.glob(ROOT+"/scripts/**/*.gd", recursive=True) if "/ui/" not in g]+glob.glob(ROOT+"/data/**/*.*", recursive=True)):
        if f.endswith("assets.json"): continue
        h.update(open(f,"rb").read())
    return h.hexdigest()[:12]
def run(job):
    tag, bot, meta, seed, ovs, max_ticks = job
    log = f"{S}/logs/{tag}__{bot}__{seed}.jsonl"
    out = f"{S}/logs/{tag}__{bot}__{seed}.sum.json"
    if os.path.exists(out): return tag, 0
    cmd = ["godot","--headless","--path",ROOT,"-s","scripts/sim/headless_runner.gd","--","--sim",
           f"--seed={seed}","--lives=1",f"--bot={bot}",f"--meta={ROOT}/sim/profile_meta/{meta}.json",
           f"--log-events={log}","--character=condemned","--circle=1",f"--max-ticks={max_ticks}"]
    for k,v in ovs.items(): cmd.append(f"--override={k}={json.dumps(v)}")
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    last = [l for l in p.stdout.splitlines() if l.startswith("{")]
    open(out,"w").write(last[-1] if last else json.dumps({"err":p.returncode,"stderr":p.stderr[-500:]}))
    return tag, p.returncode
if __name__ == "__main__":
    plan = json.load(open(sys.argv[1]))
    jobs = []
    for v in plan["variants"]:
        for bot in plan["bots"]:
            for seed in plan["seeds"]:
                jobs.append((v["tag"], bot, v["meta"], seed, v.get("ov",{}), v.get("max_ticks",24000)))
    h0 = code_hash(); t0=time.time()
    with ThreadPoolExecutor(int(plan.get("jobs",4))) as ex:
        res = list(ex.map(run, jobs))
    bad = [r for r in res if r[1]!=0]
    print(json.dumps({"hash_before":h0,"hash_after":code_hash(),"n":len(jobs),"bad":bad[:10],"wall_s":round(time.time()-t0)}))
