import json,glob,os,sys,collections,itertools,statistics as st
D=sys.argv[1]
by=collections.defaultdict(list)
for p in glob.glob(D+'/*.jsonl'):
    n=os.path.basename(p).split('__'); key=(n[0].replace('meta=','').replace('_baza',''),n[2])
    cards=collections.Counter(); sch=set(); sh=set(); demon=collections.Counter(); rare=0; marked=0
    for ln in open(p):
        e=json.loads(ln)
        if e.get('life',0)==0: continue
        x=e['e'];q=e['p']
        if x=='card_revealed': cards[q['card']]+=1
        elif x=='schematic_offer_shown': sch|=set(map(str,q.get('options',q.get('schematics',[])) or []))
        elif x=='shackle_offer': sh|=set(map(str,q.get('options',q.get('cards',[])) or []))
        elif x=='demon_offer_shown': demon[str(q.get('kind',q.get('offer','?')))]+=1
        elif x=='victim_arrived':
            rare+= 1 if q.get('rare') else 0; marked+=1 if q.get('marked') else 0
    by[key].append(dict(cards=cards,sch=sch,sh=sh,demon=demon,rare=rare,marked=marked))
for k in sorted(by):
    v=by[k]
    J=lambda f: st.median([len(f(a)&f(b))/len(f(a)|f(b)) if f(a)|f(b) else 1 for a,b in itertools.combinations(v,2)])
    top=collections.Counter()
    for r in v: top.update(r['cards'])
    tot=sum(top.values())
    print(k,len(v),'Jaccard kart %.2f'%J(lambda r:set(r['cards'])),'unikalne karty/życie %.0f'%st.median([len(r['cards']) for r in v]),
      'top3 kart %.0f%%'%(100*sum(c for _,c in top.most_common(3))/max(1,tot)), 'Kajdany oferty J %.2f'%J(lambda r:r['sh']), 'oferty demona/życie %.0f'%st.median([sum(r['demon'].values()) for r in v]),
      'Naznaczeni/życie %.0f'%st.median([r['marked'] for r in v]))
f=glob.glob(D+'/*.jsonl')[0]
for ln in open(f):
    if '"shackle_offer"' in ln or '"demon_offer_shown"' in ln or '"schematic_offer_shown"' in ln: print(ln[:300]); 
