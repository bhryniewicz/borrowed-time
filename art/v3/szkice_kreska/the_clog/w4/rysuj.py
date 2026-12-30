"""Zator, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#1f1420', '#49303f', '#74505d'), 2: ('#2b1820', '#6b434b', '#9d6f6c'), 3: ('#0a080d', '#100c13', '#19121c'), 4: ('#191a24', '#3a3b48', '#74737e')}
AKC = ('#14246e', '#2f66d8', '#86bcff', '#eef8ff')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(150, 790, 205), (350, 315, 130)], poswiata=1.0, podswietl=1.05, bruzdy=(1,)); f.save(D+'/figura.png'); print(f.size)
