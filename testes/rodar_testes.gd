extends SceneTree
## godot --headless --path . -s testes/rodar_testes.gd
## Partidas inteiras só com bots (2, 4 e 6 lugares), com loja, coringa e copos.

var falhas := 0
var checks := 0

func ok(c: bool, msg: String) -> void:
	checks += 1
	if not c:
		falhas += 1
		printerr("FALHOU: ", msg)

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_regras()
	_regras_modos()
	for n in [2, 4, 6]:
		for k in (12 if n == 2 else 5):
			_partida(n, 1000 * n + k)
	for modo in ["paulista", "mineiro"]:
		for n in [2, 4]:
			for k in (10 if n == 2 else 4):
				_partida(n, 7000 * n + k, modo)
	# clássico por pontos (com mão de onze/dez), bandeja curta e sinais na dupla
	for modo in ["gaucho", "paulista", "mineiro"]:
		for n in [2, 4]:
			for k in 4:
				_partida(n, 9000 * n + k, modo, {"classico": true})
	for n in [2, 4]:
		for k in 4:
			_partida(n, 5000 * n + k, "gaucho", {"copos": 3})
	for k in 3:
		_partida(4, 6600 + k, "paulista", {"sinais": true})
	for modo in ["gaucho", "paulista"]:
		for k in 3:
			_lockstep(4, 4400 + k, modo, k == 2)
	Cartas.modo = "gaucho"
	print("checks=%d falhas=%d (%d ms)" % [checks, falhas, Time.get_ticks_msec() - t0])
	quit(1 if falhas else 0)

func _regras() -> void:
	var c := func(n, s): return {"n": n, "s": s, "id": 0, "cor": false}
	ok(Cartas.forca(c.call(1, "espadas")) == 14, "1 de espadas")
	ok(Cartas.forca(c.call(4, "copas")) == 1, "4")
	ok(Cartas.pontos_envido([c.call(7, "oros"), c.call(6, "oros"), c.call(1, "copas")]) == 33, "envido 33")
	ok(Cartas.pontos_envido([c.call(12, "oros"), c.call(11, "oros"), c.call(1, "copas")]) == 20, "envido figuras 20")
	ok(Cartas.pontos_envido([c.call(12, "oros"), c.call(5, "copas"), c.call(1, "bastos")]) == 5, "envido sem par")
	ok(Cartas.tem_flor([c.call(1, "oros"), c.call(2, "oros"), c.call(3, "oros")]), "flor")
	ok(Partida.decide(["A", "A"], "B") == "A", "2 vazas")
	ok(Partida.decide(["t", "B"], "A") == "B", "parda 1a")
	ok(Partida.decide(["A", "t"], "B") == "A", "parda 2a")
	ok(Partida.decide(["A", "B", "t"], "B") == "A", "parda 3a")
	ok(Partida.decide(["t", "t", "t"], "B") == "B", "tudo pardo")

func _regras_modos() -> void:
	var c := func(n, s): return {"n": n, "s": s, "id": 0, "cor": false}
	Cartas.modo = "paulista"
	ok(Cartas.proxima(7) == 10, "depois do 7 vem a dama")
	ok(Cartas.proxima(3) == 4, "depois do 3 vem o 4")
	ok(Cartas.proxima(12) == 1, "depois do rei vem o ás")
	Cartas.manilha_n = Cartas.proxima(7)
	ok(Cartas.forca(c.call(10, "bastos")) == 14, "paulista: zap é a manilha de paus")
	ok(Cartas.forca(c.call(10, "copas")) == 13, "paulista: copas 2ª")
	ok(Cartas.forca(c.call(10, "oros")) == 11, "paulista: ouros 4ª")
	ok(Cartas.forca(c.call(3, "copas")) == 10, "paulista: 3 abaixo das manilhas")
	ok(Cartas.forca(c.call(1, "espadas")) == 8, "paulista: ás de espadas é ás comum")
	ok(Cartas.selo(c.call(10, "bastos")) == 1 and Cartas.selo(c.call(1, "espadas")) == 0, "paulista: selos")
	ok(Cartas.nome(c.call(11, "bastos")) == "Valete de paus", "paulista: nome brasileiro")
	Cartas.modo = "mineiro"
	ok(Cartas.forca(c.call(4, "bastos")) == 14, "mineiro: zap")
	ok(Cartas.forca(c.call(7, "copas")) == 13, "mineiro: sete copas")
	ok(Cartas.forca(c.call(1, "espadas")) == 12, "mineiro: espadilha")
	ok(Cartas.forca(c.call(7, "oros")) == 11, "mineiro: pica-fumo")
	ok(Cartas.forca(c.call(4, "copas")) == 1, "mineiro: 4 comum é o menor")
	ok(Cartas.forca(c.call(7, "bastos")) == 4, "mineiro: 7 de paus comum")
	ok(Cartas.forca(c.call(1, "copas")) == 8, "mineiro: ás comum")
	Cartas.modo = "gaucho"
	ok(Cartas.forca(c.call(1, "espadas")) == 14 and Cartas.forca(c.call(7, "oros")) == 11, "gaúcho de volta")
	var p := Partida.new(2, ["A", "B"], 5)
	p.modo = "paulista"
	ok(p.valor(1) == 1 and p.valor(2) == 3 and p.valor(5) == 12 and p.nivel_max() == 5 and p.tn(4) == "Nove!", "paulista: escada 1-3-6-9-12")
	p.modo = "mineiro"
	ok(p.valor(1) == 2 and p.valor(2) == 4 and p.valor(4) == 10 and p.tn(4) == "Dez!", "mineiro: escada 2-4-6-10-12")
	p.modo = "gaucho"
	ok(p.valor(4) == 4 and p.nivel_max() == 4, "gaúcho: até vale quatro")


