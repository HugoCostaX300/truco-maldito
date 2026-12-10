class_name Partida
extends RefCounted
## Uma partida de Truco Maldito: 2, 4 ou 6 lugares em dois times (A = Ouros, B = Copas),
## sentados alternados. Só regras e estado: quem chama decide o tempo (timers, animações)
## e chama continuar() depois de cada resultado. Serve pro solo e pro host do online.

signal fala(seat: int, txt: String, grande: bool)
signal facanha_feita(txt: String, quem: String)
signal mudou
signal sinalizou(seat: int, gesto: String, pegos: Array)   # pegos: lugares do outro time que viram o sinal

const MOEDAS0 := 150
const CORINGA_P := 0.08
const EN := {"envido": "Envido", "real": "Real envido", "falta": "Falta envido"}
const TN := {2: "Truco!", 3: "Retruco!", 4: "Vale quatro!"}
## escada do truco por modo: nome de cada nível e quanto a mão vale (× aposta)
const TN_MODO := {"gaucho": TN, "paulista": {2: "Truco!", 3: "Seis!", 4: "Nove!", 5: "Doze!"},
	"mineiro": {2: "Truco!", 3: "Seis!", 4: "Dez!", 5: "Doze!"}}
const VALOR := {"gaucho": [0, 1, 2, 3, 4], "paulista": [0, 1, 3, 6, 9, 12], "mineiro": [0, 2, 4, 6, 10, 12]}
const TNOME := {"A": "Ouros", "B": "Copas"}
const HAB := [
	{"k": "espiar", "n": "Espiar", "c": 60, "alvo": true, "d": "Vê uma carta do rival. Só você sabe."},
	{"k": "mordaca", "n": "Mordaça", "c": 120, "alvo": true, "d": "O rival não pode cantar nada nesta mão."},
	{"k": "cabresto", "n": "Cabresto", "c": 120, "alvo": true, "d": "O rival é obrigado a dizer quero pra tudo."},
	{"k": "maonova", "n": "Mão nova", "c": 80, "alvo": false, "d": "Troca suas 3 cartas por outras do baralho."},
	{"k": "troca", "n": "Troca forçada", "c": 140, "alvo": true, "d": "Troca a sua mão com a do rival."},
	{"k": "copo", "n": "Copo marcado", "c": 70, "alvo": false, "d": "Descobre se um copo da sua fileira é veneno. Só você sabe."},
	{"k": "seguro", "n": "Seguro", "c": 100, "alvo": false, "d": "Se perder a mão trucada, não bebe. Segredo até usar."},
]
const FX := {"blefe": ["Blefe insano", 50], "mentira": ["Envido mentiroso", 30], "virada": ["Virada", 40],
	"coragem": ["Coragem", 20], "sobrevive": ["Sobrevivente", 25]}

var rng := RandomNumberGenerator.new()
var n := 2
var nomes: Array = []
var chips := {"A": MOEDAS0, "B": MOEDAS0}
var copos: Array = []     # uma fileira por lugar: copos[s] = [{veneno, bebido}, ...], 1 veneno em cada
var marcas := {}          # seat -> {indice_do_copo_na_fileira_dele: veneno?}
var mao_next := 0
var mao_no := 0
var fase := "loja"        # loja, jogo, resultado, copo, fim
var castigo = null        # {seat, team, copo, veneno, restam, nivel, derramou, pagou, gritou}
var over = null           # {loser, why}
var registro: Array = []
var h := {}
var _depois := ""         # o que continuar() faz depois de um resultado
var modo := "gaucho"      # gaucho (envido e flor), paulista (vira e manilha), mineiro (manilhas fixas)
var _cast := -1
var _cast_n := 1          # quantos copos quem perdeu tem que beber (2 se gritou por último e perdeu)
var _cast_nivel := 2      # nível do truco aceito (2 = truco, 3 = retruco...)
var contas := {}          # seat -> quantas vezes já pagou a conta (cada vez fica mais cara)
const CONTA := 30         # pagar a conta: 30 × nível do grito + 30 por conta já paga
var deck_fixo: Array = []  # aula: baralho montado (cartas na ordem de distribuição)
var sem_coringa := false
var n_copos := 6          # bandeja curta: 3
var classico := false     # clássico: por pontos, sem loja, sem moedas, sem copos
var meta := 12            # pontos pra ganhar no clássico (30 no gaúcho)
var pontos := {"A": 0, "B": 0}

