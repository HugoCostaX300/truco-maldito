class_name Bot
## Decisões dos rivais. Monte Carlo pras vazas (sorteia as cartas que não vê e simula
## jogo guloso), limiares por personalidade pro resto. Funciona com 2, 4 ou 6 lugares.

const PERFIL_PADRAO := {"callT": .64, "accT": .45, "raiseT": .78, "bluff": .12, "fear": .2, "envC": 26}

## sorte própria dos bots: a da Partida fica só pro baralho e pros copos, assim duas
## máquinas no online aplicando os mesmos comandos chegam no mesmo estado (lockstep)
static var rng := RandomNumberGenerator.new()
## o que cada bot já pensou nesta situação (fora do estado da Partida, pra não divergir no online)
static var _pensou := {}


static func _rnd(_p: Partida) -> float:
	return rng.randf()


static func chance_env(p: Partida, s: int, ep: int) -> float:
	var c := .12
	if ep >= 33: c = .97
	elif ep >= 31: c = .9
	elif ep >= 29: c = .76
	elif ep >= 27: c = .6
	elif ep >= 25: c = .46
	elif ep >= 23: c = .35
	elif ep >= 20: c = .25
	if Partida.tm(p.h.mao) == Partida.tm(s): c = minf(.99, c + .05)
	return c


## Chance do time de s levar a mão nas vazas.
static func prob(p: Partida, s: int, forcado: Dictionary = {}, amostras := 140) -> float:
	var h := p.h
	var conhecidas := {}
	for c in h.orig[s]: conhecidas[_k(c)] = true
	if h.get("vira") != null: conhecidas[_k(h.vira)] = true
	for v in h.tricks:
		for c in v.cards:
			if c != null: conhecidas[_k(c)] = true
	var vistos := {}  # seat -> [cartas]
	for v in h.vistos[s]:
		for c in h.hands[v.alvo]:
			if c.id == v.c.id:
				vistos[v.alvo] = vistos.get(v.alvo, []) + [c]
				conhecidas[_k(c)] = true
	var pool: Array = []
	for su in Cartas.NAIPES:
		for nn in Cartas.NUMS:
			if not conhecidas.has(str(nn) + su): pool.append({"n": nn, "s": su, "id": -1, "cor": false})
	var ws: Array = []
	for v in h.tricks:
		if v.w != "": ws.append(v.w)
	var vit := 0
	for it in amostras:
		var pl := pool.duplicate()
		var maos: Array = []
		for j in p.n:
			if j == s:
				maos.append(h.hands[s].duplicate())
				continue
			var m: Array = vistos.get(j, []).duplicate()
			while m.size() < h.hands[j].size() and pl.size():
				m.append(pl.pop_at(rng.randi_range(0, pl.size() - 1)))
			maos.append(m)
		var tr: Dictionary = p.cur()
		var vaza := {"lead": tr.lead, "cards": tr.cards.duplicate()}
		if tr.w != "": vaza = {"lead": tr.lead, "cards": []}
		if _simular(p, maos, ws.duplicate(), vaza, h.turn, s, forcado) == Partida.tm(s): vit += 1
	return float(vit) / amostras


static func _k(c: Dictionary) -> String:
	return str(c.n) + c.s


