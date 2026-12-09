#!/usr/bin/env python3
"""Fundo largo do bar: o fundo de 216 px no meio e o bar continuando pros lados
(tela deitada no PC/tablet e tablet em pé). Mesma parede, mesma mesa, mesmo chão,
com coisas novas nos lados: porta, crânio de boi, janela com chuva, arandelas, relógio,
prateleiras e tralha em cima da mesa.

Coordenadas "locais" = as do fundo de 216 (o centro); o lado esquerdo tem x negativo.
"""
import math, random, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arte import P, nova, stamp, contorno, elipse, poli, ret, linha, dither, salvar, SOMBRA, ARTE, CAVEIRA
from cenario import fundo, LW, LH, MESA_Y0, MESA_Y1
from PIL import Image

LADO = 360                 # quanto o bar continua pra cada lado
WL = LW + 2 * LADO          # 936


class Tela:
    """Desenha em coordenadas locais (x do fundo de 216) numa imagem larga."""
    def __init__(self, img):
        self.img = img
        self.px = img.load()

    def p(self, x, y, c):
        X = x + LADO
        if 0 <= X < WL and 0 <= y < LH: self.px[X, y] = c

    def g(self, x, y):
        return self.px[x + LADO, y]

    def ret(self, x0, y0, x1, y1, c):
        ret(self.img, (x0 + LADO, y0, x1 + LADO, y1), c)

    def elipse(self, x0, y0, x1, y1, c):
        elipse(self.img, (x0 + LADO, y0, x1 + LADO, y1), c)

    def poli(self, pts, c):
        poli(self.img, [(x + LADO, y) for x, y in pts], c)

    def linha(self, pts, c):
        linha(self.img, [(x + LADO, y) for x, y in pts], c)

    def cola(self, spr, x, y):
        self.img.alpha_composite(spr, (x + LADO, y))

    def carimbo(self, art, x, y, cores, flip=False):
        stamp(self.img, art, x + LADO, y, cores, flip)


