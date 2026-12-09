"""Exporta pra web e prepara pra hospedar onde arquivo >32 MB não passa:
wasm vai comprimido (index.wasm.gz) e um fetch embrulhado descomprime no navegador."""
import gzip, os, re, shutil, subprocess, sys
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.join(R, 'export/web')
GODOT = os.environ.get('GODOT', '/tmp/godot/godot')
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
subprocess.run([GODOT, '--headless', '--path', R, '--export-release', 'Web', os.path.join(OUT, 'index.html')],
               check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
w = os.path.join(OUT, 'index.wasm')
import base64
# o host só serve alguns tipos (sem .pck/.gz) e no máximo 32 MB por arquivo:
# wasm vai gzip+base64 num .txt; pck vai base64 num .txt
with open(w, 'rb') as f: dados = gzip.compress(f.read(), 9)
open(os.path.join(OUT, 'wasm.gz.b64.txt'), 'w').write(base64.b64encode(dados).decode())
os.remove(w)
pk = os.path.join(OUT, 'index.pck')
with open(pk, 'rb') as f: open(os.path.join(OUT, 'pck.b64.txt'), 'w').write(base64.b64encode(f.read()).decode())
os.remove(pk)
# PeerJS (online) vai junto: não depende do unpkg nem da política de rede do host
PJ = os.path.join(R, 'ferramentas/peerjs.min.js')
if os.path.exists(PJ): shutil.copy(PJ, os.path.join(OUT, 'peerjs.min.js'))
for x in ('index.apple-touch-icon.png',):
    p = os.path.join(OUT, x)
    if os.path.exists(p): os.remove(p)
h = open(os.path.join(OUT, 'index.html'), encoding='utf-8').read()
h = h.replace('<html lang="en">', '<html lang="pt-BR">')
h = h.replace('<title>Truco Maldito</title>', '''<title>Truco Maldito</title>
<meta name="claude:search" content="Jogo de truco espanhol em pixel art num bar sombrio: você enfrenta quatro rivais em sequência, aposta moedas, compra truques sujos na loja e quem perde mão trucada bebe de uma bandeja onde um copo é veneno. Feito em Godot, tela em retrato, cartas desenhadas à mão.">''')
h = re.sub(r'<link rel="apple-touch-icon"[^>]*>', '', h)
h = h.replace('background-color: black;', 'background-color: #0b0605;')
h = h.replace('background-color: #242424;', 'background-color: #0b0605;')
h = h.replace('use-filter--true', 'use-filter--false')
patch = '''<script>
(function () {
	const of = window.fetch.bind(window);
	const T = new Uint8Array(128);
	const A = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
	for (let i = 0; i < 64; i++) T[A.charCodeAt(i)] = i;
	function b64(s) {
		s = s.replace(/[^A-Za-z0-9+/]/g, '');
		const n = s.length, out = new Uint8Array((n * 3) >> 2);
		let o = 0, i = 0;
		for (; i + 4 <= n; i += 4) {
			const v = (T[s.charCodeAt(i)] << 18) | (T[s.charCodeAt(i + 1)] << 12) | (T[s.charCodeAt(i + 2)] << 6) | T[s.charCodeAt(i + 3)];
			out[o++] = v >> 16; out[o++] = (v >> 8) & 255; out[o++] = v & 255;
		}
		if (n - i === 2) { out[o++] = (T[s.charCodeAt(i)] << 2) | (T[s.charCodeAt(i + 1)] >> 4); }
		else if (n - i === 3) { const v = (T[s.charCodeAt(i)] << 10) | (T[s.charCodeAt(i + 1)] << 4) | (T[s.charCodeAt(i + 2)] >> 2); out[o++] = v >> 8; out[o++] = v & 255; }
		return out.subarray(0, o);
	}
	async function pega(arq, gz, tipo) {
		const r = await of(arq);
		if (!r.ok) return r;
		const bytes = b64(await r.text());
		let body = new Blob([bytes]).stream();
		if (gz) body = body.pipeThrough(new DecompressionStream('gzip'));
		return new Response(body, { status: 200, headers: { 'Content-Type': tipo } });
	}
	window.fetch = function (u, o) {
		const s = typeof u === 'string' ? u : (u && u.url) || '';
		if (/index\\.wasm(\\?|$)/.test(s)) return pega('wasm.gz.b64.txt', true, 'application/wasm');
		if (/index\\.pck(\\?|$)/.test(s)) return pega('pck.b64.txt', false, 'application/octet-stream');
		return of(u, o);
	};
})();
</script>
		<script src="index.js"></script>'''
assert '<script src="index.js"></script>' in h
h = h.replace('<script src="index.js"></script>', patch, 1)
open(os.path.join(OUT, 'index.html'), 'w', encoding='utf-8').write(h)
for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))
