import json,re,os,shutil,numpy as np
from PIL import Image
import sys
A=sys.argv[1]+'/'; D='assets/anim/boss/triple_seven/'; ID='boss_fig_triple_seven'
T=json.load(open(A+'tasmy.json')); W,H,AX,AY=576,400,288,390
fr=lambda s,i:Image.open(A+f'{ID}_{s}.png').crop((i*W,0,i*W+W,H))
DUR={'die':[2 if k in (18,19,20) else 1 for k in range(28)]}
# tasmy
for s in T: shutil.copyfile(A+f'{ID}_{s}.png',D+f'{ID}_{s}.png')
# tres
names=list(T); L=[f'[gd_resource type="SpriteFrames" load_steps={1+len(T)+sum(t["frames"] for t in T.values())} format=3]\n']
L+=[f'[ext_resource type="Texture2D" path="res://{D}{ID}_{s}.png" id="{k+1}"]' for k,s in enumerate(names)]+['']
n=0; an=[]
for k,s in enumerate(names):
    f=[]
    for i in range(T[s]['frames']):
        n+=1; L+=[f'[sub_resource type="AtlasTexture" id="AtlasTexture_{n}"]',f'atlas = ExtResource("{k+1}")',f'region = Rect2({i*W}, 0, {W}, {H})','filter_clip = true','']
        f.append('{\n"duration": %.1f,\n"texture": SubResource("AtlasTexture_%d")\n}'%(DUR.get(s,[1]*99)[i],n))
    an.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}'%(', '.join(f),str(T[s]['loop']).lower(),ID,s,float(T[s]['fps'])))
L+=['[resource]','animations = ['+', '.join(an)+']']
open(D+'triple_seven.tres','w').write('\n'.join(L)+'\n')
# sprite spoczynkowy: ta sama skala co tasmy (0.816 px ekranu na px tasmy, ZOOM 2.5); szerokosc kadru jak dotad
p='assets/sprites/v3/cellar/boss_fig_triple_seven.png'; idle=fr('idle',0); bb=idle.getbbox(); im=idle.crop(bb); FH=bb[3]-bb[1]
print('idle0',bb,'stopy',AY,'dol',bb[3]); h=round(FH*.816/2.5); FIG=round(h*2.5/.816,1); k=h/im.height
im=im.convert('RGBa').resize((round(im.width*k),h),Image.LANCZOS).convert('RGBA'); a=np.asarray(im).copy()
for yy in (0,-1): a[yy,a.shape[1]//2,3]=max(a[yy,a.shape[1]//2,3],2)
o=Image.new('RGBA',(172,h)); assert im.width<=172,(im.size); o.paste(Image.fromarray(a),(round(86-(AX-bb[0])*k),0)); print('sprite',o.getbbox(),'figure_h',FIG); assert o.getbbox()[3]-o.getbbox()[1]==h; o.save(p,optimize=True)
# manifest punktowo
SRC='three.js: art/v3/three/boss_figures/triple_seven_v4/ (żywy automat z ilustracji, wariant A, 29.12.2026)'
N=dict(idle='ciężki oddech na sprężynach, prawy bęben kręci się i staje, lampki, mrugnięcia',walk='kolebie się z krawędzi na krawędź i siada z hukiem, bębny przeskakują od wstrząsu; ruch symetryczny (no_flip)',
 attack='cios: dźwignia w dół, bieg bębnów, podskok; hit_frame = 777, uderzenie o posadzkę i wypłata żetonów',hit='trafienie: szarpnięcie, bębny wybite z zapadek, kapelusz podskakuje',
 die='śmierć: rozbieg i wybuch, bębny, belka, kula i kapelusz odpadają, skrzynia siada w harmonijkę (hit_frame = o posadzkę), popiół')
tx=open('data/assets.json').read().split('\n'); c=0
for i,l in enumerate(tx):
    q=re.match(r'\s*\{"id": "(boss_fig_triple_seven(?:_(\w+))?)"',l)
    if not q: continue
    e=json.loads(l.strip().rstrip(',')); s=q[2]; e['source']=SRC; e['status']='placeholder'
    if not s: e['size']=[172,h]
    if s:
        t=T[s]; e.pop('loop_px',0); e.update(size=[W,H],anchor=[AX,AY],figure_h=FIG,frames=t['frames'],fps=t['fps'],loop=t['loop'],durations=DUR.get(s,[1]*t['frames']),hit_frame=t['hit_frame'],note=N[s])
    tx[i]='    '+json.dumps(e,ensure_ascii=False)+(',' if l.rstrip().endswith(',') else ''); c+=1
assert c==6; s='\n'.join(tx); json.loads(s); open('data/assets.json','w').write(s)
