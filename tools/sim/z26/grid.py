from evalrule import *
import itertools
GROUPS=[('nat_nowe','krótkie (konto nowe)'),('ext_srednie','średnie (konto średnie, emulacja)'),('ext_pozne','długie (konto późne, emulacja)')]
def summarize(rule, groups=GROUPS, bots=('bloody','soulful','balanced')):
    out={}
    for tag,_ in groups:
        for bot in bots:
            res=evaluate(rule,tag,bot)
            if not res: continue
            out[(tag,bot)]=res
    return out
def score(out):
    """mediany: udział 1. Daniny, mediana udziału, czas pierwszej 'pułapki' (udział > 1), udział żyć z pułapką."""
    rows={}
    for k,res in out.items():
        trap=[r['trapT'] for r in res if r['trapT'] is not None]
        rows[k]=dict(len=q([r['len'] for r in res],.5), sh1=q([r['sh_first'] for r in res if r['sh_first'] is not None],.5),
            shmed=q([r['sh_med'] for r in res if r['sh_med'] is not None],.5), shlast=q([r['sh_last'] for r in res if r['sh_last'] is not None],.5),
            trap_pct=len(trap)/len(res), trapT=(q(trap,.5) if trap else None), frac=q([r['frac'] for r in res],.5),
            n=q([r['n'] for r in res],.5))
    return rows
