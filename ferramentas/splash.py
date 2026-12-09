"""Tela de abertura (boot splash e capa do loader web): 216x384, depois ampliada 4x sem filtro."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageEnhance
R = os.path.join(os.path.dirname(__file__), '..')
A = os.path.join(R, 'arte')
fundo = Image.open(os.path.join(A, 'cenario/fundo.png')).convert('RGBA')
img = ImageEnhance.Brightness(fundo).enhance(.35)
# vinheta
v = Image.new('RGBA', img.size, (0, 0, 0, 0)); d = ImageDraw.Draw(v)
for i in range(40):
    d.rectangle((i, i, 215 - i, 383 - i), outline=(8, 4, 3, 200 - i * 5))
img.alpha_composite(v)
for i, (n, s) in enumerate([(1, 'bastos'), (1, 'espadas'), (7, 'oros')]):
    c = Image.open(os.path.join(A, f'cartas/{n}_{s}.png')).convert('RGBA')
    img.alpha_composite(c, (46 + i * 42, 120 + abs(i - 1) * 6))
rv = Image.open(os.path.join(A, 'rivais/dono_confiante.png')).convert('RGBA')
img.alpha_composite(rv, (72, 40))
d = ImageDraw.Draw(img); d.fontmode = '1'
ft = ImageFont.truetype(os.path.join(R, 'fontes/Jacquard12-Regular.ttf'), 24)
fs = ImageFont.truetype(os.path.join(R, 'fontes/Silkscreen-Regular.ttf'), 8)
def centro(t, y, f, cor, sombra=True):
    w = d.textlength(t, font=f); x = (216 - w) // 2
    if sombra: d.text((x + 1, y + 1), t, font=f, fill=(0, 0, 0))
    d.text((x, y), t, font=f, fill=cor)
centro('Truco Maldito', 200, ft, (236, 224, 191))
centro('UM COPO É VENENO', 232, fs, (192, 38, 44))
centro('EMBARALHANDO...', 330, fs, (176, 154, 112))
img = img.resize((216 * 2, 384 * 2), Image.NEAREST)
img.convert('RGB').save(os.path.join(R, 'splash.png'))
print('ok')