## sinais entre parceiros: cada gesto diz a força da maior carta (14 = a maior manilha, 10 = um três)
const GESTOS := ["pisca", "sobrancelha", "lingua", "boca", "labio", "nada"]
const GESTO_FORCA := {"pisca": 14, "sobrancelha": 13, "lingua": 12, "boca": 11, "labio": 10, "nada": 0}
const GESTO_TXT := {"pisca": "*pisca*", "sobrancelha": "*ergue a sobrancelha*", "lingua": "*mostra a língua*",
	"boca": "*entorta a boca*", "labio": "*morde o lábio*", "nada": "*fecha os olhos*"}
const SINAL_PEGA := 0.2


static func tm(s: int) -> String:
	return "B" if s % 2 == 1 else "A"


static func ot(t: String) -> String:
	return "B" if t == "A" else "A"


func _init(lugares: int, nomes_: Array, semente: int = 0, moedas := {"A": MOEDAS0, "B": MOEDAS0}) -> void:
	n = lugares
	nomes = nomes_
	if semente: rng.seed = semente
	else: rng.randomize()
	chips = moedas.duplicate()
	mao_next = rng.randi_range(0, n - 1)
	nova_bandeja()


func log_(t: String) -> void:
	registro.push_front(t)
	if registro.size() > 40: registro.resize(40)


func nome_time(t: String) -> String:
	return nomes[0 if t == "A" else 1] if n == 2 else "Time " + TNOME[t]


func ante() -> int:
	if classico: return 1
	return 5 + 5 * int((mao_no - 1) / 5)


## fileiras novas pra todo mundo (cada lugar tem a sua, com um veneno)
func nova_bandeja() -> void:
	marcas = {}
	copos = []
	for s in n: copos.append(_fileira())


func _fileira() -> Array:
	var v := rng.randi_range(0, n_copos - 1)
	var f: Array = []
	for i in n_copos: f.append({"veneno": i == v, "bebido": false})
	return f


func nova_fileira(s: int) -> void:
	copos[s] = _fileira()
	marcas.erase(s)


## copos que ainda restam na fileira de s
func copos_rest(s: int) -> int:
	var k := 0
	for c in copos[s]: if not c.bebido: k += 1
	return k


func copos_bebidos() -> int:
	var k := 0
	for f in copos:
		for c in f: if c.bebido and not c.get("derramado", false): k += 1
	return k


## grito maior, mais copo limpo vai pro chão antes de beber (truco 0, retruco 1, vale quatro 2...).
## Sobra sempre pelo menos um copo limpo além dos que a pessoa vai beber.
func _derramar(s: int, k: int) -> int:
	var fl: Array = copos[s]
	var feitos := 0
	for _i in k:
		var limpos: Array = []
		for i in fl.size(): if not fl[i].bebido and not fl[i].veneno: limpos.append(i)
		if limpos.size() <= castigo.restam: break
		var i: int = limpos[rng.randi_range(0, limpos.size() - 1)]
		fl[i].bebido = true
		fl[i]["derramado"] = true
		feitos += 1
	if feitos:
		log_("%s: %s pro chão antes de beber." % [nomes[s], "1 copo limpo foi" if feitos == 1 else "%d copos limpos foram" % feitos])
	return feitos


## preço de pagar a conta (pular um copo) pra quem está bebendo
func preco_conta(s: int) -> int:
	var nv: int = castigo.get("nivel", 2) if castigo else 2
	return CONTA * nv + CONTA * contas.get(s, 0)


func pode_pagar_conta(s: int) -> bool:
	return fase == "copo" and castigo != null and s == castigo.seat and castigo.copo < 0 \
		and castigo.restam > 0 and chips[tm(s)] > preco_conta(s)


