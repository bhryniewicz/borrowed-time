import sys; sys.path.insert(0,'.')
from ana import *
def curve(tag, bot, eq=True, mins=None):
    Ls=[L for _,L in lives(f"logs/{tag}__{bot}__*.jsonl")]
    maxm=int(max(L["len_s"] for L in Ls)//60)
    rows=[]
    for m in range(0, maxm+1):
        alive=[L for L in Ls if L["len_s"]>=(m+1)*60]
        if len(alive)<max(2,len(Ls)//3): break
        b=[L["income_b"].get(m,0) for L in alive]; s=[L["income_s"].get(m,0) for L in alive]
        e=[L["income_b"].get(m,0)+L["income_s"].get(m,0)/0.6 for L in alive]
        rows.append((m+1,len(alive),q(b,.5),q(s,.5),q(e,.25),q(e,.5),q(e,.75)))
    return rows
if __name__=="__main__":
    for tag in sys.argv[1:]:
        for bot in ["bloody","soulful","balanced"]:
            try: r=curve(tag,bot)
            except ValueError: continue
            print(tag,bot," ".join(f"m{m}:{int(e)}" for m,n,b,s,e25,e,e75 in r))
