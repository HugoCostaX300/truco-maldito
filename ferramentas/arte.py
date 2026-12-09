#!/usr/bin/env python3
"""Pixel art do Truco Maldito, desenhada por código com paleta fixa.

python3 ferramentas/arte.py          -> gera arte/*.png
python3 ferramentas/arte.py --prova  -> também gera /tmp/prova_*.png ampliadas pra conferir
"""
import os, sys, random, math
from PIL import Image, ImageDraw

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ARTE = os.path.join(RAIZ, 'arte')

def hx(s):
    s = s.lstrip('#'); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)

# ---------- paleta ----------
P = {k: hx(v) for k, v in dict(
    k='0b0605', k2='160c09', k3='22130d', k4='2e1a12', k5='3d2418',
    m1='4a2a18', m2='5e3820', m3='7a4a28', m4='9a6a3a', m5='b8864a',
    o1='8a7450', o2='b09a70', o3='c8b48a', o4='dccba0', o5='ece0bf', o6='f7efd8',
    f1='0c2620', f2='123a2e', f3='1b5040', f4='266650', f5='35806a',
    r1='3a0709', r2='5e0d10', r3='8a1418', r4='c0262c', r5='ff5a3a', r6='ffb070',
    g1='4a2e08', g2='6b4510', g3='a8782a', g4='d4a640', g5='f2d27a',
    b1='0f1520', b2='121c2e', b3='25406a', b4='4a6a9a', b5='9ab4d4', b6='d7dde4',
    v1='14220f', v2='2f5228', v3='4a7a30', v4='6aa040',
    z1='6aff3a', z2='c8ff9a',
    p1='1e0f2a', p2='3a1d5a', p3='5a2a8a', p4='9a4ad8',
    s1='3a2016', s2='5a3424', s3='8a5a3a', s4='b07a55', s5='d4a27a', s6='e8c49a',
    c1='5a554e', c2='8f8880', c3='b8b0a4', c4='d8d0c4',
    w1='a89c84', w2='cbbf a2'.replace(' ', ''), w3='e6dabd',
).items()}
T = (0, 0, 0, 0)

# escurecer uma cor dentro da paleta (sombra)
SOMBRA = {}
for ramp in ['k k2 k3 k4 k5', 'm1 m2 m3 m4 m5', 'o1 o2 o3 o4 o5 o6', 'f1 f2 f3 f4 f5', 'r1 r2 r3 r4',
             'g1 g2 g3 g4 g5', 'b1 b2 b3 b4 b5 b6', 'v1 v2 v3 v4', 'p1 p2 p3 p4', 's1 s2 s3 s4 s5 s6',
             'c1 c2 c3 c4', 'w1 w2 w3', 'k4 m1', 'k5 m2']:
    r = ramp.split()
    for a, b in zip(r[1:], r[:-1]):
        SOMBRA.setdefault(P[a], P[b])
LUZ = {v: k for k, v in SOMBRA.items()}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def dither(x, y, t):
    """t em 0..1: True quando o pixel deve pegar o tom 'de cima'."""
    return BAYER[y % 4][x % 4] / 16 < t


def nova(w, h):
    return Image.new('RGBA', (w, h), T)


def stamp(img, art, x0, y0, cores, flip=False):
    rows = [r for r in art.strip('\n').split('\n')]
    for y, row in enumerate(rows):
        row = row.strip() if False else row
        for x, ch in enumerate(row):
            if ch in '. ':
                continue
            xx = x0 + (len(row) - 1 - x if flip else x)
            if 0 <= xx < img.width and 0 <= y0 + y < img.height:
                img.putpixel((xx, y0 + y), cores[ch])


def contorno(img, cor=None, so_fora=True):
    cor = cor or P['k']
    w, h = img.size
    src = img.copy()
    px = src.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and px[xx, yy][3] and px[xx, yy] != cor:
                    img.putpixel((x, y), cor)
                    break