## paga pra não beber um copo (sai das moedas do time; não pode zerar)
func pagar_conta(s: int) -> bool:
	if not pode_pagar_conta(s): return false
	var pr := preco_conta(s)
	chips[tm(s)] -= pr
	contas[s] = contas.get(s, 0) + 1
	castigo.restam -= 1
	castigo.pagou += 1
	log_("%s pagou a conta: %d moedas pra não beber." % [nomes[s], pr])
	fala.emit(s, "Pago a conta!", false)
	if castigo.restam <= 0:
		_depois = "nova"
		fase = "pagou"
	mudou.emit()
	return true


func quebrou() -> bool:
	if classico: return pontos.A >= meta or pontos.B >= meta
	return chips.A <= 0 or chips.B <= 0


func pagar(de: String, para: String, amt: int, por: String) -> int:
	if classico:
		pontos[para] += amt
		log_("%s faz %d %s (%s)." % [nome_time(para), amt, "ponto" if amt == 1 else "pontos", por])
		return amt
	var a := mini(amt, chips[de])
	chips[de] -= a
	chips[para] += a
	log_("%s leva %d moedas (%s)." % [nome_time(para), a, por])
	return a


func facanha(t: String, k: String, s: int = -1) -> void:
	if classico: return
	var nm: String = FX[k][0]
	var v: int = FX[k][1]
	chips[t] += v
	var quem: String = nomes[s] if s >= 0 else nome_time(t)
	log_("%s! %s ganha %d moedas." % [nm, quem, v])
	facanha_feita.emit("%s! +%d" % [nm, v], quem)


# ---------- Mão ----------
## nome do grito de cada nível do truco, no modo da partida
func tn(v: int) -> String:
	return TN_MODO[modo].get(v, "Truco!")


func nivel_max() -> int:
	return 4 if modo == "gaucho" else 5


## quanto a mão vale (× aposta) no nível v do truco
func valor(v: int) -> int:
	var l: Array = VALOR[modo]
	return l[clampi(v, 0, l.size() - 1)]


func cur() -> Dictionary:
	return h.tricks[h.tricks.size() - 1]


func nova_mao() -> void:
	var d: Array = Cartas.baralho(rng) if deck_fixo.is_empty() else deck_fixo.duplicate(true)
	Cartas.modo = modo
	var vira = null
	if modo == "paulista":
		vira = d.pop_at(3 * n)      # vira fica de cara pra cima; o número seguinte é manilha
		Cartas.manilha_n = Cartas.proxima(vira.n)
	var mao := mao_next
	mao_next = (mao + 1) % n
	mao_no += 1
	h = {"mao": mao, "orig": [], "hands": [], "tricks": [_vaza(mao)], "turn": mao,
		"truco": {"val": 1, "raiser": "", "pend": null, "resp": {"A": -1, "B": -1}},
		"env": {"done": false, "pend": false, "calls": [], "by": -1},
		"ended": false, "res": null, "ante": ante(), "deck": d.slice(3 * n), "env_rev": null,
		"loja": {"pronto": [], "compras": []},
		"ef": {"mordaca": {"A": false, "B": false}, "cabresto": {"A": false, "B": false}, "seguro": {"A": false, "B": false}},
		"vistos": [], "vira": vira}
	for s in n:
		h.orig.append(d.slice(3 * s, 3 * s + 3))
		h.hands.append(h.orig[s].duplicate())
		h.loja.pronto.append(false)
		h.vistos.append([])
	fase = "loja"
	castigo = null
	log_("Mão %d · aposta %d · %s é mão." % [mao_no, h.ante, nomes[mao]])
	if not sem_coringa and rng.randf() < CORINGA_P:
		var s := rng.randi_range(0, n - 1)
		var i := rng.randi_range(0, 2)
		var c := {"n": 0, "s": "", "id": 100 + mao_no, "cor": true}
		h.hands[s][i] = c
		h.orig[s][i] = c
		log_("Alguém tirou um coringa...")
	if classico:
		var esp := especial()
		if not esp.is_empty():
			var no_lim: Array = []
			for t in ["A", "B"]:
				if pontos[t] == esp.lim: no_lim.append(t)
			if no_lim.size() == 2:
				h["ferro"] = true
				h["valor_fixo"] = valor(1)
				log_("Mão de ferro: todo mundo joga no escuro, sem truco. Quem levar, ganha.")
			elif no_lim.size() == 1:
				h["onze"] = no_lim[0]
				fase = "onze"
				# o time da mão de onze vê as cartas do parceiro
				for s in n:
					if tm(s) != no_lim[0]: continue
					for o in n:
						if o != s and tm(o) == tm(s):
							for c in h.hands[o]: h.vistos[s].append({"alvo": o, "c": c})
				log_("Mão de %s: %s vê as cartas do parceiro e decide se joga (vale %d) ou corre (%s faz %d)." % [
					"dez" if esp.lim == 10 else "onze", nome_time(no_lim[0]), esp.vale, nome_time(ot(no_lim[0])), esp.corre])
				mudou.emit()
				return
		fechar_loja()
		return
	mudou.emit()