static func _simular(p: Partida, maos: Array, ws: Array, vaza: Dictionary, turno: int, s: int, forc: Dictionary) -> String:
	var n := p.n
	var mao_t := Partida.tm(p.h.mao)
	for k in 3 * n + 1:
		var w := turno
		var mao: Array = maos[w]
		if mao.is_empty(): return mao_t
		var c: Dictionary
		if not forc.is_empty() and w == s:
			c = forc
			for i in mao.size():
				if mao[i].id == forc.id and mao[i].n == forc.n and mao[i].s == forc.s:
					mao.remove_at(i)
					break
			forc = {}
		else:
			mao.sort_custom(func(a, b): return Cartas.forca(a) < Cartas.forca(b))
			var top := -1
			var top_t := ""
			for x in n:
				var cc = vaza.cards[x] if x < vaza.cards.size() else null
				if cc != null:
					var f := Cartas.forca(cc)
					if f > top:
						top = f
						top_t = Partida.tm(x)
					elif f == top and Partida.tm(x) != top_t:
						top_t = "t"
			if top < 0: c = mao.pop_back()
			elif top_t == Partida.tm(w): c = mao.pop_front()
			else:
				var idx := -1
				for i in mao.size():
					if Cartas.forca(mao[i]) > top:
						idx = i
						break
				c = mao.pop_at(idx) if idx >= 0 else mao.pop_front()
		if vaza.cards.size() < n: vaza.cards.resize(n)
		vaza.cards[w] = c
		if not (null in vaza.cards):
			var top := 0
			for x in vaza.cards: top = maxi(top, Cartas.forca(x))
			var ss: Array = []
			for j in n:
				var x: int = (vaza.lead + j) % n
				if Cartas.forca(vaza.cards[x]) == top: ss.append(x)
			var ts := {}
			for x in ss: ts[Partida.tm(x)] = true
			var r: String = "t" if ts.size() > 1 else Partida.tm(ss[0])
			ws.append(r)
			var d := Partida.decide(ws, mao_t)
			if d != "": return d
			var lead: int = vaza.lead if r == "t" else ss[0]
			vaza = {"lead": lead, "cards": []}
			vaza.cards.resize(n)
			turno = lead
		else:
			turno = (w + 1) % n
	return mao_t


## Devolve [acao, arg] pro lugar s, ou [] se não é a vez dele.
## so_jogar: parceiro de gente na dupla. Só escolhe a carta; pedir e responder é com o humano do time.
static func agir(p: Partida, s: int, r: Dictionary, so_jogar := false) -> Array:
	var op := p.opcoes(s)
	if op.is_empty(): return []
	var h := p.h
	if h.get("ferro", false):
		return ["jogar", rng.randi_range(0, h.hands[s].size() - 1)]
	if so_jogar and not h.env.pend and h.truco.pend == null and "jogar" in op:
		return ["jogar", _melhor_carta(p, s)]
	var t := Partida.tm(s)
	var ep := Cartas.pontos_envido(h.orig[s])
	var pe := chance_env(p, s, ep)
	var medo: float = r.fear / maxf(1, p.copos_rest(s))
	var meu: int = p.chips[t]
	var dele: int = p.chips[Partida.ot(t)]
	if h.env.pend:
		var eo := p.env_opcoes()
		var tem_falta: bool = "falta" in h.env.calls
		if pe >= .88 and "real" in op or "falta" in op:
			if pe >= .88 and _rnd(p) < .55 and not eo.is_empty() and eo[0] in op:
				var fal: bool = "falta" in eo and (pe >= .95 or meu > dele * 1.5)
				return ["falta" if fal else ("real" if "real" in eo else eo[0]), null]
		if pe >= (.72 if tem_falta else .5) or (_rnd(p) < r.bluff and not tem_falta) or not ("naoquero" in op):
			return ["quero", null]
		return ["naoquero", null]
	if h.truco.pend != null:
		if "envido" in op and ep >= r.envC and _rnd(p) < .85:
			return ["real" if ep >= 31 and _rnd(p) < .5 else "envido", null]
		var pr := prob(p, s)
		if pr >= r.raiseT and "truco" in op and _rnd(p) < .65: return ["truco", null]
		if pr >= r.accT + medo or _rnd(p) < r.bluff * .6 or not ("naoquero" in op): return ["quero", null]
		return ["naoquero", null]
	if "envido" in op:
		if ep >= 31 and _rnd(p) < .7: return ["falta" if ep >= 32 and meu <= dele and _rnd(p) < .4 else "real", null]
		if ep >= r.envC and _rnd(p) < .8: return ["envido", null]
		if ep <= 21 and _rnd(p) < r.bluff * .5: return ["envido", null]
	var marca := "%d-%d-%d-%d" % [p.mao_no, h.tricks.size(), h.truco.val, h.hands[s].size()]
	if "truco" in op and _pensou.get(s, "") != marca:
		_pensou[s] = marca
		var pr := prob(p, s)
		if (pr >= r.callT and _rnd(p) < .75) or (pr < .3 and _rnd(p) < r.bluff): return ["truco", null]
	return ["jogar", _melhor_carta(p, s)]


