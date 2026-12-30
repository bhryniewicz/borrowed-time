"""jak ../narzedzia/w_grze.py, ale bez odbicia (siodemki)"""
import sys, os; S='/tmp/claude-0/s/944135267093/scratchpad'; sys.dont_write_bytecode=True; sys.path.insert(0,S+'/p57_szkice')
from kreska import w_sali; from PIL import Image
D=os.path.dirname(os.path.abspath(__file__)); im=Image.open(D+'/figura.png'); a=w_sali(im,345,okno=(395,335,1215,875),powiek=1.6,odbij=False); g=Image.new('RGB',im.size,(58,54,66)); g.paste(im,(0,0),im); g.thumbnail((1300,a.height)); o=Image.new('RGB',(a.width+g.width,a.height)); o.paste(g,(0,0)); o.paste(a,(g.width,0)); o.save(D+'/_gra.png'); print(o.size)
