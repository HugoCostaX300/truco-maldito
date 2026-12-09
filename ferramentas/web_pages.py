"""Exporta pra web numa pasta comum (GitHub Pages): wasm e pck normais + PeerJS do online.
Uso: python3 ferramentas/web_pages.py [pasta]   (padrão: export/pages)"""
import os, re, shutil, subprocess, sys
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(R, 'export/pages')
GODOT = os.environ.get('GODOT', '/tmp/godot/godot')
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
subprocess.run([GODOT, '--headless', '--path', R, '--export-release', 'Web', os.path.join(OUT, 'index.html')],
               check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
PJ = os.path.join(R, 'ferramentas/peerjs.min.js')
if os.path.exists(PJ): shutil.copy(PJ, os.path.join(OUT, 'peerjs.min.js'))
h = open(os.path.join(OUT, 'index.html'), encoding='utf-8').read()
h = h.replace('<html lang="en">', '<html lang="pt-BR">')
h = h.replace('background-color: black;', 'background-color: #0b0605;')
h = h.replace('background-color: #242424;', 'background-color: #0b0605;')
h = h.replace('use-filter--true', 'use-filter--false')
open(os.path.join(OUT, 'index.html'), 'w', encoding='utf-8').write(h)
open(os.path.join(OUT, '.nojekyll'), 'w').close()
for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))
