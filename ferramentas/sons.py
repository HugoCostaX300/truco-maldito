"""Efeitos e música do Truco Maldito, sintetizados por código (numpy), sem amostras de terceiros.
Saída: som/*.wav, 16 bits mono 22050 Hz."""
import os, wave
import numpy as np

SR = 22050
R = os.path.join(os.path.dirname(__file__), '..', 'som')
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=.002, d=.1):
    x = np.arange(n) / SR
    e = np.exp(-x / d)
    k = int(a * SR)
    if k: e[:k] *= np.linspace(0, 1, k)
    return e


def passa_baixa(x, k):
    """média móvel simples (k amostras)"""
    if k <= 1: return x
    c = np.cumsum(np.insert(x, 0, 0))
    y = (c[k:] - c[:-k]) / k
    return np.concatenate([y, np.zeros(len(x) - len(y))])


def passa_alta(x, k):
    return x - passa_baixa(x, k)


def eco(x, atraso=.09, ganho=.3, n=4):
    y = np.concatenate([x, np.zeros(int(SR * atraso * n))])
    for i in range(1, n + 1):
        s = int(SR * atraso * i)
        y[s:s + len(x)] += x * ganho ** i
    return y


def pluck(freq, d=1.2, brilho=.5, amort=.996):
    """corda dedilhada (Karplus-Strong)"""
    n = int(SR * d)
    p = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, p)
    buf = passa_baixa(buf, 1 + int((1 - brilho) * 4))
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % p]
        out[i] = v
        buf[i % p] = amort * .5 * (v + buf[(i + 1) % p])
    return out


