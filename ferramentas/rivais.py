#!/usr/bin/env python3
"""Retratos pixel dos 4 rivais (72x72), 4 expressões cada. Importa a paleta de arte.py."""
import math, random, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arte import P, T, nova, stamp, contorno, elipse, poli, ret, linha, dither, salvar, SOMBRA, LUZ, ARTE
from PIL import Image

W = 72
LUZ_DIR = (0.55, -0.45, 0.7)
_l = math.sqrt(sum(v * v for v in LUZ_DIR)); LUZ_DIR = tuple(v / _l for v in LUZ_DIR)


def esfera(img, box, ramp, base=2, seed=0):
    """Pinta uma elipse sombreada como esfera (luz de cima à direita), em degraus de rampa com dither."""
    x0, y0, x1, y1 = box
    cx, cy, rx, ry = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            u, v = (x + .5 - cx) / rx, (y + .5 - cy) / ry
            d = u * u + v * v
            if d > 1: continue
            z = math.sqrt(1 - d)
            lam = u * LUZ_DIR[0] + v * LUZ_DIR[1] + z * LUZ_DIR[2]
            t = (lam - .05) * 3.2  # sombra forte do lado esquerdo
            i = base - 1 + t
            k = int(i)
            if dither(x, y, i - k): k += 1
            k = max(0, min(len(ramp) - 1, k))
            img.putpixel((x, y), P[ramp[k]])


def corpo(img, roupa, sombra_cor, gola=None):
    poli(img, [(2, 71), (8, 60), (20, 54), (36, 52), (52, 54), (64, 60), (70, 71)], P[roupa])
    # lado esquerdo na sombra
    poli(img, [(2, 71), (8, 60), (20, 54), (28, 53), (22, 62), (18, 71)], P[sombra_cor])


def pescoco(img, ramp):
    ret(img, (31, 46, 41, 55), P[ramp[2]])
    ret(img, (31, 46, 35, 55), P[ramp[1]])
    ret(img, (31, 46, 41, 49), P[ramp[0]])


def maos(img, pele, sombra):
    for cx in (22, 50):
        elipse(img, (cx - 7, 62, cx + 7, 72), P[pele])
        for dx in (-4, -1, 2, 5):
            img.putpixel((cx + dx, 64), P[sombra]); img.putpixel((cx + dx, 65), P[sombra])
        ret(img, (cx - 7, 68, cx - 3, 72), P[sombra])


OLHOS = {   # 6 de largura: íris de 2 px com brilho (h); lê melhor no celular
    'calmo': """
.kkkk.
kwhiwk
.kkkk.""",
    'confiante': """
kkkkkk
kwhiwk
......""",
    'preocupado': """
.kkkk.
kwwwwk
kwhiwk
.kkkk.""",
    'x': """
k...k
.k.k.
..k..
.k.k.
k...k""",
}
SOBR = {
    'calmo': [(-4, 0), (0, -1), (4, 0)],
    'confiante': [(-4, 1), (0, 1), (4, 2)],
    'preocupado': [(-4, 2), (0, 0), (4, -2)],
    'x': [(-4, 0), (0, 0), (4, 0)],
}
BOCA = {
    'calmo': [(-5, 0), (5, 0)],
    'confiante': [(-5, 1), (0, 1), (5, -2)],
    'preocupado': [(-5, 1), (-2, -1), (1, 1), (5, -1)],
}


PISCANDO = False  # True gera o quadro de olhos fechados