def sombrear(img, box, lado='esq', frac=.38, cores_ok=None):
    """Escurece um lado de uma área (luz do lampião vem da direita, de cima)."""
    x0, y0, x1, y1 = box
    px = img.load()
    for y in range(y0, y1):
        for x in range(x0, x1):
            c = px[x, y]
            if not c[3] or c not in SOMBRA:
                continue
            if cores_ok and c not in cores_ok:
                continue
            u = (x - x0) / max(1, x1 - x0 - 1)
            if lado == 'dir':
                u = 1 - u
            t = (frac - u) / .12
            if t >= 1 or (t > 0 and dither(x, y, t)):
                px[x, y] = SOMBRA[c]


def elipse(img, box, cor):
    ImageDraw.Draw(img).ellipse(box, fill=cor)


def poli(img, pts, cor):
    ImageDraw.Draw(img).polygon(pts, fill=cor)


def ret(img, box, cor):
    ImageDraw.Draw(img).rectangle(box, fill=cor)


def linha(img, pts, cor, w=1):
    ImageDraw.Draw(img).line(pts, fill=cor, width=w)


def salvar(img, nome):
    p = os.path.join(ARTE, nome)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)
    return p


# =====================================================================
# CARTAS 40x60
# =====================================================================
CW, CH = 40, 60
NAIPES = ['oros', 'copas', 'espadas', 'bastos']
NUMS = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12]
TINTA = {'oros': P['g2'], 'copas': P['r3'], 'espadas': P['b3'], 'bastos': P['v2']}
ROUPA = {'oros': ('g3', 'g2', 'k4'), 'copas': ('r3', 'r2', 'r1'), 'espadas': ('b3', 'b2', 'b1'), 'bastos': ('v2', 'v1', 'k3')}

DIG = {
    '0': ['###', '#.#', '#.#', '#.#', '###'],
    '1': ['.#.', '##.', '.#.', '.#.', '###'],
    '2': ['##.', '..#', '.#.', '#..', '###'],
    '3': ['##.', '..#', '.#.', '..#', '##.'],
    '4': ['#.#', '#.#', '###', '..#', '..#'],
    '5': ['###', '#..', '##.', '..#', '##.'],
    '6': ['.##', '#..', '###', '#.#', '###'],
    '7': ['###', '..#', '.#.', '.#.', '.#.'],
}


def numero(img, s, x, y, cor):
    for ch in s:
        for yy, row in enumerate(DIG[ch]):
            for xx, c in enumerate(row):
                if c == '#':
                    img.putpixel((x + xx, y + yy), cor)
        x += 4


PIP = {
    'oros': ("""
..kkkkk..
.kgYYYYk.
kgYrrrYYk
kYrYGYrYk
kYrGrGrYk
kYrYGYrgk
kgYrrrYgk
.kggggYk.
..kkkkk..""", {'k': P['k'], 'Y': P['g5'], 'G': P['g4'], 'g': P['g3'], 'r': P['r3']}),
    'copas': ("""
kkkkkkkkk
kRRRRRRRk
kYYYYYYgk
kYrYYYYgk
.kYYYYgk.
..kYYgk..
...kgk...
..kYYgk..
.kkkkkkk.""", {'k': P['k'], 'R': P['r2'], 'Y': P['g5'], 'g': P['g3'], 'r': P['r3']}),
    'espadas': ("""
...k...
..kWk..
..kWk..
..kSk..
..kWk..
..kSk..
..kWk..
..kWk..
..kSk..
kkYYYkk
kYYgYYk
..kbk..
..kbk..
..kYk..
...k...""", {'k': P['k'], 'W': P['b6'], 'S': P['b4'], 'Y': P['g4'], 'g': P['g2'], 'b': P['m1']}),
    'bastos': ("""
..kkk..
.kBbBk.
.kbBbk.
kBbdbBk
.kbBbk.
.kBbbk.
.kkbBk.
kBkbbk.
.kkbBk.
..kbbk.
..kbBk.
..kbk..
..kik..
..kbk..
...k...""", {'k': P['k'], 'B': P['m4'], 'b': P['m3'], 'd': P['k3'], 'i': P['c2']}),
}
PIP_MINI = {
    'oros': ("""
.kkk.
kYrYk
krGrk
kYrYk
.kkk.""", {'k': P['k'], 'Y': P['g4'], 'G': P['g5'], 'r': P['r3']}),
    'copas': ("""
kkkkk
kYYgk
.kgk.
..k..
.kkk.""", {'k': P['k'], 'Y': P['g4'], 'g': P['g3']}),
    'espadas': ("""
..k..
.kWk.
.kWk.
kkYkk
..k..""", {'k': P['k'], 'W': P['b5'], 'Y': P['g4']}),
    'bastos': ("""
.kk..
kBbk.
.kbk.
.kbk.
..k..""", {'k': P['k'], 'B': P['m4'], 'b': P['m3']}),
}