## mão de onze (paulista) e de dez (mineiro), só no clássico
func especial() -> Dictionary:
	if not classico: return {}
	match modo:
		"paulista": return {"lim": 11, "vale": 3, "corre": 1}
		"mineiro": return {"lim": 10, "vale": 4, "corre": 2}
	return {}


## o time na mão de onze decide: jogar (vale mais, sem truco) ou correr (o outro time pontua)
func decidir_onze(s: int, jogar: bool) -> bool:
	if fase != "onze" or tm(s) != h.get("onze", ""): return false
	var esp := especial()
	if jogar:
		fala.emit(s, "Vamos jogar!", false)
		h["valor_fixo"] = esp.vale
		fase = "jogo"
		mudou.emit()
	else:
		fala.emit(s, "Corremos.", false)
		h["valor_fixo"] = esp.corre
		fase = "jogo"
		fim_mao(ot(tm(s)), 1, "correu na mão de %s" % ("dez" if esp.lim == 10 else "onze"))
	return true


## sinal pro parceiro. Se o gesto bate com uma carta da mão, o parceiro fica sabendo dela;
## cada rival tem uma chance de pegar o sinal no ar (e aí sabe também).
func sinal(s: int, gesto: String) -> bool:
	if fase != "jogo" or h.is_empty() or h.ended or n < 4 or not (gesto in GESTOS): return false
	var feitos: Dictionary = h.get("sinais", {})
	if feitos.get(s, 0) >= 1: return false
	feitos[s] = feitos.get(s, 0) + 1
	h["sinais"] = feitos
	var carta = null
	for c in h.hands[s]:
		if GESTO_FORCA[gesto] > 0 and Cartas.forca(c) == GESTO_FORCA[gesto]: carta = c
	var pegos: Array = []
	for o in n:
		if tm(o) == tm(s): continue
		if rng.randf() < SINAL_PEGA: pegos.append(o)
	if carta != null:
		for o in n:
			if o == s or not (tm(o) == tm(s) or o in pegos): continue
			var ja := false
			for v in h.vistos[o]: if v.c.id == carta.id: ja = true
			if not ja: h.vistos[o].append({"alvo": s, "c": carta})
	log_("%s fez um sinal%s." % [nomes[s], " e o outro time viu" if pegos.size() else ""])
	sinalizou.emit(s, gesto, pegos)
	return true


## o gesto honesto pra mão do lugar s (o bot usa; o jogador pode blefar)
func gesto_de(s: int) -> String:
	var top := 0
	for c in h.hands[s]: top = maxi(top, Cartas.forca(c))
	for g in GESTOS:
		if GESTO_FORCA[g] == top and top >= 10: return g
	return "nada"


func _vaza(lead: int) -> Dictionary:
	var cs: Array = []
	cs.resize(n)
	return {"lead": lead, "cards": cs, "w": "", "ws": -1}


func coringa_pendente(s: int) -> Dictionary:
	for c in h.hands[s]:
		if c.cor and c.n == 0: return c
	return {}


