import json,sys,collections,glob,os,statistics as st
TICK=0.05
ROUTINE={'place_victim','begin_life','tear_envelope','reveal_all','take_envelope','alembic_collect','continue_unlock',
 'close_screen','open_screen','continue_end','dismiss'}
def analyse(path):
    acts=[];end=0;place=0
    for ln in open(path):
        e=json.loads(ln)
        if e.get('life',0)==0: continue
        end=max(end,e['t'])
        if e['e']=='action' and e['p'].get('ok'):
            i=e['p']['id']
            if i=='place_victim': place+=1
            if i not in ROUTINE: acts.append(e['t']*TICK)
    L=end*TICK
    if L<=0: return None
    # momenty decyzji: akcje w odstępie <= 3 s = jeden moment
    mom=[]
    for t in sorted(acts):
        if not mom or t-mom[-1][-1]>3: mom.append([t])
        else: mom[-1].append(t)
    starts=[m[0] for m in mom]; ends=[m[-1] for m in mom]
    gaps=[]; prev=0
    for s,e2 in zip(starts,ends):
        gaps.append(s-prev); prev=e2
    gaps.append(L-prev)
    dead=lambda th: sum(g for g in gaps if g>th)/L
    late=[g for s,g in zip([0]+ends,gaps) if s>300]
    return dict(L=L, mom_per_min=len(mom)/(L/60), dead20=dead(20), dead30=dead(30), dead60=dead(60),
                gap_med=st.median(gaps), gap_p90=sorted(gaps)[int(0.9*len(gaps))], place_per_min=place/(L/60))
if __name__=='__main__':
    rows=collections.defaultdict(list)
    for p in glob.glob(sys.argv[1]+'/*.jsonl'):
        r=analyse(p)
        if not r: continue
        n=os.path.basename(p); parts=n.split('__')
        meta=parts[0]; ch=parts[1]; bot=parts[2]
        rows[(meta,bot)].append(r)
    for k in sorted(rows):
        v=rows[k]; f=lambda x: round(st.median([r[x] for r in v]),3)
        print(k, len(v), {x:f(x) for x in ['L','mom_per_min','dead20','dead30','dead60','gap_med','gap_p90','place_per_min']})
