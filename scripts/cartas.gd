class_name Cartas
## Baralho espanhol de 40 cartas e as contas do truco.

const NAIPES := ["oros", "copas", "espadas", "bastos"]
const NUMS := [1, 2, 3, 4, 5, 6, 7, 10, 11, 12]
const FIG := {10: "Sota", 11: "Cavalo", 12: "Rei"}
const SN := {"oros": "ouros", "copas": "copas", "espadas": "espadas", "bastos": "bastos"}
## nomes do baralho brasileiro (paulista e mineiro): 10 = dama, 11 = valete, 12 = rei
const FIG_BR := {1: "Ás", 10: "Dama", 11: "Valete", 12: "Rei"}
const SN_BR := {"oros": "ouros", "copas": "copas", "espadas": "espadas", "bastos": "paus"}
## ordem base, do mais fraco ao mais forte (igual nos três modos; só as manilhas mudam)
const ORDEM := [4, 5, 6, 7, 10, 11, 12, 1, 2, 3]
const MODOS := ["gaucho", "paulista", "mineiro"]
const MODO_NOME := {"gaucho": "Gaúcho", "paulista": "Paulista", "mineiro": "Mineiro"}
## paulista: força das manilhas pelo naipe (paus, o zap, é a maior)
const MANILHA_NAIPE := {"oros": 11, "espadas": 12, "copas": 13, "bastos": 14}

## Regra da força em vigor. Global porque uma partida por vez usa as cartas;
## a Partida acerta isto a cada mão nova (modo e, no paulista, a manilha da vira).
static var modo := "gaucho"
static var manilha_n := 0


static func carta(n: int, s: String, id: int) -> Dictionary:
	return {"n": n, "s": s, "id": id, "cor": false}


static func baralho(rng: RandomNumberGenerator) -> Array:
	var d: Array = []
	var id := 0
	for s in NAIPES:
		for n in NUMS:
			d.append(carta(n, s, id))
			id += 1
	for i in range(d.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = d[i]
		d[i] = d[j]
		d[j] = t
	return d


## Força da carta no truco: 11 a 14 são as quatro manilhas/matadoras, 1 a 10 a ordem base.
static func forca(c: Dictionary) -> int:
	var n: int = c.n
	var s: String = c.s
	match modo:
		"paulista":
			if n == manilha_n: return MANILHA_NAIPE.get(s, 1)
		"mineiro":
			if n == 4 and s == "bastos": return 14      # zap
			if n == 7 and s == "copas": return 13       # sete copas
			if n == 1 and s == "espadas": return 12     # espadilha
			if n == 7 and s == "oros": return 11        # pica-fumo
		_:
			if n == 1 and s == "espadas": return 14
			if n == 1 and s == "bastos": return 13
			if n == 7 and s == "espadas": return 12
			if n == 7 and s == "oros": return 11
	return maxi(1, ORDEM.find(n) + 1)


## 1 a 4 se a carta é manilha/matadora (1 = a maior), senão 0: qual selo pôr na carta.
static func selo(c: Dictionary) -> int:
	if c.get("cor", false) and c.n == 0: return 0
	var f := forca(c)
	return 15 - f if f >= 11 else 0


## Paulista: o número que vira manilha é o seguinte ao da vira (depois do 3 vem o 4).
static func proxima(n: int) -> int:
	return ORDEM[(ORDEM.find(n) + 1) % ORDEM.size()]


static func nome_num(n: int) -> String:
	if modo == "gaucho": return FIG.get(n, str(n))
	return FIG_BR.get(n, str(n))


static func ev(n: int) -> int:
	return 0 if n >= 10 else n


static func pontos_envido(cs: Array) -> int:
	var best := -1
	for s in NAIPES:
		var v: Array = []
		for c in cs:
			if c.s == s: v.append(ev(c.n))
		if v.size() >= 2:
			v.sort()
			v.reverse()
			best = maxi(best, 20 + v[0] + v[1])
	if best >= 0: return best
	var m := 0
	for c in cs: m = maxi(m, ev(c.n))
	return m


static func tem_flor(cs: Array) -> bool:
	if cs.size() < 3: return false
	for c in cs:
		if c.s != cs[0].s: return false
	return true


static func pontos_flor(cs: Array) -> int:
	var t := 20
	for c in cs: t += ev(c.n)
	return t


static func nome(c: Dictionary) -> String:
	if c.get("cor", false) and c.n == 0: return "Coringa"
	var base := "%s de %s" % [nome_num(c.n), (SN if modo == "gaucho" else SN_BR)[c.s]]
	return base + (" (coringa)" if c.get("cor", false) else "")


static func maior_carta(c: Dictionary) -> int:
	return forca(c)


## Escolhe pro coringa a carta mais forte que não está na mão.
static func coringa_auto(mao: Array, c: Dictionary) -> void:
	var todas: Array = []
	for s in NAIPES:
		for n in NUMS:
			todas.append({"n": n, "s": s})
	todas.sort_custom(func(a, b): return forca(a) > forca(b))
	for x in todas:
		var tem := false
		for y in mao:
			if y.id != c.id and y.n == x.n and y.s == x.s: tem = true
		if not tem:
			c.n = x.n
			c.s = x.s
			return
