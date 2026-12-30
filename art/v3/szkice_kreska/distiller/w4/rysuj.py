"""Glowny destylator, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#1e1324', '#432a42', '#6d4a61'), 3: ('#0a080f', '#0f0c15', '#17111f'), 4: ('#191b24', '#3a3d49', '#74767e'), 5: ('#2c1c1e', '#66443a', '#a37d5e'), 8: ('#0f2620', '#1b4334', '#39705a'), 10: ('#8fc9a0',)*3, 11: ('#4fcf60',)*3}
AKC = ('#0f4226', '#2c9e46', '#8df27c', '#eaffc6')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(176, 560, 215), (214, 1200, 120)], poswiata=1.05, podswietl=1.05, bez_linii=(3, 8, 10, 11), bruzdy=(1,)); f.save(D+'/figura.png'); print(f.size)