func _partida(n: int, semente: int, modo := "gaucho", op := {}) -> void:
	var nomes: Array = []
	for i in n: nomes.append("J%d" % i)
	Bot.rng.seed = semente
	var p := Partida.new(n, nomes, semente)
	p.modo = modo
	if op.get("copos", 0):
		p.n_copos = op.copos
		p.nova_bandeja()
		ok(p.copos.size() == n and p.copos[0].size() == op.copos, "fileiras de %d copos" % op.copos)
	if op.get("classico", false):
		p.classico = true
		p.sem_coringa = true
		p.meta = 30 if modo == "gaucho" else 12
	var onzes := 0
	var sinais := 0
	var contas := 0
	var perfil := Bot.PERFIL_PADRAO
	p.nova_mao()
	var passos := 0
	while p.fase != "fim" and passos < 6000:
		passos += 1
		match p.fase:
			"onze":
				onzes += 1
				var t: String = p.h.onze
				ok(p.pontos[t] == p.especial().lim, "mão de onze no limite")
				for s in n:
					if Partida.tm(s) == t:
						ok(p.decidir_onze(s, Bot.onze(p, s)), "decidiu a mão de onze")
						break
			"loja":
				ok(not p.classico, "clássico não tem loja")
				for s in n:
					if p.fase == "loja" and not p.h.loja.pronto[s]: Bot.loja(p, s, perfil)
				ok(p.fase != "loja", "loja fechou")
				for s in n:
					for x in p.h.hands[s]: ok(x.n > 0, "coringa declarado")
			"jogo":
				if modo != "gaucho":
					for s in n: ok(not ("envido" in p.opcoes(s)), "sem envido no %s" % modo)
					ok(p.h.truco.val <= p.nivel_max(), "truco dentro da escada")
				if modo == "paulista":
					ok(p.h.vira != null and Cartas.manilha_n == Cartas.proxima(p.h.vira.n), "vira e manilha")
					for s in n:
						for x in p.h.orig[s]: ok(x.id != p.h.vira.id or x.get("cor", false), "vira fora das mãos")
				if p.h.has("valor_fixo"):
					for s in n: ok(not ("truco" in p.opcoes(s)), "sem truco na mão de onze/ferro")
				if op.get("sinais", false) and not p.h.get("sinais", {}).has(p.h.turn) and p.pode(p.h.turn):
					var vist := 0
					var par: int = (p.h.turn + 2) % n
					vist = p.h.vistos[par].size()
					var g := p.gesto_de(p.h.turn)
					ok(p.sinal(p.h.turn, g), "sinal aceito")
					ok(not p.sinal(p.h.turn, g), "um sinal por mão")
					if g != "nada": ok(p.h.vistos[par].size() == vist + 1, "parceiro viu a carta do sinal")
					sinais += 1
				var agiu := false
				for s in n:
					if p.pode(s):
						var a := Bot.agir(p, s, perfil)
						ok(a.size() == 2, "bot devolveu ação")
						if a.size() == 2:
							var feito := p.acao(s, a[0], a[1])
							ok(feito, "ação aceita %s n=%d" % [a[0], n])
							if not feito:
								print(p.opcoes(s), " ", a)
								p.acao(s, p.opcoes(s)[0], 0)
						agiu = true
						break
				ok(agiu, "alguém pode agir")
				if not agiu: break
			"resultado", "bebeu", "pagou":
				p.continuar()
			"copo":
				ok(not p.classico, "clássico não tem copo")
				var cs: int = p.castigo.seat
				ok(p.castigo.derramou <= p.castigo.nivel - 2, "derrama no máximo nível-2")
				ok(p.castigo.derramou == 0 or p.copos_rest(cs) - 1 >= p.castigo.restam, "derramar deixa copo limpo pra cada gole")
				if Bot.paga_conta(p, cs, perfil):
					var din: int = p.chips[Partida.tm(cs)]
					var pr := p.preco_conta(cs)
					var rest0: int = p.castigo.restam
					ok(p.pagar_conta(cs), "pagou a conta")
					ok(p.chips[Partida.tm(cs)] == din - pr and p.chips[Partida.tm(cs)] > 0, "conta saiu das moedas sem zerar")
					ok(p.castigo.restam == rest0 - 1, "pagar pula um copo")
					contas += 1
					continue
				var antes := var_to_str(p.copos)
				var resto := p.copos_rest(cs)
				var i := Bot.copo(p, cs)
				ok(p.beber(cs, i), "bebeu")
				ok(p.copos_rest(cs) == resto - 1, "copo saiu da fileira de quem bebeu")
				var outros_iguais := true
				var velho: Array = str_to_var(antes)
				for o in p.n:
					if o != cs and var_to_str(velho[o]) != var_to_str(p.copos[o]): outros_iguais = false
				ok(outros_iguais, "fileira dos outros não mexe")
				for f in p.copos: ok(f.filter(func(c): return c.veneno).size() == 1, "um veneno por fileira")
	if p.classico:
		ok(p.pontos.A >= p.meta or p.pontos.B >= p.meta, "clássico acabou na meta")
		ok(p.chips.A == Partida.MOEDAS0 and p.chips.B == Partida.MOEDAS0, "clássico não mexe em moedas")
	if op.get("sinais", false): ok(sinais > 0, "houve sinais")
	ok(p.fase == "fim", "partida terminou n=%d semente=%d (passos %d, mãos %d)" % [n, semente, passos, p.mao_no])
	print("%s n=%d semente=%d mãos=%d fim=%s moedas=%s pontos=%s onzes=%d contas=%d" % [modo, n, semente, p.mao_no, p.over, p.chips, p.pontos, onzes, contas])


