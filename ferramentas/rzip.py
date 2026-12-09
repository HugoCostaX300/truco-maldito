import io, sys, zipfile, urllib.request, ssl, os
URL = sys.argv[1]
ctx = ssl.create_default_context(cafile=os.environ.get('SSL_CERT_FILE'))
class RF(io.RawIOBase):
    def __init__(s, url):
        s.url = url; s.pos = 0
        r = urllib.request.urlopen(urllib.request.Request(url, method='HEAD'), context=ctx)
        s.size = int(r.headers['Content-Length']); s.url = r.url
    def seekable(s): return True
    def readable(s): return True
    def tell(s): return s.pos
    def seek(s, off, wh=0):
        s.pos = off if wh == 0 else (s.pos + off if wh == 1 else s.size + off); return s.pos
    def read(s, n=-1):
        if n < 0: n = s.size - s.pos
        if n == 0 or s.pos >= s.size: return b''
        end = min(s.size, s.pos + n) - 1
        req = urllib.request.Request(s.url, headers={'Range': f'bytes={s.pos}-{end}'})
        d = urllib.request.urlopen(req, context=ctx).read()
        s.pos += len(d); return d
    def readinto(s, b):
        d = s.read(len(b)); b[:len(d)] = d; return len(d)
f = RF(URL)
print('size', f.size)
z = zipfile.ZipFile(io.BufferedReader(f, buffer_size=1 << 20))
names = z.namelist()
if len(sys.argv) < 3:
    for i in z.infolist(): print(i.filename, i.file_size)
else:
    for want in sys.argv[3:]:
        for nm in names:
            if nm.endswith(want):
                out = os.path.join(sys.argv[2], nm); os.makedirs(os.path.dirname(out), exist_ok=True)
                open(out, 'wb').write(z.read(nm)); print('ok', nm)