func declarar_coringa(s: int, num: int, naipe: String) -> bool:
	if fase != "loja": return false
	var c := coringa_pendente(s)
	if c.is_empty() or not (num in Cartas.NUMS) or not (naipe in Cartas.NAIPES): return false
	c.n = num
	c.s = naipe
	log_("%s declarou o coringa." % nomes[s])
	mudou.emit()
	return true


func pronto(s: int) -> void:
	if fase != "loja": return
	h.loja.pronto[s] = true
	if not (false in h.loja.pronto): fechar_loja()
	else: mudou.emit()


func fechar_loja() -> void:
	if fase != "loja": return
	for s in n:
		for c in h.hands[s]:
			if c.cor and c.n == 0: Cartas.coringa_auto(h.hands[s], c)
	fase = "jogo"
	if modo == "gaucho" and _flor(): return
	mudou.emit()


func _flor() -> bool:
	var fl := {"A": [], "B": []}
	for s in n:
		if Cartas.tem_flor(h.orig[s]):
			fl[tm(s)].append(Cartas.pontos_flor(h.orig[s]))
			fala.emit(s, "Flor!", true)
	if fl.A.size() or fl.B.size():
		h.env.done = true
		var w: String
		var u: int
		if fl.A.size() and fl.B.size():
			var a: int = fl.A.max()
			var b: int = fl.B.max()
			w = "A" if a > b else ("B" if b > a else tm(h.mao))
			u = 6
			log_("Flor contra flor: %s %d, %s %d." % [TNOME.A, a, TNOME.B, b])
		else:
			w = "A" if fl.A.size() else "B"
			u = 3
		pagar(ot(w), w, u * h.ante, "flor (%d)" % u)
		if quebrou():
			fim_jogo("", "pontos" if classico else "moedas")
			return true
	return false


func comprar(s: int, k: String, alvo: int = -1) -> bool:
	if fase != "loja" or s in h.loja.compras or h.loja.pronto[s]: return false
	var hb := {}
	for x in HAB: if x.k == k: hb = x
	var t := tm(s)
	if hb.is_empty() or chips[t] <= hb.c: return false
	if hb.alvo and (alvo < 0 or alvo >= n or tm(alvo) == t): alvo = (s + 1) % n
	var nm: String = nomes[s]
	match k:
		"espiar":
			var l: Array = []
			for c in h.hands[alvo]:
				var visto := false
				for v in h.vistos[s]: if v.c.id == c.id: visto = true
				if not visto and not (c.cor and c.n == 0): l.append(c)
			if l.is_empty(): return false
			h.vistos[s].append({"alvo": alvo, "c": l[rng.randi_range(0, l.size() - 1)]})
			log_("%s comprou algo em segredo." % nm)
		"mordaca":
			h.ef.mordaca[tm(alvo)] = true
			fala.emit(s, "Mordaça!", true)
		"cabresto":
			h.ef.cabresto[tm(alvo)] = true
			fala.emit(s, "Cabresto!", true)
		"maonova":
			var nova: Array = h.deck.slice(0, 3)
			h.deck = h.deck.slice(3)
			h.hands[s] = nova
			h.orig[s] = nova.duplicate()
			for v in h.vistos: v.assign(v.filter(func(x): return x.alvo != s))
			log_("%s pediu mão nova." % nm)
		"troca":
			var a: Array = h.hands[s]
			h.hands[s] = h.hands[alvo]
			h.hands[alvo] = a
			var o: Array = h.orig[s]
			h.orig[s] = h.orig[alvo]
			h.orig[alvo] = o
			for v in h.vistos: v.clear()
			fala.emit(s, "Troca forçada!", true)
			log_("%s trocou de mão com %s." % [nm, nomes[alvo]])
		"copo":
			var m: Dictionary = marcas.get(s, {})
			var l: Array = []
			var fl: Array = copos[s]
			for i in fl.size(): if not fl[i].bebido and not m.has(i): l.append(i)
			if l.is_empty(): return false
			var i: int = l[rng.randi_range(0, l.size() - 1)]
			m[i] = fl[i].veneno
			marcas[s] = m
			log_("%s comprou algo em segredo." % nm)
		"seguro":
			h.ef.seguro[t] = true
			log_("%s comprou algo em segredo." % nm)
	chips[t] -= hb.c
	h.loja.compras.append(s)
	h.loja.pronto[s] = true
	if not (false in h.loja.pronto): fechar_loja()
	else: mudou.emit()
	return true


