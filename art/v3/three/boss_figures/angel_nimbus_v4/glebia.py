#!/usr/bin/env python3
"""Plansza bossa bez przemalowania (koncept autora dociągnięty do 1672×941) i mapa głębi do paralaksy. python3 glebia.py <boss_splash_angel_nimbus.png> <…_depth.png>"""
import os, sys
import cv2, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + '/../../../boss_splash')
from gen_splash import depth
B = [(780, 180), (840, 115), (960, 110), (1010, 210), (1080, 200), (1340, 240), (1400, 380), (1330, 470), (1150, 510), (1030, 420), (1070, 520), (1300, 610), (1500, 740), (1460, 800), (1220, 740), (1130, 650), (1180, 860), (560, 900), (500, 800), (700, 600), (740, 500), (560, 480), (300, 330), (190, 140), (420, 30), (600, 20), (700, 130), (730, 250)]
im = cv2.imread(HERE + '/ilustracja_autora.png'); cv2.imwrite(sys.argv[1], cv2.resize(im, (1672, round(im.shape[0] * 1672 / im.shape[1])), interpolation=cv2.INTER_LANCZOS4)[:941]); cv2.imwrite(sys.argv[2], np.uint8(depth(B) * 255))