def salvar(nome, x, vol=.9):
    x = np.asarray(x, dtype=float)
    m = np.max(np.abs(x)) or 1
    x = (x / m * vol * 32767).astype(np.int16)
    os.makedirs(R, exist_ok=True)
    with wave.open(os.path.join(R, nome + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(x.tobytes())


def carta():
    n = int(SR * .09)
    r = rng.uniform(-1, 1, n)
    x = passa_alta(passa_baixa(r, 3), 30) * env(n, .001, .018)
    corpo = np.sin(2 * np.pi * 160 * t(.09)) * env(n, .001, .025) * .6
    return x + corpo


def distribuir():
    n = int(SR * .06)
    r = rng.uniform(-1, 1, n)
    return passa_alta(r, 6) * env(n, .004, .012) * .6


def moeda():
    d = .35
    x = sum(np.sin(2 * np.pi * f * t(d)) * a for f, a in ((2380, 1), (3610, .6), (5270, .35), (6900, .2)))
    x = x * env(len(x), .0005, .07)
    y = np.zeros(int(SR * .45))
    y[:len(x)] += x
    s = int(SR * .07)
    y[s:s + len(x)] += x * .45
    return y


def clique():
    n = int(SR * .035)
    x = rng.uniform(-1, 1, n) * env(n, 0, .003)
    x += np.sin(2 * np.pi * 220 * t(.035)) * env(n, 0, .01) * .7
    return x


def truco():
    d = .7
    tt = t(d)
    f = 95 * np.exp(-tt * 6) + 42
    fase = 2 * np.pi * np.cumsum(f) / SR
    bumbo = np.sin(fase) * env(len(tt), .001, .22)
    r = rng.uniform(-1, 1, len(tt))
    estalo = passa_baixa(r, 2) * env(len(tt), 0, .02) * .8
    madeira = np.sin(2 * np.pi * 310 * tt) * env(len(tt), 0, .04) * .4
    return eco(bumbo + estalo + madeira, .11, .25, 3)


def copo():
    d = .8
    x = sum(np.sin(2 * np.pi * f * t(d)) * a for f, a in ((1870, 1), (2930, .5), (4410, .3), (5120, .15)))
    return x * env(len(x), .0005, .18)


def gole():
    out = np.zeros(int(SR * .7))
    for i, s in enumerate((.0, .22, .44)):
        d = .14
        tt = t(d)
        f = 240 - 120 * tt / d
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / d) ** 2
        k = int(SR * s)
        out[k:k + len(x)] += x * (1 - i * .15)
    return out


def veneno():
    d = 2.2
    tt = t(d)
    x = np.zeros(len(tt))
    for f in (110, 155.6, 164.8, 233.1):  # trítono e meio-tom: azedo
        saw = 2 * ((tt * f) % 1) - 1
        x += passa_baixa(saw, 6)
    trem = .6 + .4 * np.sin(2 * np.pi * 7 * tt)
    x = x * trem * env(len(tt), .02, .9)
    grave = np.sin(2 * np.pi * 55 * tt) * env(len(tt), .01, 1.2) * 1.5
    return eco(x + grave, .17, .3, 3)


def alivio():
    a = pluck(392, 1.0, .7)
    b = pluck(523.3, 1.4, .7)
    y = np.zeros(int(SR * 1.7))
    y[:len(a)] += a
    s = int(SR * .18)
    y[s:s + len(b)] += b
    return y


def arpejo(notas, passo=.13, d=1.6, brilho=.6):
    y = np.zeros(int(SR * (passo * len(notas) + d)))
    for i, f in enumerate(notas):
        p = pluck(f, d, brilho)
        s = int(SR * passo * i)
        y[s:s + len(p)] += p
    return y


NOTA = {n: 440 * 2 ** ((i - 9) / 12) for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}


def nt(s):
    return NOTA[s[:-1]] * 2 ** (int(s[-1]) - 4)


def vitoria():
    return arpejo([nt(x) for x in ('A3', 'C#4', 'E4', 'A4', 'E4', 'A4')], .1, 1.6, .7)


def derrota():
    return arpejo([nt(x) for x in ('E4', 'C4', 'A3', 'E3')], .22, 2.0, .45)


def musica():
    """milonga lenta em lá menor, violão dedilhado, laço de 16 compassos 2/4 a 66 bpm"""
    bpm = 66
    colc = 60 / bpm  # uma semínima
    acordes = [('A2', 'A3', 'C4', 'E4'), ('A2', 'A3', 'C4', 'E4'), ('E2', 'G#3', 'B3', 'D4'), ('E2', 'G#3', 'B3', 'D4'),
               ('A2', 'A3', 'C4', 'E4'), ('A2', 'A3', 'C4', 'E4'), ('D3', 'A3', 'D4', 'F4'), ('E2', 'G#3', 'B3', 'D4'),
               ('F2', 'A3', 'C4', 'F4'), ('F2', 'A3', 'C4', 'F4'), ('E2', 'G#3', 'B3', 'E4'), ('E2', 'G#3', 'B3', 'D4'),
               ('D3', 'A3', 'D4', 'F4'), ('A2', 'A3', 'C4', 'E4'), ('E2', 'G#3', 'B3', 'D4'), ('A2', 'A3', 'C4', 'E4')]
    comp = 2 * colc
    total = int(SR * comp * len(acordes))
    y = np.zeros(total + SR * 3)
    # ritmo de milonga: 3+3+2 colcheias (em semicolcheias: 0, 3, 6 de 8)
    for i, (b, *c) in enumerate(acordes):
        t0 = i * comp
        for k, (pos, quem) in enumerate(((0, 'b'), (1.5, 'c'), (3, 'c'))):
            s = int(SR * (t0 + pos * colc / 2))
            if quem == 'b':
                p = pluck(nt(b), 2.2, .35, .997) * 1.1
            else:
                p = sum(pluck(nt(n), 1.4, .5, .995) for n in c) * .45
            y[s:s + len(p)] += p
        # melodia esparsa no 2º compasso de cada par
        if i % 2 == 1:
            mel = {1: 'E5', 3: 'D5', 5: 'C5', 7: 'B4', 9: 'A4', 11: 'G#4', 13: 'C5', 15: 'A4'}[i]
            p = pluck(nt(mel), 1.8, .65, .996) * .55
            s = int(SR * (t0 + colc * .5))
            y[s:s + len(p)] += p
    # dobra o rabo pra dentro do começo: laço sem emenda
    cauda = y[total:]
    y = y[:total]
    y[:len(cauda)] += cauda
    return passa_baixa(y, 2)


def ambiente():
    """zumbido de bar + estalos do lampião, 8 s em laço"""
    d = 8.0
    n = int(SR * d)
    r = rng.uniform(-1, 1, n)
    zum = passa_baixa(passa_baixa(r, 40), 40) * 6
    zum += np.sin(2 * np.pi * 60 * t(d)) * .05
    for _ in range(26):
        s = rng.integers(0, n - 400)
        k = rng.integers(40, 300)
        zum[s:s + k] += rng.uniform(-1, 1, k) * env(k, 0, .004) * rng.uniform(.2, .6)
    # emenda suave
    f = int(SR * .3)
    zum[:f] *= np.linspace(0, 1, f) ** .5
    zum[-f:] *= np.linspace(1, 0, f) ** .5
    return zum


def coracao():
    """batida de coração em laço (lub-dub, ~70 bpm, 2 batidas): tensão na hora dos copos"""
    per = .86
    y = np.zeros(int(SR * per * 2))
    def bate(ini, f0, amp, d):
        x = t(.22)
        fase = 2 * np.pi * np.cumsum(f0 * (1 - .45 * x / .22)) / SR   # tom que cai
        b = (np.sin(fase) + .45 * np.sin(2 * fase) + .2 * np.sin(3 * fase)) * env(len(x), .004, d) * amp   # harmônicos: celular não toca 60 Hz
        b += passa_baixa(np.random.default_rng(3).uniform(-1, 1, len(x)), 30) * env(len(x), .001, .02) * amp * .6
        s = int(SR * ini)
        y[s:s + len(b)] += b
    for k in range(2):
        bate(k * per, 62, 1.0, .07)
        bate(k * per + .24, 54, .7, .06)
    return passa_baixa(y, 6)


def trovao():
    """trovão longe: estalo abafado e ronco grave que rola e some (~3,5 s)"""
    g = np.random.default_rng(11)
    d = 3.6
    n = int(SR * d)
    r = g.uniform(-1, 1, n)
    ronco = passa_baixa(passa_baixa(passa_baixa(r, 60), 60), 40) * 30
    x = t(d)
    e = np.minimum(1, x / .25) * np.exp(-x / 1.1)
    e *= 1 + .5 * np.sin(2 * np.pi * 1.7 * x) * np.exp(-x / .8)   # rolando
    est = passa_baixa(g.uniform(-1, 1, n), 8) * np.exp(-x / .06) * .5
    return ronco * e + est


if __name__ == '__main__':
    for nome, fn, vol in (('carta', carta, .8), ('distribuir', distribuir, .5), ('moeda', moeda, .55), ('clique', clique, .45),
                          ('truco', truco, .95), ('copo', copo, .6), ('gole', gole, .7), ('veneno', veneno, .9),
                          ('alivio', alivio, .6), ('vitoria', vitoria, .7), ('derrota', derrota, .7),
                          ('musica', musica, .5), ('ambiente', ambiente, .35), ('coracao', coracao, .9), ('trovao', trovao, .8)):
        salvar(nome, fn(), vol)
        print('ok', nome)
