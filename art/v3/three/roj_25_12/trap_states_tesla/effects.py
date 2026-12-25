"""Pęknięcia, iskry i dym na komórkach 120×120; współrzędne (x, y) od lewego-górnego rogu kadru."""
import numpy as np


def fear_damaged(cv, p, m):
    cr = m == 3
    cv.crack((80, 43), (75, 50), (78, 55), (73, 61), (76, 67), on=cr, light="bone")
    cv.crack((75, 50), (69, 54), (70, 59), on=cr, light="bone")
    cv.crack((40, 47), (45, 53), (42, 58), (47, 64), on=cr, light="bone")
    cv.crack((62, 22), (59, 27), (62, 32), on=m == 10, light=None, dark="panel")
    cv.crack((94, 103), (91, 107), (95, 112), (92, 119), on=m == 2)
    cv.crack((29, 104), (33, 108), (30, 111), (34, 119), on=m == 2)
    cv.crack((25, 62), (29, 67), (26, 72), (30, 79), on=m == 1)
    cv.smoke((109, 56, 3), (112, 50, 4), (109, 43, 4.6))
    cv.spark((84, 48), (88, 51), (86, 55), (91, 57), (93, 62), (97, 66), dots=((82, 52), (90, 52), (95, 58), (91, 67), (99, 71)))


def fear_broken(cv, p, m):
    cv.crack((72, 57), (69, 64), (62, 68), (63, 76), (55, 80), on=m == 3, light="bone")
    cv.crack((69, 64), (75, 70), (73, 76), on=m == 3, light="bone")
    cv.crack((62, 28), (59, 33), (62, 40), on=m == 10, light=None, dark="panel")
    cv.crack((92, 103), (89, 107), (95, 112), (91, 119), on=m == 2)
    cv.crack((28, 103), (33, 108), (30, 112), (37, 119), on=m == 2)
    cv.crack((26, 24), (30, 30), (27, 34), (31, 39), on=m == 1)
    cv.crack((24, 60), (29, 67), (26, 73), (30, 80), on=m == 1)
    cv.crack((79, 58), (85, 65), (81, 71), (86, 78), on=m == 1)
    cv.smoke((45, 87, 3), (42, 80, 3.6), (45, 73, 4.2), (41, 65, 4))


def light_damaged(cv, p, m):
    gl = np.isin(m, (5, 6, 7))
    cv.crack((56, 28), (60, 34), (57, 39), (62, 46), on=gl, light="bone")
    cv.crack((60, 34), (65, 36), on=gl, light="bone")
    cv.crack((42, 26), (46, 32), (43, 38), (48, 44), on=gl, light="bone-shade")
    cv.crack((75, 36), (78, 41), (75, 46), on=gl, light="bone")
    cv.crack((27, 78), (30, 82), (28, 87), on=m == 11, light=None, dark="panel")
    cv.crack((81, 82), (84, 87), (81, 92), (84, 97), on=m == 12, light="bone")
    cv.crack((62, 106), (66, 110), (62, 114), (65, 119), on=np.isin(m, (1, 2)))
    cv.crack((31, 101), (35, 106), (32, 111), (36, 118), on=np.isin(m, (1, 2)))
    cv.smoke((72, 25, 3), (75, 18, 4), (71, 10, 4.8))
    cv.spark((75, 75), (77, 71), (73, 70), (72, 66), (68, 65), dots=((79, 77), (71, 75), (80, 70)))
    cv.spark((75, 76), (73, 79), (76, 82), (74, 85), dots=((78, 84), (71, 82)))


def light_broken(cv, p, m):
    gl = np.isin(m, (5, 6, 7))
    st = np.isin(m, (1, 2))
    cv.crack((58, 72), (55, 79), (60, 84), (56, 92), on=gl, light="bone-shade")
    cv.crack((68, 78), (72, 84), (68, 89), (73, 95), on=gl, light="bone")
    cv.crack((22, 85), (26, 89), (24, 94), on=m == 11, light=None, dark="panel")
    cv.crack((52, 101), (48, 107), (53, 112), (49, 119), on=st)
    cv.crack((74, 103), (70, 108), (75, 112), (72, 118), on=st)
    cv.crack((45, 50), (50, 54), (47, 59), on=st)
    cv.smoke((49, 46, 2.6), (52, 39, 3.6), (48, 31, 4.4))


