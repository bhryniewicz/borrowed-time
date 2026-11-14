"""Z26: per-life timeline z dziennika JSONL → minuty (dochód Krwi/Dusz, wydatki, Lata, piasek, Maszyny)."""
import json, glob, os, sys, collections, statistics as st
TICK = 0.05
def load(path):
    L = {"income_b":collections.Counter(),"income_s":collections.Counter(),"spend_b":collections.defaultdict(collections.Counter),
         "spend_s":collections.defaultdict(collections.Counter),"years":collections.defaultdict(collections.Counter),
         "sand_add":collections.defaultdict(collections.Counter),"sand_rm":collections.defaultdict(collections.Counter),
         "builds":[], "bal":[], "len_s":None, "reason":None, "years_total":0.0, "arrived":0, "placed":0, "waves":0,
         "chute_full":0, "upg":0, "sand_series":[], "ib":collections.Counter(), "is":collections.Counter(), "yrs_series":[], "lost":0, "rate":1.0}
    for line in open(path):
        e = json.loads(line); n = e["e"]; p = e.get("p",{}); t = e.get("t",0)*TICK; m = int(t//60)
        if n == "currency_changed":
            d = p.get("delta",0); c = p.get("currency"); src = p.get("source","?")
            if c == "blood":
                if d>0: L["income_b"][m]+=d; L["ib"][int(t)]+=d
                else: L["spend_b"][m][src]+=-d
            elif c == "souls":
                if d>0: L["income_s"][m]+=d; L["is"][int(t)]+=d
                else: L["spend_s"][m][src]+=-d
            if c in ("blood","souls"): L["bal"].append((t,c,p.get("total",0)))
        elif n == "years_changed":
            L["years"][m][p.get("source","?")]+=p.get("delta",0); L["years_total"]=p.get("years",L["years_total"]); L["yrs_series"].append((t,p.get("years",0)))
        elif n == "sand_added": L["sand_add"][m][p.get("source","?")]+=p.get("amount_s",0)
        elif n == "sand_removed": L["sand_rm"][m][p.get("source","?")]+=p.get("amount_s",0)
        elif n == "machine_built" and not p.get("free"): L["builds"].append((t,p.get("def"),p.get("tier"),p.get("cost",{})))
        elif n == "life_ended": L["len_s"]=p.get("life_time_s"); L["reason"]=p.get("reason")
        elif n == "victim_arrived": L["arrived"]+=1
        elif n == "victim_placed": L["placed"]+=1
        elif n == "wave_fell": L["waves"]+=1; L["lost"]+=p.get("lost",0)
        elif n == "upgrade_installed": L["upg"]+=1
        elif n == "sand_changed" and e.get("sand") is not None: L["sand_series"].append((t,e["sand"]*TICK))
    if L["len_s"] is None and L["sand_series"]: L["len_s"]=L["sand_series"][-1][0]
    return L
def lives(pattern):
    out=[]
    for f in sorted(glob.glob(pattern)):
        try: out.append((os.path.basename(f), load(f)))
        except Exception as ex: print("ERR",f,ex,file=sys.stderr)
    return out
def q(xs, p):
    xs=sorted(xs); 
    if not xs: return None
    k=(len(xs)-1)*p; i=int(k); j=min(i+1,len(xs)-1); return xs[i]+(xs[j]-xs[i])*(k-i)
def med_iqr(xs):
    return (round(q(xs,.5),1), round(q(xs,.25),1), round(q(xs,.75),1)) if xs else None
