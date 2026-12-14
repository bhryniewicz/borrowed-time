import json,glob,collections,sys
d=sys.argv[1]
for bot in ['krwawy','duszny','pol-na-pol']:
    for var in ['baza']:
        arr=collections.Counter(); loot=collections.Counter(); n=collections.Counter(); fam=collections.Counter()
        for p in glob.glob(d%bot+'/zdarzenia/%s__condemned__%s__*.jsonl'%(var,bot)):
            for ln in open(p):
                e=json.loads(ln)
                if e.get('life',0)==0: continue
                if e['e']=='victim_arrived': arr[e['p'].get('weight')]+=1
                if e['e'] in('victim_died','victim_spared'):
                    w=e['p'].get('weight',''); w='special' if w.startswith('special') else w
                    v=e['p'].get('blood',0)+e['p'].get('souls',0); loot[w]+=v; n[w]+=1
                    zero = v==0
                    fam[(e['p'].get('family'), 'zero' if zero else 'ok')]+=1
        A=sum(arr.values()); L=sum(loot.values()); N=sum(n.values())
        print(bot, 'przyjscia', {k:round(v/A,3) for k,v in arr.most_common()})
        print('   udzial lupu', {k:round(v/L,3) for k,v in loot.most_common()})
        print('   udzial polozonych', {k:round(v/N,3) for k,v in n.most_common()})
        print('   zero-lup', round(sum(v for k,v in fam.items() if k[1]=='zero')/N,3), dict(fam))
