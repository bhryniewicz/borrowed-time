"""Pan Nadgodzina, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#181729', '#2f2f50', '#57587f'), 2: ('#1a1d2e', '#343c54', '#5c6884'), 3: ('#08080f', '#0c0d18', '#141828'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 9: ('#101426',)*3}
AKC = ('#14285e', '#2c62cc', '#7ab6ff', '#d4ecff')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(205, 985, 180), (40, 440, 125)], poswiata=1.05, podswietl=1.05); f.save(D+'/figura.png'); print(f.size)