def _base(t):
    """Parede, mesa e chão com as mesmas fórmulas do fundo de 216, estendidas."""
    rnd = random.Random(11)
    for x in range(-LADO, LW + LADO):
        if 0 <= x < LW: continue
        tab = x // 18
        base = ['m1', 'k5', 'm1', 'k5', 'm2', 'k5'][tab % 6]
        for y in range(LH):
            if y < 12:
                c = P['k2']
            elif y < MESA_Y0 + 4:
                c = P[base]
                if x % 18 == 0: c = P['k3']
                elif x % 18 == 1: c = P['k4']
                elif (y * 7 + tab * 13) % 23 == 0 and rnd.random() < .7: c = SOMBRA.get(P[base], P[base])
            else:
                c = P['k2']
            t.p(x, y, c)
    # nós da madeira dos lados
    for _ in range(40):
        x = rnd.choice([rnd.randrange(-LADO + 4, -4), rnd.randrange(LW + 4, LW + LADO - 4)])
        y = rnd.randrange(16, MESA_Y0 - 4)
        t.elipse(x - 1, y - 2, x + 1, y + 2, P['k3'])
    # vinheta da parede igual à do meio (mesmo centro): os lados ficam na meia-luz
    for x in range(-LADO, LW + LADO):
        if 0 <= x < LW: continue
        for y in range(12, MESA_Y0 + 4):
            d = math.hypot((x - 150) / 130, (y - 50) / 80)
            c = t.g(x, y)
            if d > .75 and (d > .95 or dither(x, y, (d - .75) / .2)):
                c = SOMBRA.get(c, c)
            if d > 1.05 and dither(x, y, .5):
                c = SOMBRA.get(c, c)
            t.p(x, y, c)
    # mesa comprida: a madeira continua, o feltro fica só no meio
    for x in range(-LADO, LW + LADO):
        if 0 <= x < LW: continue
        for y in range(MESA_Y0, MESA_Y1 + 1):
            c = P['m1'] if (x * 3 + y * 11) % 17 == 0 else P['m2']
            if y in (MESA_Y0, MESA_Y0 + 1): c = P['m4']
            if y in (MESA_Y1 - 1, MESA_Y1): c = P['k']
            t.p(x, y, c)
        # tábuas da mesa (emendas a cada 40 px)
        if x % 40 == 0:
            for y in range(MESA_Y0 + 2, MESA_Y1 - 1): t.p(x, y, P['m1'])
        for y in range(MESA_Y1 + 1, LH):
            c = P['k2'] if (x // 24 + y // 6) % 2 else P['k3']
            if y % 6 == 0: c = P['k']
            t.p(x, y, c)
    # sombra do tampo nas bordas de longe (escurece rumo às pontas)
    for x in range(-LADO, LW + LADO):
        if 0 <= x < LW: continue
        dist = (-x if x < 0 else x - LW + 1) / LADO
        for y in range(MESA_Y0 + 2, LH):
            c = t.g(x, y)
            if dither(x, y, dist * .9): c = SOMBRA.get(c, c)
            t.p(x, y, c)


def _garrafas(t, x0, y_prat, lista):
    for dx, c0, c1, h in lista:
        x = x0 + dx
        y1 = y_prat - 1
        y0 = y1 - h
        t.ret(x, y0 + 6, x + 5, y1, P[c0])
        t.ret(x + 3, y0 + 6, x + 4, y1, P[c1])
        t.ret(x + 1, y0, x + 3, y0 + 6, P[c0])
        t.p(x + 2, y0 + 1, P[c1])
        t.ret(x + 1, y0 + 11, x + 4, y0 + 14, P['o2'])
        t.p(x + 4, y0 + 8, P['o5'])
        for yy in range(y0 + 6, y1 + 1): t.p(x - 1, yy, P['k'])


def _prateleira(t, x0, x1, y):
    t.ret(x0, y, x1, y + 3, P['m3'])
    t.linha([(x0, y), (x1, y)], P['m4'])
    t.linha([(x0, y + 4), (x1, y + 4)], P['k'])
    for bx in (x0 + 6, x1 - 6):
        t.poli([(bx, y + 4), (bx + 2, y + 4), (bx + 2, y + 10), (bx - 3, y + 5)], P['m2'])


def _arandela(t, x, y):
    """Vela num suporte de ferro na parede; a chama em (x+2, y-3)."""
    t.ret(x - 2, y + 8, x + 6, y + 9, P['k4'])
    t.linha([(x + 2, y + 9), (x + 2, y + 14)], P['k4'])
    t.ret(x + 1, y + 14, x + 3, y + 15, P['k4'])
    t.ret(x, y, x + 4, y + 7, P['o4'])
    t.linha([(x + 4, y), (x + 4, y + 7)], P['o2'])
    t.p(x, y + 3, P['o5']); t.p(x, y + 4, P['o5'])
    t.p(x + 2, y - 1, P['k'])
    t.p(x + 2, y - 2, P['r5']); t.p(x + 2, y - 3, P['g5']); t.p(x + 1, y - 2, P['r4']); t.p(x + 3, y - 2, P['r4'])
    t.p(x + 2, y - 4, P['r6'])


def _porta(t, x0, y0):
    w, h = 46, 98
    t.ret(x0 - 3, y0 - 3, x0 + w + 2, y0 + h, P['k3'])
    t.ret(x0 - 2, y0 - 2, x0 + w + 1, y0 - 1, P['m2'])
    t.ret(x0, y0, x0 + w - 1, y0 + h, P['m1'])
    for x in range(x0, x0 + w):
        if (x - x0) % 9 == 0: t.linha([(x, y0), (x, y0 + h)], P['k4'])
    for yy in (y0 + 30, y0 + 70):
        t.ret(x0, yy, x0 + w - 1, yy + 3, P['m2'])
        t.linha([(x0, yy + 4), (x0 + w - 1, yy + 4)], P['k4'])
    # janelinha com grade
    t.ret(x0 + 13, y0 + 8, x0 + 32, y0 + 22, P['k'])
    t.ret(x0 + 14, y0 + 9, x0 + 31, y0 + 21, P['b1'])
    for xx in (x0 + 18, x0 + 23, x0 + 28): t.linha([(xx, y0 + 9), (xx, y0 + 21)], P['k4'])
    # dobradiças e argola
    for yy in (y0 + 12, y0 + 52, y0 + 86):
        t.ret(x0 + 1, yy, x0 + 9, yy + 2, P['k'])
    t.elipse(x0 + w - 10, y0 + 46, x0 + w - 5, y0 + 51, P['o1'])
    t.elipse(x0 + w - 9, y0 + 47, x0 + w - 6, y0 + 50, P['m1'])
    # tranca de madeira atravessada
    t.ret(x0 - 4, y0 + 56, x0 + w + 3, y0 + 59, P['m3'])
    t.linha([(x0 - 4, y0 + 56), (x0 + w + 3, y0 + 56)], P['m4'])
    t.linha([(x0 - 4, y0 + 60), (x0 + w + 3, y0 + 60)], P['k'])


CRANIO = """
ww...................ww
.ww.................ww.
..www.............www..
...wwwwOWWWWWWWOwwww...
......WWWWWWWWWWW......
......WkkWWWWWkkW......
......WkkkWWWkkkW......
.......WWWWWWWWW.......
........WWWWWWW........
........WWkWkWW........
........WWWWWWW........
.........WWWWW.........
.........WkWkW.........
..........WWW.........."""


def _cranio(t, x, y):
    spr = nova(23, 14)
    stamp(spr, CRANIO, 0, 0, {'w': P['o3'], 'W': P['o5'], 'O': P['o4'], 'k': P['k']})
    px = spr.load()
    for yy in range(14):
        for xx in range(23):
            if px[xx, yy] == P['o5'] and (xx > 14 or yy > 9) and dither(xx, yy, .5): px[xx, yy] = P['o4']
    contorno(spr)
    t.cola(spr, x, y)


def _janela(t, x0, y0):
    w, h = 44, 50
    t.ret(x0 - 3, y0 - 3, x0 + w + 2, y0 + h + 2, P['m2'])
    t.linha([(x0 - 3, y0 - 3), (x0 + w + 2, y0 - 3)], P['m4'])
    t.ret(x0, y0, x0 + w - 1, y0 + h - 1, P['b1'])
    rnd = random.Random(5)
    # lua atrás das nuvens
    t.elipse(x0 + 26, y0 + 6, x0 + 37, y0 + 17, P['b5'])
    t.elipse(x0 + 29, y0 + 6, x0 + 39, y0 + 15, P['b1'])
    for x in range(x0, x0 + w):
        for y in range(y0, y0 + h):
            if y > y0 + 34 and dither(x, y, (y - y0 - 34) / 16): t.p(x, y, P['b2'])
    # chuva
    for _ in range(22):
        x, y = rnd.randrange(x0 + 1, x0 + w - 2), rnd.randrange(y0, y0 + h - 4)
        t.p(x, y, P['b3']); t.p(x + 1, y + 2, P['b3'])
    # grade em cruz e peitoril
    t.ret(x0 + w // 2 - 1, y0, x0 + w // 2, y0 + h - 1, P['k4'])
    t.ret(x0, y0 + h // 2 - 1, x0 + w - 1, y0 + h // 2, P['k4'])
    t.ret(x0 - 5, y0 + h + 2, x0 + w + 4, y0 + h + 4, P['m3'])
    t.linha([(x0 - 5, y0 + h + 5), (x0 + w + 4, y0 + h + 5)], P['k'])
    # vidro trincado
    t.linha([(x0 + 4, y0 + 30), (x0 + 9, y0 + 26), (x0 + 12, y0 + 31)], P['b4'])


def _relogio(t, cx, cy):
    t.elipse(cx - 10, cy - 10, cx + 10, cy + 10, P['k'])
    t.elipse(cx - 9, cy - 9, cx + 9, cy + 9, P['m3'])
    t.elipse(cx - 7, cy - 7, cx + 7, cy + 7, P['o3'])
    for a in range(12):
        ang = a / 12 * 2 * math.pi
        t.p(round(cx + 6 * math.cos(ang)), round(cy + 6 * math.sin(ang)), P['o1'])
    t.linha([(cx, cy), (cx, cy - 6)], P['k'])          # meia-noite, parado
    t.linha([(cx, cy), (cx + 1, cy - 4)], P['r3'])
    t.p(cx, cy, P['g4'])
    t.ret(cx - 1, cy + 10, cx + 1, cy + 22, P['m2'])   # pêndulo parado
    t.elipse(cx - 3, cy + 21, cx + 3, cy + 26, P['g3'])


def _cartaz(t, x, y, ang):
    q = nova(26, 32)
    ret(q, (0, 0, 25, 31), P['m2']); ret(q, (2, 2, 23, 29), P['o2'])
    # forca no cartaz
    linha(q, [(8, 5), (8, 18)], P['k3']); linha(q, [(8, 5), (16, 5)], P['k3']); linha(q, [(16, 5), (16, 8)], P['k3'])
    elipse(q, (14, 8, 18, 12), P['k3']); elipse(q, (15, 9, 17, 11), P['o2'])
    linha(q, [(5, 18), (12, 18)], P['k3'])
    for yy in (22, 25): linha(q, [(5, yy), (20, yy)], P['o1'])
    contorno(q)
    q = q.rotate(ang, resample=Image.NEAREST, expand=True)
    t.cola(q, x, y)


def _vela_mesa(t, x, y):
    """Toco de vela com cera escorrida; chama em (x+3, y-3)."""
    t.elipse(x - 3, y + 8, x + 9, y + 12, P['o3'])
    t.ret(x, y, x + 6, y + 10, P['o4'])
    t.linha([(x + 6, y), (x + 6, y + 10)], P['o2'])
    t.p(x + 1, y + 5, P['o5']); t.p(x + 1, y + 6, P['o5'])
    t.ret(x - 1, y + 3, x, y + 6, P['o4'])
    t.p(x + 3, y - 1, P['k'])
    t.p(x + 3, y - 2, P['r5']); t.p(x + 3, y - 3, P['g5']); t.p(x + 2, y - 2, P['r4']); t.p(x + 4, y - 2, P['r4'])
    t.p(x + 3, y - 4, P['r6'])


def _cinzeiro(t, x, y):
    t.elipse(x, y, x + 13, y + 6, P['k'])
    t.elipse(x + 1, y, x + 12, y + 5, P['c1'])
    t.elipse(x + 3, y + 1, x + 10, y + 4, P['k3'])
    t.linha([(x + 9, y + 1), (x + 15, y - 1)], P['o5'])
    t.p(x + 15, y - 1, P['r5']); t.p(x + 16, y - 2, P['c2'])
    t.p(x + 4, y + 2, P['c2']); t.p(x + 6, y + 3, P['c3'])


def _garrafa_deitada(t, x, y):
    t.ret(x, y, x + 15, y + 6, P['v2'])
    t.linha([(x, y + 1), (x + 15, y + 1)], P['v3'])
    t.ret(x + 16, y + 2, x + 22, y + 4, P['v2'])
    t.ret(x + 22, y + 1, x + 23, y + 5, P['k4'])
    t.ret(x + 4, y + 1, x + 9, y + 5, P['o2'])
    t.linha([(x, y + 7), (x + 15, y + 7)], P['k'])
    # poça que escorreu
    for i in range(16):
        xx = x + 24 + i
        for yy in range(y + 4, y + 8):
            if dither(xx, yy, .6 - i * .035): t.p(xx, yy, SOMBRA.get(t.g(xx, yy), t.g(xx, yy)))


def _moeda(t, x, y):
    stamp(t.img, """
.kkkk.
kgYYGk
kYrrYk
kYrrYk
kgYYgk
.kkkk.""", x + LADO, y, {'k': P['k'], 'Y': P['g4'], 'G': P['g5'], 'g': P['g3'], 'r': P['r3']})


def _dado(t, x, y, n):
    t.ret(x, y, x + 6, y + 6, P['k'])
    t.ret(x + 1, y, x + 6, y + 5, P['o5'])
    t.linha([(x + 6, y), (x + 6, y + 5)], P['o3'])
    pts = {1: [(3, 2)], 2: [(2, 1), (4, 3)], 3: [(2, 1), (3, 2), (4, 3)], 4: [(2, 1), (4, 1), (2, 3), (4, 3)],
           5: [(2, 1), (4, 1), (3, 2), (2, 3), (4, 3)], 6: [(2, 1), (4, 1), (2, 2), (4, 2), (2, 3), (4, 3)]}[n]
    for dx, dy in pts: t.p(x + dx, y + dy, P['r3'] if n == 1 else P['k'])


def _faca(t, x, y):
    """Faca cravada na mesa, de pé."""
    t.ret(x, y, x + 2, y + 10, P['m2'])
    t.linha([(x + 2, y), (x + 2, y + 10)], P['m1'])
    t.ret(x - 2, y + 11, x + 4, y + 12, P['c1'])
    t.ret(x, y + 13, x + 2, y + 21, P['c3'])
    t.linha([(x, y + 13), (x, y + 21)], P['c4'])
    t.p(x + 1, y + 22, P['c2'])
    t.linha([(x - 2, y + 23), (x + 5, y + 23)], P['m1'])   # rachado na madeira
    for i in range(4): t.p(x + 3 + i, y + 24 + i // 2, P['k3'])


def _copo_tombado(t, x, y):
    from cenario import copo
    c = copo('vazio').rotate(-90, resample=Image.NEAREST, expand=True)
    t.cola(c, x, y)
    for i in range(22):
        xx = x + 13 + i
        for yy in range(y + 3, y + 10):
            if dither(xx, yy, .7 - i * .03) and (yy - y - 6) ** 2 / 9 + ((i - 8) / 14) ** 2 < 1: t.p(xx, yy, P['g2'])


def _baralho(t, x, y):
    """Maço de cartas velhas, de lado, com a de cima virada."""
    for i in range(5):
        t.ret(x + i, y - i, x + 12 + i, y + 16 - i, P['k'] if i == 0 else P['o2'])
        t.linha([(x + i, y - i), (x + 12 + i, y - i)], P['o1'])
    t.ret(x + 5, y - 5, x + 16, y + 11, P['r2'])
    t.ret(x + 6, y - 4, x + 15, y + 10, P['r3'])
    t.ret(x + 9, y, x + 12, y + 5, P['o4'])
    t.p(x + 10, y + 2, P['k']); t.p(x + 11, y + 2, P['k'])


def fundo_largo():
    img = nova(WL, LH)
    t = Tela(img)
    _base(t)
    # ---- parede da esquerda (16:9 mostra até x=-233; 21:9 até -347)
    _cartaz(t, -300, 30, 4)
    _arandela(t, -332, 50)
    _porta(t, -226, 22)
    _arandela(t, -168, 50)
    _cranio(t, -152, 22)
    _prateleira(t, -118, -36, 78)
    _garrafas(t, -112, 78, [(0, 'g2', 'g3', 16), (9, 'v1', 'v2', 22), (18, 'k4', 'm2', 14), (27, 'b2', 'b3', 19), (40, 'r1', 'r2', 24), (50, 'v1', 'v3', 15), (60, 'g2', 'g4', 20)])
    # ---- parede da direita (16:9 até x=449)
    _prateleira(t, 236, 312, 56)
    _garrafas(t, 242, 56, [(0, 'r1', 'r2', 18), (9, 'g2', 'g3', 23), (18, 'v1', 'v2', 16), (27, 'k4', 'm2', 21), (36, 'b2', 'b3', 14), (46, 'v1', 'v3', 22), (56, 'g2', 'g4', 17)])
    _janela(t, 330, 24)
    _arandela(t, 392, 50)
    _relogio(t, 424, 40)
    _cartaz(t, 470, 26, 5)
    _arandela(t, 540, 50)
    # ---- tralha em cima da mesa (fora do feltro)
    _cinzeiro(t, -44, 140)
    _vela_mesa(t, -84, 136)
    _garrafa_deitada(t, -170, 176)
    for x, y in ((-60, 232), (-52, 236), (-66, 240), (-140, 250)): _moeda(t, x, y)
    _baralho(t, -216, 212)
    _vela_mesa(t, -300, 150)
    _dado(t, 234, 150, 6); _dado(t, 244, 154, 1)
    _vela_mesa(t, 292, 136)
    _faca(t, 372, 180)
    for x, y in ((268, 246), (276, 250), (262, 252)): _moeda(t, x, y)
    _baralho(t, 404, 226)
    # ---- o meio é o fundo de sempre
    img.alpha_composite(fundo(), (LADO, 0))
    return img


# luzes (pra main.gd): chamas das velas em coordenadas locais
CHAMAS = [(-166, 47), (-330, 47), (394, 47), (542, 47), (-81, 133), (-297, 147), (295, 133)]

if __name__ == '__main__':
    salvar(fundo_largo(), 'cenario/fundo_largo.png')
    print('ok', WL, LH, 'chamas', CHAMAS)