# ---------- Quem joga ----------
func quem() -> Dictionary:
	if h.env.pend: return {"team": ot(tm(h.env.by))}
	if h.truco.pend != null: return {"team": ot(tm(h.truco.pend.by))}
	return {"seat": h.turn}


func pode(s: int) -> bool:
	if fase != "jogo" or h.is_empty() or h.ended: return false
	var q := quem()
	return tm(s) == q.team if q.has("team") else q.seat == s


func pode_envido(s: int) -> bool:
	return modo == "gaucho" and not h.ef.mordaca[tm(s)] and not h.env.done and not h.env.pend and h.tricks.size() == 1 \
		and h.tricks[0].cards[s] == null and h.truco.val == 1


func pode_truco(s: int) -> bool:
	if h.env.pend or h.ef.mordaca[tm(s)] or h.has("valor_fixo"): return false
	if h.truco.pend != null: return h.truco.pend.val < nivel_max() and tm(h.truco.pend.by) != tm(s)
	return h.truco.val < nivel_max() and h.truco.raiser != tm(s) and h.turn == s


func preso(s: int) -> bool:
	return h.ef.cabresto[tm(s)]


func env_opcoes() -> Array:
	var c: Array = h.env.calls
	if c.is_empty(): return ["envido", "real", "falta"]
	var l: String = c[c.size() - 1]
	if l == "falta": return []
	if l == "real": return ["falta"]
	return ["envido", "real", "falta"] if c.count("envido") < 2 else ["real", "falta"]


## O que o lugar s pode fazer agora (pra UI e pros bots).
func opcoes(s: int) -> Array:
	var o: Array = []
	if not pode(s): return o
	var q := quem()
	if h.env.pend:
		if not h.ef.mordaca[tm(s)]: o.append_array(env_opcoes())
		o.append("quero")
		if not preso(s): o.append("naoquero")
	elif h.truco.pend != null:
		if pode_truco(s): o.append("truco")
		if pode_envido(s): o.append_array(["envido", "real", "falta"])
		o.append("quero")
		if not preso(s): o.append("naoquero")
	elif q.has("seat"):
		o.append("jogar")
		if pode_truco(s): o.append("truco")
		if pode_envido(s): o.append_array(["envido", "real", "falta"])
		if not preso(s): o.append("mazo")
	return o


static func decide(ws: Array, mao_t: String) -> String:
	if ws.size() == 2:
		var a: String = ws[0]
		var b: String = ws[1]
		if a != "t" and a == b: return a
		if a == "t" and b != "t": return b
		if a != "t" and b == "t": return a
		return ""
	if ws.size() == 3:
		if ws[2] != "t": return ws[2]
		if ws[0] != "t": return ws[0]
		if ws[1] != "t": return ws[1]
		return mao_t
	return ""


