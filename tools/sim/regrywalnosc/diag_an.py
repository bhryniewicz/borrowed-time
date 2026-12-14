import json,sys,collections,statistics as st,itertools
w=json.load(open(sys.argv[1])); R=w['wiersze']
for r in R: r['meta']=r['variant'].split(',')[0].replace('meta=','')
g=collections.defaultdict(list)
for r in R: g[(r['meta'],r['character'],r['bot'])].append(r)
med=lambda v: st.median(v) if v else 0
def q(v):
    v=sorted(v); n=len(v); return v[n//4], v[(3*n)//4]
MACH=[k for k in R[0] if False]
mk=sorted({k for r in R for k in r if k.startswith('machines_built_by_def.')})
print('== 1. komórki: życie min | Lata | wygrane | Blizny | CV życia | Jaccard Maszyn między seedami | auto')
rank=collections.defaultdict(dict)
for k in sorted(g):
    v=g[k]; L=[r['life_length_s'] for r in v]; Y=[r.get('years_peak',0) or 0 for r in v]
    W=sum(1 for r in v if r.get('won')); S=[r.get('scars_per_life',0) or 0 for r in v]
    sets=[frozenset(m for m in mk if (r.get(m) or 0)>0) for r in v]
    jac=[len(a&b)/len(a|b) if a|b else 1 for a,b in itertools.combinations(sets,2)]
    cv=st.pstdev(L)/st.mean(L)
    rank[(k[0],k[1])][k[2]]=(med(Y),W,med(L))
    print(k, 'L %.1f [%.1f-%.1f]'%(med(L)/60,q(L)[0]/60,q(L)[1]/60), 'Y %.0f [%s-%s]'%(med(Y),*q(Y)), 'W %d/%d'%(W,len(v)), 'S %.0f'%med(S),
          'CV %.2f'%cv, 'J %.2f'%med(jac), 'auto %.2f'%med([r.get('automation_share') or 0 for r in v]))
print('== 2. ranking stylów (wg Lat, potem życia) per postać')
for (m,c),d in sorted(rank.items()):
    order=sorted(d,key=lambda b:(-d[b][1],-d[b][0],-d[b][2]))
    print(m,c,' > '.join('%s(%.0fL,%dW,%.1fm)'%(b,d[b][0],d[b][1],d[b][2]/60) for b in order))
print('== 3. postać vs Skazaniec (pary seedów): życie, Lata; udział rodzin')
for m in sorted({r['meta'] for r in R}):
  for b in sorted({r['bot'] for r in R}):
    base={r['seed']:r for r in g[(m,'condemned',b)]}
    out=[]
    for c in ['butcher','penitent','gambler','clockmaker']:
        rl=[r['life_length_s']/base[r['seed']]['life_length_s'] for r in g[(m,c,b)] if r['seed'] in base]
        fam=med([r.get('family_share.share_verdict') or 0 for r in g[(m,c,b)]]) - med([r.get('family_share.share_verdict') or 0 for r in base.values()])
        out.append('%s ×%.2f ΔWyrok %+.2f'%(c,med(rl),fam))
    print(m,b,'|'.join(out))
print('== 4. Maszyny zbudowane (udział żyć z ≥1) per meta×bot')
for m in sorted({r['meta'] for r in R}):
  for b in sorted({r['bot'] for r in R}):
    v=[r for r in R if r['meta']==m and r['bot']==b]
    print(m,b,{x.split('.')[1]:round(sum(1 for r in v if (r.get(x) or 0)>0)/len(v),2) for x in mk})
print('== 5. Kajdany wybrane (suma) i Koperty, rodziny')
sk=sorted({k for r in R for k in r if k.startswith('shackles_by_id.')})
for m in sorted({r['meta'] for r in R}):
    v=[r for r in R if r['meta']==m]
    print(m,'Kajdany',{x.split('.')[1]:sum(r.get(x) or 0 for r in v) for x in sk}, 'życia z Kajdanami',sum(1 for r in v if any((r.get(x) or 0)>0 for x in sk)),'/',len(v))
    ek=sorted({k for r in R for k in r if k.startswith('envelopes_bought_by_kind.')})
    print(m,'Koperty',{x.split('.')[1]:sum(r.get(x) or 0 for r in v) for x in ek})
for m in sorted({r['meta'] for r in R}):
  for b in sorted({r['bot'] for r in R}):
    v=[r for r in R if r['meta']==m and r['bot']==b]
    print(m,b,'rodziny W/P/T %.2f/%.2f/%.2f'%tuple(med([r.get('family_share.share_'+f) or 0 for r in v]) for f in ['verdict','penance','trial']),
      'ocaleni', {k.split('.')[1]:round(med([r.get(k) or 0 for r in v]),2) for k in ['survivor_choice_share.choir','survivor_choice_share.alembic','survivor_choice_share.recruit','survivor_choice_share.auto_alembic','survivor_choice_share.auto_choir']},
      'drzewko', {k.split('.')[1]:round(med([r.get(k) or 0 for r in v]),2) for k in ['upgrade_share_by_branch.drive','upgrade_share_by_branch.floor','upgrade_share_by_branch.hook','upgrade_share_by_branch.spring']})
