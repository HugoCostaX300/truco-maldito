#!/usr/bin/env python3
"""Fundo do bar, lampião, copos, moedas e interface em pixel art."""
import math, random, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arte import P, T, nova, stamp, contorno, elipse, poli, ret, linha, dither, salvar, SOMBRA, ARTE, CAVEIRA
from PIL import Image

LW, LH = 216, 384
MESA_Y0, MESA_Y1 = 116, 292


def fundo():
    rnd = random.Random(7)
    img = nova(LW, LH)
    ret(img, (0, 0, LW - 1, LH - 1), P['k2'])
    px = img.load()
    # parede de tábuas verticais
    for x in range(LW):
        tab = x // 18
        base = ['m1', 'k5', 'm1', 'k5', 'm2', 'k5'][tab % 6]
        for y in range(12, MESA_Y0 + 4):
            c = P[base]
            if x % 18 == 0: c = P['k3']
            elif x % 18 == 1: c = P['k4']
            elif (y * 7 + tab * 13) % 23 == 0 and rnd.random() < .7: c = SOMBRA.get(P[base], P[base])
            px[x, y] = c
        # nós da madeira
    for _ in range(14):
        x, y = rnd.randrange(4, LW - 4), rnd.randrange(16, MESA_Y0 - 4)
        elipse(img, (x - 1, y - 2, x + 1, y + 2), P['k3'])
    # vinheta da parede (cantos e topo mais escuros)
    for y in range(12, MESA_Y0 + 4):
        for x in range(LW):
            d = math.hypot((x - 150) / 130, (y - 50) / 80)
            c = px[x, y]
            if d > .75 and (d > .95 or dither(x, y, (d - .75) / .2)):
                c = SOMBRA.get(c, c)
            if d > 1.05 and dither(x, y, .5):
                c = SOMBRA.get(c, c)
            px[x, y] = c
    # prateleira com garrafas à esquerda
    ret(img, (6, 52, 72, 55), P['m3']); linha(img, [(6, 52), (72, 52)], P['m4']); linha(img, [(6, 56), (72, 56)], P['k'])
    for bx in (12, 66):
        poli(img, [(bx, 56), (bx + 2, 56), (bx + 2, 62), (bx - 3, 57)], P['m2'])
    garrafas = [(10, 'v1', 'v2', 20), (19, 'm2', 'm3', 15), (27, 'b2', 'b3', 22), (36, 'r1', 'r2', 13), (44, 'g2', 'g3', 18), (53, 'v1', 'v3', 24), (62, 'k4', 'm2', 16)]
    for x, c0, c1, h in garrafas:
        y1 = 51
        y0 = y1 - h
        ret(img, (x, y0 + 6, x + 5, y1), P[c0])
        ret(img, (x + 3, y0 + 6, x + 4, y1), P[c1])
        ret(img, (x + 1, y0, x + 3, y0 + 6), P[c0])
        img.putpixel((x + 2, y0 + 1), P[c1])
        ret(img, (x + 1, y0 + 11, x + 4, y0 + 14), P['o2'])  # rótulo
        img.putpixel((x + 4, y0 + 8), P['o5'])  # brilho
        for yy in range(y0, y1 + 1):
            px[x - 1, yy] = P['k'] if yy > y0 + 5 else px[x - 1, yy]
    # quadro torto: "procura-se" com caveira
    q = nova(26, 32)
    ret(q, (0, 0, 25, 31), P['m2']); ret(q, (2, 2, 23, 29), P['o3'])
    sk = nova(9, 10); stamp(sk, CAVEIRA, 0, 0, {'k': P['k'], 'W': P['o4'], 'w': P['o2'], 'E': P['r3']})
    q.alpha_composite(sk, (8, 6))
    for y in (19, 22, 25): linha(q, [(5, y), (20, y)], P['o1'])
    contorno(q)
    q = q.rotate(-6, resample=Image.NEAREST, expand=True)
    img.alpha_composite(q, (120, 26))
    # mesa: madeira por fora, feltro dentro
    poli(img, [(0, MESA_Y0), (LW - 1, MESA_Y0), (LW - 1, MESA_Y1), (0, MESA_Y1)], P['m2'])
    for y in range(MESA_Y0, MESA_Y1 + 1):
        for x in range(LW):
            if (x * 3 + y * 11) % 17 == 0: px[x, y] = P['m1']
    ret(img, (0, MESA_Y0, LW - 1, MESA_Y0 + 1), P['m4'])
    ret(img, (0, MESA_Y1 - 1, LW - 1, MESA_Y1), P['k'])
    F0, F1 = MESA_Y0 + 7, MESA_Y1 - 8
    for y in range(F0, F1):
        for x in range(6, LW - 6):
            d = math.hypot((x - 108) / 120, (y - (F0 + F1) / 2) / 100)
            c = P['f3'] if d < .55 else (P['f2'] if d < .85 else P['f1'])
            if .53 < d < .58 and dither(x, y, .5): c = P['f2']
            if .83 < d < .88 and dither(x, y, .5): c = P['f1']
            if (x + 2 * y) % 7 == 0 and c == P['f3']: c = P['f2']
            px[x, y] = c
    # borda interna do feltro
    for x in range(6, LW - 6):
        px[x, F0] = P['k']; px[x, F1 - 1] = P['k2']
    for y in range(F0, F1):
        px[6, y] = P['k']; px[LW - 7, y] = P['k2']
    # marcas gastas no feltro onde as cartas caem (3 vazas x 2 lados)
    for sx in (34, 88, 142):
        for sy in (126, 190):
            x0, y0, x1, y1 = sx - 1, sy - 1, sx + 40, sy + 60
            for x in range(x0 + 2, x1 - 1):
                for y in (y0, y1):
                    if dither(x, y, .5): px[x, y] = SOMBRA.get(px[x, y], px[x, y])
            for y in range(y0 + 2, y1 - 1):
                for x in (x0, x1):
                    if dither(x, y, .5): px[x, y] = SOMBRA.get(px[x, y], px[x, y])
    # marcas de uso no feltro, só nas margens (fora das vagas das cartas)
    MANCHA = {P['f1']: (6, 22, 17, 255), P['f2']: P['f1'], P['f3']: P['f2']}
    def anel(cx, cy, rx, ry, falhas):
        for i in range(48):
            a = i / 48 * 2 * math.pi
            if any(f0 <= i < f1 for f0, f1 in falhas): continue
            x, y = round(cx + rx * math.cos(a)), round(cy + ry * math.sin(a))
            px[x, y] = MANCHA.get(px[x, y], px[x, y])
    anel(196, 146, 7, 6, [(5, 9), (30, 33)])        # copo molhado
    anel(194, 152, 6, 5, [(14, 24)])                # e outro por cima, torto
    for bx, by in ((18, 204), (199, 236), (22, 152)):   # queimadas de cigarro
        px[bx, by] = P['k']; px[bx + 1, by] = P['k2']; px[bx, by + 1] = P['k2']
        for ox, oy in ((-1, 0), (0, -1), (2, 0), (1, 1), (0, 2), (1, -1)):
            px[bx + ox, by + oy] = MANCHA.get(px[bx + ox, by + oy], px[bx + ox, by + oy])
    for dx, dy in ((12, 170), (14, 173), (11, 175), (15, 178), (13, 181)):  # pingos escuros, melhor não perguntar
        px[dx, dy] = P['r1']
    # sombra do rival na mesa
    for y in range(F0, F0 + 8):
        for x in range(60, 156):
            if dither(x, y, .5 - (y - F0) * .06) and px[x, y] in SOMBRA: px[x, y] = SOMBRA[px[x, y]]
    # chão (área da mão)
    for y in range(MESA_Y1 + 1, LH):
        for x in range(LW):
            px[x, y] = P['k2'] if (x // 24 + y // 6) % 2 else P['k3']
            if y % 6 == 0: px[x, y] = P['k']
    return img


def lampiao(aceso=1.0):
    img = nova(15, 24)
    ret(img, (6, 0, 8, 3), P['k4'])  # gancho
    poli(img, [(2, 6), (7, 3), (12, 6)], P['k4'])
    ret(img, (3, 6, 11, 7), P['g2'])
    vid = P['g5'] if aceso > .8 else (P['g4'] if aceso > .5 else P['g3'])
    ret(img, (3, 8, 11, 18), vid)
    ret(img, (6, 10, 8, 16), P['o6'] if aceso > .8 else P['g5'])
    img.putpixel((7, 12), P['o6'])
    for x in (3, 7, 11): linha(img, [(x, 8), (x, 18)], P['k4'])
    ret(img, (2, 19, 12, 20), P['g2'])
    ret(img, (4, 21, 10, 22), P['k4'])
    contorno(img)
    return img


def luz(r=64, passos=6):
    img = Image.new('RGBA', (r * 2, r * 2), (0, 0, 0, 0))
    for y in range(r * 2):
        for x in range(r * 2):
            d = math.hypot(x - r + .5, y - r + .5) / r
            if d >= 1: continue
            v = (1 - d) ** 1.4
            v = math.ceil(v * passos) / passos
            img.putpixel((x, y), (255, 255, 255, int(255 * v)))
    return img


def copo(estado, g=1):
    w, h = 10, 14
    img = nova(w, h)
    poli(img, [(0, 0), (9, 0), (8, 13), (1, 13)], (243, 234, 214, 60))
    liq = {'cheio': ('g3', 'g4'), 'veneno': ('v3', 'z1')}.get(estado)
    if liq:
        poli(img, [(1, 4), (8, 4), (7, 12), (2, 12)], P[liq[0]])
        linha(img, [(2, 4), (7, 4)], P[liq[1]])
        if estado == 'veneno':
            stamp(img, """
.kk.
kkkk
.kk.""", 3, 7, {'k': P['k2']})
            img.putpixel((2, 2), P['z2']); img.putpixel((6, 1), P['z2'])
    linha(img, [(0, 0), (1, 13)], P['o4']); linha(img, [(9, 0), (8, 13)], P['o3'])
    linha(img, [(1, 13), (8, 13)], P['o4'])
    img.putpixel((2, 2), P['o6']) if estado != 'veneno' else None
    return img.resize((w * g, h * g), Image.NEAREST) if g > 1 else img


def copo_mini(estado):
    """copo pequeno (8x10 com contorno) da fileira dos outros na mesa"""
    img = nova(8, 10)
    liq = {'cheio': ('g4', 'g3', 'g3'), 'veneno': ('z1', 'v3', 'z2')}.get(estado)
    cor = {'k': P['k'], 'O': P['o4'], 'o': P['o3'], 'g': (243, 234, 214, 90)}
    if liq: cor.update({'Y': P[liq[0]], 'L': P[liq[1]], 'M': P[liq[2]]})
    else: cor.update({'Y': cor['g'], 'L': cor['g'], 'M': cor['g']})
    stamp(img, """
kOggggok
kOggggok
kOYYYYok
kOLLLLok
kOLMMLok
kOLLLLok
.kOLLok.
.kOLLok.
.kOooOk.
..kkkk..""", 0, 0, cor)
    return img


def moeda():
    img = nova(7, 7)
    stamp(img, """
.kkkk.
kgYYGk
kYrrYk
kYrrYk
kgYYgk
.kkkk.""", 0, 0, {'k': P['k'], 'Y': P['g4'], 'G': P['g5'], 'g': P['g3'], 'r': P['r3']})
    return img


def pilha(n):
    img = nova(14, 22)
    k = max(1, n)
    for i in range(k):
        y = 18 - i * 3
        elipse(img, (0, y, 13, y + 4), P['r2'])
        elipse(img, (0, y - 1, 13, y + 3), P['r4'] if n else P['k4'])
        for x in (2, 6, 10): img.putpixel((x, y + 1), P['o5'])
    contorno(img)
    return img


def verso_mini():
    img = nova(12, 18)
    ret(img, (0, 0, 11, 17), P['r2'])
    for y in range(1, 17):
        for x in range(1, 11):
            if (x + y) % 4 == 0: img.putpixel((x, y), P['g2'])
    ret(img, (1, 1, 10, 16), None) if False else None
    elipse(img, (3, 5, 8, 12), P['k'])
    img.putpixel((4, 8), P['w3']); img.putpixel((7, 8), P['w3'])
    contorno(img)
    return img


def leque(n):
    """Cartas do rival na mão: versos retos sobrepostos em arco leve."""
    img = nova(12 + 8 * 2 + 2, 22)
    for i in range(n):
        k = i - (n - 1) / 2
        x0 = round(8 + k * 8)
        y0 = round(abs(k) * 2)
        ret(img, (x0, y0, x0 + 11, y0 + 17), P['k'])
        ret(img, (x0 + 1, y0 + 1, x0 + 10, y0 + 16), P['w2'])
        ret(img, (x0 + 2, y0 + 2, x0 + 9, y0 + 15), P['r2'])
        for y in range(y0 + 2, y0 + 16):
            for x in range(x0 + 2, x0 + 10):
                if (x + y) % 4 == 0: img.putpixel((x, y), P['r1'])
        ret(img, (x0 + 4, y0 + 6, x0 + 7, y0 + 10), P['w2'])
        img.putpixel((x0 + 4, y0 + 8), P['k']); img.putpixel((x0 + 7, y0 + 8), P['k'])
        ret(img, (x0 + 5, y0 + 11, x0 + 6, y0 + 11), P['w1'])
        # sombra na borda direita (luz vem da direita: sombra à esquerda da próxima)
        if i < n - 1:
            for y in range(y0 + 1, y0 + 17): img.putpixel((x0 + 8, y), P['k3'])
    return img


def balao_rabo():
    """bico do balão, 7x5, encaixa na borda de baixo (linha 0 = borda o3 do balão)"""
    img = nova(7, 5)
    rows = ["kOOOOOk", ".kOOOk.", "..kOk..", "..kk...", "..k...."]
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == 'k': img.putpixel((x, y), P['k'])
            elif ch == 'O': img.putpixel((x, y), P['o3'] if y == 0 else P['o4'])
    return img


def icone_som(ligado):
    img = nova(9, 8)
    c = P['w2']
    ret(img, (0, 2, 1, 5), c)
    poli(img, [(2, 2), (4, 0), (4, 7), (2, 5)], c)
    if ligado:
        for y in (2, 3, 4, 5): img.putpixel((6, y), c)
        for y in (1, 6): img.putpixel((7, y), c)
        for y in (2, 3, 4, 5): img.putpixel((8, y), c)
    else:
        for i in range(4):
            img.putpixel((5 + i, 2 + i), P['r4']); img.putpixel((8 - i, 2 + i), P['r4'])
    return img


def icone_hist():
    """lista com marcadores: botão do histórico de mãos"""
    img = nova(9, 8)
    mapa = ["##.#####",
            "........",
            "##.#####",
            "........",
            "##.####."]
    for y, linha in enumerate(mapa):
        for x, ch in enumerate(linha):
            if ch == '#': img.putpixel((x, y + 1), P['w2'] if x > 1 else P['o4'])
    return img


def icone_ajuda():
    """interrogação: botão das regras"""
    img = nova(9, 8)
    mapa = ["..####.",
            ".##..##",
            ".....##",
            "....##.",
            "...##..",
            ".......",
            "...##.."]
    for y, linha in enumerate(mapa):
        for x, ch in enumerate(linha):
            if ch == '#': img.putpixel((x + 1, y), P['w2'])
    return img


def botao(estilo):
    """9-slice 16x16, margem 4."""
    img = nova(16, 16)
    cores = {'hot': ('r1', 'r3', 'r2', 'g3', 'g4'), 'ok': ('o2', 'o4', 'o3', 'm3', 'o6'),
             'normal': ('k2', 'k5', 'k4', 'm2', 'm3'), 'press': ('r1', 'r2', 'r1', 'g2', 'g3'),
             'roxo': ('p1', 'p3', 'p2', 'g3', 'g4')}[estilo]
    sombra, topo, base, borda, brilho = (P[c] for c in cores)
    ret(img, (1, 1, 14, 14), base)
    ret(img, (2, 2, 13, 7), topo)
    for x in range(1, 15):
        img.putpixel((x, 0), P['k']); img.putpixel((x, 15), P['k'])
        img.putpixel((x, 14), sombra)
    for y in range(1, 15):
        img.putpixel((0, y), P['k']); img.putpixel((15, y), P['k'])
    for x in range(2, 14):
        img.putpixel((x, 1), borda)
    for y in range(2, 13):
        img.putpixel((1, y), borda); img.putpixel((14, y), borda)
    for x, y in ((1, 1), (14, 1), (1, 13), (14, 13)):
        img.putpixel((x, y), brilho)
    return img


def painel():
    img = nova(24, 24)
    ret(img, (1, 1, 22, 22), P['k2'])
    for y in range(2, 22):
        for x in range(2, 22):
            if (x + y) % 5 == 0: img.putpixel((x, y), P['k3'])
    for x in range(1, 23):
        img.putpixel((x, 0), P['k']); img.putpixel((x, 23), P['k'])
        img.putpixel((x, 1), P['g2']); img.putpixel((x, 22), P['g2'])
    for y in range(1, 23):
        img.putpixel((0, y), P['k']); img.putpixel((23, y), P['k'])
        img.putpixel((1, y), P['g2']); img.putpixel((22, y), P['g2'])
    for x, y in ((1, 1), (22, 1), (1, 22), (22, 22)):
        stamp(img, ".G.\nGgG\n.G.", x - 1, y - 1, {'G': P['g4'], 'g': P['g5']})
    return img


def balao():
    img = nova(12, 12)
    ret(img, (1, 1, 10, 10), P['o4'])
    for x in range(1, 11):
        img.putpixel((x, 0), P['k']); img.putpixel((x, 11), P['k'])
    for y in range(1, 11):
        img.putpixel((0, y), P['k']); img.putpixel((11, y), P['k'])
    for x in range(1, 11): img.putpixel((x, 10), P['o3'])
    return img


ICONES = {
    'espiar': """
................
................
.....kkkkkk.....
...kkWWWWWWkk...
..kWWWkkkkWWWk..
.kWWWkbBBbkWWWk.
kWWWWkBkkBkWWWWk
.kWWWkbBBbkWWWk.
..kWWWkkkkWWWk..
...kkWWWWWWkk...
.....kkkkkk.....
................""",
    'mordaca': """
................
...kkkkkkkkkk...
..kSSSSSSSSSSk..
.kSkkkkkkkkkkSk.
kkkRRRRRRRRRRkkk
kRRRrrrrrrrrRRRk
kkkRRRRRRRRRRkkk
.kSkkkkkkkkkkSk.
..kSSSSSSSSSSk..
...kkkkkkkkkk...
................""",
    'cabresto': """
................
.....kkkkkk.....
....kMMMMMMk....
...kMk....kMk...
...kM......Mk...
..kGGk....kGGk..
..kGGkkkkkkGGk..
...kMMMMMMMMk...
....kkkkkkkk....
.......kMk......
.......kMk......
......kGGGk.....
.......kkk......""",
    'maonova': """
................
..kkkkk.........
..kOOOkkkkk.....
..kOrOkOOOkkkkk.
..kOOOkOgOkOOOk.
..kOOOkOOOkObOk.
..kOOOkOOOkOOOk.
..kkkkkOOOkOOOk.
......kkkkkOOOk.
...........kkkk.
.....GG.........
....G..G.G......
....G...GG......""",
    'troca': """
................
....kk..........
...kGk..........
..kGGkkkkkkkk...
.kGGGGGGGGGGGk..
..kGGkkkkkkkk...
...kGk......kk..
....kk......kGk.
...kkkkkkkkkkGGk
..kGGGGGGGGGGGGk
...kkkkkkkkkkGGk
............kGk.
............kk..""",
    'copo': """
................
....kkkkkkkk....
....kWWWWWWk....
....kWZZZZWk....
.....kZzZZk.....
.....kZZZZk.....
.....kZkkZk.....
......kZZk......
......kkkk......
................
...k...k...k....
..kRk.kRk.kRk...
...k...k...k....""",
    'seguro': """
................
...kkkkkkkkkk...
..kGGGGGGGGGGk..
..kGRRRRRRRRGk..
..kGRRRWWRRRGk..
..kGRRWWWWRRGk..
..kGRRRWWRRRGk..
...kGRRRRRRGk...
....kGRRRRGk....
.....kGRRGk.....
......kGGk......
.......kk.......""",
}
ICOR = {'k': P['k'], 'W': P['o5'], 'b': P['b3'], 'B': P['b4'], 'S': P['m3'], 'R': P['r3'], 'r': P['r4'],
        'M': P['m4'], 'G': P['g4'], 'O': P['o4'], 'g': P['g3'], 'Z': P['v3'], 'z': P['z2']}


def gerar():
    salvar(fundo(), 'cenario/fundo.png')
    salvar(lampiao(1.0), 'cenario/lampiao.png')
    salvar(luz(64), 'cenario/luz.png')
    salvar(luz(24, 4), 'cenario/luz_peq.png')
    for e in ('cheio', 'vazio', 'veneno'):
        salvar(copo(e), f'cenario/copo_{e}.png')
        salvar(copo(e, 3), f'cenario/copo_{e}_g.png')
        salvar(copo_mini(e), f'cenario/copo_mini_{e}.png')
    salvar(moeda(), 'ui/moeda.png')
    for n in range(9):
        salvar(pilha(n), f'ui/pilha_{n}.png')
    salvar(verso_mini(), 'cartas/verso_mini.png')
    for n in (1, 2, 3):
        salvar(leque(n), f'cartas/leque_{n}.png')
    salvar(icone_som(True), 'ui/som_on.png')
    salvar(balao_rabo(), 'ui/balao_rabo.png')
    salvar(icone_som(False), 'ui/som_off.png')
    salvar(icone_hist(), 'ui/hist.png')
    salvar(icone_ajuda(), 'ui/ajuda.png')
    for e in ('hot', 'ok', 'normal', 'press', 'roxo'):
        salvar(botao(e), f'ui/botao_{e}.png')
    salvar(painel(), 'ui/painel.png')
    salvar(balao(), 'ui/balao.png')
    for k, art in ICONES.items():
        im = nova(16, 16); stamp(im, art, 0, 1, ICOR)
        salvar(im, f'ui/hab_{k}.png')


if __name__ == '__main__':
    gerar()
    f = Image.open(os.path.join(ARTE, 'cenario/fundo.png')).copy()
    f.alpha_composite(Image.open(os.path.join(ARTE, 'cenario/lampiao.png')), (170, 18))
    f.alpha_composite(Image.open(os.path.join(ARTE, 'rivais/dono_calmo.png')), (72, 44))
    x = 8
    for k in ICONES:
        f.alpha_composite(Image.open(os.path.join(ARTE, f'ui/hab_{k}.png')), (x, 330)); x += 18
    for i, e in enumerate(('cheio', 'vazio', 'veneno', 'cheio', 'cheio', 'cheio')):
        f.alpha_composite(Image.open(os.path.join(ARTE, f'cenario/copo_{e}.png')), (140 + i * 11, 270))
    for i in range(3):
        f.alpha_composite(Image.open(os.path.join(ARTE, 'cartas/verso_mini.png')), (96 + i * 8, 100))
    for i, e in enumerate(('hot', 'ok', 'normal', 'roxo')):
        f.alpha_composite(Image.open(os.path.join(ARTE, f'ui/botao_{e}.png')), (8 + i * 20, 350))
    f.alpha_composite(Image.open(os.path.join(ARTE, 'ui/painel.png')), (100, 350))
    f.alpha_composite(Image.open(os.path.join(ARTE, 'ui/pilha_5.png')), (20, 270))
    f.resize((LW * 2, LH * 2), Image.NEAREST).save('/tmp/prova_fundo.png')
    print('cenario ok')