func acao(s: int, a: String, arg = null) -> bool:
	if not pode(s): return false
	var q := quem()
	var t := tm(s)
	match a:
		"jogar":
			if q.has("team") or h.turn != s: return false
			var i := int(arg)
			if i < 0 or i >= h.hands[s].size(): return false
			var c: Dictionary = h.hands[s].pop_at(i)
			var v := cur()
			v.cards[s] = c
			h["voo"] = {"ti": h.tricks.size() - 1, "s": s}
			log_("%s jogou %s." % [nomes[s], Cartas.nome(c)])
			if not (null in v.cards):
				var top := 0
				for x in v.cards: top = maxi(top, Cartas.forca(x))
				var ss: Array = []
				for k in n:
					var x: int = (v.lead + k) % n
					if Cartas.forca(v.cards[x]) == top: ss.append(x)
				var ts := {}
				for x in ss: ts[tm(x)] = true
				v.w = "t" if ts.size() > 1 else tm(ss[0])
				v.ws = -1 if ts.size() > 1 else ss[0]
				if v.w == "t": log_("Parda!")
				var ws: Array = []
				for x in h.tricks: ws.append(x.w)
				var d := decide(ws, tm(h.mao))
				if d != "":
					fim_mao(d, h.truco.val, "vazas")
					return true
				var lead: int = v.ws if v.ws >= 0 else v.lead
				h.tricks.append(_vaza(lead))
				h.turn = lead
			else:
				h.turn = (s + 1) % n
		"truco":
			if not pode_truco(s): return false
			if h.truco.pend != null: h.truco.val = h.truco.pend.val
			var nv: int = h.truco.val + 1
			h.truco.pend = {"by": s, "val": nv}
			h.truco.resp[t] = s
			fala.emit(s, tn(nv), true)
		"quero":
			if not q.has("team"): return false
			fala.emit(s, "Quero!", false)
			if h.env.pend: _resolve_env(true)
			else:
				if h.truco.pend.val == nivel_max(): facanha(t, "coragem", s)
				h.truco.val = h.truco.pend.val
				h.truco.raiser = tm(h.truco.pend.by)
				h.truco.resp[t] = s
				h.truco.pend = null
				log_("Truco aceito: a mão vale %d× (%d moedas). Quem perder, bebe." % [valor(h.truco.val), valor(h.truco.val) * h.ante])
		"naoquero":
			if not q.has("team") or preso(s): return false
			fala.emit(s, "Não quero.", false)
			if h.env.pend: _resolve_env(false)
			else:
				var by: int = h.truco.pend.by
				h.truco.pend = null
				var mx := 0
				for c in h.orig[by]: mx = maxi(mx, Cartas.forca(c))
				if mx <= 7: facanha(tm(by), "blefe", by)
				fim_mao(tm(by), h.truco.val, "não quis")
				return true
		"envido", "real", "falta":
			if h.env.pend:
				if not q.has("team") or not (a in env_opcoes()) or h.ef.mordaca[t]: return false
			else:
				if not pode_envido(s): return false
				h.env.calls = []
				h.env.pend = true
			h.env.calls.append(a)
			h.env.by = s
			fala.emit(s, EN[a] + "!", true)
		"mazo":
			if h.env.pend or preso(s): return false
			fala.emit(s, "Vou ao mazo." if modo == "gaucho" else "Corro.", false)
			h.truco.pend = null
			fim_mao(ot(t), h.truco.val, "mazo")
			return true
		_:
			return false
	if fase == "fim": return true
	mudou.emit()
	return true


func _resolve_env(ok: bool) -> void:
	var c: Array = h.env.calls
	var by_t := tm(h.env.by)
	h.env.pend = false
	h.env.done = true
	if not ok:
		var u := 1
		if c.size() > 1:
			u = 0
			for k in c.size() - 1: u += 2 if c[k] == "envido" else 3
		if Cartas.pontos_envido(h.orig[h.env.by]) <= 23: facanha(by_t, "mentira", h.env.by)
		pagar(ot(by_t), by_t, u * h.ante, "envido recusado")
	else:
		var best := {"A": -1, "B": -1}
		var quem_t := {"A": 0, "B": 1}
		for i in n:
			var p := Cartas.pontos_envido(h.orig[i])
			if p > best[tm(i)]:
				best[tm(i)] = p
				quem_t[tm(i)] = i
		var w := "A" if best.A > best.B else ("B" if best.B > best.A else tm(h.mao))
		h.env_rev = {"A": {"p": best.A, "s": quem_t.A}, "B": {"p": best.B, "s": quem_t.B}, "w": w}
		log_("Envido: %s %d, %s %d." % [nomes[quem_t.A], best.A, nomes[quem_t.B], best.B])
		fala.emit(quem_t.A, "Tenho %d." % best.A, false)
		fala.emit(quem_t.B, "Tenho %d." % best.B, false)
		if "falta" in c:
			if classico: pagar(ot(w), w, maxi(1, meta - maxi(pontos.A, pontos.B)), "falta envido")
			else: pagar(ot(w), w, mini(chips.A, chips.B), "falta envido, all-in")
		else:
			var u := 0
			for x in c: u += 2 if x == "envido" else 3
			pagar(ot(w), w, u * h.ante, "envido (%d)" % u)
	if quebrou(): fim_jogo("", "pontos" if classico else "moedas")


