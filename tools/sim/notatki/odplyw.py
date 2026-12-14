import json,glob,collections,sys
for bot in ['krwawy','duszny','pol-na-pol']:
  for var in sys.argv[2:]:
    acc=collections.Counter(); n=0; L=0
    for p in glob.glob(sys.argv[1]%bot+'/zdarzenia/%s__condemned__%s__*.jsonl'%(var,bot)):
        n+=1; end=0
        for ln in open(p):
            e=json.loads(ln)
            if e.get('life',0)==0: continue
            end=max(end,e['t'])
            if e['e']=='sand_removed':
                s=e['p'].get('source',''); s=s.split('#')[0]
                acc[s]+=e['p'].get('amount_s',0)
        L+=end*0.05
    print(bot,var,'n',n,'zycie sr %.0f'%(L/n), {k:round(v/n) for k,v in acc.most_common(8)})