static func _melhor_carta(p: Partida, s: int) -> int:
	var h := p.h
	var best := 0
	var bv := -1.0
	for i in h.hands[s].size():
		var c: Dictionary = h.hands[s][i]
		var v := prob(p, s, c, 90) - Cartas.forca(c) * .002
		if v > bv:
			bv = v
			best = i
	return best


## Compra na loja (ou passa). Sempre marca o lugar como pronto.
static func loja(p: Partida, s: int, r: Dictionary) -> void:
	for c in loja_cmds(p, s, r):
		match c[0]:
			"coringa": p.declarar_coringa(s, c[2], c[3])
			"comprar":
				if p.comprar(s, c[2], c[3]): return
			"pronto":
				p.pronto(s)
				return
	if p.fase == "loja" and not p.h.loja.pronto[s]: p.pronto(s)


## A decisão da loja como comandos (o host do online manda os mesmos pra todo mundo):
## ["coringa", s, num, naipe], ["comprar", s, k, alvo]..., e por fim ["pronto", s].
static func loja_cmds(p: Partida, s: int, r: Dictionary) -> Array:
	var cmds: Array = []
	var c := p.coringa_pendente(s)
	if not c.is_empty():
		var mao: Array = p.h.hands[s].duplicate(true)
		var cc: Dictionary = {}
		for x in mao: if x.cor and x.n == 0: cc = x
		Cartas.coringa_auto(mao, cc)
		cmds.append(["coringa", s, cc.n, cc.s])
	var t := Partida.tm(s)
	var m: int = p.chips[t]
	var aperto := p.copos_rest(s) <= 3
	# loja custa 12+ apostas: só compra com bolso folgado, ou quando a bandeja aperta
	if _rnd(p) < (.3 if aperto else .55):
		cmds.append(["pronto", s])
		return cmds
	var hp: Array = []
	for x in p.h.hands[s]: hp.append(Cartas.forca(x))
	var top: int = hp.max()
	var soma := 0
	for x in hp: soma += x
	var l: Array = []
	if soma <= 12 and top <= 8:
		l.append("maonova")
		if _rnd(p) < .35: l.push_front("troca")
	if p.copos_rest(s) <= 3: l.append("seguro" if _rnd(p) < .5 else "copo")
	if top >= 11 or soma >= 26: l.append("cabresto" if _rnd(p) < .55 else "mordaca")
	if _rnd(p) < r.bluff * 2: l.append("mordaca")
	l.append("espiar")
	for k in l:
		var custo := 0
		for hb in Partida.HAB: if hb.k == k: custo = hb.c
		var reserva := custo + 15 if (aperto and k in ["seguro", "copo"]) else custo * 2 + 20
		if m > reserva:
			cmds.append(["comprar", s, k, (s + 1) % p.n])
	cmds.append(["pronto", s])
	return cmds


## Antes de beber: paga a conta (pula um copo) se o risco pesa e o bolso aguenta.
static func paga_conta(p: Partida, s: int, r: Dictionary) -> bool:
	if not p.pode_pagar_conta(s): return false
	var pr := p.preco_conta(s)
	var folga: float = p.chips[Partida.tm(s)] / float(pr)
	var risco := 1.0 / maxf(1, p.copos_rest(s))
	var medo: float = r.get("fear", .2)
	if risco >= .5 and folga >= 1.5: return true
	if risco >= .25 and folga >= 2.6 - medo * 4: return true
	return folga >= 5.0 and _rnd(p) < .4 + medo


## Escolhe o copo: evita o que sabe ser veneno, prefere o que sabe ser limpo.
static func copo(p: Partida, s: int) -> int:
	var m: Dictionary = p.marcas.get(s, {})
	var livres: Array = []
	var limpos: Array = []
	var nao_veneno: Array = []
	var fl: Array = p.copos[s]
	for i in fl.size():
		if fl[i].bebido: continue
		livres.append(i)
		if m.get(i, null) == false: limpos.append(i)
		if m.get(i, null) != true: nao_veneno.append(i)
	var l := limpos if limpos.size() else (nao_veneno if nao_veneno.size() else livres)
	return l[rng.randi_range(0, l.size() - 1)]


## mão de onze/dez: joga se a dupla (que se vê, ver Partida.nova_mao) tem boa chance
static func onze(p: Partida, s: int) -> bool:
	return prob(p, s) >= .45
