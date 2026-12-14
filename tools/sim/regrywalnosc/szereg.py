import json,sys,collections
TICK=0.05
W=int(sys.argv[2]) if len(sys.argv)>2 else 600
def series(path):
    b=collections.defaultdict(lambda: collections.defaultdict(float))
    sand_last={}; trib={}; ysrc=collections.defaultdict(lambda: collections.Counter()); spend=collections.defaultdict(lambda: collections.Counter())
    for ln in open(path):
        e=json.loads(ln)
        if e.get('life',0)==0: continue
        t=e['t']*TICK; w=int(t//W); n=e['e']; p=e['p']
        sand_last[w]=e['sand']*TICK
        if n=='years_changed' and p['delta']>0: b[w]['years']+=p['delta']; ysrc[w][p['source']]+=p['delta']
        elif n=='currency_changed':
            if p['delta']>0: b[w][p['currency']+'+']+=p['delta']
            else: spend[w][p['source'].split(':')[0]]+=-p['delta'] if p['currency']=='blood' else 0
        elif n=='tribute_demanded': trib[w]=(p['blood'],p['souls'])
        elif n=='sand_added': b[w]['sand+']+=p.get('amount_s',p.get('seconds',p.get('delta',0)) or 0)
        elif n=='kill_bonus_capped': b[w]['capped']+=1
    for w in sorted(b):
        r=b[w]
        print('%3d-%3d min'%(w*W//60,(w+1)*W//60), 'Lata/min %.1f'%(r['years']/(W/60)), 'Krew+/min %d'%(r['blood+']/(W/60)), 'Dusze+/min %d'%(r['souls+']/(W/60)),
              'piasek %d s'%sand_last.get(w,0), 'Danina', trib.get(w), 'Lata zr.', dict(ysrc[w].most_common(3)), 'Krew wyd.', dict(spend[w].most_common(3)))
series(sys.argv[1])
