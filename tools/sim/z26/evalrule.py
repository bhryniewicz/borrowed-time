import sys, json; sys.path.insert(0,'.')
from ana import *; from overlay import *
CACHE={}
def get(tag,bot):
    k=(tag,bot)
    if k not in CACHE: CACHE[k]=[L for _,L in lives(f"logs/{tag}__{bot}__*.jsonl")]
    return CACHE[k]
def evaluate(rule, tag, bot):
    Ls=get(tag,bot); res=[]
    for L in Ls:
        o=overlay(L,rule)
        tot_inc=sum(L["ib"].values())+sum(L["is"].values())/0.6
        paid=sum((x["X"] if x["can_b"] else 0) for x in o)
        trap=[x["T"] for x in o if x["share_int"]>1.0]
        unp=[x for x in o if not x["can_b"]]
        res.append(dict(len=L["len_s"], n=len(o), paid_n=sum(x["can_b"] for x in o), frac=paid/max(1,tot_inc),
            trapT=(trap[0] if trap else None), unpaidT=(unp[0]["T"] if unp else None), pen=sum(x["pen"] for x in o),
            sh_first=(o[0]["share_int"] if o else None), sh_last=(o[-1]["share_int"] if o else None),
            sh_med=(q([x["share_int"] for x in o],.5) if o else None), lastX=(o[-1]["X"] if o else None),
            yrs=L["years_total"], yrs_time=sum(c.get("time",0) for c in L["years"].values())))
    return res
def fmt(res):
    f=lambda k: med_iqr([r[k] for r in res if r[k] is not None])
    trap_share=sum(1 for r in res if r["trapT"] is not None)/len(res)
    unp=sum(1 for r in res if r["unpaidT"] is not None)/len(res)
    return (f"len {f('len')} danin {f('n')} zapł {f('paid_n')} udział_dochodu {f('frac')} sh1 {f('sh_first')} shmed {f('sh_med')} "
            f"shost {f('sh_last')} pułapka>{100*trap_share:.0f}%@{f('trapT')} niespł {100*unp:.0f}%@{f('unpaidT')} kara {f('pen')} ostX {f('lastX')}")