def pip(img, s, cx, cy, mini=False, flip=False):
    art, cores = (PIP_MINI if mini else PIP)[s]
    rows = art.strip('\n').split('\n')
    w, h = len(rows[0]), len(rows)
    stamp(img, art, cx - w // 2, cy - h // 2, cores, flip=flip)


# posições (centro) por quantidade; redondos x 12/28, compridos 13/27
def layout(n, longo):
    a, b = (13, 27) if longo else (12, 28)
    L = {
        2: [(20, 18), (20, 42)],
        3: [(20, 14), (20, 30), (20, 46)],
        4: [(a, 18), (b, 18), (a, 42), (b, 42)],
        5: [(a, 16), (b, 16), (20, 30), (a, 44), (b, 44)],
        6: [(a, 14), (b, 14), (a, 30), (b, 30), (a, 46), (b, 46)],
        7: [(a, 14), (b, 14), (a, 30), (b, 30), (a, 46), (b, 46), (20, 22)],
    }
    return L[n]


def papel(seed):
    rnd = random.Random(seed)
    img = nova(CW, CH)
    ret(img, (0, 0, CW - 1, CH - 1), P['o4'])
    px = img.load()
    # vinheta envelhecida
    for y in range(CH):
        for x in range(CW):
            d = min(x, y, CW - 1 - x, CH - 1 - y)
            if d <= 1 or (d == 2 and dither(x, y, .5)):
                px[x, y] = P['o3']
    for _ in range(26):
        x, y = rnd.randrange(3, CW - 3), rnd.randrange(3, CH - 3)
        px[x, y] = P['o3'] if rnd.random() < .7 else P['o5']
    for _ in range(3):  # manchas
        x, y = rnd.randrange(4, CW - 6), rnd.randrange(4, CH - 6)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            if rnd.random() < .8:
                px[x + dx, y + dy] = P['o3']
    # cantos arredondados + contorno
    for x, y in ((0, 0), (CW - 1, 0), (0, CH - 1), (CW - 1, CH - 1)):
        px[x, y] = T
    for x in range(1, CW - 1):
        px[x, 0] = P['k']; px[x, CH - 1] = P['k']
    for y in range(1, CH - 1):
        px[0, y] = P['k']; px[CW - 1, y] = P['k']
    return img


def moldura(img, s):
    gaps = {'oros': [], 'copas': [20], 'espadas': [15, 25], 'bastos': [12, 20, 28]}[s]
    cor = P['k4']
    for x in range(3, CW - 3):
        if any(abs(x - g) <= 1 for g in gaps):
            continue
        img.putpixel((x, 3), cor); img.putpixel((x, CH - 4), cor)
    for y in range(3, CH - 3):
        img.putpixel((3, y), cor); img.putpixel((CW - 4, y), cor)


# números grandes do canto (5x7; o 1 é estreito): leem no celular
DIG7 = {
    '0': ['.###.', '#...#', '#..##', '#.#.#', '##..#', '#...#', '.###.'],
    '1': ['.#.', '##.', '.#.', '.#.', '.#.', '.#.', '###'],
    '2': ['.###.', '#...#', '....#', '...#.', '..#..', '.#...', '#####'],
    '3': ['####.', '....#', '....#', '.###.', '....#', '....#', '####.'],
    '4': ['...#.', '..##.', '.#.#.', '#..#.', '#####', '...#.', '...#.'],
    '5': ['#####', '#....', '####.', '....#', '....#', '#...#', '.###.'],
    '6': ['..##.', '.#...', '#....', '####.', '#...#', '#...#', '.###.'],
    '7': ['#####', '....#', '...#.', '..#..', '.#...', '.#...', '.#...'],
}
TINTA_FORTE = {'oros': P['g1'], 'copas': P['r3'], 'espadas': P['b2'], 'bastos': P['v1']}


def numero7(img, s, x, y, cor):
    for ch in s:
        g = DIG7[ch]
        for yy, row in enumerate(g):
            for xx, c in enumerate(row):
                if c == '#':
                    img.putpixel((x + xx, y + yy), cor)
        x += len(g[0]) + 1


def _canto(n, s):
    """Número grande com um halo de papel claro em volta (lê por cima de figura e naipe)."""
    tinta = nova(CW, CH)
    numero7(tinta, str(n), 4, 4, TINTA_FORTE[s])
    c = nova(CW, CH)
    tp = tinta.load()
    for y in range(CH):
        for x in range(CW):
            if tp[x, y][3]: continue
            if any(0 <= x + dx < CW and 0 <= y + dy < CH and tp[x + dx, y + dy][3]
                   for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                c.putpixel((x, y), P['o5'])
    c.alpha_composite(tinta)
    return c


def indice(img, n, s):
    img.alpha_composite(_canto(n, s))
    # canto oposto: girar 180
    img.alpha_composite(_canto(n, s).rotate(180))


def selo(img, k):
    """Selo de cera vermelho com 1 a 4 pontos dourados (as 4 matadoras)."""
    x0, y0 = 30, 5
    stamp(img, """
.krrrk.
krRRRrk
rRRRRRr
rRRRRRr
rRRRRRr
krRRRrk
.krrrk.""", x0, y0, {'k': P['r1'], 'r': P['r2'], 'R': P['r3']})
    pts = {1: [(3, 3)], 2: [(2, 3), (4, 3)], 3: [(3, 2), (2, 4), (4, 4)], 4: [(2, 2), (4, 2), (2, 4), (4, 4)]}[k]
    for x, y in pts:
        img.putpixel((x0 + x, y0 + y), P['g5'])


def as_(img, s):
    # raios gravados em volta
    for i in range(24):
        a = i * math.pi / 12
        r0, r1 = 13, (17 if i % 2 else 19)
        for r in range(r0, r1):
            x, y = int(round(20 + math.cos(a) * r)), int(round(30 + math.sin(a) * r * 1.25))
            if 4 <= x < 36 and 4 <= y < 56 and (r % 2 == 0):
                img.putpixel((x, y), P['o2'])
    big = nova(CW, CH)
    if s in ('oros', 'copas'):
        art, cores = PIP[s]
        sm = nova(9, 9); stamp(sm, art, 0, 0, cores)
        sm = sm.resize((18, 18), Image.NEAREST)
        big.alpha_composite(sm, (11, 21))
    else:
        art, cores = PIP[s]
        sm = nova(7, 15); stamp(sm, art, 0, 0, cores)
        sm = sm.resize((14, 45), Image.NEAREST)
        big.alpha_composite(sm, (13, 7))
    img.alpha_composite(big)
    if s in ('espadas', 'bastos'):
        # faixa vermelha
        for x in range(8, 33):
            yy = 47 + int(1.5 * math.sin((x - 8) / 24 * math.pi))
            for d in range(3):
                img.putpixel((x, yy + d), P['r3'] if d else P['r4'])
            img.putpixel((x, yy + 3), P['r1'])


# ---------- figuras (painel escuro) ----------
CAVEIRA = """
..kkkkk..
.kWWWWWk.
kWWWWWWwk
kWkkWkkwk
kkEkWkEkk
kWkkWkkwk
.kWWkWWk.
..kWWWk..
..kwkwk..
...kkk..."""


def painel(img):
    x0, y0, x1, y1 = 8, 7, 31, 52
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            # fundo escuro com luz no centro
            d = math.hypot((x - 20) / 12, (y - 24) / 22)
            c = P['k4'] if d < .45 else (P['k3'] if d < .8 else P['k2'])
            if .43 < d < .47 and dither(x, y, .5): c = P['k3']
            if .78 < d < .82 and dither(x, y, .5): c = P['k2']
            img.putpixel((x, y), c)
    for x in range(x0, x1 + 1):
        img.putpixel((x, y0), P['g3']); img.putpixel((x, y1), P['g3'])
    for y in range(y0, y1 + 1):
        img.putpixel((x0, y), P['g3']); img.putpixel((x1, y), P['g3'])
    for x, y in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        img.putpixel((x, y), P['g5'])


def figura(n, s):
    a, a2, a3 = ROUPA[s]
    A, A2, A3 = P[a], P[a2], P[a3]
    f = nova(24, 46)  # coordenadas locais do painel (x 8..31, y 7..52)
    if n == 12:  # rei caveira
        poli(f, [(6, 19), (17, 19), (21, 45), (2, 45)], A)
        poli(f, [(2, 45), (6, 21), (8, 21), (6, 45)], A2)
        poli(f, [(21, 45), (17, 21), (15, 21), (17, 45)], A2)
        ret(f, (10, 19, 13, 45), P['k3'])
        for y in range(22, 45, 5):
            f.putpixel((11, y), P['g4']); f.putpixel((12, y), P['g4'])
        poli(f, [(5, 18), (18, 18), (16, 22), (7, 22)], P['w3'])  # gola de arminho
        for x in (7, 10, 13, 16):
            f.putpixel((x, 20), P['k'])
        stamp(f, CAVEIRA, 7, 8, {'k': P['k'], 'W': P['w3'], 'w': P['w1'], 'E': P['r5']})
        stamp(f, """
G.G.G.G
GgGRGgG
GGGGGGG""", 8, 5, {'G': P['g4'], 'g': P['g2'], 'R': P['r4']})
        pip(f, s, 3 if s in ('oros', 'copas') else 20, 30 if s in ('oros', 'copas') else 26)
    elif n == 10:  # sota encapuzado
        poli(f, [(7, 17), (16, 17), (20, 44), (3, 44)], A)
        for x in (8, 11, 14):
            linha(f, [(x, 22), (x - (1 if x < 11 else -1 if x > 11 else 0), 43)], A2)
        ret(f, (6, 27, 17, 28), A3)
        f.putpixel((11, 27), P['g4']); f.putpixel((12, 27), P['g4'])
        # capuz
        poli(f, [(5, 18), (6, 8), (11, 3), (14, 4), (17, 9), (18, 18)], A3)
        poli(f, [(11, 3), (15, 0), (17, 2), (14, 5)], A3)
        elipse(f, (8, 9, 15, 17), P['k'])
        f.putpixel((10, 12), P['r5']); f.putpixel((13, 12), P['r5'])
        f.putpixel((10, 13), P['r6']) if False else None
        # mãos ossudas
        f.putpixel((4, 30), P['w3']); f.putpixel((19, 30), P['w3'])
        pip(f, s, 4 if s in ('oros', 'copas') else 19, 34 if s in ('oros', 'copas') else 26)
    else:  # cavalo: cabeça de cavalo negro com cavaleiro encapuzado
        poli(f, [(3, 44), (5, 30), (10, 24), (13, 26), (11, 44)], P['m2'])  # pescoço
        poli(f, [(10, 24), (18, 14), (22, 18), (21, 22), (15, 25), (13, 27)], P['m2'])  # cabeça
        linha(f, [(12, 26), (19, 16)], P['m3'])
        linha(f, [(11, 30), (12, 43)], P['m3'])
        poli(f, [(9, 24), (12, 14), (16, 13), (13, 22)], P['k'])  # crina
        linha(f, [(8, 26), (12, 18)], P['k'])
        f.putpixel((18, 17), P['r5']); f.putpixel((17, 17), P['r4'])
        f.putpixel((21, 20), P['k'])  # narina
        linha(f, [(14, 21), (20, 21)], P['g3'])  # rédea
        linha(f, [(14, 21), (9, 30)], P['g3'])
        # cavaleiro (capuz) à esquerda, em cima
        poli(f, [(1, 44), (2, 26), (7, 22), (11, 26), (11, 44)], A)
        poli(f, [(2, 22), (3, 12), (6, 8), (10, 11), (11, 22)], A3)
        elipse(f, (4, 13, 9, 20), P['k'])
        f.putpixel((5, 16), P['r5']); f.putpixel((8, 16), P['r5'])
        pip(f, s, 6 if s in ('oros', 'copas') else 5, 36 if s in ('oros', 'copas') else 32)
    # luz vem da direita: escurece a esquerda das roupas
    sombrear(f, (0, 0, 24, 46), 'esq', .3, cores_ok={A, A2, P['w3'], P['m2']})
    contorno(f, P['k'])
    return f


def carta(n, s):
    img = papel(n * 7 + NAIPES.index(s) * 101)
    moldura(img, s)
    if n >= 10:
        painel(img)
        img.alpha_composite(figura(n, s), (8, 7))
    elif n == 1:
        as_(img, s)
    else:
        for cx, cy in layout(n, s in ('espadas', 'bastos')):
            pip(img, s, cx, cy)
    indice(img, n, s)
    # o selo das manilhas/matadoras não fica mais na carta: depende do modo de jogo,
    # o jogo cola ui/selo_k.png por cima (main.gd, tex_carta)
    return img


def verso():
    img = nova(CW, CH)
    ret(img, (0, 0, CW - 1, CH - 1), P['r1'])
    px = img.load()
    for y in range(2, CH - 2):
        for x in range(2, CW - 2):
            u, v = (x + y) % 6, (x - y) % 6
            px[x, y] = P['g2'] if (u == 0 or v == 0) else P['r2']
            if u == 3 and v == 3:
                px[x, y] = P['g3']
    for x in range(2, CW - 2):
        px[x, 2] = P['g3']; px[x, CH - 3] = P['g3']
    for y in range(2, CH - 2):
        px[2, y] = P['g3']; px[CW - 3, y] = P['g3']
    # medalhão
    elipse(img, (9, 16, 30, 43), P['g3'])
    elipse(img, (10, 17, 29, 42), P['k'])
    sk = nova(9, 10); stamp(sk, CAVEIRA, 0, 0, {'k': P['k'], 'W': P['w3'], 'w': P['w1'], 'E': P['r5']})
    img.alpha_composite(sk.resize((18, 20), Image.NEAREST), (11, 19))
    for x, y in ((0, 0), (CW - 1, 0), (0, CH - 1), (CW - 1, CH - 1)):
        px[x, y] = T
    for x in range(1, CW - 1):
        px[x, 0] = P['k']; px[x, CH - 1] = P['k']
    for y in range(1, CH - 1):
        px[0, y] = P['k']; px[CW - 1, y] = P['k']
    return img


def coringa():
    img = nova(CW, CH)
    ret(img, (1, 1, CW - 2, CH - 2), P['p1'])
    px = img.load()
    for y in range(3, CH - 3):
        for x in range(3, CW - 3):
            d = math.hypot((x - 20) / 16, (y - 27) / 24)
            px[x, y] = P['p2'] if d < .55 else P['p1']
            if .53 < d < .58 and dither(x, y, .5): px[x, y] = P['p1']
    for i in range(16):
        a = i * math.pi / 8
        for r in range(12, 17, 2):
            x, y = int(round(20 + math.cos(a) * r)), int(round(26 + math.sin(a) * r))
            px[x, y] = P['g3']
    # caveira de bobo
    bobo = nova(22, 22)
    poli(bobo, [(9, 9), (2, 2), (5, 1), (10, 7)], P['r3'])
    poli(bobo, [(12, 9), (19, 2), (16, 1), (11, 7)], P['p3'])
    poli(bobo, [(8, 9), (11, 0), (13, 9)], P['g4'])
    for x, y in ((2, 2), (19, 2), (11, 0)):
        elipse(bobo, (x - 1, y - 1, x + 1, y + 1), P['g5'])
    stamp(bobo, CAVEIRA, 6, 10, {'k': P['k'], 'W': P['w3'], 'w': P['w1'], 'E': P['r5']})
    contorno(bobo)
    img.alpha_composite(bobo, (9, 14))
    for x in range(1, CW - 1):
        px[x, 0] = P['g3']; px[x, CH - 1] = P['g3']
    for y in range(1, CH - 1):
        px[0, y] = P['g3']; px[CW - 1, y] = P['g3']
    for x in range(3, CW - 3):
        px[x, 3] = P['p4']; px[x, CH - 4] = P['p4']
    for y in range(3, CH - 3):
        px[3, y] = P['p4']; px[CW - 4, y] = P['p4']
    # "?" no canto
    q = ['##.', '..#', '.#.', '...', '.#.']
    for yy, row in enumerate(q):
        for xx, c in enumerate(row):
            if c == '#':
                px[5 + xx, 5 + yy] = P['g5']; px[CW - 8 + xx, CH - 10 + yy] = P['g5']
    return img


def marca_coringa():
    """Selo roxo que vai por cima de uma carta que veio de coringa."""
    img = nova(CW, CH)
    px = img.load()
    for x in range(CW):
        for y in (0, 1, CH - 2, CH - 1):
            px[x, y] = P['p4'] if y in (0, CH - 1) else P['p3']
    for y in range(CH):
        for x in (0, 1, CW - 2, CW - 1):
            px[x, y] = P['p4'] if x in (0, CW - 1) else P['p3']
    stamp(img, """
.kkkkk.
kpPPPpk
kPwkwPk
kPwwwPk
kpPkPpk
.kkkkk.""", 31, 5, {'k': P['p1'], 'p': P['p2'], 'P': P['p3'], 'w': P['w3']})
    return img


def gerar_cartas():
    for s in NAIPES:
        for n in NUMS:
            salvar(carta(n, s), f'cartas/{n}_{s}.png')
    salvar(verso(), 'cartas/verso.png')
    salvar(coringa(), 'cartas/coringa.png')
    salvar(marca_coringa(), 'cartas/marca_coringa.png')
    for k in range(1, 5):
        sl = nova(CW, CH)
        selo(sl, k)
        salvar(sl.crop((30, 5, 37, 12)), f'ui/selo_{k}.png')


def prova_cartas():
    folha = nova(11 * 42 + 2, 4 * 62 + 2)
    ret(folha, (0, 0, folha.width, folha.height), P['k3'])
    for j, s in enumerate(NAIPES):
        for i, n in enumerate(NUMS):
            folha.alpha_composite(Image.open(os.path.join(ARTE, f'cartas/{n}_{s}.png')), (2 + i * 42, 2 + j * 62))
        extra = ['verso', 'coringa', 'verso', 'coringa'][j]
        folha.alpha_composite(Image.open(os.path.join(ARTE, f'cartas/{extra}.png')), (2 + 10 * 42, 2 + j * 62))
    folha.resize((folha.width * 3, folha.height * 3), Image.NEAREST).save('/tmp/prova_cartas.png')


if __name__ == '__main__':
    gerar_cartas()
    if '--prova' in sys.argv:
        prova_cartas()
    print('arte ok')