func fim_mao(w: String, u: int, por: String) -> void:
	h.ended = true
	var l := ot(w)
	if por == "vazas" and h.tricks[0].w == l: facanha(w, "virada")
	var vale: int = h.get("valor_fixo", valor(u))
	var a := pagar(l, w, vale * h.ante, ("mão a %d · %s" if classico else "mão a %d× · %s") % [vale, por])
	var seg := false
	if h.truco.val >= 2 and h.ef.seguro[l]:
		seg = true
		log_("Seguro! %s não bebe." % nome_time(l))
		facanha_feita.emit("Seguro! Ninguém bebe", nome_time(l))
	_cast = -1
	_cast_n = 1
	_cast_nivel = h.truco.val
	if h.truco.val >= 2 and not seg and not classico:
		_cast = h.truco.resp[l]
		if _cast < 0: _cast = 0 if l == "A" else 1
		# quem fez o último grito e perdeu bebe um copo a mais
		if h.truco.raiser == l: _cast_n = 2
	h.res = {"w": w, "a": a, "por": por, "castigo": _cast}
	fase = "resultado"
	_depois = "fim" if quebrou() else ("copo" if _cast >= 0 else "nova")
	mudou.emit()


## Avança depois de um resultado (fim de mão ou copo bebido).
func continuar() -> void:
	match _depois:
		"fim":
			fim_jogo("", "pontos" if classico else "moedas")
		"copo":
			fase = "copo"
			castigo = {"seat": _cast, "team": tm(_cast), "copo": -1, "veneno": false, "restam": _cast_n,
				"nivel": _cast_nivel, "derramou": 0, "pagou": 0, "gritou": _cast_n > 1, "goles": 0}
			castigo.derramou = _derramar(_cast, _cast_nivel - 2)
			_depois = ""
			mudou.emit()
		"copo_mais":
			# segundo copo de quem gritou e perdeu (se só sobrou o veneno, a fileira renova antes)
			if copos_rest(castigo.seat) <= 1:
				nova_fileira(castigo.seat)
				log_("Sobrou só o veneno pra %s. Fileira nova." % nomes[castigo.seat])
			fase = "copo"
			castigo.copo = -1
			castigo.veneno = false
			_depois = ""
			mudou.emit()
		"veneno":
			fim_jogo(castigo.team, "veneno")
		"nova":
			for s in n:
				if copos_rest(s) <= 1:
					nova_fileira(s)
					log_("Sobrou só o veneno pra %s. Fileira nova." % nomes[s])
			nova_mao()


func beber(s: int, i: int) -> bool:
	if fase != "copo" or castigo == null or s != castigo.seat or castigo.copo >= 0: return false
	var fl: Array = copos[s]
	if i < 0 or i >= fl.size() or fl[i].bebido: return false
	var c: Dictionary = fl[i]
	c.bebido = true
	castigo.copo = i
	castigo.veneno = c.veneno
	castigo.restam -= 1
	castigo.goles += 1
	log_("%s bebeu o copo %d: %s." % [nomes[s], i + 1, "VENENO" if c.veneno else "só cachaça"])
	if not c.veneno and castigo.restam <= 0: facanha(castigo.team, "sobrevive", s)
	_depois = "veneno" if c.veneno else ("copo_mais" if castigo.restam > 0 else "nova")
	fase = "bebeu"
	mudou.emit()
	return true


func fim_jogo(loser: String, why: String) -> void:
	if loser == "":
		if classico: loser = "B" if pontos.A >= meta else "A"
		else: loser = "A" if chips.A <= 0 else "B"
	fase = "fim"
	over = {"loser": loser, "why": why}
	if not h.is_empty(): h.ended = true
	_depois = ""
	mudou.emit()
