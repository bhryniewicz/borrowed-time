"""fragment.json (opis dla scalajacego) + kopia PNG do assets."""
import sys, json, shutil
D,A=sys.argv[1:3]; J=json.load(open(D+'tusz.json')); P='assets/sprites/v3/roj/tut_point_b_'
def e(n,size,**k): return dict(id='tut_point_b_'+n,file=P+n+'.png',size=size,display_scale=1.0,filter='linear',category='Samouczek',status='placeholder',source='art/v3/three/roj_25_12/tut_point_b/',**k)
fr=[e('hand',[880,272],frames=1,tip=[24,226],pivot=[24,226],wrist=[254,157],note='Stalowka w lewo; rekaw do prawej krawedzi pliku. Obracac wokol tip; wejscie z lewej = odbicie w poziomie.'),
 e('tap',[352,272],frames=8,fps=14,loop=False,hit_frame=4,tip=[24,226],wrist=[254,157],overlay_region=[0,0,352,272],note='Podmienia lewe 352 px tut_point_b_hand (szew identyczny piksel w piksel, klatka 0 = reka). Pod spodem rysowac reke tylko od x=352.')]
row={}
for i,(k,q) in enumerate(J['ring'].items()):
    row[k]=dict(row=i,y=q['y'],frame=q['frame'],hole=q['hole'],nib=q['nib'])
fr.append(e('ring',[4800,sum(q['y'] and q['frame'][1] or q['frame'][1] for q in J['ring'].values())],frames=10,fps=20,loop=False,hold_frame=9,variants=row,note='Trzy petle w wierszach; klatka n: Rect2(n*frame.x, y, frame.x, frame.y), srodek klatki = srodek celu. hole = wolne pole wewnatrz, nib[n] = gdzie stoi stalowka. Kolor kosci z ciemnym podkladem; na druku modulate Pal.BLOOD.'))
a=J['arrow']; fr.append(e('arrow',a['frame'],frames=1,tip=a['tip'],tail=a['tail']))
c=J['check']; fr.append(e('check',c['frame'],frames=c['frames'],fps=18,loop=False,hold_frame=6,note='Klatka 0 = pusta kratka (stan zadania), 1-6 rysuja ptaszka. Na papier.'))
n=J['note']; fr.append(e('note',n['size'],frames=1,patch_margin=n['patch'],axis_stretch='tile',min_size=[160,110],content_margin=n['content'],note='Srodek 400x128 jest okresowy: NinePatchRect AXIS_STRETCH_MODE_TILE w obu osiach. Cien w pliku.'))
json.dump(dict(variant='tut_point_b',assets=fr),open(D+'fragment.json','w'),indent=1,ensure_ascii=False)
for f in fr: shutil.copy(D+f['id']+'.png',A)