## Online: as duas máquinas recebem os mesmos comandos na mesma ordem e têm de chegar
## no mesmo estado (bots decidem só no host, com sorte própria).
func _lockstep(n: int, semente: int, modo: String, classico: bool) -> void:
	var nomes: Array = []
	for i in n: nomes.append("J%d" % i)
	var host := Partida.new(n, nomes, semente)
	var conv := Partida.new(n, nomes, semente)
	for x in [host, conv]:
		x.modo = modo
		x.classico = classico
		x.sem_coringa = classico
		x.meta = 30 if modo == "gaucho" else 12
	var cmds: Array = []
	var aplica := func(x: Partida, c: Array) -> bool:
		match c[0]:
			"nova": x.nova_mao(); return true
			"acao": return x.acao(c[1], c[2], c[3])
			"pronto": x.pronto(c[1]); return true
			"comprar": return x.comprar(c[1], c[2], c[3])
			"coringa": return x.declarar_coringa(c[1], c[2], c[3])
			"beber": return x.beber(c[1], c[2])
			"conta": return x.pagar_conta(c[1])
			"continuar": x.continuar(); return true
			"onze": return x.decidir_onze(c[1], c[2])
			"sinal": return x.sinal(c[1], c[2])
		return false
	var manda := func(c: Array) -> void:
		cmds.append(c)
		ok(aplica.call(host, c), "host aplicou %s" % [c])
	manda.call(["nova"])
	var passos := 0
	while host.fase != "fim" and passos < 6000:
		passos += 1
		match host.fase:
			"onze":
				for s in n:
					if Partida.tm(s) == host.h.onze:
						manda.call(["onze", s, Bot.onze(host, s)])
						break
			"loja":
				for s in n:
					if host.fase != "loja" or host.h.loja.pronto[s]: continue
					for c in Bot.loja_cmds(host, s, Bot.PERFIL_PADRAO):
						if host.fase != "loja" or host.h.loja.pronto[s]: break
						cmds.append(c)
						aplica.call(host, c)
			"jogo":
				if n >= 4 and not host.h.get("sinais", {}).has(host.h.turn) and host.pode(host.h.turn):
					manda.call(["sinal", host.h.turn, host.gesto_de(host.h.turn)])
				for s in n:
					if host.pode(s):
						var a := Bot.agir(host, s, Bot.PERFIL_PADRAO)
						if a.size() == 2: manda.call(["acao", s, a[0], a[1]])
						break
			"resultado", "bebeu", "pagou":
				manda.call(["continuar"])
			"copo":
				if Bot.paga_conta(host, host.castigo.seat, Bot.PERFIL_PADRAO): manda.call(["conta", host.castigo.seat])
				else: manda.call(["beber", host.castigo.seat, Bot.copo(host, host.castigo.seat)])
	for c in cmds: ok(aplica.call(conv, c), "convidado aplicou %s" % [c])
	ok(host.fase == "fim" and conv.fase == "fim", "lockstep terminou")
	ok(var_to_str(host.chips) == var_to_str(conv.chips) and var_to_str(host.pontos) == var_to_str(conv.pontos), "lockstep: placar igual")
	ok(var_to_str(host.h) == var_to_str(conv.h) and var_to_str(host.copos) == var_to_str(conv.copos), "lockstep: mão e copos iguais")
	ok(var_to_str(host.over) == var_to_str(conv.over), "lockstep: mesmo vencedor")
	print("lockstep %s n=%d classico=%s comandos=%d mãos=%d fim=%s" % [modo, n, classico, cmds.size(), host.mao_no, host.over])