def rosto(img, hum, cx_e, cx_d, y_olho, y_boca, cor_sob, cor_boca, iris='k3', branco='o3', so_dir=False, boca_w=1.0):
    cores = {'k': P['k'], 'w': P[branco], 'i': P[iris], 'h': P['o6']}
    for i, cx in enumerate((cx_e, cx_d)):
        if so_dir and i == 0: continue
        art = OLHOS[hum] if not (PISCANDO and hum != 'x') else "\n......\nkkkkkk\n......"
        linhas = art.strip('\n').split('\n')
        h = len(linhas)
        stamp(img, art, cx - len(linhas[0]) // 2, y_olho - h // 2, cores, flip=False)
        # sobrancelha
        pts = SOBR[hum]
        sgn = -1 if i == 0 else 1
        ps = [(cx + sgn * dx, y_olho - 5 + dy) for dx, dy in pts]
        if i == 0 and hum in ('confiante',):
            ps = [(cx + sgn * dx, y_olho - 5 + 1) for dx, dy in pts]
        linha(img, ps, P[cor_sob], 2)
    # boca
    cx = (cx_e + cx_d) // 2
    if hum == 'x':
        elipse(img, (cx - 3, y_boca - 2, cx + 3, y_boca + 3), P['k'])
        ret(img, (cx - 1, y_boca + 1, cx + 1, y_boca + 3), P['r3'])
    else:
        ps = [(cx + int(dx * boca_w), y_boca + dy) for dx, dy in BOCA[hum]]
        linha(img, ps, P[cor_boca], 1)


def rugas_barba(img, box, cor, dens=.35, seed=1):
    rnd = random.Random(seed)
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        for x in range(x0, x1):
            c = img.getpixel((x, y))
            if c[3] and c in (P['s3'], P['s4'], P['s5'], P['s2']) and rnd.random() < dens and (x + y) % 2 == 0:
                img.putpixel((x, y), P[cor])


def cabeca(img, ramp, base, box=(20, 14, 52, 50)):
    x0, y0, x1, y1 = box
    # orelhas
    for ex in (x0 - 2, x1 - 3):
        elipse(img, (ex, 28, ex + 5, 38), P[ramp[base]])
        img.putpixel((ex + 2, 33), P[ramp[base - 1]])
    esfera(img, box, ramp, base)
    # queixo um pouco mais quadrado
    poli(img, [(x0 + 6, y1 - 6), (x1 - 6, y1 - 6), (x1 - 9, y1), (x0 + 9, y1)], P[ramp[base - 1]])
    poli(img, [(x0 + 18, y1 - 6), (x1 - 6, y1 - 6), (x1 - 9, y1), (x0 + 18, y1)], P[ramp[base]])


def nariz(img, cx, y0, ramp, base, grande=None):
    linha(img, [(cx, y0), (cx - 2, y0 + 7)], P[ramp[base - 1]])
    linha(img, [(cx - 2, y0 + 7), (cx + 2, y0 + 8)], P[ramp[base - 2]])
    img.putpixel((cx + 1, y0 + 3), P[ramp[min(len(ramp) - 1, base + 1)]])
    if grande:
        for y in range(y0 + 4, y0 + 10):
            for x in range(cx - 4, cx + 4):
                if (x - cx + .5) ** 2 / 16 + (y - y0 - 7) ** 2 / 9 <= 1:
                    img.putpixel((x, y), P['r3'] if dither(x, y, .55) else P['s4'])
        img.putpixel((cx + 1, y0 + 5), P['s6'])
        linha(img, [(cx - 3, y0 + 9), (cx + 2, y0 + 9)], P['s2'])


SKIN = ['s1', 's2', 's3', 's4', 's5', 's6']
PALIDO = ['k4', 'w1', 'c2', 'c3', 'c4', 'w3']


def ze(hum):
    img = nova(W, W)
    corpo(img, 'm2', 'm1')
    poli(img, [(28, 53), (36, 62), (44, 53)], P['o2'])  # camisa
    for y in (58, 63, 68): img.putpixel((36, y), P['g3'])
    pescoco(img, SKIN)
    cabeca(img, SKIN, 3)
    rugas_barba(img, (22, 40, 50, 50), 's2', .5, 3)
    rosto(img, hum, 29, 43, 31, 44, 'k3', 'k', iris='r2', branco='o2')
    if hum != 'x':
        linha(img, [(26, 35), (31, 35)], P['s2']); linha(img, [(40, 35), (45, 35)], P['s2'])  # olheiras
    nariz(img, 36, 30, SKIN, 3, grande=True)
    if hum == 'confiante':
        ret(img, (36, 43, 38, 44), P['o4']); img.putpixel((37, 44), P['k'])  # dente faltando
    # rubor de bêbado
    for cx in (26, 46):
        for dx, dy in ((0, 0), (1, 0), (0, 1), (2, 1), (1, 1)):
            if dither(cx + dx, 38 + dy, .6): img.putpixel((cx + dx, 38 + dy), P['r3'])
    # chapéu de palha
    elipse(img, (4, 12, 68, 24), P['m4'])
    elipse(img, (6, 13, 66, 22), P['m5'])
    poli(img, [(20, 16), (22, 1), (50, 1), (52, 16)], P['m5'])
    ret(img, (21, 11, 51, 15), P['r2'])
    for x in range(8, 66, 3):
        img.putpixel((x, 18 + (x // 3) % 2), P['m3'])
    for x in range(24, 50, 4):
        linha(img, [(x, 3), (x + 1, 10)], P['m4'])
    poli(img, [(56, 15), (60, 14), (59, 18)], P['k'])  # furo na aba
    poli(img, [(20, 23), (52, 23), (52, 26), (20, 26)], P['s2'])  # sombra da aba na testa
    img = _fim(img, hum)
    return img


def brigida(hum):
    img = nova(W, W)
    corpo(img, 'p2', 'p1')
    for x in range(4, 70, 3):  # franja do xale
        y = 64 + int(4 * math.sin(x / 9))
        linha(img, [(x, y), (x, y + 3)], P['p3'])
    pescoco(img, SKIN[1:])
    # coque e cabelo atrás
    elipse(img, (26, 0, 46, 16), P['c2'])
    elipse(img, (18, 10, 54, 40), P['c2'])
    cabeca(img, SKIN, 4, box=(21, 14, 51, 50))
    # cabelo puxado por cima da testa
    poli(img, [(20, 30), (22, 18), (30, 12), (42, 12), (50, 18), (52, 30), (46, 20), (36, 17), (26, 20)], P['c2'])
    for x in range(24, 50, 3): linha(img, [(x, 15), (x + 2, 21)], P['c1'])
    elipse(img, (30, 2, 42, 12), P['c3']); linha(img, [(32, 5), (40, 9)], P['c1'])
    linha(img, [(44, 3), (52, 0)], P['g4'])  # grampo
    rosto(img, hum, 30, 42, 31, 44, 'c1', 'r2', iris='b3', branco='o4')
    # rugas
    for y in (36, 39): linha(img, [(24, y), (26, y + 2)], P['s3']); linha(img, [(48, y), (46, y + 2)], P['s3'])
    linha(img, [(32, 47), (40, 47)], P['s3'])
    nariz(img, 36, 30, SKIN, 4)
    # brincos
    img.putpixel((19, 38), P['g4']); img.putpixel((53, 38), P['g4'])
    # cigarro e fumaça
    if hum != 'x':
        linha(img, [(41, 44), (52, 42)], P['w3']); img.putpixel((53, 42), P['r5']); img.putpixel((52, 42), P['r4'])
        for i, (x, y) in enumerate([(55, 39), (57, 35), (56, 31), (58, 27), (60, 23)]):
            img.putpixel((x, y), P['c3'] if i < 3 else P['c2'])
            if i % 2 == 0: img.putpixel((x + 1, y - 1), P['c2'])
    img = _fim(img, hum)
    return img


def ramires(hum):
    img = nova(W, W)
    corpo(img, 'b2', 'b1')
    for x in range(4, 69):  # listra vermelha do poncho
        y = 64 + abs(x - 36) // 6
        img.putpixel((x, y), P['r3']); img.putpixel((x, y + 1), P['r2'])
    pescoco(img, SKIN)
    cabeca(img, SKIN, 3, box=(19, 12, 53, 50))
    # careca com brilho
    for x, y in ((42, 17), (43, 17), (44, 18), (41, 18)): img.putpixel((x, y), P['s5'])
    # cabelo dos lados
    poli(img, [(18, 24), (21, 18), (23, 30), (19, 34)], P['k3'])
    poli(img, [(54, 24), (51, 18), (49, 30), (53, 34)], P['k3'])
    rosto(img, hum, 29, 43, 31, 45, 'k2', 'k', iris='k4', branco='o3')
    # tapa-olho na esquerda
    if True:
        linha(img, [(16, 22), (54, 34)], P['k'])
        elipse(img, (25, 27, 34, 35), P['k'])
        img.putpixel((31, 29), P['k4'])
    # cicatriz costurada na bochecha direita
    linha(img, [(45, 34), (49, 46)], P['r2'])
    for y in (37, 40, 43): linha(img, [(45, y), (49, y - 1)], P['s1'])
    nariz(img, 37, 30, SKIN, 3)
    # bigodão
    if hum != 'x':
        poli(img, [(27, 43), (32, 39), (37, 41), (42, 39), (47, 43), (46, 49), (42, 44), (37, 43), (32, 44), (28, 49)], P['k3'])
    else:
        poli(img, [(27, 41), (32, 38), (37, 40), (42, 38), (47, 41), (46, 46), (42, 42), (37, 41), (32, 42), (28, 46)], P['k3'])
    img = _fim(img, hum)
    return img


def dono(hum):
    img = nova(W, W)
    corpo(img, 'k2', 'k')
    poli(img, [(26, 53), (36, 66), (46, 53)], P['o5'])  # camisa
    poli(img, [(34, 55), (38, 55), (39, 66), (36, 70), (33, 66)], P['r3'])  # gravata
    img.putpixel((37, 57), P['r4'])
    poli(img, [(20, 54), (26, 53), (33, 66), (28, 71), (22, 71)], P['k3'])  # lapela
    poli(img, [(52, 54), (46, 53), (39, 66), (44, 71), (50, 71)], P['k3'])
    pescoco(img, PALIDO)
    cabeca(img, PALIDO, 3, box=(21, 16, 51, 50))
    # bochechas fundas
    for y in range(38, 45):
        if dither(25, y, .5): img.putpixel((25, y), P['c2'])
        if dither(47, y, .5): img.putpixel((47, y), P['c2'])
    rosto(img, hum, 30, 42, 32, 45, 'k', 'k', iris='r2', branco='c4')
    nariz(img, 36, 32, PALIDO, 3)
    # bigode fino
    linha(img, [(30, 42), (35, 41)], P['k']); linha(img, [(37, 41), (42, 42)], P['k'])
    if hum == 'confiante': ret(img, (39, 45, 40, 46), P['g4'])
    # cartola
    elipse(img, (12, 15, 60, 23), P['k'])
    ret(img, (22, 0, 50, 19), P['k2'])
    ret(img, (22, 12, 50, 16), P['r2'])
    linha(img, [(46, 1), (46, 11)], P['k4']); linha(img, [(47, 1), (47, 11)], P['k3'])
    poli(img, [(21, 22), (51, 22), (51, 26), (21, 26)], P['c1'])  # sombra na testa
    img = _fim(img, hum)
    return img


def forasteiro(hum):
    """Outro jogador de carne e osso (online): chapéu de aba larga, olhos na sombra, lenço vermelho."""
    img = nova(W, W)
    corpo(img, 'm2', 'k3')
    poli(img, [(26, 53), (36, 63), (46, 53)], P['r2'])  # lenço
    poli(img, [(30, 53), (36, 59), (42, 53)], P['r3'])
    linha(img, [(36, 63), (33, 70)], P['r1'])
    pescoco(img, SKIN)
    cabeca(img, SKIN, 3)
    rugas_barba(img, (22, 39, 50, 50), 'k3', .55, 7)  # barba por fazer
    rosto(img, hum, 29, 43, 33, 45, 'k3', 'k', iris='g4', branco='o2')
    nariz(img, 36, 31, SKIN, 3)
    # chapéu de aba larga, gasto
    elipse(img, (0, 14, 71, 26), P['k2'])
    elipse(img, (3, 15, 68, 23), P['k3'])
    poli(img, [(18, 19), (21, 3), (36, 1), (51, 3), (54, 19)], P['k2'])
    linha(img, [(36, 2), (36, 12)], P['k'])  # vinco da copa
    ret(img, (20, 13, 52, 17), P['m2'])
    for x in range(22, 52, 5): img.putpixel((x, 15), P['m3'])
    # sombra da aba cobrindo a testa
    for y in range(26, 30):
        for x in range(20, 53):
            c = img.getpixel((x, y))
            if c[3] and c in SOMBRA and dither(x, y, .75 - (y - 26) * .18): img.putpixel((x, y), SOMBRA[c])
    img = _fim(img, hum)
    return img


def _luz_borda(img):
    """Luz do lampião (alto, à direita) pega a beirada da silhueta: 1 px mais claro do lado iluminado."""
    src = img.copy(); sp = src.load(); px = img.load()
    vazio = lambda a, b: not (0 <= a < W and 0 <= b < W) or sp[a, b][3] == 0
    for y in range(W):
        for x in range(W):
            c = sp[x, y]
            if not c[3] or c == P['k'] or c not in LUZ: continue
            if vazio(x + 1, y) or vazio(x + 1, y - 1) or vazio(x, y - 1):
                px[x, y] = LUZ[c]
                if vazio(x + 1, y) and vazio(x, y - 1) and px[x, y] in LUZ: px[x, y] = LUZ[px[x, y]]


def _sombra_baixo(img):
    """O peito some no escuro de baixo (longe do lampião): 2 fileiras de dither e depois um tom abaixo."""
    px = img.load()
    for y in range(62, W):
        for x in range(W):
            c = px[x, y]
            if c[3] and c in SOMBRA and (y >= 64 or dither(x, y, .5 if y == 63 else .25)): px[x, y] = SOMBRA[c]


def _fim(img, hum):
    _sombra_baixo(img)
    _luz_borda(img)
    contorno(img, P['k'])
    if hum == 'x':
        # escurece tudo e risca
        px = img.load()
        for y in range(W):
            for x in range(W):
                if px[x, y][3] and px[x, y] in SOMBRA and dither(x, y, .5):
                    px[x, y] = SOMBRA[px[x, y]]
    return img


RIVAIS = {'ze': ze, 'brigida': brigida, 'ramires': ramires, 'dono': dono, 'gente': forasteiro}


def gerar(so=None):
    for k, f in RIVAIS.items():
        if so and k != so: continue
        for hum in ('calmo', 'confiante', 'preocupado', 'x'):
            img = f(hum)
            if k == 'dono':  # mãos pálidas
                pass
            salvar(img, f'rivais/{k}_{hum}.png')
    global PISCANDO
    PISCANDO = True
    for k, f in RIVAIS.items():
        if so and k != so: continue
        for hum in ('calmo', 'confiante', 'preocupado'):
            salvar(f(hum), f'rivais/{k}_{hum}_p.png')
    PISCANDO = False


def prova():
    folha = nova(4 * 74 + 2, len(RIVAIS) * 74 + 2)
    ret(folha, (0, 0, folha.width, folha.height), P['k3'])
    for j, k in enumerate(RIVAIS):
        for i, hum in enumerate(('calmo', 'confiante', 'preocupado', 'x')):
            folha.alpha_composite(Image.open(os.path.join(ARTE, f'rivais/{k}_{hum}.png')), (2 + i * 74, 2 + j * 74))
    folha.resize((folha.width * 3, folha.height * 3), Image.NEAREST).save('/tmp/prova_rivais.png')


if __name__ == '__main__':
    gerar(sys.argv[1] if len(sys.argv) > 1 else None)
    prova()
    print('rivais ok')