def sigil_damaged(cv, p, m):
    cv.crack((25, 48), (30, 52), (27, 57), (33, 62), on=m == "glass", light="bone", dark="scab-deep")
    cv.crack((30, 52), (35, 49), on=m == "glass", light="bone", dark="scab-deep")
    cv.crack((69, 29), (74, 35), (70, 40), (75, 47), on=m == "lens", light="flesh")
    cv.crack((74, 35), (78, 33), on=m == "lens", light="flesh")
    cv.crack((52, 22), (56, 28), (52, 33), (57, 39), on=m == "horn")
    cv.crack((47, 58), (52, 63), (48, 68), (53, 74), on=m == "stone")
    cv.crack((28, 86), (32, 92), (29, 97), (34, 104), on=m == "stone")
    cv.crack((72, 88), (76, 95), (73, 101), (77, 107), on=m == "stone")
    cv.smoke((48, 24, 3), (45, 17, 4), (49, 9, 4.6))
    cv.spark((15, 72), (18, 69), (16, 65), (20, 62), (18, 58), dots=((22, 58), (13, 63), (23, 66)))
    cv.spark((9, 75), (6, 72), (8, 68), (4, 65), dots=((3, 70), (10, 64)))


def sigil_broken(cv, p, m):
    cv.crack((92, 90), (97, 95), (93, 99), (99, 105), on=m == "lens", light="flesh")
    cv.crack((97, 95), (101, 92), on=m == "lens", light="flesh")
    cv.crack((69, 85), (74, 91), (70, 96), (77, 102), on=m == "horn")
    cv.crack((107, 78), (104, 84), (108, 90), on=np.isin(m, ("throat", "rim")))
    cv.crack((47, 58), (52, 63), (48, 68), (53, 74), on=m == "stone")
    cv.crack((66, 57), (63, 63), (67, 69), on=m == "stone")
    cv.crack((40, 86), (44, 91), (40, 97), on=m == "stone")
    cv.smoke((29, 47, 2.6), (32, 40, 3.6), (28, 32, 4.4))


def clock_damaged(cv, p, m):
    d = m == 5
    cv.crack((74, 41), (69, 45), (70, 50), (64, 53), (58, 47), (55, 40), on=d, light=None)
    cv.crack((64, 53), (67, 59), (64, 66), on=d, light=None)
    cv.crack((69, 45), (64, 42), (65, 38), on=d, light=None)
    cv.crack((92, 68), (96, 73), (93, 78), (97, 84), (94, 89), on=m == 8, light="bone")
    cv.crack((34, 102), (39, 106), (35, 110), (40, 115), on=m == 1)
    cv.crack((80, 104), (76, 108), (81, 112), on=m == 1)
    cv.crack((42, 66), (46, 72), (43, 78), on=m == 2)
    cv.smoke((97, 40, 2.8), (100, 33, 3.8), (96, 25, 4.6))
    cv.spark((74, 8), (78, 11), (76, 15), (81, 18), (79, 23), (80, 27), dots=((83, 13), (85, 22), (74, 20), (76, 27)))


def clock_broken(cv, p, m):
    d = m == 5
    cv.crack((54, 38), (57, 44), (53, 49), (47, 51), (41, 48), on=d, light=None)
    cv.crack((57, 44), (63, 43), (68, 39), on=d, light=None)
    cv.crack((53, 49), (52, 56), (47, 62), on=d, light=None)
    cv.crack((40, 104), (45, 108), (42, 112), (47, 117), on=m == 1)
    cv.crack((37, 74), (42, 80), (38, 86), (42, 91), on=m == 2)
    cv.crack((81, 68), (85, 74), (81, 80), (86, 86), on=m == 2)
    cv.smoke((60, 24, 2.6), (63, 17, 3.6), (59, 9, 4.4))


EFFECTS = {"fear_condenser": {"damaged": fear_damaged, "broken": fear_broken},
           "sacred_light": {"damaged": light_damaged, "broken": light_broken},
           "sigil_projector": {"damaged": sigil_damaged, "broken": sigil_broken},
           "penance_clock": {"damaged": clock_damaged, "broken": clock_broken}}
