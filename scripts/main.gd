extends Node2D
## Truco Maldito solo: campanha contra os 4 rivais. Monta a cena por código.

const W := 216
const MESA_TOP := 116
const SLOT_X := [34, 88, 142]   # canto esquerdo das 3 vazas
const SLOT_Y_RIVAL := 126
const SLOT_Y_EU := 190
const COR_OSSO := Color("ece0bf")
const COR_DIM := Color("c4ae84")
const COR_OURO := Color("d4a640")
const COR_SANGUE := Color("c0262c")
const COR_CONTORNO := Color("0b0605")
const CONTORNO := 2      # espessura do contorno das letras (px da tela base)
const LETRA := 0.75      # escala de todas as letras (o Hugo achou 16 grande demais no celular)
const PREMIO := 40

var F_LOGO: FontFile   # letra gótica: só no logo (cheia de curva, ruim de ler no resto)
var F_TIT: FontFile
var F_TXT: FontFile
var F_ROT: FontFile
var _tex := {}

var mundo: Node2D
var ui: Control
var camada_ui: CanvasLayer
var luz_lamp: PointLight2D
var lamp_pivo: Node2D
var rival_spr: Sprite2D
var rival_backs: Node2D
var mesa_cartas: Node2D
var copos_spr: Array = []
var pilha_spr: Sprite2D
var flash: ColorRect

var lb_info: Label
var lb_rival: Label
var lb_rival_moedas: Label
var lb_eu_moedas: Label
var lb_eu_mao: Label
var lb_rival_mao: Label
var lb_efeitos: Label
var placa_eu: PanelContainer
var placa_rival: PanelContainer
var lb_eu_nome: Label
var lb_aposta: Label
var lb_vale: Label
var lb_status: Label
var lb_vazas: Array = []
var lb_bandeja: Label
var bub_rival: Label
var bub_eu: Label
var caixa_acoes: HFlowContainer
var mao_ui: Control
var overlay: Control
var painel_ov: PanelContainer
var toast_box: Control
var tema: Theme
# telas de vários tamanhos: a mesa (216 de largura) fica no meio; o resto da tela mostra o bar
# e, com a tela deitada, os painéis dos lados (botões à direita, o que rolou na mesa à esquerda)
const LADO_BG := 360          # quanto o fundo largo passa da mesa pra cada lado (ferramentas/cenario_largo.py)
const CHAMAS := [Vector2(-166, 47), Vector2(-330, 47), Vector2(394, 47), Vector2(542, 47), Vector2(-81, 133), Vector2(-297, 147), Vector2(295, 133)]
var camada_tela: CanvasLayer  # barra de cima, painéis (overlay) e flash: ocupam a tela toda
var ui_tela: Control
var camada_fx: CanvasLayer    # avisos e moedas voando: andam junto com a mesa
var camada_tunel: CanvasLayer
var topo_bar: ColorRect
var bts_topo: Array = []
var deitado := false          # tela deitada (PC, tablet de lado): layout com painéis dos lados
var ox := 0                   # onde a mesa começa na tela (centralizada)
var painel_dir: Panel         # fundo do status + botões no layout deitado
var painel_hist: PanelContainer
var lb_hist: Label
var velas: Array = []         # luzes das velas dos lados

# estado da campanha
var rival_i := 0
var moedas_eu := 150
var recorde := 0
var p: Partida
var _gen := 0
var _mostrado := ""   # qual tela/overlay está aberta
var _mesa_n := 0      # cartas já desenhadas na mesa (pra animar as novas)
var _coringa_naipe := ""
var _auto := false     # modo de teste: o bot também joga por você
var _rapido := false   # --auto sem --fotos: tempos curtos, sem botões
var _foto_n := 0
var _teste_tela := ""     # --tela=regras|historico|coringa: abre a tela direto (pra fotografar)
var _teste_morte := -1   # --morte=0|1: força veneno logo na 1ª mão (pra filmar)
var _hum := "calmo"
var _players: Array[AudioStreamPlayer] = []
var fumaca: CPUParticles2D
var _musica: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var mudo := false
var tutorial_visto := false
var modo := "gaucho"          # modo de jogo escolhido na tela inicial (Cartas.MODOS)
var vira_spr: Sprite2D
var bt_som: Button
var tunel: ColorRect      # visão fechando (shaders/tunel.gdshader)
var _tunel_tw: Tween
var _mao_ids := {}
var _vez_antes := false      # cartas da mão já mostradas (as novas entram voando)
var _mao_no_visto := -1
## fora da campanha (avulso, clássico, dupla, online): não salva campanha nem recorde
var _avulso: bool:
	get:
		return _tipo != "campanha" and not _aula
var _tipo := "campanha"  # campanha, avulso, classico, dupla, online
var bandeja_curta := false   # 3 copos em vez de 6 (cfg jogo/bandeja)
var rede: Rede = null    # online (scripts/rede.gd); null fora dele
var _aula := false       # aula guiada: mão montada contra o Zé, uma jogada por vez
var _aula_passo := ""
var _aula_teste := 0
var coach: PanelContainer
# ---- mesa: quantos lugares, qual é o seu e quem senta em cada um
var lug := 2               # 2 (duelo), 4 (dupla) ou 6 (trio, só online)
var meu := 0               # seu lugar (no online o convidado não é o 0)
var quem_e: Array = []     # por lugar: {"tipo": "eu"|"bot"|"gente", "char": índice em Rivais.LISTA (-1 = gente), "nome": String}
var cfg_mesa := {}         # como comecar_duelo monta a próxima partida (ver _cfg_duelo e tela_dupla)
## retratos por lugar relativo (0 = você, 1 = à direita/à frente no duelo, 2 = à frente, 3 = à esquerda;
## no trio 1..5 vão da direita pra esquerda em arco)
const RS := [1, 2, 3, 4, 5]
var retr: Array = [null, null, null, null, null, null]       # Sprite2D
var backs_r: Array = [null, null, null, null, null, null]    # leque de versos de cada um
var bub_r: Array = [null, null, null, null, null, null]      # balões (0 = o seu)
var nome_r: Array = [null, null, null, null, null, null]     # nome embaixo do retrato (dupla/trio)
var fileira_r: Array = [null, null, null, null, null, null]  # copos de cada um dos outros (miniatura) + chance
var chave_r: Array = ["", "ze_calmo", "", "", "", ""]        # textura atual (id_humor)
var base_r: Array = [Vector2.ZERO, Vector2(72, 44), Vector2(72, 36), Vector2(-2, 50), Vector2.ZERO, Vector2.ZERO]
var _resp_r: Array = [null, null, null, null, null, null]
var esc_r := 1.0           # escala dos retratos (no trio ficam menores pra caber cinco)
var coach_cab: Label
var coach_lb: Label


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--tela="): _teste_tela = a.split("=")[1]
	_auto = ("--auto" in args or "--fotos" in args) and _teste_tela == ""
	_rapido = _auto and not "--fotos" in args
	if "--fotos" in args: _iniciar_fotos()
	if "--lento" in args: _rapido = false
	if _auto: _iniciar_vigia()
	if "--humano" in args:
		_iniciar_humano()
		_iniciar_vigia()
	for a in args:
		if a.begins_with("--morte="): _teste_morte = int(a.split("=")[1])
		if a.begins_with("--tela="): _teste_tela = a.split("=")[1]
	_fontes()
	_tema()
	_carregar_cfg()
	for a in args:
		if a.begins_with("--modo=") and a.split("=")[1] in Cartas.MODOS: _set_modo(a.split("=")[1])
		if a.begins_with("--online="): _online_teste = a.split("=")[1]
		if a == "--separados": _online_arranjo = "separados"
		if a.begins_with("--formato="): _online_formato = clampi(int(a.split("=")[1]), 1, 3)
		if a.begins_with("--convidados="): _teste_conv = maxi(1, int(a.split("=")[1]))
		if a == "--classico":
			_online_classico = true
			_dupla_classico = true
		if a == "--curta": bandeja_curta = true
		if a.begins_with("--tipo="): _auto_tipo = a.split("=")[1]
	_montar_som()
	_montar_mundo()
	_montar_ui()
	_carregar_recorde()
	get_viewport().size_changed.connect(_layout)
	_layout()
	tela_inicio()
	if "--aula" in args: _iniciar_aula_teste()
	if _teste_tela == "regras": tela_regras()
	elif _teste_tela == "escolher": tela_escolher()
	elif _teste_tela == "aula": tela_aula()
	elif _teste_tela == "historico": tela_historico()
	elif _teste_tela == "online":
		_online_formato = 3
		tela_online()
	elif _teste_tela.begins_with("coringa"):
		if _teste_tela == "coringa2": _coringa_naipe = "oros"
		tutorial_visto = true
		_auto = false
		comecar_duelo()
		p.h.hands[0][0] = {"n": 0, "s": "", "id": 99, "cor": true}
		await get_tree().create_timer(.2).timeout
		fechar()
		tela_coringa()
	elif _teste_tela == "dono":
		_auto = false
		rival_i = Rivais.LISTA.size() - 1
		tela_rival()
		await get_tree().create_timer(1.5).timeout
		fechar()
	elif _teste_tela in ["dupla", "online", "sala", "entrar"]:
		match _teste_tela:
			"dupla": tela_dupla()
			"online": tela_online()
			"sala":
				_codigo = "4242"
				tela_sala()
			"entrar":
				_codigo_dig = "42"
				tela_entrar()
	elif _teste_tela == "sel":
		tutorial_visto = true
		_auto = false
		comecar_duelo()
		await get_tree().create_timer(2.2).timeout
		_loja_sair("")
		await get_tree().create_timer(2.5).timeout
		for c in mao_ui.get_children():
			if c is TextureButton and not c.disabled:
				c.pressed.emit()
				break
	elif _teste_tela == "arrasto":
		# arrasta a 1ª carta até o feltro com eventos de mouse de verdade
		tutorial_visto = true
		_auto = false
		comecar_duelo()
		await get_tree().create_timer(2.2).timeout
		_loja_sair("")
		await get_tree().create_timer(2.5).timeout
		var alvo: TextureButton = null
		for c in mao_ui.get_children():
			if c is TextureButton and not c.disabled:
				alvo = c
				break
		if alvo == null:
			printerr("ARRASTO: sem carta jogável")
			get_tree().quit(1)
			return
		var ini := alvo.get_global_rect().get_center() + camada_ui.offset
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = ini
		ev.global_position = ini
		get_viewport().push_input(ev, true)
		for k in 12:
			await get_tree().process_frame
			var mv := InputEventMouseMotion.new()
			mv.button_mask = MOUSE_BUTTON_MASK_LEFT
			mv.position = ini + Vector2(0, -12 * (k + 1))
			mv.global_position = mv.position
			mv.relative = Vector2(0, -12)
			get_viewport().push_input(mv, true)
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = ini + Vector2(0, -144)
		up.global_position = up.position
		get_viewport().push_input(up, true)
		await get_tree().create_timer(.6).timeout
		var jogou: bool = p.h.tricks[0].cards[meu] != null
		printerr("ARRASTO ", "OK" if jogou else "FALHOU", " sel=", _sel_id)
		await get_tree().create_timer(1.0).timeout
		get_tree().quit(0 if jogou else 1)
	elif _teste_tela in ["mesa4", "sinal", "onze", "dica"]:
		tutorial_visto = true
		_auto = false
		_dupla_classico = _teste_tela == "onze"
		_comecar_dupla()
		if _teste_tela == "onze":
			await get_tree().create_timer(1.0).timeout
			fechar()
			p.pontos = {"A": 11, "B": 7}
			p.nova_mao()
		else:
			await get_tree().create_timer(2.2).timeout
			_loja_sair("")
			if _teste_tela == "sinal":
				await get_tree().create_timer(1.5).timeout
				tela_sinal()
			elif _teste_tela == "dica":
				# o parceiro faz um sinal (casando com a melhor carta dele, se der) e um rival também
				await get_tree().create_timer(1.0).timeout
				var par := lugar(2)
				var g := "nada"
				for c in p.h.hands[par]:
					for k in Partida.GESTOS:
						if Partida.GESTO_FORCA[k] > 0 and Cartas.forca(c) == Partida.GESTO_FORCA[k]: g = k
				p.sinal(par, g)
				await get_tree().create_timer(2.0).timeout
				_on_sinal(lugar(1), "nada", [meu])   # finge que você pegou o sinal de um rival
	elif _teste_tela == "compra":
		tutorial_visto = true
		_auto = false
		comecar_duelo()
		await get_tree().create_timer(2.2).timeout
		_loja_sair("mordaca")
	elif _teste_tela.begins_with("copos"):
		tutorial_visto = true
		_auto = false
		comecar_duelo()
		await get_tree().create_timer(1.8).timeout
		var st := 1 if _teste_tela == "copos2" else 0
		p.fase = "copo"
		p.copos[st][2].bebido = true
		p.castigo = {"seat": st, "team": p.tm(st), "copo": -1, "veneno": false, "restam": 1, "nivel": 2, "derramou": 0, "pagou": 0, "gritou": false, "goles": 0}
		if _teste_tela == "copos3":
			# vale quatro, você gritou e perdeu: 2 copos pro chão e bebe 2
			p.castigo.nivel = 4
			p.castigo.restam = 2
			p.castigo.gritou = true
			p.copos[st][2].bebido = false
			p.castigo.derramou = p._derramar(st, 2)
		tela_copos()
	elif _teste_tela.begins_with("fim"):
		tutorial_visto = true
		_auto = false
		if _teste_tela == "fim3": rival_i = Rivais.LISTA.size() - 1
		comecar_duelo()
		await get_tree().create_timer(1.8).timeout
		p.over = {"loser": "A" if _teste_tela == "fim" else "B", "why": "veneno"}
		_facanhas_duelo = 2
		fim_duelo()


# ---------------------------------------------------------------- fotos (teste)
func _iniciar_fotos() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/fotos")
	var t := Timer.new()
	t.wait_time = .25
	t.autostart = true
	add_child(t)
	t.timeout.connect(func():
		var img := get_viewport().get_texture().get_image()
		img.save_png("/tmp/fotos/%04d.png" % _foto_n)
		_foto_n += 1
		if _foto_n >= 400: get_tree().quit())


# ---------------------------------------------------------------- teste da UI
## --humano: aperta botões de verdade, ao acaso, como um jogador distraído.
var _humano_n := 0
var _humano_vazio := 0
## teste automático: se a mesa ficar parada muito tempo, conta o estado e sai com erro
var _vigia_sig := ""
var _vigia_n := 0
func _iniciar_vigia() -> void:
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	add_child(t)
	t.timeout.connect(func():
		if p == null or p.h.is_empty(): return
		var sig := "%s|%d|%d|%s|%s" % [p.fase, p.mao_no, p.h.tricks.size(), str(p.h.turn), str(p.h.truco.pend)]
		if sig == _vigia_sig: _vigia_n += 1
		else:
			_vigia_sig = sig
			_vigia_n = 0
		if _vigia_n == 12:
			printerr("VIGIA: parado 12 s em ", sig, " mostrado=", _mostrado, " overlay=", overlay.visible, " quem=", p.quem() if p.fase == "jogo" else {}, " onze=", p.h.get("onze", ""))
			get_tree().quit(5))


func _iniciar_humano() -> void:
	var t := Timer.new()
	t.wait_time = .45
	t.autostart = true
	add_child(t)
	t.timeout.connect(_humano_passo)


func _humano_passo() -> void:
	var alvo: Array = []
	if overlay.visible:
		for c in painel_ov.find_children("*", "BaseButton", true, false):
			if c.is_visible_in_tree() and not c.disabled: alvo.append(c)
	else:
		for c in mao_ui.get_children():
			if c is BaseButton and not c.disabled: alvo.append(c)
		for c in caixa_acoes.get_children():
			if c is BaseButton and not c.disabled and randf() < .35: alvo.append(c)
	if alvo.is_empty():
		_humano_vazio += 1
		if _humano_vazio % 20 == 0: printerr("HUMANO: %d passos sem botão; overlay=%s mostrado=%s fase=%s pode0=%s pode1=%s aula=%s avulso=%s loja=%s loja_mao=%d mao=%d antes=%s" % [_humano_vazio, overlay.visible, _mostrado, p.fase if p else "-", p.pode(0) if p else "-", p.pode(1) if p else "-", _aula, _avulso, p.h.loja if p and not p.h.is_empty() else "-", _loja_mao, p.mao_no if p else -1, _antes_info])
		return
	_humano_vazio = 0
	var b: BaseButton = alvo.pick_random()
	if _humano_n < 5 or OS.has_environment("HUMANO_TUDO"): printerr("HUMANO: clica ", b.text if b is Button else b.name)
	_humano_n += 1
	if _humano_n >= 220: get_tree().quit()
	if _humano_n % 40 == 0: printerr("HUMANO: %d cliques, fase %s, rival %d, mão %d" % [_humano_n, p.fase if p else "-", rival_i, p.mao_no if p else 0])
	b.button_down.emit()
	b.pressed.emit()


# ---------------------------------------------------------------- som
func _laco(path: String) -> AudioStream:
	var st: AudioStreamWAV = load("res://som/" + path)
	st = st.duplicate()
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(st.get_length() * st.mix_rate)
	return st


func _montar_som() -> void:
	for i in 10:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_players.append(a)
	_musica = AudioStreamPlayer.new()
	_musica.stream = _laco("musica.wav")
	_musica.volume_db = -13
	add_child(_musica)
	_amb = AudioStreamPlayer.new()
	_amb.stream = _laco("ambiente.wav")
	_amb.volume_db = -16
	add_child(_amb)
	_coracao = AudioStreamPlayer.new()
	_coracao.stream = _laco("coracao.wav")
	_coracao.volume_db = -12
	add_child(_coracao)
	_aplicar_mudo()


func _aplicar_mudo() -> void:
	AudioServer.set_bus_mute(0, mudo)
	if not mudo and not _rapido:
		if not _musica.playing: _musica.play()
		if not _amb.playing: _amb.play()


func _alternar_som() -> void:
	mudo = not mudo
	bt_som.icon = T("ui/som_off.png" if mudo else "ui/som_on.png")
	_aplicar_mudo()
	_salvar_cfg()
	som("clique")


func som(nome: String, vol := 0.0, tom := 1.0) -> void:
	if _rapido: return
	var a: AudioStreamPlayer = null
	for x in _players:
		if not x.playing:
			a = x
			break
	if a == null: a = _players[0]
	if not _tex.has("som/" + nome): _tex["som/" + nome] = load("res://som/%s.wav" % nome)
	a.stream = _tex["som/" + nome]
	a.volume_db = vol
	a.pitch_scale = tom * randf_range(.97, 1.03)
	a.play()


func abafar_musica(sim: bool) -> void:
	create_tween().tween_property(_musica, "volume_db", -26.0 if sim else -13.0, .6)


func _carregar_cfg() -> void:
	var c := ConfigFile.new()
	if c.load("user://cfg.cfg") == OK:
		mudo = c.get_value("som", "mudo", false)
		tutorial_visto = c.get_value("jogo", "tutorial", false)
		modo = c.get_value("jogo", "modo", "gaucho")
		if not modo in Cartas.MODOS: modo = "gaucho"
		bandeja_curta = c.get_value("jogo", "bandeja_curta", false)
	Cartas.modo = modo


func _salvar_cfg() -> void:
	var c := ConfigFile.new()
	c.set_value("som", "mudo", mudo)
	c.set_value("jogo", "tutorial", tutorial_visto)
	c.set_value("jogo", "modo", modo)
	c.set_value("jogo", "bandeja_curta", bandeja_curta)
	c.save("user://cfg.cfg")


# ---------------------------------------------------------------- recursos
func T(path: String) -> Texture2D:
	if not _tex.has(path): _tex[path] = load("res://arte/" + path)
	return _tex[path]


func tex_carta(c) -> Texture2D:
	if c == null: return null
	if c.get("cor", false) and c.n == 0: return T("cartas/coringa.png")
	var base := "cartas/%d_%s.png" % [c.n, c.s]
	# selo de manilha/matadora colado na hora: depende do modo (e da vira, no paulista)
	var k := Cartas.selo(c)
	if k == 0: return T(base)
	var chave := "%s#%d" % [base, k]
	if not _tex.has(chave):
		var img: Image = T(base).get_image()
		if img.is_compressed(): img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var sl: Image = T("ui/selo_%d.png" % k).get_image()
		if sl.is_compressed(): sl.decompress()
		sl.convert(Image.FORMAT_RGBA8)
		img.blend_rect(sl, Rect2i(0, 0, sl.get_width(), sl.get_height()), Vector2i(30, 5))
		_tex[chave] = ImageTexture.create_from_image(img)
	return _tex[chave]


func _fonte(path: String) -> FontFile:
	var f: FontFile = load(path)
	# a letra é desenhada na resolução do aparelho (canvas_items) em tamanhos fora da grade da fonte:
	# sem suavização os traços ficam desiguais ("VENEND"); com ela fica lisa e nítida
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	f.force_autohinter = false
	return f


func _fontes() -> void:
	F_LOGO = _fonte("res://fontes/Jacquard12-Regular.ttf")
	F_TIT = _fonte("res://fontes/Jersey10-Regular.ttf")
	F_TXT = _fonte("res://fontes/Jersey10-Regular.ttf")
	F_ROT = _fonte("res://fontes/Silkscreen-Regular.ttf")


func _sb(path: String, m: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = T(path)
	s.texture_margin_left = m
	s.texture_margin_right = m
	s.texture_margin_top = m
	s.texture_margin_bottom = m
	s.content_margin_left = m + 2
	s.content_margin_right = m + 2
	s.content_margin_top = 2
	s.content_margin_bottom = 3
	return s


func _tema() -> void:
	tema = Theme.new()
	tema.default_font = F_TXT
	tema.default_font_size = fs(16)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		tema.set_stylebox(k, "Button", _sb("ui/botao_%s.png" % {"normal": "normal", "hover": "normal", "pressed": "press", "disabled": "normal", "focus": "normal"}[k], 4))
	tema.set_color("font_color", "Button", COR_OSSO)
	tema.set_color("font_hover_color", "Button", Color("fff6e0"))
	tema.set_color("font_pressed_color", "Button", COR_OURO)
	tema.set_color("font_disabled_color", "Button", Color("6b5a40"))
	tema.set_color("font_focus_color", "Button", COR_OSSO)
	# botões em Jersey 16 (letra 50% mais alta que a Silkscreen 8): lê melhor no celular
	tema.set_font("font", "Button", F_TXT)
	tema.set_font_size("font_size", "Button", fs(16))
	tema.set_color("font_color", "Label", COR_OSSO)
	# contorno escuro em toda letra: no celular o texto fica legível sobre madeira, feltro e cartas
	tema.set_color("font_shadow_color", "Label", Color(0, 0, 0, .55))
	tema.set_constant("shadow_offset_x", "Label", 1)
	tema.set_constant("shadow_offset_y", "Label", 1)
	tema.set_color("font_outline_color", "Label", COR_CONTORNO)
	tema.set_constant("outline_size", "Label", CONTORNO)
	tema.set_color("font_outline_color", "Button", COR_CONTORNO)
	tema.set_constant("outline_size", "Button", CONTORNO)
	var pn := _sb("ui/painel.png", 6)
	pn.content_margin_left = 8
	pn.content_margin_right = 8
	pn.content_margin_top = 7
	pn.content_margin_bottom = 7
	tema.set_stylebox("panel", "PanelContainer", pn)
	var grab := StyleBoxFlat.new()
	grab.bg_color = COR_DIM
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color("1a0d09")
	trilho.content_margin_left = 3
	trilho.content_margin_right = 3
	tema.set_stylebox("grabber", "VScrollBar", grab)
	tema.set_stylebox("grabber_highlight", "VScrollBar", grab)
	tema.set_stylebox("grabber_pressed", "VScrollBar", grab)
	tema.set_stylebox("scroll", "VScrollBar", trilho)
	tema.set_constant("separation", "VBoxContainer", 4)
	tema.set_constant("separation", "HBoxContainer", 3)
	tema.set_constant("h_separation", "GridContainer", 3)
	tema.set_constant("v_separation", "GridContainer", 3)


func botao(txt: String, estilo := "normal", cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if estilo != "normal":
		var s := _sb("ui/botao_%s.png" % estilo, 4)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_stylebox_override("focus", s)
		if estilo == "ok":
			for k in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(k, Color("2a120d"))
			b.add_theme_constant_override("outline_size", 0)
	if cb.is_valid(): b.pressed.connect(cb)
	b.button_down.connect(func():
		_pulo(b)
		som("clique", -4))
	return b


## tamanho de letra final: tudo passa por aqui (LETRA), título gótico nunca abaixo de 12
func fs(n: int, fonte: FontFile = null) -> int:
	var t := int(round(n * LETRA))
	return maxi(12 if fonte == F_TIT or fonte == F_LOGO else 8, t)


func label(txt: String, fonte: FontFile = null, tam := 16, cor := COR_OSSO) -> Label:
	# a Silkscreen 8 vira Jersey (desenha melhor na resolução do aparelho), um pouco menor que o texto
	if fonte == F_ROT and tam <= 8:
		fonte = F_TXT
		tam = 13
	tam = fs(tam, fonte)
	var l := Label.new()
	l.text = txt
	if fonte: l.add_theme_font_override("font", fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func spr(path: String, pos := Vector2.ZERO, pai: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = T(path)
	s.centered = false
	s.position = pos
	(pai if pai else mundo).add_child(s)
	return s


# ---------------------------------------------------------------- mundo
func _montar_mundo() -> void:
	mundo = Node2D.new()
	add_child(mundo)
	var cm := CanvasModulate.new()
	cm.color = Color(.66, .58, .58)
	add_child(cm)
	spr("cenario/fundo_largo.png", Vector2(-LADO_BG, 0))
	# velas dos lados do bar (só aparecem com tela larga)
	for c in CHAMAS:
		var lv := PointLight2D.new()
		lv.texture = T("cenario/luz.png")
		lv.texture_scale = 1.1 if c.y < 100 else .8
		lv.color = Color(1, .7, .4)
		lv.energy = .7
		lv.position = c
		mundo.add_child(lv)
		velas.append(lv)
	# lampião balançando, com luz que pisca
	var cad := Line2D.new()
	cad.points = PackedVector2Array([Vector2(166, 0), Vector2(166, 12)])
	cad.width = 1
	cad.default_color = Color("2e1a12")
	mundo.add_child(cad)
	lamp_pivo = Node2D.new()
	lamp_pivo.position = Vector2(166, 10)
	mundo.add_child(lamp_pivo)
	spr("cenario/lampiao.png", Vector2(-7, 0), lamp_pivo)
	luz_lamp = PointLight2D.new()
	luz_lamp.texture = T("cenario/luz.png")
	luz_lamp.texture_scale = 3.4
	luz_lamp.color = Color(1, .74, .42)
	luz_lamp.energy = 1.0
	luz_lamp.position = Vector2(0, 14)
	lamp_pivo.add_child(luz_lamp)
	var luz_mesa := PointLight2D.new()
	luz_mesa.texture = T("cenario/luz.png")
	luz_mesa.texture_scale = 2.4
	luz_mesa.color = Color(1, .85, .6)
	luz_mesa.energy = .35
	luz_mesa.position = Vector2(108, 200)
	mundo.add_child(luz_mesa)
	# poeira no ar
	var po := CPUParticles2D.new()
	po.position = Vector2(150, 60)
	po.amount = 14
	po.lifetime = 6.0
	po.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	po.emission_rect_extents = Vector2(70, 50)
	po.gravity = Vector2(0, 1.5)
	po.initial_velocity_min = 1
	po.initial_velocity_max = 3
	po.direction = Vector2(-1, -.3)
	po.spread = 60
	po.color = Color(1, .9, .7, .5)
	po.scale_amount_min = 1
	po.scale_amount_max = 1
	mundo.add_child(po)
	rival_spr = spr("rivais/ze_calmo.png", Vector2(72, 44))
	retr[1] = rival_spr
	for r in [2, 3, 4, 5]:
		retr[r] = spr("rivais/ze_calmo.png", base_r[r])
		retr[r].visible = false
	fumaca = CPUParticles2D.new()
	fumaca.position = Vector2(125, 85)
	fumaca.amount = 7
	fumaca.lifetime = 2.6
	fumaca.gravity = Vector2(1.5, -5)
	fumaca.direction = Vector2(.2, -1)
	fumaca.spread = 12
	fumaca.initial_velocity_min = 2
	fumaca.initial_velocity_max = 4
	fumaca.color = Color(.78, .74, .7, .45)
	fumaca.emitting = false
	mundo.add_child(fumaca)
	rival_backs = Node2D.new()
	rival_backs.position = Vector2(93, 94)
	mundo.add_child(rival_backs)
	backs_r[1] = rival_backs
	for r in [2, 3, 4, 5]:
		backs_r[r] = Node2D.new()
		mundo.add_child(backs_r[r])
	# a mesa de novo por cima do rival: quando ele cai, some atrás dela
	var frente := AtlasTexture.new()
	frente.atlas = T("cenario/fundo_largo.png")
	frente.region = Rect2(LADO_BG - 8, 116, W + 16, 184)
	var fr := Sprite2D.new()
	fr.texture = frente
	fr.centered = false
	fr.position = Vector2(-8, 116)
	mundo.add_child(fr)
	mesa_cartas = Node2D.new()
	mundo.add_child(mesa_cartas)
	pilha_spr = spr("ui/pilha_0.png", Vector2(10, 262))
	for i in 6:
		copos_spr.append(spr("cenario/copo_cheio.png", Vector2(140 + i * 11, 274)))
	var tw := create_tween().set_loops()
	tw.tween_property(lamp_pivo, "rotation_degrees", 3.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(lamp_pivo, "rotation_degrees", -3.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_respirar()


var _resp: Tween
## todo mundo sentado respira (1 px pra cima e pra baixo, cada um no seu ritmo)
func _respirar() -> void:
	for r in RS:
		if _resp_r[r]: _resp_r[r].kill()
		var sp: Sprite2D = retr[r]
		var vis: bool = r < lug
		sp.visible = vis
		backs_r[r].visible = vis
		if not vis: continue
		var b: Vector2 = base_r[r]
		sp.position = b
		sp.modulate = Color.WHITE
		sp.scale = Vector2(esc_r, esc_r)
		backs_r[r].position = b + Vector2(21, 50) * esc_r
		backs_r[r].scale = Vector2(esc_r, esc_r)
		var tw := sp.create_tween().set_loops()
		tw.tween_interval(r * .37)
		tw.tween_property(sp, "position:y", b.y - 1, 1.1 + r * .1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "position:y", b.y, 1.1 + r * .1).set_trans(Tween.TRANS_SINE)
		_resp_r[r] = tw
	_resp = _resp_r[1]


## na dupla: parceiro no meio, rivais nos cantos (mais baixos, como se estivessem dos lados da mesa)
func _arrumar_mesa() -> void:
	esc_r = 1.0
	if lug == 6:
		# trio: cinco em arco, os de longe mais altos e por trás
		esc_r = .72
		base_r = [Vector2.ZERO, Vector2(162, 66), Vector2(118, 50), Vector2(82, 42), Vector2(46, 50), Vector2(2, 66)]
	elif lug == 4:
		base_r = [Vector2.ZERO, Vector2(146, 50), Vector2(72, 36), Vector2(-2, 50), Vector2.ZERO, Vector2.ZERO]
	else:
		base_r = [Vector2.ZERO, Vector2(72, 44), Vector2(72, 36), Vector2(-2, 50), Vector2.ZERO, Vector2.ZERO]
	# quem está mais longe fica por trás
	var idx: Array = []
	for r in RS: idx.append(retr[r].get_index())
	idx.sort()
	var ordem: Array = [3, 2, 4, 1, 5] if lug == 6 else RS
	for k in ordem.size(): mundo.move_child(retr[ordem[k]], idx[k])
	_respirar()
	for r in RS:
		if nome_r[r]: nome_r[r].visible = lug >= 4 and r < lug
	if lug >= 4:
		for r in range(1, lug):
			var s := lugar(r)
			var r_ := perfil_s(s)
			_rosto_r(r, r_.id if not r_.is_empty() else "gente", "calmo")
		var pr := perfil_s(lugar(1))
		if not pr.is_empty(): rival_i = quem_e[lugar(1)].char


var _olho_t := 3.0
var _rosto_chave: String:
	get:
		return chave_r[1]
func _rosto(id: String, hum: String) -> void:
	_rosto_r(1, id, hum)


func _rosto_r(r: int, id: String, hum: String) -> void:
	chave_r[r] = id + "_" + hum
	retr[r].texture = T("rivais/%s.png" % chave_r[r])


var _pisca_t := 0.0
var _raio_t := 35.0
var _tique_t := 8.0
func _process(dt: float) -> void:
	if deitado and p == null and painel_hist.visible:
		painel_hist.visible = false
		painel_dir.visible = false
	if coach: coach.visible = _aula and p != null and coach_lb.text != "" and not overlay.visible
	if p != null and not _rapido and p.fase == "jogo":
		_tique_t -= dt
		if _tique_t <= 0:
			_tique_t = randf_range(9.0, 18.0)
			_tique()
	if p != null and not _rapido:
		_raio_t -= dt
		if _raio_t <= 0:
			_raio_t = randf_range(45.0, 100.0)
			_relampago()
	_olho_t -= dt
	if _olho_t <= 0:
		_olho_t = randf_range(2.2, 5.0)
		var r: int = randi_range(1, lug - 1)
		var k: String = chave_r[r]
		if k != "" and not k.ends_with("_x") and retr[r].visible:
			retr[r].texture = T("rivais/%s_p.png" % k)
			get_tree().create_timer(.11).timeout.connect(func(): if chave_r[r] == k: retr[r].texture = T("rivais/%s.png" % k))
	_pisca_t -= dt
	if _pisca_t <= 0:
		_pisca_t = randf_range(.05, .25)
		var e := 1.0
		var r := randf()
		if r < .08: e = .55
		elif r < .25: e = .85
		luz_lamp.energy = e
		if deitado or ox > 0:
			for lv in velas: lv.energy = randf_range(.55, .8)


# ---------------------------------------------------------------- UI
func _montar_ui() -> void:
	camada_ui = CanvasLayer.new()
	camada_ui.layer = 1
	add_child(camada_ui)
	ui = Control.new()
	ui.theme = tema
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_ui.add_child(ui)
	# camadas da tela inteira (sem o deslocamento da mesa)
	camada_tela = CanvasLayer.new()
	camada_tela.layer = 2
	add_child(camada_tela)
	ui_tela = Control.new()
	ui_tela.theme = tema
	ui_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_tela.add_child(ui_tela)
	camada_fx = CanvasLayer.new()
	camada_fx.layer = 3
	add_child(camada_fx)
	camada_tunel = CanvasLayer.new()
	camada_tunel.layer = 4
	add_child(camada_tunel)
	# painéis dos lados (layout deitado): atrás de tudo da interface
	painel_dir = Panel.new()
	painel_dir.add_theme_stylebox_override("panel", _sb_placa())
	painel_dir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_dir.visible = false
	ui.add_child(painel_dir)
	painel_hist = PanelContainer.new()
	painel_hist.add_theme_stylebox_override("panel", _sb_placa())
	painel_hist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_hist.clip_contents = true
	painel_hist.visible = false
	var vh_ := VBoxContainer.new()
	vh_.add_theme_constant_override("separation", 0)
	painel_hist.add_child(vh_)
	vh_.add_child(label("NA MESA", F_ROT, 8, COR_OURO))
	lb_hist = label("", F_TXT, 16, COR_DIM)
	lb_hist.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb_hist.add_theme_constant_override("line_spacing", -3)
	vh_.add_child(lb_hist)
	ui.add_child(painel_hist)
	var topo := ColorRect.new()
	topo.color = Color("0b0605")
	topo.position = Vector2(0, 0)
	topo.size = Vector2(W, 13)
	ui_tela.add_child(topo)
	topo_bar = topo
	var tit := label("Truco Maldito", F_TIT, 12, COR_OSSO)
	tit.position = Vector2(4, -1)
	ui_tela.add_child(tit)
	lb_info = label("", F_ROT, 8, COR_DIM)
	lb_info.position = Vector2(80, -2)
	ui_tela.add_child(lb_info)
	bt_som = Button.new()
	bt_som.focus_mode = Control.FOCUS_NONE
	bt_som.icon = T("ui/som_off.png" if mudo else "ui/som_on.png")
	bt_som.position = Vector2(165, 0)
	bt_som.size = Vector2(16, 13)
	bt_som.add_theme_constant_override("h_separation", 0)
	bt_som.pressed.connect(_alternar_som)
	ui_tela.add_child(bt_som)
	var bh := Button.new()
	bh.focus_mode = Control.FOCUS_NONE
	bh.icon = T("ui/hist.png")
	bh.tooltip_text = "Histórico de mãos"
	bh.position = Vector2(182, 0)
	bh.size = Vector2(16, 13)
	bh.add_theme_constant_override("h_separation", 0)
	bh.pressed.connect(func(): som("clique"); tela_historico())
	ui_tela.add_child(bh)
	var br := Button.new()
	br.focus_mode = Control.FOCUS_NONE
	br.icon = T("ui/ajuda.png")
	br.tooltip_text = "Regras"
	br.position = Vector2(199, 0)
	br.size = Vector2(16, 13)
	br.add_theme_constant_override("h_separation", 0)
	br.pressed.connect(func(): som("clique"); tela_regras())
	ui_tela.add_child(br)
	bts_topo = [bt_som, bh, br]
	# placa do rival
	var placa := PanelContainer.new()
	placa.add_theme_stylebox_override("panel", _sb_placa())
	placa.position = Vector2(3, 62)
	ui.add_child(placa)
	placa_rival = placa
	var vp := VBoxContainer.new()
	vp.add_theme_constant_override("separation", -3)
	placa.add_child(vp)
	lb_rival = label("", F_ROT, 8, COR_OSSO)
	vp.add_child(lb_rival)
	lb_rival_moedas = _linha_moedas(vp)
	lb_rival_mao = label("MÃO", F_ROT, 8, COR_SANGUE)
	vp.add_child(lb_rival_mao)
	# vazas
	for i in 3:
		var l := label("", F_ROT, 8, COR_DIM)
		l.position = Vector2(SLOT_X[i] - 2, 248)
		l.size = Vector2(44, 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.add_child(l)
		lb_vazas.append(l)
	lb_aposta = label("", F_ROT, 8, COR_OSSO)
	lb_aposta.position = Vector2(28, 259)
	ui.add_child(lb_aposta)
	lb_vale = label("", F_ROT, 8, COR_OURO)
	lb_vale.position = Vector2(28, 270)
	ui.add_child(lb_vale)
	lb_bandeja = label("", F_ROT, 8, COR_SANGUE)
	lb_bandeja.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lb_bandeja.size = Vector2(96, 14)
	lb_bandeja.position = Vector2(W - 100, 259)
	ui.add_child(lb_bandeja)
	lb_status = label("", F_TXT, 16, COR_OSSO)
	lb_status.add_theme_constant_override("line_spacing", -3)
	lb_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_status.size = Vector2(W, 16)
	ui.add_child(lb_status)
	caixa_acoes = HFlowContainer.new()
	caixa_acoes.alignment = FlowContainer.ALIGNMENT_CENTER
	caixa_acoes.size = Vector2(W - 4, 14)
	caixa_acoes.add_theme_constant_override("h_separation", 2)
	caixa_acoes.add_theme_constant_override("v_separation", 2)
	ui.add_child(caixa_acoes)
	placa_eu = PanelContainer.new()
	placa_eu.add_theme_stylebox_override("panel", _sb_placa())
	ui.add_child(placa_eu)
	var ve := VBoxContainer.new()
	ve.add_theme_constant_override("separation", -3)
	placa_eu.add_child(ve)
	lb_eu_nome = label("VOCÊ", F_ROT, 8, COR_OSSO)
	ve.add_child(lb_eu_nome)
	lb_eu_moedas = _linha_moedas(ve)
	lb_eu_mao = label("MÃO", F_ROT, 8, COR_SANGUE)
	ve.add_child(lb_eu_mao)
	lb_efeitos = label("", F_TXT, 16, COR_OURO)
	var fx_bg := StyleBoxFlat.new()
	fx_bg.bg_color = Color(.04, .02, .015, .86)
	fx_bg.content_margin_left = 4
	fx_bg.content_margin_right = 4
	fx_bg.content_margin_top = -1
	fx_bg.content_margin_bottom = 0
	lb_efeitos.add_theme_stylebox_override("normal", fx_bg)
	lb_efeitos.add_theme_constant_override("line_spacing", -3)
	lb_efeitos.position = Vector2(0, 109)
	lb_efeitos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(lb_efeitos)
	mao_ui = Control.new()
	mao_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mao_ui)
	bub_rival = _balao()
	bub_rival.position = Vector2(140, 40)
	bub_eu = _balao()
	bub_r = [bub_eu, bub_rival, _balao(), _balao(), _balao(), _balao()]
	for r in RS:
		var l := label("", F_ROT, 8, COR_OSSO)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", Color("0b0605"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(80, 14)
		l.visible = false
		ui.add_child(l)
		nome_r[r] = l
		# a fileira de copos de cada um fica na frente dele
		var fr := Node2D.new()
		fr.visible = false
		for i in 6:
			var cs := Sprite2D.new()
			cs.texture = T("cenario/copo_mini_cheio.png")
			cs.centered = false
			cs.position = Vector2(i * 7, 0)
			fr.add_child(cs)
		var ch := label("", F_TXT, 16, COR_OSSO)
		ch.name = "chance"
		ch.position = Vector2(44, -3)
		fr.add_child(ch)
		ui.add_child(fr)
		fileira_r[r] = fr
	coach = _caixa_aula(W - 8)
	coach.position = Vector2(4, 16)
	coach.visible = false
	coach_cab = coach.get_child(0).get_child(0)
	coach_lb = coach.get_child(0).get_child(1)
	ui.add_child(coach)
	flash = ColorRect.new()
	flash.color = Color(.75, .05, .05, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_tela.add_child(flash)
	toast_box = Control.new()
	toast_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	ui_tela.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(.04, .02, .015, .82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	painel_ov = PanelContainer.new()
	overlay.add_child(painel_ov)
	camada_fx.add_child(toast_box)
	tunel = ColorRect.new()
	tunel.set_anchors_preset(Control.PRESET_FULL_RECT)
	tunel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/tunel.gdshader")
	tunel.material = mt
	tunel.visible = false
	camada_tunel.add_child(tunel)


func _sb_placa() -> StyleBoxTexture:
	var s := _sb("ui/painel.png", 6)
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


func _linha_moedas(pai: Control) -> Label:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	var ic := TextureRect.new()
	ic.texture = T("ui/moeda.png")
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	hb.add_child(ic)
	var l := label("0", F_ROT, 8, COR_OURO)
	hb.add_child(l)
	pai.add_child(hb)
	return l


func _balao() -> Label:
	var l := label("", F_TXT, 16, Color("1e0c08"))
	l.add_theme_stylebox_override("normal", _sb("ui/balao.png", 3))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.add_theme_constant_override("outline_size", 0)
	l.visible = false
	l.pivot_offset = Vector2(0, 14)
	var rabo := TextureRect.new()
	rabo.name = "rabo"
	rabo.texture = T("ui/balao_rabo.png")
	rabo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(rabo)
	ui.add_child(l)
	return l


func vis_h() -> float:
	return get_viewport().get_visible_rect().size.y


func tela_w() -> float:
	return get_viewport().get_visible_rect().size.x


## largura dos painéis dos lados no layout deitado
func _lado_w() -> int:
	return mini(ox - 12, 196)


func _layout() -> void:
	var h := vis_h()
	var vw := tela_w()
	# a mesa fica no meio; sobra de tela mostra o bar (fundo largo)
	ox = int((vw - W) / 2)
	deitado = vw >= h * .95 and ox >= 110
	position.x = ox
	camada_ui.offset.x = ox
	camada_fx.offset.x = ox
	topo_bar.size.x = vw
	for i in bts_topo.size(): bts_topo[i].position.x = vw - 17 * (bts_topo.size() - i)
	tunel.size = Vector2(vw, h)
	placa_eu.position = Vector2(3, h - 54)
	bub_eu.position = Vector2(120, h - 108)
	painel_dir.visible = deitado
	painel_hist.visible = deitado and p != null
	if deitado:
		var lw := _lado_w()
		lb_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb_status.custom_minimum_size = Vector2(lw - 10, 0)
		lb_status.position.x = W + 11
		lb_status.remove_theme_stylebox_override("normal")
		caixa_acoes.position.x = W + 10
		painel_hist.position = Vector2(-6 - lw, 296)
		painel_hist.size = Vector2(lw, h - 296 - 6)
		painel_hist.custom_minimum_size = painel_hist.size
		lb_hist.custom_minimum_size.x = lw - 12
		lb_hist.max_lines_visible = maxi(1, int((painel_hist.size.y - 20) / 15))
		_render_hist()
	else:
		lb_status.autowrap_mode = TextServer.AUTOWRAP_OFF
		lb_status.custom_minimum_size = Vector2.ZERO
		lb_status.size = Vector2(W, 16)
		lb_status.position = Vector2(0, h - 97)
		caixa_acoes.position = Vector2(2, h - 80)
	if p:
		_render_mao()
		_ajustar_acoes()
	if overlay.visible:
		painel_ov.position = Vector2(int((vw - painel_ov.size.x) / 2), int(maxf(16, (h - painel_ov.size.y) / 2)))


## o que rolou na mesa (layout deitado): as últimas falas e jogadas, a mais nova em cima
func _render_hist() -> void:
	if lb_hist == null: return
	painel_hist.visible = deitado and p != null
	if not deitado: return
	if p == null or p.registro.is_empty():
		lb_hist.text = "O bar está quieto."
		return
	var n := 1
	var linhas: Array = []
	for t in p.registro:
		linhas.append(t)
		n += 1
		if n > 6: break
	lb_hist.text = "\n".join(linhas)


# ---------------------------------------------------------------- telas
func abrir(conteudo: Control, chave: String, largura := 200) -> void:
	_mostrado = chave
	for c in painel_ov.get_children(): c.queue_free()
	painel_ov.add_child(conteudo)
	painel_ov.custom_minimum_size = Vector2(largura, 0)
	painel_ov.size = Vector2(largura, 0)
	overlay.visible = true
	await get_tree().process_frame
	painel_ov.reset_size()
	var h := vis_h()
	painel_ov.position = Vector2(int((tela_w() - painel_ov.size.x) / 2), int(maxf(16, (h - painel_ov.size.y) / 2)))
	painel_ov.pivot_offset = painel_ov.size / 2
	painel_ov.scale = Vector2(.9, .9)
	painel_ov.modulate.a = 0
	var tw := create_tween().set_parallel()
	tw.tween_property(painel_ov, "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(painel_ov, "modulate:a", 1.0, .12)


func fechar() -> void:
	if OS.has_environment("HUMANO_PILHA"): printerr("FECHAR ", _mostrado); print_stack()
	if _coracao: _coracao.stop()
	overlay.visible = false
	_mostrado = ""


func vbox() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	return v


func texto(txt: String, cor := COR_DIM, tam := 16) -> Label:
	var l := label(txt, F_TXT, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(180, 0)
	return l


func titulo(txt: String, tam := 24, cor := COR_OSSO) -> Label:
	var l := label(txt, F_TIT, tam, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func centro(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


func tela_inicio() -> void:
	_gen += 1
	_tipo = "campanha"
	cfg_mesa = {}
	lug = 2
	meu = 0
	quem_e = []
	if rede:
		rede.fechar()
		rede = null
	_aula = false
	_aula_passo = ""
	_clima(false)
	_tunel(1.4, .3)
	p = null
	rival_i = 0
	moedas_eu = 150
	_respirar()
	_rosto(Rivais.LISTA[0].id, "calmo")
	fumaca.emitting = false
	flash.color.a = 0
	_render_vazio()
	var v := vbox()
	v.add_child(_logo())
	v.add_child(texto("Um bar no fim da estrada. Quatro rivais. Cada um tem seis copos, um com veneno. Perdeu mão trucada, bebe dos seus."))
	v.add_child(_seletor_modo())
	v.add_child(_minis())
	if recorde: v.add_child(_linha_stats("Recorde: %s" % _pl(recorde, "rival derrubado", "rivais derrubados")))
	var salva := _campanha_salva()
	if salva.is_empty():
		v.add_child(centro(botao("Sentar à mesa", "hot", tela_rival)))
	else:
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(botao("Do zero", "normal", tela_rival))
		hb.add_child(botao("Continuar: %s" % Rivais.LISTA[salva.rival].curto, "hot", func():
			rival_i = salva.rival
			moedas_eu = salva.moedas
			if salva.modo in Cartas.MODOS: _set_modo(salva.modo)
			tela_rival()))
		v.add_child(hb)
	var hb2 := HBoxContainer.new()
	hb2.alignment = BoxContainer.ALIGNMENT_CENTER
	hb2.add_theme_constant_override("separation", 2)
	hb2.add_child(_bt_menu("Escolher rival", func(): tela_escolher()))
	hb2.add_child(_bt_menu("Clássico", func(): tela_escolher("classico")))
	hb2.add_child(_bt_menu("Aula", tela_aula))
	v.add_child(hb2)
	var hb3 := HBoxContainer.new()
	hb3.alignment = BoxContainer.ALIGNMENT_CENTER
	hb3.add_theme_constant_override("separation", 2)
	hb3.add_child(_bt_menu("Dupla 2x2", tela_dupla))
	hb3.add_child(_bt_menu("Online", tela_online))
	hb3.add_child(_bt_menu("Bandeja: %d copos" % (3 if bandeja_curta else 6), func():
		bandeja_curta = not bandeja_curta
		_salvar_cfg()
		som("clique")
		tela_inicio()))
	v.add_child(hb3)
	abrir(v, "inicio")
	if _online_teste != "":
		var ot := _online_teste
		_online_teste = ""
		get_tree().create_timer(.3).timeout.connect(func():
			_online_teste = ot
			if ot == "host": _criar_sala()
			else: _entrar_sala(ot.split(":")[1]))
		return
	if _auto: get_tree().create_timer(.5 if _rapido else 2.0).timeout.connect(_auto_comeca)
var _auto_tipo := ""   # --tipo=dupla|classico|avulso (teste automático)
func _auto_comeca() -> void:
	match _auto_tipo:
		"dupla": _comecar_dupla()
		"classico", "avulso":
			_tipo = _auto_tipo
			rival_i = 1
			tela_rival()
		_: tela_rival()


## botão menor do menu inicial (cabem três numa linha)
func _bt_menu(txt: String, cb: Callable) -> Button:
	var b := botao(txt, "normal", cb)
	b.add_theme_stylebox_override("normal", _sb_compacto("normal"))
	return b


## título grande em duas linhas; "Maldito" falha como lâmpada ruim
func _logo() -> VBoxContainer:
	var logo := VBoxContainer.new()
	logo.add_theme_constant_override("separation", -22)
	var l2: Label
	for par in [["Truco", COR_OSSO], ["Maldito", COR_SANGUE]]:
		var l := label(par[0], F_LOGO, 48, par[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color("0b0605"))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		logo.add_child(l)
		l2 = l
	var tf := l2.create_tween().set_loops()
	tf.tween_interval(2.4)
	tf.tween_property(l2, "modulate", Color(.45, .3, .3), .04)
	tf.tween_property(l2, "modulate", Color.WHITE, .05)
	tf.tween_interval(.09)
	tf.tween_property(l2, "modulate", Color(.6, .4, .4), .03)
	tf.tween_property(l2, "modulate", Color.WHITE, .06)
	tf.tween_interval(1.3)
	return logo


func _mini_rosto(id: String, hum: String, nome := "") -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = T("rivais/%s_%s.png" % [id, hum])
	at.region = Rect2(18, 6, 36, 40)
	var tr := TextureRect.new()
	tr.texture = at
	if nome != "": tr.name = nome
	return tr


const MODO_DESC := {"gaucho": "com envido e flor", "paulista": "a vira define a manilha", "mineiro": "manilhas fixas, zap no topo"}
func _seletor_modo() -> VBoxContainer:
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 2)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 2)
	for k in Cartas.MODOS:
		var est := "hot" if k == modo else "normal"
		var kk: String = k
		var b := botao(Cartas.MODO_NOME[k], est, func():
			if kk == modo: return
			som("clique")
			_set_modo(kk)
			_salvar_cfg()
			tela_inicio())
		b.add_theme_stylebox_override("normal", _sb_compacto(est))
		b.add_theme_stylebox_override("hover", _sb_compacto(est))
		b.add_theme_stylebox_override("pressed", _sb_compacto("press"))
		hb.add_child(b)
	caixa.add_child(hb)
	caixa.add_child(_linha_stats(MODO_DESC[modo]))
	return caixa


func _set_modo(k: String) -> void:
	modo = k
	Cartas.modo = k
	Cartas.manilha_n = 0


func _minis() -> CenterContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	for i in Rivais.LISTA.size():
		var r: Dictionary = Rivais.LISTA[i]
		var at := AtlasTexture.new()
		at.atlas = T("rivais/%s_%s.png" % [r.id, "x" if i < rival_i else "calmo"])
		at.region = Rect2(18, 6, 36, 40)
		var tr := TextureRect.new()
		tr.texture = at
		tr.modulate = Color(1, 1, 1) if i == rival_i else Color(.45, .4, .4)
		tr.tooltip_text = r.nome
		hb.add_child(tr)
	return centro(hb)


func tela_rival() -> void:
	var r: Dictionary = Rivais.LISTA[rival_i]
	p = null
	_respirar()
	flash.color.a = 0
	_rosto(r.id, "confiante")
	fumaca.emitting = r.id == "brigida"
	_clima(r.id == "dono")
	if not _avulso: _salvar_campanha(true)
	_render_vazio()
	var v := vbox()
	if _tipo == "classico": v.add_child(_linha_stats("clássico · até %d pontos" % (30 if modo == "gaucho" else 12)))
	elif _avulso: v.add_child(_linha_stats("duelo avulso · fora da campanha"))
	else: v.add_child(_minis())
	v.add_child(titulo(r.nome, 24, COR_SANGUE if r.id == "dono" else COR_OSSO))
	v.add_child(texto(r.sub))
	if _tipo == "classico": v.add_child(texto("Sem loja, sem copos: truco por pontos." + (" Mão de onze vale 3." if modo == "paulista" else (" Mão de dez vale 4." if modo == "mineiro" else " Envido, flor e falta valem pontos.")), COR_OSSO))
	else: v.add_child(texto("Você: %d moedas · %s: %d moedas. %d copos pra cada um." % [moedas_eu, r.nome, 120 + 30 * rival_i, 3 if bandeja_curta else 6], COR_OSSO))
	if _avulso:
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(botao("Trocar", "normal", func(): tela_escolher(_tipo)))
		hb.add_child(botao("Dar as cartas", "hot", comecar_duelo))
		v.add_child(hb)
	else:
		v.add_child(centro(botao("Dar as cartas", "hot", comecar_duelo)))
	abrir(v, "rival")
	if _auto: get_tree().create_timer(.4 if _rapido else 2.5).timeout.connect(comecar_duelo)


func tela_tutorial() -> void:
	tutorial_visto = true
	_salvar_cfg()
	var v := vbox()
	v.add_child(titulo("Como se joga", 24))
	for linha in [
		["cartas/1_espadas.png", "Três cartas por mão. Quem leva duas vazas ganha a aposta."],
		["ui/pilha_4.png", "Truco sobe a aposta. Perdeu mão trucada, bebe. Grito maior derrama copo limpo antes."],
		["cenario/copo_veneno.png", "Cada um tem 6 copos, 1 é veneno. Dá pra pagar a conta pra não beber."],
		["ui/hab_espiar.png", "Antes de cada mão, a loja vende um truque sujo."],
	]:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		var ic := TextureRect.new()
		ic.texture = T(linha[0])
		ic.custom_minimum_size = Vector2(22, 0)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		if linha[0].begins_with("cartas/"):
			var at := AtlasTexture.new()
			at.atlas = T(linha[0])
			at.region = Rect2(0, 0, 20, 30)
			ic.texture = at
		hb.add_child(ic)
		var l := label(linha[1], F_TXT, 16, COR_OSSO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(160, 0)
		hb.add_child(l)
		v.add_child(hb)
	v.add_child(texto("Força das cartas e envido: botão ? no topo.", COR_DIM))
	var hb2 := HBoxContainer.new()
	hb2.alignment = BoxContainer.ALIGNMENT_CENTER
	hb2.add_child(botao("Fazer a aula", "normal", tela_aula))
	hb2.add_child(botao("Entendi", "hot", comecar_duelo))
	v.add_child(hb2)
	abrir(v, "tutorial", 208)
	if _auto: get_tree().create_timer(.3 if _rapido else 3.0).timeout.connect(comecar_duelo)


func comecar_duelo() -> void:
	_tunel(1.4, .3)
	if not tutorial_visto and not _rapido and not _aula and cfg_mesa.is_empty():
		tela_tutorial()
		return
	if _mostrado == "comecou": return
	fechar()
	_mostrado = "comecou"
	var cfg: Dictionary = cfg_mesa if not cfg_mesa.is_empty() else _cfg_duelo()
	lug = cfg.lug
	quem_e = cfg.quem
	meu = cfg.get("meu", 0)
	var nomes: Array = []
	for q in quem_e: nomes.append(q.nome)
	p = Partida.new(lug, nomes, cfg.get("semente", 0), cfg.moedas)
	p.modo = modo
	if cfg.get("classico", false):
		p.classico = true
		p.sem_coringa = true
		p.meta = 30 if modo == "gaucho" else 12
	if cfg.get("copos", 6) != 6:
		p.n_copos = cfg.copos
		p.nova_bandeja()
	if _aula:
		p.deck_fixo = _aula_deck()
		p.sem_coringa = true
		p.mao_next = 0
		for f in p.copos:
			for i in f.size(): f[i].veneno = i == 5
	p.fala.connect(_on_fala)
	p.facanha_feita.connect(_on_facanha)
	p.mudou.connect(_on_mudou)
	p.sinalizou.connect(_on_sinal)
	_mesa_n = 0
	_facanhas_duelo = 0
	_mesa_mao = -1
	_revelou_mao = -1
	_loja_mao = -1
	_mao_no_visto = -1
	_loja_bots = {}
	_sinal_bots = -1
	_arrumar_mesa()
	_render_vazio()
	# quem está do outro lado sai do escuro
	for r in RS:
		if not retr[r].visible: continue
		retr[r].modulate = Color(0, 0, 0)
		retr[r].create_tween().tween_property(retr[r], "modulate", Color.WHITE, .7).set_delay(r * .15).set_trans(Tween.TRANS_SINE)
	luz_lamp.energy = .3
	var fr := rival_frente()
	get_tree().create_timer(.5).timeout.connect(func():
		var t := frase_s(fr, "entra")
		if t != "" and p: balao(fr, t))
	if rede == null or rede.host: _cmd(["nova"])


## você contra um rival (campanha, avulso, aula)
func _cfg_duelo() -> Dictionary:
	return {"lug": 2, "quem": [{"tipo": "eu", "char": -1, "nome": "Você"},
		{"tipo": "bot", "char": rival_i, "nome": Rivais.LISTA[rival_i].nome}],
		"moedas": {"A": moedas_eu, "B": 120 + 30 * rival_i}, "classico": _tipo == "classico", "copos": 3 if bandeja_curta else 6}


# ---------------------------------------------------------------- comandos
## Toda mudança de estado da partida passa por aqui. Fora do online aplica na hora;
## no online o host aplica e repassa, e o convidado pede pro host (lockstep: todos aplicam
## os mesmos comandos na mesma ordem e chegam no mesmo estado).
func _cmd(c: Array) -> void:
	if p == null: return
	if rede and not rede.host:
		rede.pedir(c)
		return
	if _aplicar(c) and rede: rede.difundir(c)


func _aplicar(c: Array) -> bool:
	if p == null: return false
	var antes_m: Dictionary = p.marcas.get(meu, {}).duplicate()
	var n_vistos: int = p.h.vistos[meu].size() if not p.h.is_empty() else 0
	var ok := false
	match c[0]:
		"nova": p.nova_mao(); ok = true
		"acao": ok = p.acao(c[1], c[2], c[3])
		"pronto":
			if p.fase == "loja" and not p.h.loja.pronto[c[1]]:
				p.pronto(c[1])
				ok = true
		"comprar": ok = p.comprar(c[1], c[2], c[3])
		"coringa": ok = p.declarar_coringa(c[1], c[2], c[3])
		"beber": ok = p.beber(c[1], c[2])
		"conta": ok = p.pagar_conta(c[1])
		"continuar":
			if p.fase in ["resultado", "bebeu", "pagou"]:
				p.continuar()
				ok = true
		"onze": ok = p.decidir_onze(c[1], c[2])
		"sinal": ok = p.sinal(c[1], c[2])
	# o que você comprou aparece pra você (mesmo que o comando tenha vindo pela rede)
	if ok and c[0] == "comprar" and c[1] == meu:
		var k: String = c[2]
		_compra_fx(k)
		if k == "espiar" and p.h.vistos[meu].size() > n_vistos:
			toast("Você viu", Cartas.nome(p.h.vistos[meu].back().c), Color("9ab4d4"))
		if k == "copo":
			for i in p.marcas.get(meu, {}):
				if not antes_m.has(i): toast("Copo %d: %s" % [i + 1, "VENENO" if p.marcas[meu][i] else "limpo"], "marcado na sua fileira", Color("6aff3a") if p.marcas[meu][i] else COR_OSSO)
		if k == "seguro": toast("Seguro ativo", "ninguém sabe", Color("9ab4d4"))
	return ok


## a loja de um bot vira comandos (o host manda os mesmos pra todo mundo)
func _bot_loja(s: int) -> void:
	if p == null or p.fase != "loja" or p.h.loja.pronto[s]: return
	for c in Bot.loja_cmds(p, s, perfil_s(s) if eh_bot(s) else Bot.PERFIL_PADRAO):
		if p == null or p.fase != "loja" or p.h.loja.pronto[s]: return
		_cmd(c)


## duelo avulso: escolhe qualquer um dos quatro, sem mexer na campanha
const ESCOLHA_SUB := {"ze": "Bêbado e blefador.", "brigida": "Paciente e fria.", "ramires": "Sobe tudo, sem medo.", "dono": "O dono da casa."}
const ESCOLHA_NIVEL := ["fácil", "médio", "difícil", "chefe"]
func tela_escolher(tipo := "avulso") -> void:
	som("clique")
	_tipo = tipo
	cfg_mesa = {}
	lug = 2
	meu = 0
	_aula = false
	p = null
	_clima(false)
	_render_vazio()
	var v := vbox()
	v.add_child(titulo("Escolha o rival", 24))
	if tipo == "classico": v.add_child(texto("Clássico: sem moedas nem copos. Ganha quem fizer %d pontos." % (30 if modo == "gaucho" else 12), COR_DIM))
	else: v.add_child(texto("Duelo avulso, com 150 moedas. Não mexe na campanha.", COR_DIM))
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 3)
	for i in Rivais.LISTA.size():
		var r: Dictionary = Rivais.LISTA[i]
		var b := botao("", "normal")
		b.custom_minimum_size = Vector2(192, 46)
		var ic := _mini_rosto(r.id, "calmo")
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = Vector2(5, 3)
		b.add_child(ic)
		var nm := label(r.nome.to_upper(), F_ROT, 8, COR_SANGUE if r.id == "dono" else COR_OSSO)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.position = Vector2(47, -1)
		b.add_child(nm)
		var sb := label(ESCOLHA_SUB.get(r.id, ""), F_TXT, 16, COR_DIM)
		sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.position = Vector2(47, 12)
		b.add_child(sb)
		var nv := label(ESCOLHA_NIVEL[i] if tipo == "classico" else "%s · %d moedas" % [ESCOLHA_NIVEL[i], 120 + 30 * i], F_ROT, 8, COR_OURO)
		nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nv.position = Vector2(47, 25)
		b.add_child(nv)
		var idx := i
		b.pressed.connect(func():
			som("clique")
			rival_i = idx
			moedas_eu = 150
			tela_rival())
		b.mouse_entered.connect(func(): ic.texture.atlas = T("rivais/%s_confiante.png" % r.id))
		b.mouse_exited.connect(func(): ic.texture.atlas = T("rivais/%s_calmo.png" % r.id))
		lista.add_child(b)
	v.add_child(centro(lista))
	v.add_child(centro(botao("Voltar", "normal", tela_inicio)))
	abrir(v, "escolher", 208)


func _info_topo() -> String:
	if _aula: return "aula"
	if _tipo != "campanha": return {"classico": "clássico", "dupla": "dupla"}.get(_tipo, _tipo)
	return "%d/4" % (rival_i + 1)


# ---------------------------------------------------------------- aula
## Uma mão montada contra o Zé. Cada passo libera só a jogada certa;
## o passo sai do estado da partida (nada de roteiro paralelo pra dessincronizar).
const AULA_RIVAL := [[2, "espadas"], [5, "bastos"], [4, "oros"]]
## a carta forte da 2ª vaza: matadora no gaúcho, zap no paulista (vira rei, manilha ás) e no mineiro
const AULA_FORTE := {"gaucho": [7, "espadas"], "paulista": [1, "bastos"], "mineiro": [4, "bastos"]}
const AULA_VIRA := [12, "espadas"]


func _aula_passos() -> Array:
	if modo == "gaucho": return ["loja", "envido", "carta1", "truco", "carta2", "resultado"]
	return ["loja", "carta1", "truco", "carta2", "resultado"]


func _aula_deck() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var resto: Array = Cartas.baralho(r)
	var d: Array = []
	for par in [[3, "copas"], [6, "copas"], AULA_FORTE[modo]] + AULA_RIVAL + [AULA_VIRA]:
		for c in resto:
			if c.n == par[0] and c.s == par[1]:
				d.append(c)
				resto.erase(c)
				break
	return d + resto


func tela_aula() -> void:
	som("clique")
	_aula = true
	_tipo = "campanha"
	cfg_mesa = {}
	lug = 2
	meu = 0
	_aula_passo = ""
	p = null
	rival_i = 0
	moedas_eu = 150
	tutorial_visto = true
	_salvar_cfg()
	var r: Dictionary = Rivais.LISTA[0]
	_rosto(r.id, "confiante")
	fumaca.emitting = false
	_clima(false)
	_render_vazio()
	var v := vbox()
	v.add_child(centro(_mini_rosto(r.id, "confiante")))
	v.add_child(titulo("Aula com o Zé", 24))
	v.add_child(_linha_stats("truco " + Cartas.MODO_NOME[modo].to_lower()))
	v.add_child(texto("Cada mão tem 3 vazas: os dois jogam uma carta e a mais forte leva. Quem levar 2 vazas ganha as moedas da aposta.", COR_OSSO))
	v.add_child(texto("Esta mão vem arrumada. Siga as dicas no alto da tela: só a jogada certa fica acesa.", COR_DIM))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(botao("Voltar", "normal", tela_inicio))
	var bc := botao("Começar", "hot", comecar_duelo)
	_alvo_aula(bc)
	hb.add_child(bc)
	v.add_child(hb)
	abrir(v, "aula", 204)


func tela_aula_fim() -> void:
	fechar()
	som("vitoria", -6)
	_tunel(1.4, .5)
	var v := vbox()
	v.add_child(titulo("Aula dada", 24, COR_OURO))
	v.add_child(texto("Só cachaça: o Zé escapou. Se fosse o veneno, o duelo acabava ali. Ficar sem moedas também derruba.", COR_OSSO))
	var linhas := [["ui/hab_espiar.png", "Loja: um truque por mão, pago em moedas."]]
	if modo == "gaucho": linhas.append(["ui/moeda.png", "Envido: aposta à parte, antes da primeira carta."])
	linhas.append(["ui/pilha_4.png", "Truco: a mão vale mais e quem perde bebe."])
	linhas.append(["cenario/copo_veneno.png", "Quatro rivais em fila. Derrube todos."])
	for l in linhas:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		var ic := TextureRect.new()
		ic.texture = T(l[0])
		ic.custom_minimum_size = Vector2(22, 0)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		hb.add_child(ic)
		var lb := label(l[1], F_TXT, 16, COR_DIM)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(160, 0)
		hb.add_child(lb)
		v.add_child(hb)
	var hb2 := HBoxContainer.new()
	hb2.alignment = BoxContainer.ALIGNMENT_CENTER
	hb2.add_child(botao("Repetir", "normal", tela_aula))
	var bv := botao("Voltar ao bar", "hot", tela_inicio)
	_alvo_aula(bv)
	hb2.add_child(bv)
	v.add_child(hb2)
	abrir(v, "aula_fim", 208)


## qual jogada a aula espera agora, lido do estado da mão
func _aula_calc() -> void:
	var h := p.h
	var ps := "livre"
	match p.fase:
		"loja": ps = "loja" if not p.h.loja.pronto[0] else "fora"
		"jogo":
			if p.pode(0) and not p.quem().has("team"):
				if h.tricks.size() == 1 and h.hands[0].size() == 3:
					ps = "envido" if modo == "gaucho" and not h.env.done else "carta1"
				elif h.tricks.size() == 2 and h.hands[0].size() == 2:
					ps = "truco" if h.truco.val == 1 else "carta2"
			elif not p.pode(0):
				ps = "pensando" if (h.truco.pend != null or h.env.pend) else "vez_dele"
		"resultado", "copo", "bebeu", "pagou": ps = "resultado"
	_aula_passo = ps


func _aula_acao() -> String:
	match _aula_passo:
		"envido": return "envido"
		"truco": return "truco"
	return ""


func _aula_carta_ok(c: Dictionary) -> bool:
	match _aula_passo:
		"livre": return true
		"carta1": return c.n == 3 and c.s == "copas"
		"carta2": return c.n == AULA_FORTE[modo][0] and c.s == AULA_FORTE[modo][1]
	return false


func _aula_texto(passo: String) -> String:
	var h := p.h
	match passo:
		"loja":
			return "Antes de cada mão abre a loja: um truque por mão, pago em moedas. Toque em Espiar."
		"envido":
			return "Envido: 2 cartas do mesmo naipe valem 20 + os números. Seu 3 e 6 de copas: 29. Toque em Envido."
		"carta1":
			if h.env_rev != null: return "Envido seu, %d a %d. Agora jogue o 3 de copas: fora as matadoras, é a mais forte." % [h.env_rev.A.p, h.env_rev.B.p]
			if modo == "paulista": return "A vira manda: o número seguinte a ela é manilha. Jogue o 3 de copas, a mais forte fora as manilhas."
			return "Jogue o 3 de copas: fora as %s, é a carta mais forte do baralho." % ("matadoras" if modo == "gaucho" else "manilhas")
		"truco":
			return "A primeira vaza é sua. Peça %s: a mão vale mais e quem perder bebe um copo." % p.tn(2).trim_suffix("!")
		"carta2":
			match modo:
				"paulista": return "Ele quis. Vira rei, manilha ás, e o ás de paus (o zap) é a maior de todas. Jogue ele."
				"mineiro": return "Ele quis. Jogue o 4 de paus: é o zap, a carta mais forte do truco mineiro."
			return "Ele quis. Jogue o 7 de espadas: uma das 4 matadoras, ganha de qualquer carta comum."
		"vez_dele": return "Agora é a vez do Zé."
		"pensando": return "O Zé está pensando se quer..."
		"resultado": return "Duas vazas suas, a mão é sua. Ele perdeu com truco aceito: vai beber."
	return ""


func _aula_cab(passo: String) -> String:
	var lista := _aula_passos()
	var i := lista.find(passo)
	if i < 0: return "aula"
	return "aula · passo %d de %d" % [i + 1, lista.size()]


var _aula_ultimo := ""
func _aula_coach() -> void:
	var t := _aula_texto(_aula_passo)
	if t == coach_lb.text: return
	if t == "":
		coach_lb.text = ""
		return
	var cab := _aula_cab(_aula_passo)
	if cab == "aula" and _aula_ultimo != "": cab = _aula_cab(_aula_ultimo)
	else: _aula_ultimo = _aula_passo
	coach_cab.text = cab.to_upper()
	coach_lb.text = t
	coach.reset_size()
	coach.modulate.a = 0
	coach.position.y = 10
	var tw := coach.create_tween().set_parallel()
	tw.tween_property(coach, "modulate:a", 1.0, .2)
	tw.tween_property(coach, "position:y", 16.0, .2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## o Zé da aula joga no roteiro: quer tudo e solta as cartas na ordem
func _aula_rival() -> void:
	if p.quem().has("team"):
		_cmd(["acao", 1, "quero", null])
		return
	for alvo in AULA_RIVAL:
		for i in p.h.hands[1].size():
			var c: Dictionary = p.h.hands[1][i]
			if c.n == alvo[0] and c.s == alvo[1]:
				_cmd(["acao", 1, "jogar", i])
				return
	_cmd(["acao", 1, "jogar", 0])


func _caixa_aula(largura: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(.07, .04, .025, .95)
	sb.border_color = Color("8a6a2a")
	sb.set_border_width_all(1)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.custom_minimum_size = Vector2(largura, 0)
	var vc := VBoxContainer.new()
	vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vc.add_theme_constant_override("separation", 1)
	pc.add_child(vc)
	vc.add_child(label("", F_ROT, 8, COR_OURO))
	var l := label("", F_TXT, 16, COR_OSSO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(largura - 12, 0)
	l.add_theme_constant_override("line_spacing", -4)
	vc.add_child(l)
	return pc


func _dica_aula(passo: String) -> PanelContainer:
	var pc := _caixa_aula(192)
	(pc.get_child(0).get_child(0) as Label).text = _aula_cab(passo).to_upper()
	(pc.get_child(0).get_child(1) as Label).text = _aula_texto(passo)
	return pc


## botão que a aula quer que você aperte: pisca dourado (e o teste da aula sabe qual é)
func _alvo_aula(b: Control) -> void:
	b.set_meta("aula", true)
	if _aula: _pulsar(b)


func _pulsar(c: CanvasItem) -> void:
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "self_modulate", Color(1.45, 1.25, .8), .45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "self_modulate", Color.WHITE, .45).set_trans(Tween.TRANS_SINE)


## --aula: joga a aula sozinho apertando só o que está aceso (teste de ponta a ponta)
func _iniciar_aula_teste() -> void:
	var t := Timer.new()
	t.wait_time = .5
	t.autostart = true
	add_child(t)
	t.timeout.connect(func():
		_aula_teste += 1
		if _aula_teste > 120 and _aula_teste < 1000:
			printerr("AULA TRAVOU: passo=%s fase=%s mostrado=%s" % [_aula_passo, p.fase if p else "-", _mostrado])
			get_tree().quit(1)
			return
		if _mostrado == "aula_fim":
			_aula_teste = maxi(_aula_teste, 1000) + 1
			if _aula_teste < 1004: return
			print("AULA OK modo=%s moedas=%d copos_bebidos=%d" % [modo, p.chips.A, p.copos_bebidos()])
			get_tree().quit()
			return
		var alvo: BaseButton = null
		if overlay.visible:
			for c in painel_ov.find_children("*", "BaseButton", true, false):
				if c.is_visible_in_tree() and not c.disabled and c.has_meta("aula"): alvo = c
		else:
			for c in mao_ui.get_children(): if c is BaseButton and not c.disabled: alvo = c
			for c in caixa_acoes.get_children(): if c is BaseButton and not c.disabled: alvo = c
		if alvo:
			printerr("AULA: aperta %s (passo %s)" % [alvo.text if alvo is Button and alvo.text != "" else alvo.name, _aula_passo])
			alvo.pressed.emit())
	if _teste_tela == "": get_tree().create_timer(.3).timeout.connect(tela_aula)


func perfil() -> Dictionary:
	return Rivais.LISTA[rival_i]


# ---------------------------------------------------------------- online
var _online_formato := 2           # pessoas por time: 1 (1x1), 2 (2x2) ou 3 (3x3)
var _online_arranjo := "juntos"    # juntos: gente no mesmo time; separados: gente em times contra (vaga vira bot)
var _online_classico := false
var _codigo := ""
var _online_teste := ""            # --online=host | --online=entrar:CODIGO (teste automático)
var _teste_conv := 1               # --convidados=N: no teste o host começa quando N entraram
var _sala_gente: Array = []        # host: ids dos convidados, na ordem em que entraram
var _online_lugar := {}            # host: id do convidado -> lugar na mesa
var _em_jogo := false              # host: a mesa já começou (quem chega depois não entra)
const APELIDOS := ["Anfitrião", "Forasteiro", "Andarilho", "Peregrino", "Caixeiro", "Tropeiro"]


func _online_lug() -> int:
	return _online_formato * 2


func tela_online() -> void:
	som("clique")
	if rede:
		rede.fechar()
		rede = null
	_tipo = "online"
	_aula = false
	_em_jogo = false
	_sala_gente = []
	_online_lugar = {}
	p = null
	lug = 2
	meu = 0
	_clima(false)
	_render_vazio()
	var v := vbox()
	v.add_child(titulo("Jogar online", 24))
	v.add_child(texto("De 2 a 6 pessoas, cada uma no seu aparelho. Quem cria a sala passa o código de 4 números.", COR_DIM))
	if not Rede.web(): v.add_child(_linha_stats("fora do navegador: só na mesma rede"))
	var hf := HBoxContainer.new()
	hf.alignment = BoxContainer.ALIGNMENT_CENTER
	hf.add_theme_constant_override("separation", 2)
	for k in [1, 2, 3]:
		var kk: int = k
		var b := botao("%dx%d" % [k, k], "hot" if _online_formato == k else "normal", func():
			_online_formato = kk
			tela_online())
		b.add_theme_stylebox_override("normal", _sb_compacto("hot" if _online_formato == k else "normal"))
		hf.add_child(b)
	v.add_child(hf)
	if _online_formato > 1:
		var ha := HBoxContainer.new()
		ha.alignment = BoxContainer.ALIGNMENT_CENTER
		ha.add_theme_constant_override("separation", 2)
		for par in [["juntos", "Gente no mesmo time"], ["separados", "Times contra"]]:
			var k: String = par[0]
			var b := botao(par[1], "hot" if _online_arranjo == k else "normal", func():
				_online_arranjo = k
				tela_online())
			b.add_theme_stylebox_override("normal", _sb_compacto("hot" if _online_arranjo == k else "normal"))
			ha.add_child(b)
		v.add_child(ha)
	var expl := "você contra outra pessoa, sem bots"
	if _online_formato > 1:
		expl = ("quem entrar joga do seu lado" if _online_arranjo == "juntos" else "quem entrar vai alternando de time") + "; vaga vira bot"
	v.add_child(_linha_stats(expl))
	v.add_child(centro(botao("Por pontos (clássico): " + ("sim" if _online_classico else "não"), "normal", func():
		_online_classico = not _online_classico
		tela_online())))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(botao("Entrar numa sala", "normal", tela_entrar))
	hb.add_child(botao("Criar sala", "hot", _criar_sala))
	v.add_child(hb)
	v.add_child(centro(botao("Voltar", "normal", tela_inicio)))
	abrir(v, "online", 208)


func _nova_rede(host: bool, cod: String) -> void:
	if rede: rede.fechar()
	rede = Rede.new(host, cod)
	add_child(rede)
	rede.evento.connect(_on_rede_evento)
	rede.mensagem.connect(_on_rede_msg)
	_codigo = cod


var _sala_aberta := false
func _criar_sala() -> void:
	_tipo = "online"
	_sala_aberta = false
	_em_jogo = false
	_sala_gente = []
	_online_lugar = {}
	_nova_rede(true, "%04d" % randi_range(0, 9999) if _online_teste == "" else "4242")
	tela_sala()
	var rid := rede.get_instance_id()
	get_tree().create_timer(15.0).timeout.connect(func():
		if rede and rede.get_instance_id() == rid and not _sala_aberta and _mostrado == "sala":
			toast("Não consegui abrir a sala", "o servidor do online não respondeu", COR_SANGUE)
			tela_online())


func tela_sala(info := "") -> void:
	var tot := _online_lug()
	var dentro := _sala_gente.size() + 1
	var v := vbox()
	v.add_child(titulo("Sua sala · %dx%d" % [_online_formato, _online_formato], 24))
	var cod := titulo(_codigo, 48, COR_OURO)
	v.add_child(cod)
	v.add_child(texto("Passe esse código pra quem vai jogar. Cada um toca em Entrar numa sala e digita.", COR_OSSO))
	if info == "": info = ("sala aberta, " if _sala_aberta else "") + "esperando gente..."
	v.add_child(_linha_stats("na sala: %d de %d · %s" % [dentro, tot, info]))
	if _online_formato > 1 and not _sala_gente.is_empty():
		var falta := tot - dentro
		v.add_child(centro(botao("Começar agora" + (" (%d %s)" % [falta, "bot" if falta == 1 else "bots"] if falta > 0 else ""), "hot", _online_mesa)))
	v.add_child(centro(botao("Cancelar", "normal", tela_online)))
	abrir(v, "sala", 200)


## convidado: esperando o anfitrião começar
func tela_espera(n: int, tot: int, fmt: int) -> void:
	var v := vbox()
	v.add_child(titulo("Sala " + _codigo, 24))
	v.add_child(texto("Mesa %dx%d. Quando o anfitrião começar, vaga vira bot." % [fmt, fmt], COR_OSSO))
	v.add_child(_linha_stats("na sala: %d de %d · esperando o anfitrião" % [n, tot]))
	v.add_child(centro(botao("Sair", "normal", _sair_online)))
	abrir(v, "espera", 200)


func tela_entrar() -> void:
	som("clique")
	var v := vbox()
	v.add_child(titulo("Código da sala", 24))
	var vis := titulo((_codigo_dig + "____").substr(0, 4), 48, COR_OURO)
	v.add_child(vis)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "<", "0", "ok"]:
		var kk: String = k
		var b := botao({"<": "Apagar", "ok": "Entrar"}.get(k, k), "hot" if k == "ok" else "normal", func():
			if kk == "<": _codigo_dig = _codigo_dig.substr(0, maxi(0, _codigo_dig.length() - 1))
			elif kk == "ok":
				if _codigo_dig.length() == 4: _entrar_sala(_codigo_dig)
				return
			elif _codigo_dig.length() < 4: _codigo_dig += kk
			tela_entrar())
		b.custom_minimum_size = Vector2(52, 22)
		if k == "ok": b.disabled = _codigo_dig.length() != 4
		g.add_child(b)
	v.add_child(centro(g))
	v.add_child(centro(botao("Voltar", "normal", tela_online)))
	abrir(v, "entrar", 200)
var _codigo_dig := ""


func _entrar_sala(cod: String) -> void:
	_tipo = "online"
	_nova_rede(false, cod)
	var v := vbox()
	v.add_child(titulo("Sala " + cod, 24))
	v.add_child(_linha_stats("conectando..."))
	v.add_child(centro(botao("Cancelar", "normal", tela_online)))
	abrir(v, "conectando", 200)
	var rid := rede.get_instance_id()
	get_tree().create_timer(20.0).timeout.connect(func():
		if rede and rede.get_instance_id() == rid and _mostrado == "conectando":
			toast("Não achei a sala", "confira o código", COR_SANGUE)
			tela_online())


func _on_rede_evento(t: String, info: String) -> void:
	match t:
		"aberto":
			_sala_aberta = true
			if _mostrado == "sala": tela_sala()
		"conectou":
			if not rede.host: rede.enviar({"t": "oi"})
		"saiu":
			if _tipo != "online" or rede == null: return
			if rede.host and not _em_jogo:
				# saiu alguém da sala antes de começar: só tira da lista
				_sala_gente.erase(info)
				_avisar_sala()
				if _mostrado == "sala": tela_sala()
				return
			if rede.host and not _online_lugar.has(info): return
			toast("Alguém saiu" if rede.host and _online_lugar.size() > 1 else "O outro jogador saiu", "a mesa fechou", COR_SANGUE)
			if rede.host: rede.enviar({"t": "fechou"})
			if _online_teste != "": print("ONLINE SAIU ", "host" if rede.host else "convidado"); get_tree().quit(2)
			_em_jogo = false
			get_tree().create_timer(2.0).timeout.connect(func(): if _tipo == "online": tela_inicio())
		"erro":
			if rede and rede.host and info == "unavailable-id":
				_criar_sala()   # código já usado: sorteia outro
				return
			match info:
				"sem-webrtc": toast("Online bloqueado aqui", "abra o jogo direto no navegador", COR_SANGUE)
				"peer-unavailable": toast("Não achei a sala", "confira o código", COR_SANGUE)
				"network", "server-error", "socket-error", "socket-closed": toast("Sem conexão", "o servidor do online não respondeu", COR_SANGUE)
				_: toast("Online falhou", info, COR_SANGUE)
			if _online_teste != "": printerr("ONLINE ERRO ", info); get_tree().quit(3)
			tela_online()


## host: alguém chegou e disse oi
func _sala_entrou(id: String) -> void:
	if _em_jogo or _sala_gente.size() + 1 >= _online_lug() or id in _sala_gente:
		rede.enviar_para(id, {"t": "cheia"})
		rede.expulsar(id)
		return
	_sala_gente.append(id)
	_avisar_sala()
	if _mostrado == "sala": tela_sala()
	som("moeda", -8)
	# sala cheia (ou o teste já tem gente bastante): começa sozinho
	if _sala_gente.size() + 1 >= _online_lug() or (_online_teste != "" and _sala_gente.size() >= _teste_conv):
		_online_mesa()


func _avisar_sala() -> void:
	if rede and rede.host and not _em_jogo:
		rede.enviar({"t": "sala", "n": _sala_gente.size() + 1, "tot": _online_lug(), "fmt": _online_formato})


func _on_rede_msg(m: Dictionary, de: String) -> void:
	match m.get("t", ""):
		"oi":
			if rede and rede.host: _sala_entrou(de)
		"pede":
			# só o host recebe pedidos: valida aplicando, e se valeu repassa pra todos
			if rede and rede.host and p and _pedido_ok(m.get("c"), de) and _aplicar(m.c): rede.difundir(m.c)
		"cmd":
			if rede and not rede.host and typeof(m.get("c")) == TYPE_ARRAY: _aplicar(m.c)
		"sala":
			if rede and not rede.host and p == null and typeof(m.get("n")) == TYPE_INT and typeof(m.get("tot")) == TYPE_INT and typeof(m.get("fmt")) == TYPE_INT:
				tela_espera(m.n, m.tot, m.fmt)
		"cheia":
			if rede and not rede.host:
				toast("Sala cheia", "ou a partida já começou", COR_SANGUE)
				if _online_teste != "": printerr("ONLINE CHEIA"); get_tree().quit(4)
				tela_online()
		"mesa":
			if rede and not rede.host and _mesa_ok(m.get("cfg")):
				if m.get("modo", "") in Cartas.MODOS: _set_modo(m.modo)
				cfg_mesa = m.cfg
				_tipo = "online"
				_mostrado = ""
				p = null
				comecar_duelo()
		"tchau", "fechou":
			if rede and (not rede.host or _online_lugar.has(de)): _on_rede_evento("saiu", de)


func _mesa_ok(c) -> bool:
	if typeof(c) != TYPE_DICTIONARY: return false
	if not c.get("lug") in [2, 4, 6] or typeof(c.get("quem")) != TYPE_ARRAY or c.quem.size() != c.lug: return false
	if typeof(c.get("meu")) != TYPE_INT or c.meu < 0 or c.meu >= c.lug: return false
	if typeof(c.get("moedas")) != TYPE_DICTIONARY: return false
	for q in c.quem:
		if typeof(q) != TYPE_DICTIONARY or not q.get("tipo") in ["eu", "bot", "gente"] or typeof(q.get("char")) != TYPE_INT or q.char >= Rivais.LISTA.size(): return false
		if typeof(q.get("nome")) != TYPE_STRING: return false
	return true


## host: cada convidado só pode mandar jogadas do próprio lugar (nada de jogar pelos bots, pelo host ou pelos outros)
func _pedido_ok(c, de: String) -> bool:
	if typeof(c) != TYPE_ARRAY or c.size() < 2: return false
	if not c[0] in ["acao", "pronto", "comprar", "coringa", "beber", "conta", "onze", "sinal"]: return false
	if typeof(c[1]) != TYPE_INT or c[1] < 0 or c[1] >= quem_e.size(): return false
	return _online_lugar.get(de, -1) == c[1] and quem_e[c[1]].tipo == "gente"


## lugares de quem é gente (o host primeiro, depois os convidados na ordem em que entraram)
static func lugares_gente(lugares: int, pessoas: int, juntos: bool) -> Array:
	var ordem: Array = []
	if juntos:
		for x in range(0, lugares, 2): ordem.append(x)    # time A primeiro
		for x in range(1, lugares, 2): ordem.append(x)
	else:
		for x in lugares: ordem.append(x)                 # alterna os times
	return ordem.slice(0, pessoas)


## host: sorteia os bots e a semente, manda a mesa pra cada convidado (cada um vê o próprio lugar) e começa
func _online_mesa() -> void:
	if rede == null or not rede.host: return
	_sala_gente = _sala_gente.filter(func(x): return x in rede.outros())
	if _sala_gente.is_empty(): return
	var n := _online_lug()
	var gente := lugares_gente(n, _sala_gente.size() + 1, _online_arranjo == "juntos" or _online_formato == 1)
	var chars := [0, 1, 2, 3]
	chars.shuffle()
	var q: Array = []
	var bot_k := 0
	for x in n:
		var gi := gente.find(x)
		if gi >= 0: q.append({"tipo": "gente", "char": -1, "nome": APELIDOS[gi]})
		else:
			var c: int = chars[bot_k % chars.size()]
			bot_k += 1
			q.append({"tipo": "bot", "char": c, "nome": Rivais.LISTA[c].nome})
	var sem := randi_range(1, 999999)
	var base := {"lug": n, "moedas": {"A": 200, "B": 200}, "classico": _online_classico, "copos": 3 if bandeja_curta else 6, "semente": sem}
	_online_lugar = {}
	for k in _sala_gente.size():
		var id: String = _sala_gente[k]
		var st: int = gente[k + 1]
		_online_lugar[id] = st
		var qc: Array = q.duplicate(true)
		qc[st] = {"tipo": "eu", "char": -1, "nome": "Você"}
		var cfg_c := base.duplicate(true)
		cfg_c["quem"] = qc
		cfg_c["meu"] = st
		rede.enviar_para(id, {"t": "mesa", "cfg": cfg_c, "modo": modo})
	var qh: Array = q.duplicate(true)
	qh[0] = {"tipo": "eu", "char": -1, "nome": "Você"}
	cfg_mesa = base.duplicate(true)
	cfg_mesa["quem"] = qh
	cfg_mesa["meu"] = 0
	_em_jogo = true
	_tipo = "online"
	_mostrado = ""
	p = null
	comecar_duelo()


func _online_revanche() -> void:
	if rede and rede.host and rede.conectado(): _online_mesa()


func _sair_online() -> void:
	if rede:
		rede.enviar({"t": "tchau"})
		var r := rede
		rede = null
		get_tree().create_timer(.3).timeout.connect(r.fechar)
	_em_jogo = false
	tela_inicio()


# ---------------------------------------------------------------- dupla 2x2
var _dupla_par := 0          # parceiro (índice em Rivais.LISTA)
var _dupla_contra := [1, 2]  # os dois do outro time
var _dupla_classico := false
func tela_dupla() -> void:
	som("clique")
	_tipo = "dupla"
	_aula = false
	p = null
	lug = 2
	meu = 0
	_clima(false)
	_render_vazio()
	if _dupla_par in _dupla_contra: _dupla_contra = _pares_sem(_dupla_par)[0]
	var v := vbox()
	v.add_child(titulo("Dupla 2x2", 24))
	v.add_child(texto("Você e um parceiro contra dois. Cada um pode fazer um sinal por mão; o outro time às vezes vê.", COR_DIM))
	v.add_child(_linha_stats("seu parceiro"))
	var hp := HBoxContainer.new()
	hp.alignment = BoxContainer.ALIGNMENT_CENTER
	hp.add_theme_constant_override("separation", 4)
	for i in Rivais.LISTA.size():
		var ii := i
		var b := _botao_rosto([i], i == _dupla_par, func():
			_dupla_par = ii
			_dupla_contra = _pares_sem(ii)[0]
			tela_dupla())
		hp.add_child(b)
	v.add_child(hp)
	v.add_child(_linha_stats("contra"))
	var hc := HBoxContainer.new()
	hc.alignment = BoxContainer.ALIGNMENT_CENTER
	hc.add_theme_constant_override("separation", 6)
	for par in _pares_sem(_dupla_par):
		var pp: Array = par
		hc.add_child(_botao_rosto(pp, pp == _dupla_contra, func():
			_dupla_contra = pp
			tela_dupla()))
	v.add_child(hc)
	var bcl := botao("Por pontos (clássico): " + ("sim" if _dupla_classico else "não"), "normal", func():
		_dupla_classico = not _dupla_classico
		tela_dupla())
	v.add_child(centro(bcl))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(botao("Voltar", "normal", tela_inicio))
	hb.add_child(botao("Sentar", "hot", _comecar_dupla))
	v.add_child(hb)
	abrir(v, "dupla", 208)


func _pares_sem(x: int) -> Array:
	var resto: Array = []
	for i in Rivais.LISTA.size(): if i != x: resto.append(i)
	var l: Array = []
	for a in resto.size():
		for b in range(a + 1, resto.size()): l.append([resto[a], resto[b]])
	return l


## botão com um ou dois rostinhos; aceso quando escolhido
func _botao_rosto(ids: Array, aceso: bool, cb: Callable) -> Button:
	var b := botao("", "hot" if aceso else "normal", cb)
	b.custom_minimum_size = Vector2(4 + ids.size() * 30, 34)
	for k in ids.size():
		var r: Dictionary = Rivais.LISTA[ids[k]]
		var at := AtlasTexture.new()
		at.atlas = T("rivais/%s_%s.png" % [r.id, "confiante" if aceso else "calmo"])
		at.region = Rect2(21, 8, 30, 30)
		var tr := TextureRect.new()
		tr.texture = at
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.position = Vector2(2 + k * 30, 2)
		if not aceso: tr.modulate = Color(.7, .65, .62)
		b.add_child(tr)
	b.tooltip_text = " e ".join(ids.map(func(i): return Rivais.LISTA[i].nome))
	return b


func _comecar_dupla() -> void:
	var c: Array = _dupla_contra
	var q := [{"tipo": "eu", "char": -1, "nome": "Você"},
		{"tipo": "bot", "char": c[0], "nome": Rivais.LISTA[c[0]].nome},
		{"tipo": "bot", "char": _dupla_par, "nome": Rivais.LISTA[_dupla_par].nome},
		{"tipo": "bot", "char": c[1], "nome": Rivais.LISTA[c[1]].nome}]
	cfg_mesa = {"lug": 4, "quem": q, "meu": 0, "moedas": {"A": 200, "B": 200}, "classico": _dupla_classico, "copos": 3 if bandeja_curta else 6}
	_tipo = "dupla"
	rival_i = c[0]
	_mostrado = ""
	comecar_duelo()


## o sinal: um gesto por mão pro parceiro. Dá pra blefar (o parceiro acredita).
func tela_sinal() -> void:
	if p == null or p.fase != "jogo": return
	var v := vbox()
	v.add_child(titulo("Sinal pro parceiro", 24))
	v.add_child(texto("Um por mão. O outro time vê 1 vez em 5. Dá pra blefar.", COR_DIM))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 2)
	for k in Partida.GESTOS:
		var kk: String = k
		var b := botao(GESTO_CURTO[k], "normal", func():
			fechar()
			_cmd(["sinal", meu, kk]))
		b.add_theme_stylebox_override("normal", _sb_compacto("normal"))
		b.custom_minimum_size = Vector2(82, 18)
		g.add_child(b)
		var l := label(_gesto_sig(k), F_TXT, 16, COR_OSSO)
		l.custom_minimum_size = Vector2(108, 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.add_child(l)
	v.add_child(centro(g))
	v.add_child(centro(botao("Deixa quieto", "normal", fechar)))
	abrir(v, "sinal", 208)
const GESTO_CURTO := {"pisca": "Piscar", "sobrancelha": "Sobrancelha", "lingua": "Língua", "boca": "Boca torta", "labio": "Morder lábio", "nada": "Fechar olhos"}


## o que cada gesto quer dizer no modo atual
func _gesto_sig(k: String) -> String:
	var f: int = Partida.GESTO_FORCA[k]
	if f == 0: return "nada que preste"
	if f == 10: return "tenho um três"
	match modo:
		"paulista": return {14: "zap (paus)", 13: "manilha de copas", 12: "manilha de espadas", 11: "manilha de ouros"}[f]
		"mineiro": return {14: "zap (4 de paus)", 13: "7 de copas", 12: "espadilha", 11: "pica-fumo"}[f]
	return {14: "ás de espadas", 13: "ás de paus", 12: "7 de espadas", 11: "7 de ouros"}[f]


func _on_sinal(s: int, gesto: String, pegos: Array) -> void:
	var meu_time: bool = Partida.tm(s) == t_eu()
	if s == meu:
		balao(s, Partida.GESTO_TXT[gesto])
		if not pegos.is_empty(): toast(curto_s(pegos[0]) + " viu seu sinal", "agora eles sabem", COR_SANGUE)
		return
	if meu_time:
		balao(s, Partida.GESTO_TXT[gesto])
		_sinais_vistos[s] = gesto
		toast("Sinal de " + curto_s(s), _gesto_sig(gesto), Color("9ab4d4"), 3.0)
	elif meu in pegos:
		balao(s, Partida.GESTO_TXT[gesto])
		_sinais_vistos[s] = gesto
		toast("Você viu o sinal de " + curto_s(s), _gesto_sig(gesto), Color("6aff3a"), 3.0)
	if p: _render_status()


## mão de onze/dez: seu time vê as cartas do parceiro e decide
func tela_onze() -> void:
	var esp := p.especial()
	var v := vbox()
	v.add_child(titulo("Mão de %s" % ("dez" if esp.lim == 10 else "onze"), 24, COR_OURO))
	v.add_child(texto(("Vocês estão" if lug >= 4 else "Você está") + " a um passo. Jogar vale %d pontos (sem truco); correr dá %d pro outro time." % [esp.vale, esp.corre], COR_OSSO))
	for x in lug:
		if x != meu and Partida.tm(x) == t_eu():
			v.add_child(_linha_stats("cartas de " + curto_s(x)))
			var hc := HBoxContainer.new()
			hc.alignment = BoxContainer.ALIGNMENT_CENTER
			for c in p.h.hands[x]:
				var tr := TextureRect.new()
				tr.texture = tex_carta(c)
				hc.add_child(tr)
			v.add_child(hc)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(botao("Correr", "normal", func():
		fechar()
		_cmd(["onze", meu, false])))
	hb.add_child(botao("Jogar", "hot", func():
		fechar()
		_cmd(["onze", meu, true])))
	v.add_child(hb)
	abrir(v, "onze", 204)
	if _auto: get_tree().create_timer(.3 if _rapido else 1.5).timeout.connect(func():
		if p and p.fase == "onze": _cmd(["onze", meu, Bot.onze(p, meu)]))


## ---- lugares
func rel(s: int) -> int:
	return (s - meu + lug) % lug


func lugar(r: int) -> int:
	return (meu + r) % lug


func t_eu() -> String:
	return Partida.tm(meu)


func t_eles() -> String:
	return Partida.ot(Partida.tm(meu))


func eh_bot(s: int) -> bool:
	return s < quem_e.size() and quem_e[s].tipo == "bot"


func eh_gente(s: int) -> bool:
	return s < quem_e.size() and quem_e[s].tipo != "bot"


## perfil do rival sentado no lugar s ({} se é gente)
func perfil_s(s: int) -> Dictionary:
	if s >= quem_e.size() or quem_e[s].char < 0: return {}
	return Rivais.LISTA[quem_e[s].char]


func nome_s(s: int) -> String:
	if s == meu: return "Você"
	if s < quem_e.size(): return quem_e[s].nome
	return "?"


func curto_s(s: int) -> String:
	var r := perfil_s(s)
	return r.curto if not r.is_empty() else nome_s(s)


## frase do rival no lugar s (ou "" se é gente / não tem)
func frase_s(s: int, k: String) -> String:
	var r := perfil_s(s)
	if r.is_empty() or not r.fala.has(k): return ""
	return r.fala[k].pick_random()


## o time que tem só bots responde pelo bot que vem logo depois de quem cantou
func _respondente(t: String) -> int:
	for k in lug:
		var x := (meu + k) % lug
		if Partida.tm(x) == t and eh_gente(x): return -1
	var by := -1
	if p.h.env.pend: by = p.h.env.by
	elif p.h.truco.pend != null: by = p.h.truco.pend.by
	for k in range(1, lug + 1):
		var x := (by + k) % lug
		if Partida.tm(x) == t and eh_bot(x): return x
	return -1


## time com alguém de verdade: o bot desse time só joga carta (quem pede e responde é a pessoa)
func _time_tem_gente(t: String) -> bool:
	for k in lug:
		if Partida.tm(k) == t and eh_gente(k): return true
	return false


## o rival "da casa" do lado de lá (pras frases de mão, tique, clima)
func rival_frente() -> int:
	for r in ([1, 5, 3, 2, 4] if lug == 6 else [1, 3, 2]):
		if r < lug and eh_bot(lugar(r)) and Partida.tm(lugar(r)) != t_eu(): return lugar(r)
	return lugar(1)


# ---------------------------------------------------------------- fluxo
func _on_mudou() -> void:
	if p == null: return
	if _aula: _aula_calc()
	_render()
	_render_hist()
	if _aula: _aula_coach()
	var g := _gen + 1
	_gen = g
	var manda := rede == null or rede.host    # só quem manda na mesa move os bots e o relógio
	# correr na mão de onze leva direto ao resultado: a tela da decisão não pode ficar aberta
	if _mostrado == "onze" and p.fase != "onze": fechar()
	match p.fase:
		"onze":
			if _mostrado == "copos": fechar()
			var t: String = p.h.onze
			if t == t_eu():
				if _mostrado != "onze": tela_onze()
			elif _mostrado == "onze": fechar()
			if manda:
				var quem := -1
				for k in lug:
					var x := (meu + k) % lug
					if Partida.tm(x) == t and eh_gente(x): quem = -2
				if quem == -1:
					for x in lug:
						if Partida.tm(x) == t and eh_bot(x):
							quem = x
							break
				if quem >= 0:
					get_tree().create_timer(1.4 if not _rapido else .15).timeout.connect(func():
						if _gen == g and p and p.fase == "onze": _cmd(["onze", quem, Bot.onze(p, quem)]))
		"loja":
			if _mostrado == "copos": fechar()
			for x in lug:
				if x != meu and eh_bot(x) and x in p.h.loja.compras and _compra_rival != p.mao_no * 10 + x and Partida.tm(x) != t_eu():
					# truque às claras já gritou; o resto é segredo, mas as moedas sumindo dão bandeira
					_compra_rival = p.mao_no * 10 + x
					toast(curto_s(x) + " comprou algo", "em segredo", COR_DIM)
			if not p.h.loja.pronto[meu]:
				if _mostrado != "loja" and _mostrado != "coringa":
					# mão nova: deixa ver o maço e a distribuição antes de abrir a loja
					var atraso := 0.0
					if _loja_mao != p.mao_no:
						_loja_mao = p.mao_no
						atraso = 0.0 if _rapido else 1.3
					if atraso > 0: get_tree().create_timer(atraso).timeout.connect(_abrir_loja)
					else: _abrir_loja()
			if manda:
				var k := 0
				for x in lug:
					if not eh_bot(x) or p.h.loja.pronto[x] or _loja_bots.get(x, -1) == p.mao_no: continue
					_loja_bots[x] = p.mao_no
					k += 1
					var xx := x
					get_tree().create_timer((.5 + k * .35) if not _rapido else .05).timeout.connect(func():
						if p and p.fase == "loja":
							if _aula: _cmd(["pronto", xx])
							else: _bot_loja(xx))
		"jogo":
			if _mostrado in ["loja", "coringa", "loja_esp", "onze"]: fechar()
			if _aula:
				if p.pode(1):
					if not _rapido: _pensar(1)
					get_tree().create_timer(1.1).timeout.connect(func():
						if _gen == g and p and p.pode(1): _aula_rival())
				return
			if _teste_morte >= 0:
				var x := _teste_morte
				_teste_morte = -1
				for f in p.copos:
					for i in f.size(): f[i].veneno = i == 2
				p.castigo = {"seat": x, "team": Partida.tm(x), "copo": -1, "veneno": false}
				p.fase = "copo"
				p.mudou.emit.call_deferred()
				get_tree().create_timer(1.5).timeout.connect(func(): p.beber(x, 2))
				return
			if not manda:
				# convidado no teste automático: joga a própria vez pedindo pro host
				if _auto and p.pode(meu) and (p.quem().has("seat") or true):
					get_tree().create_timer(.3).timeout.connect(func():
						if _gen == g and p and p.pode(meu):
							var a := Bot.agir(p, meu, Bot.PERFIL_PADRAO)
							if a.size() == 2: _cmd(["acao", meu, a[0], a[1]]))
				return
			if lug >= 4 and _sinal_bots != p.mao_no and not p.h.get("ferro", false):
				_sinal_bots = p.mao_no
				get_tree().create_timer(.9 if not _rapido else .05).timeout.connect(_sinais_dos_bots.bind(p.mao_no))
			var q := p.quem()
			var quem_age := -1
			if q.has("seat"):
				if eh_bot(q.seat): quem_age = q.seat
				elif _auto and q.seat == meu: quem_age = meu
			else:
				quem_age = _respondente(q.team)
				if quem_age < 0 and _auto and q.team == t_eu(): quem_age = meu
			if quem_age >= 0 and quem_age != meu and not _rapido: _pensar(rel(quem_age))
			if quem_age >= 0:
				get_tree().create_timer(randf_range(.8, 1.3) if not _rapido else .15).timeout.connect(func():
					if _gen == g and p and p.pode(quem_age):
						var a := Bot.agir(p, quem_age, perfil_s(quem_age) if eh_bot(quem_age) else Bot.PERFIL_PADRAO, eh_bot(quem_age) and _time_tem_gente(Partida.tm(quem_age)))
						if a.size() == 2: _cmd(["acao", quem_age, a[0], a[1]]))
		"resultado":
			_banner_resultado()
			_voar_moedas(p.h.res.w != t_eu(), int(p.h.res.a))
			if manda:
				get_tree().create_timer(2.2 if not _rapido else .3).timeout.connect(func():
					if _gen == g and p and p.fase == "resultado": _cmd(["continuar"]))
		"copo":
			tela_copos()
		"pagou":
			# pagou a conta e não bebe mais nada nesta mão
			if _mostrado == "copos": fechar()
			abafar_musica(false)
			_coracao.stop()
			som("moeda", -4)
			var pg: Dictionary = p.castigo
			toast(("Você pagou a conta" if pg.seat == meu else curto_s(pg.seat) + " pagou a conta"), "não bebe nesta mão", COR_OURO)
			if manda:
				get_tree().create_timer(1.8 if not _rapido else .3).timeout.connect(func():
					if _gen == g and p and p.fase == "pagou": _cmd(["continuar"]))
		"bebeu":
			_revelar_copo()
			get_tree().create_timer(2.2).timeout.connect(abafar_musica.bind(false))
			if _aula:
				get_tree().create_timer(3.4).timeout.connect(func():
					if _gen == g and p and p.fase == "bebeu": tela_aula_fim())
				return
			var espera := 2.4 if not p.castigo.veneno else 4.6
			if manda:
				get_tree().create_timer(espera if not _rapido else .3).timeout.connect(func():
					if _gen == g and p and p.fase == "bebeu": _cmd(["continuar"]))
		"fim":
			get_tree().create_timer(1.2 if not _rapido else .2).timeout.connect(func(): if _gen == g: fim_duelo())


var _loja_bots := {}
var _sinal_bots := -1
## na dupla, cada bot faz um sinal pro parceiro no começo da mão (às vezes não)
func _sinais_dos_bots(mao: int) -> void:
	if p == null or p.mao_no != mao or p.fase != "jogo": return
	for x in lug:
		if not eh_bot(x) or p.h.get("sinais", {}).has(x): continue
		if Bot.rng.randf() < .8: _cmd(["sinal", x, p.gesto_de(x)])


var _loja_mao := -1
func _abrir_loja() -> void:
	if p == null or p.fase != "loja" or p.h.loja.pronto[meu] or _mostrado in ["loja", "coringa", "loja_esp"]: return
	if _auto:
		if not _rapido: tela_loja()
		get_tree().create_timer(.3 if _rapido else 1.6).timeout.connect(func():
			if p and p.fase == "loja" and not p.h.loja.pronto[meu]: _bot_loja(meu))
	else:
		tela_loja()


var _compra_rival := -1
func _on_fala(s: int, txt: String, grande: bool) -> void:
	if s != meu and txt in ["Mordaça!", "Cabresto!", "Troca forçada!"] and p and p.fase == "loja": _compra_rival = p.mao_no * 10 + s
	var t := txt
	if eh_bot(s):
		var f := ""
		if txt == "Truco!": f = frase_s(s, "truco")
		elif txt == "Quero!": f = frase_s(s, "quero")
		if f != "": t = f
	balao(s, t, grande)
	if grande:
		_carimbo(txt, s)
	# quanto mais alto o grito, mais a mesa treme
	var forca: float = {"Truco!": 3.0, "Flor!": 3.0, "Falta envido!": 4.0, "Retruco!": 4.5, "Seis!": 4.5, "Vale quatro!": 6.0,
		"Nove!": 5.0, "Dez!": 5.0, "Doze!": 6.5}.get(txt, 0.0)
	if grande and forca > 0:
		tremer(forca)
		piscar_vermelho()
		if forca >= 4.5: get_tree().create_timer(.18).timeout.connect(func(): tremer(forca * .6))


func _carimbo(txt: String, s: int) -> void:
	var nosso := Partida.tm(s) == t_eu()
	var l := label(txt, F_TIT, 24, COR_OURO if nosso else COR_SANGUE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(W, 26)
	l.position = Vector2(0, 200 if nosso else 176)
	l.pivot_offset = Vector2(W / 2.0, 13)
	var nivel: float = {"Retruco!": 1.0, "Seis!": 1.0, "Nove!": 1.5, "Dez!": 1.5, "Vale quatro!": 2.0, "Doze!": 2.0}.get(txt, 0.0)
	l.scale = Vector2.ONE * (2.0 + nivel * .5)
	l.modulate.a = 0
	toast_box.add_child(l)
	get_tree().create_timer(.06).timeout.connect(func(): som("truco", -3, 1.0 - nivel * .1))
	var tw := l.create_tween()
	tw.set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, .1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(l, "modulate:a", 1.0, .08)
	tw.chain().tween_callback(func(): _poeira(Vector2(W / 2.0, l.position.y + 14)))
	tw.chain().tween_interval(.55)
	tw.chain().tween_property(l, "modulate:a", 0.0, .25)
	tw.chain().tween_callback(l.queue_free)


func _embaralhar() -> void:
	# o maço aparece no meio da mesa, as metades se cruzam duas vezes e ele some quando as cartas saem
	var base := Vector2(88, 150)
	var a := Sprite2D.new()
	var b := Sprite2D.new()
	for sp in [a, b]:
		sp.texture = T("cartas/verso.png")
		sp.centered = false
		sp.position = base
		sp.modulate.a = 0
		toast_box.add_child(sp)
	var tw := a.create_tween()
	tw.tween_property(a, "modulate:a", 1.0, .08)
	var tb := b.create_tween()
	tb.tween_property(b, "modulate:a", 1.0, .08)
	for k in 2:
		tb.tween_property(b, "position", base + Vector2(18, -3), .08)
		tb.tween_callback(func(): som("distribuir", -6, 1.3))
		tb.tween_property(b, "position", base, .08)
	tb.tween_interval(.9)
	tb.tween_property(b, "modulate:a", 0.0, .15)
	tb.tween_callback(b.queue_free)
	tw.tween_interval(1.2)
	tw.tween_property(a, "modulate:a", 0.0, .15)
	tw.tween_callback(a.queue_free)


func _poeira(pos: Vector2, tam := 1.0) -> void:
	var fx := CPUParticles2D.new()
	fx.position = pos
	fx.amount = int(16 * tam)
	fx.scale = Vector2.ONE
	fx.one_shot = true
	fx.explosiveness = 1.0
	fx.lifetime = .5
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fx.emission_rect_extents = Vector2(40 * tam, 2)
	fx.direction = Vector2(0, -1)
	fx.spread = 80
	fx.initial_velocity_min = 15
	fx.initial_velocity_max = 40
	fx.gravity = Vector2(0, 60)
	fx.color = Color(.85, .75, .6, .8)
	fx.scale_amount_min = 2.0
	fx.scale_amount_max = 2.0
	fx.emitting = true
	toast_box.add_child(fx)
	get_tree().create_timer(.8).timeout.connect(fx.queue_free)


func _voar_moedas(para_rival: bool, qtd: int) -> void:
	if p and p.classico: return
	var ate := (placa_rival.position + Vector2(11, 10)) if para_rival else Vector2(10, vis_h() - 40)
	_moedas_voando(Vector2(14, 266), ate, clampi(qtd / 5, 3, 9), lb_rival_moedas if para_rival else lb_eu_moedas)


func _pagar_ante() -> void:
	if p and p.classico: return
	_moedas_voando(placa_rival.position + Vector2(11, 10), Vector2(14, 266), 2, null, .2)
	_moedas_voando(Vector2(10, vis_h() - 40), Vector2(14, 266), 2, null, .3)


func _moedas_voando(de: Vector2, ate: Vector2, n: int, placa: Control, atraso := 0.0) -> void:
	for i in n:
		var m := TextureRect.new()
		m.texture = T("ui/moeda.png")
		m.position = de + Vector2(randi_range(-3, 3), randi_range(-3, 3))
		toast_box.add_child(m)
		var tw := m.create_tween()
		var d := atraso + i * .05
		m.modulate.a = 0
		tw.set_parallel()
		tw.tween_property(m, "modulate:a", 1.0, .01).set_delay(d)
		tw.tween_property(m, "position:x", ate.x + randi_range(-2, 2), .4).set_delay(d).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "position:y", ate.y, .4).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		var tinir := i < 5
		tw.chain().tween_callback(func():
			if tinir: som("moeda", -9, 1.0 + randf() * .15)
			m.queue_free()
			if placa and is_instance_valid(placa):
				placa.pivot_offset = placa.size / 2
				var tp := placa.create_tween()
				tp.tween_property(placa, "scale", Vector2(1.25, 1.25), .04)
				tp.tween_property(placa, "scale", Vector2.ONE, .08))


var _facanhas_duelo := 0
func _on_facanha(txt: String, quem: String) -> void:
	if quem == nome_s(meu) or quem == "Você": _facanhas_duelo += 1
	toast(txt, quem)
	som("vitoria", -10, 1.5)


# ---------------------------------------------------------------- render
## paulista: a vira fica de pé na parede da direita, virando quando a mão começa
func _render_vira() -> void:
	var vr = p.h.get("vira") if p else null
	if vr == null:
		if vira_spr: vira_spr.visible = false
		return
	if vira_spr == null:
		vira_spr = Sprite2D.new()
		vira_spr.centered = true
		mundo.add_child(vira_spr)
		var lv := label("VIRA", F_ROT, 8, COR_OSSO)
		lv.add_theme_constant_override("outline_size", 3)
		lv.add_theme_color_override("font_outline_color", Color("0b0605"))
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.position = Vector2(-20, 28)
		lv.size = Vector2(40, 14)
		vira_spr.add_child(lv)
	# na dupla a parede da direita tem gente: a vira desce pro canto da mão
	vira_spr.position = Vector2(196, vis_h() - 40) if lug >= 4 else Vector2(192, 74)
	if vira_spr.visible and vira_spr.get_meta("id", -1) == vr.id: return
	vira_spr.set_meta("id", vr.id)
	vira_spr.visible = true
	vira_spr.texture = T("cartas/verso.png")
	vira_spr.scale = Vector2.ONE
	var tw := vira_spr.create_tween()
	tw.tween_interval(.9)
	tw.tween_property(vira_spr, "scale:x", 0.0, .1)
	tw.tween_callback(func():
		vira_spr.texture = tex_carta(vr)
		som("carta", -6, 1.2))
	tw.tween_property(vira_spr, "scale:x", 1.0, .1)


func _render_vazio() -> void:
	if vira_spr: vira_spr.visible = false
	for c in mesa_cartas.get_children(): c.queue_free()
	for r in RS:
		for c in backs_r[r].get_children(): c.queue_free()
		backs_r[r].set_meta("k", "")
	_mao_ids = {}
	for c in mao_ui.get_children(): c.queue_free()
	for c in caixa_acoes.get_children(): c.queue_free()
	for l in lb_vazas: l.text = ""
	lb_status.text = ""
	lb_aposta.text = ""
	lb_vale.text = ""
	lb_bandeja.text = ""
	lb_rival.text = Rivais.LISTA[rival_i].nome
	lb_rival_moedas.text = str(120 + 30 * rival_i)
	lb_eu_moedas.text = str(moedas_eu)
	lb_eu_mao.visible = false
	lb_rival_mao.visible = false
	_set_efeitos([])
	lb_info.text = _info_topo() if _tipo != "campanha" else "Rival %d/4" % (rival_i + 1)
	pilha_spr.texture = T("ui/pilha_0.png")
	var nc := 3 if bandeja_curta else 6
	if p and p.copos.size() > meu: nc = p.copos[meu].size()
	for i in 6:
		copos_spr[i].texture = T("cenario/copo_cheio.png")
		copos_spr[i].visible = i < nc and not (p and p.classico)
	_placas()


func humor(s := -1) -> String:
	if s < 0: s = lugar(1)
	if p == null or p.h.is_empty(): return "calmo"
	var h := p.h
	var t := Partida.tm(s)
	var o := Partida.ot(t)
	if p.fase == "fim" and p.over:
		if p.over.why == "veneno" and p.castigo and p.castigo.seat == s: return "x"
		return "preocupado" if p.over.loser == t else "confiante"
	if p.castigo and p.castigo.veneno and p.castigo.seat == s: return "x"
	if h.ended and h.res: return "confiante" if h.res.w == t else "preocupado"
	if (h.truco.pend != null and Partida.tm(h.truco.pend.by) == t) or (h.env.pend and Partida.tm(h.env.by) == t): return "confiante"
	if h.truco.pend != null and Partida.tm(h.truco.pend.by) == o: return "preocupado"
	for i in range(h.tricks.size() - 1, -1, -1):
		var w: String = h.tricks[i].w
		if w == o: return "preocupado"
		if w == t: return "confiante"
	return "calmo"


func _render() -> void:
	var h := p.h
	lb_info.text = "%s · mão %d" % [_info_topo(), p.mao_no]
	_placas()
	for r in RS:
		if r >= lug or not retr[r].visible: continue
		var s := lugar(r)
		var hm := humor(s)
		var id: String = perfil_s(s).get("id", "gente")
		if id + "_" + hm != chave_r[r]:
			var sp: Sprite2D = retr[r]
			var tw := sp.create_tween()
			tw.tween_property(sp, "scale", Vector2(1.03, .97) * esc_r, .06)
			tw.tween_property(sp, "scale", Vector2(esc_r, esc_r), .08)
			_rosto_r(r, id, hm)
	_hum = humor(lugar(1))
	_render_vira()
	# copos (com marcas do Copo marcado)
	var m: Dictionary = p.marcas.get(meu, {})
	var fm: Array = p.copos[meu]
	for i in 6:
		copos_spr[i].visible = i < fm.size() and not p.classico and not fm[i].get("derramado", false)
		if i >= fm.size(): continue
		var c: Dictionary = fm[i]
		copos_spr[i].texture = T("cenario/copo_%s.png" % ("vazio" if c.bebido and not c.veneno else ("veneno" if c.bebido else "cheio")))
		copos_spr[i].modulate = Color(.6, 1.4, .6) if (m.get(i, null) == true and not c.bebido) else (Color(1.2, 1.2, 1.2) if m.get(i, null) == false and not c.bebido else Color.WHITE)
	lb_bandeja.text = "SEU VENENO 1/%d" % p.copos_rest(meu) if not p.classico else "ATÉ %d" % p.meta
	var val: int = h.truco.pend.val if h.truco.pend != null else h.truco.val
	var vale: int = h.get("valor_fixo", p.valor(h.truco.val))
	if p.classico:
		lb_aposta.text = "VALE %d" % vale
		lb_vale.text = ("%s?" % p.tn(val).trim_suffix("!")) if h.truco.pend != null else ("MÃO DE FERRO" if h.get("ferro", false) else ("MÃO DE %s" % ("DEZ" if p.especial().get("lim", 0) == 10 else "ONZE") if h.has("valor_fixo") else ""))
	else:
		lb_aposta.text = "APOSTA %d" % (vale * h.ante)
		lb_vale.text = ("%s?" % p.tn(val).trim_suffix("!")) if h.truco.pend != null else ("%dX · PERDEU, BEBE" % p.valor(h.truco.val) if h.truco.val > 1 else "%dX" % p.valor(1))
	lb_vale.add_theme_color_override("font_color", COR_SANGUE if h.truco.val > 1 or h.truco.pend != null else COR_OURO)
	pilha_spr.texture = T("ui/pilha_%d.png" % mini(8, h.truco.val * 2))
	_render_backs()
	_render_mesa()
	_render_mao()
	_render_acoes()
	_render_status()


## placas de moedas (ou pontos) e quem é mão; na dupla, nomes embaixo dos retratos
func _placas() -> void:
	var tem := p != null and not p.h.is_empty()
	var cl := p != null and p.classico
	if lug == 2:
		placa_rival.position = Vector2(3, 62)
		lb_rival.text = (quem_e[lugar(1)].nome if p and quem_e.size() > 1 else Rivais.LISTA[rival_i].nome).to_upper()
		lb_eu_nome.text = "VOCÊ"
	else:
		placa_rival.position = Vector2(3, 15)
		lb_rival.text = "ELES"
		lb_eu_nome.text = "NÓS"
	lb_rival_mao.visible = tem and Partida.tm(p.h.mao) == t_eles() and (lug >= 4 or p.h.mao == lugar(1))
	lb_eu_mao.visible = tem and Partida.tm(p.h.mao) == t_eu() and (lug >= 4 or p.h.mao == meu)
	for l in [lb_rival_moedas, lb_eu_moedas]:
		l.get_parent().get_child(0).visible = not cl
	if p:
		var ve: int = p.pontos[t_eles()] if cl else p.chips[t_eles()]
		var vn: int = p.pontos[t_eu()] if cl else p.chips[t_eu()]
		_set_moedas(lb_rival_moedas, ve)
		_set_moedas(lb_eu_moedas, vn)
		if cl:
			lb_rival_moedas.text = "%d/%d" % [ve, p.meta]
			lb_eu_moedas.text = "%d/%d" % [vn, p.meta]
	for r in RS:
		var l: Label = nome_r[r]
		l.visible = lug >= 4 and r < lug and p != null
		if not l.visible: continue
		var st := lugar(r)
		l.text = curto_s(st).to_upper() + (" · MÃO" if tem and p.h.mao == st else "")
		# no trio não cabe a fileira de copos de cada um: a chance vai junto do nome
		if lug == 6 and not cl and p.copos.size() == p.n: l.text += " 1/%d" % p.copos_rest(st)
		l.add_theme_color_override("font_color", COR_OURO if Partida.tm(st) == t_eu() else COR_OSSO)
		if lug == 6:
			# trio: três alturas fixas (longe, meio, perto), acima de onde a faixa de dicas pode chegar
			l.size.x = maxf(40, l.get_minimum_size().x + 2)
			l.position = Vector2(base_r[r].x + 26 - l.size.x / 2, [0, 86, 74, 62, 74, 86][r])
		else:
			l.size.x = 80
			l.position = base_r[r] + Vector2(-4, 47 if r != 2 else 44)
		l.position.x = clampf(l.position.x, 0, W - l.size.x)   # nome inteiro na tela
		var baixo: bool = r in [1, 3] and lug == 4
		l.position.y = mini(int(l.position.y), int(lb_efeitos.position.y) - 13) if lb_efeitos.visible and baixo else l.position.y
	_fileiras()


## fileira de copos de cada um dos outros: embaixo da placa (duelo) ou do nome (dupla)
func _fileiras() -> void:
	for r in RS:
		var fr: Node2D = fileira_r[r]
		fr.visible = p != null and not p.classico and r < lug and lug <= 4 and p.copos.size() == p.n
		if not fr.visible: continue
		var st := lugar(r)
		var fl: Array = p.copos[st]
		for i in 6:
			var cs: Sprite2D = fr.get_child(i)
			cs.visible = i < fl.size() and not fl[i].get("derramado", false)   # copo derramado sai da mesa
			if not cs.visible: continue
			var c: Dictionary = fl[i]
			cs.texture = T("cenario/copo_mini_%s.png" % ("veneno" if c.bebido and c.veneno else ("vazio" if c.bebido else "cheio")))
		var rest := p.copos_rest(st)
		var ch: Label = fr.get_node("chance")
		ch.text = "1/%d" % rest
		ch.add_theme_color_override("font_color", COR_SANGUE if rest <= 2 else COR_OSSO)
		var larg := fl.size() * 7 + 1
		ch.position.x = larg + 2
		if lug == 2:
			fr.position = placa_rival.position + Vector2(2, placa_rival.size.y + 3)
		else:
			var l: Label = nome_r[r]
			var tot := larg + 2 + ch.size.x
			var y := l.position.y + 12
			# a faixa de dicas fica no alto do feltro: fileira e nome sobem pra não ficar por baixo dela
			var teto := lb_efeitos.position.y - 11 if lb_efeitos.visible else 9999.0
			if y > teto:
				y = teto
				l.position.y = y - 12
			fr.position = Vector2(clampf(l.position.x + l.size.x / 2 - tot / 2, 2, W - tot - 2), y)


func _set_moedas(l: Label, v: int, pre := "") -> void:
	var antigo: int = l.get_meta("v", v)
	l.text = pre + str(v)
	l.set_meta("v", v)
	if antigo != v:
		l.pivot_offset = l.size / 2
		var tw := create_tween()
		tw.tween_property(l, "scale", Vector2(1.3, 1.3), .08)
		tw.tween_property(l, "scale", Vector2.ONE, .15)
		_subir_numero(l.global_position + Vector2(l.size.x, 0), v - antigo)


func _subir_numero(pos: Vector2, d: int) -> void:
	var l := label(("+%d" % d) if d > 0 else str(d), F_ROT, 8, COR_OURO if d > 0 else COR_SANGUE)
	l.position = pos
	toast_box.add_child(l)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", pos.y - 14, .9)
	tw.tween_property(l, "modulate:a", 0.0, .9).set_delay(.4)
	tw.chain().tween_callback(l.queue_free)


func _render_backs() -> void:
	for r in range(1, lug):
		_render_backs_r(r)


func _render_backs_r(r: int) -> void:
	var st := lugar(r)
	var bk: Node2D = backs_r[r]
	var n: int = p.h.hands[st].size()
	var chave := "%d-%d-%s" % [p.mao_no, n, p.h.ended]
	if bk.get_meta("k", "") == chave: return
	bk.set_meta("k", chave)
	for c in bk.get_children(): c.queue_free()
	if p.h.ended or n == 0: return
	var s := Sprite2D.new()
	s.texture = T("cartas/leque_%d.png" % n)
	s.centered = false
	bk.add_child(s)
	if n == 3 and p.h.tricks.size() <= 1 and p.h.tricks[0].cards[st] == null:
		s.position.y = -30
		s.modulate.a = 0
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position:y", 0.0, .3).set_delay(.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 1.0, .15).set_delay(.75)


func _slot_pos(ti: int, s: int) -> Vector2:
	var y: int = SLOT_Y_EU if Partida.tm(s) == t_eu() else SLOT_Y_RIVAL
	var dx := 0
	if lug == 4: dx = [7, 7, -7, -7][rel(s)]   # na dupla as duas cartas do time se sobrepõem na vaza
	elif lug == 6: dx = [9, 9, 0, 0, -9, -9][rel(s)]   # no trio, três por time em leque
	return Vector2(SLOT_X[ti] + dx, y)


## de onde a carta de cada um sai voando
func _origem(s: int) -> Vector2:
	if s == meu: return Vector2(108, 380)
	if lug == 2: return Vector2(108, 100)
	if lug == 6: return base_r[rel(s)] + Vector2(26, 44)
	return [Vector2(108, 380), Vector2(182, 98), Vector2(108, 88), Vector2(34, 98)][rel(s)]


func _render_mesa() -> void:
	var h := p.h
	var cartas: Array = []
	for ti in h.tricks.size():
		for s in lug:
			var c = h.tricks[ti].cards[s]
			if c != null: cartas.append([ti, s, c])
	# mão nova (ou mesa limpa): começa do zero
	if cartas.size() < _mesa_n or _mesa_mao != p.mao_no:
		for c in mesa_cartas.get_children(): c.queue_free()
		_mesa_vistas = {}
		_mesa_mao = p.mao_no
	for k in cartas.size():
		var ti: int = cartas[k][0]
		var s: int = cartas[k][1]
		var c: Dictionary = cartas[k][2]
		# desenha só as que ainda não estão na mesa (quem joga primeiro muda a cada vaza)
		var chave := "%d-%d" % [ti, s]
		if _mesa_vistas.has(chave): continue
		_mesa_vistas[chave] = true
		var sp := Sprite2D.new()
		sp.texture = tex_carta(c)
		sp.centered = true
		var alvo := _slot_pos(ti, s) + Vector2(20, 30)
		alvo += Vector2([-1, 1, 0, -1, 1, 0][(ti * 2 + s) % 6], [0, 1, -1, 1, 0, -1][(ti * 2 + s) % 6] + (2 * int(rel(s) / 2) if lug >= 4 else 0))
		mesa_cartas.add_child(sp)
		if c.get("cor", false):
			var mk := Sprite2D.new()
			mk.texture = T("cartas/marca_coringa.png")
			sp.add_child(mk)
		var de := _origem(s)
		sp.position = de
		sp.scale = Vector2.ONE if s == meu else Vector2(.6, .6)
		var tw := create_tween().set_parallel()
		tw.tween_property(sp, "position", alvo, .28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector2.ONE, .28)
		tw.chain().tween_callback(func():
			som("carta")
			_poeira(alvo + Vector2(0, 30), .35))
		sp.set_meta("ti", ti)
		sp.set_meta("s", s)
	_mesa_n = cartas.size()
	var sobrou := false
	for x in lug: if x != meu and not h.hands[x].is_empty(): sobrou = true
	if h.ended and _revelou_mao != p.mao_no and sobrou:
		_revelou_mao = p.mao_no
		_revelar_rival()
	# vencedor de cada vaza: a perdedora escurece
	for sp in mesa_cartas.get_children():
		var ti: int = sp.get_meta("ti", 0)
		if ti >= h.tricks.size(): continue
		var w: String = h.tricks[ti].w
		var dono_t := Partida.tm(sp.get_meta("s", 0))
		if w == "":
			sp.modulate = Color.WHITE
			continue
		if sp.get_meta("decidida", false): continue
		# a vaza acabou de ser decidida: a vencedora dá um pulo, a perdedora apaga devagar
		sp.set_meta("decidida", true)
		var tv := sp.create_tween()
		tv.tween_interval(.32)
		if w == dono_t:
			tv.tween_property(sp, "scale", Vector2(1.14, 1.14), .07).set_trans(Tween.TRANS_QUAD)
			tv.tween_property(sp, "scale", Vector2.ONE, .16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif w != "t":
			tv.tween_property(sp, "modulate", Color(.55, .55, .55), .3)
	for i in 3:
		var t: Dictionary = h.tricks[i] if i < h.tricks.size() else {}
		var w: String = t.get("w", "")
		var nossa := "sua" if lug == 2 else "nossa"
		var deles := "dele" if lug == 2 else "deles"
		var novo: String = "parda" if w == "t" else (nossa if w == t_eu() else (deles if w == t_eles() else "%dª" % (i + 1)))
		if novo != lb_vazas[i].text and w != "":
			lb_vazas[i].pivot_offset = lb_vazas[i].size / 2
			var tp: Tween = lb_vazas[i].create_tween()
			tp.tween_property(lb_vazas[i], "scale", Vector2(1.6, 1.6), .08)
			tp.tween_property(lb_vazas[i], "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lb_vazas[i].text = novo
		lb_vazas[i].add_theme_color_override("font_color", COR_OURO if w in ["A", "B"] else COR_DIM)


var _revelou_mao := -1
var _toasts: Array = []
var _mesa_vistas := {}
var _mesa_mao := -1
func _revelar_rival() -> void:
	for x in lug:
		if x != meu: _revelar_de(x)


func _revelar_de(st: int) -> void:
	# no fim da mão, as cartas que cada um não jogou viram nas vagas dele
	var livres: Array = []
	for ti in 3:
		if ti >= p.h.tricks.size() or p.h.tricks[ti].cards[st] == null: livres.append(ti)
	var j := 0
	for c in p.h.hands[st]:
		if j >= livres.size(): break
		var sp := Sprite2D.new()
		sp.texture = tex_carta(c)
		sp.position = _slot_pos(livres[j], st) + Vector2(20, 30)
		sp.modulate = Color(.82, .78, .74, 0)
		sp.scale = Vector2(0, 1)
		sp.set_meta("ti", 99)
		if c.get("cor", false):
			var mk := Sprite2D.new()
			mk.texture = T("cartas/marca_coringa.png")
			sp.add_child(mk)
		mesa_cartas.add_child(sp)
		var tw := sp.create_tween().set_parallel()
		var d := .25 + j * .14
		tw.tween_property(sp, "scale:x", 1.0, .14).set_delay(d).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "modulate:a", 1.0, .05).set_delay(d)
		j += 1
	for c in backs_r[rel(st)].get_children(): c.queue_free()


func _render_mao() -> void:
	if p == null or p.h.is_empty(): return
	for c in mao_ui.get_children(): c.queue_free()
	var h := p.h
	var cartas: Array = h.hands[meu]
	var n := cartas.size()
	var vez := p.pode(meu) and p.quem().has("seat") and not _rapido
	var escuro: bool = h.get("ferro", false)   # mão de ferro: ninguém vê as próprias cartas
	var base_y := vis_h() - 63
	var atraso_dist := 0.0
	if _mao_no_visto != p.mao_no:
		_mao_no_visto = p.mao_no
		_mao_ids = {}
		_embaralhar()
		_pagar_ante()
		atraso_dist = .45
		if p.mao_no > 1 and (p.mao_no - 1) % 5 == 0:
			get_tree().create_timer(.6).timeout.connect(func(): if p: toast("A aposta sobe", "agora %d moedas por mão" % p.ante()))
	var n_novas := 0
	var acordar := vez and not _vez_antes
	_vez_antes = vez
	for i in n:
		var k := i - (n - 1) / 2.0
		var b := TextureButton.new()
		b.texture_normal = tex_carta(cartas[i]) if not escuro else T("cartas/verso.png")
		b.position = Vector2(110 + k * 44 - 20, base_y + absf(k) * 3)
		var ok := vez and (not _aula or _aula_carta_ok(cartas[i]))
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ok else Control.CURSOR_ARROW
		b.disabled = not ok
		b.modulate = Color.WHITE if ok else (Color(.5, .46, .44) if vez else Color(.78, .74, .72))
		if _aula and ok: _pulsar(b)
		if cartas[i].get("cor", false) and not escuro:
			var mk := TextureRect.new()
			mk.texture = T("cartas/marca_coringa.png")
			mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mk)
		var idx := i
		var cid = cartas[i].id
		if not _mao_ids.has(cid):
			_mao_ids[cid] = true
			var alvo := b.position
			b.position = Vector2(88, 150)
			b.scale = Vector2(.5, .5)
			b.modulate.a = 0
			var tw := b.create_tween().set_parallel()
			var d := atraso_dist + n_novas * .09
			tw.tween_property(b, "position", alvo, .26).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "scale", Vector2.ONE, .26).set_delay(d)
			tw.tween_property(b, "modulate:a", 1.0, .1).set_delay(d)
			get_tree().create_timer(d + .02).timeout.connect(func(): som("distribuir", -3))
			n_novas += 1
		if acordar and not n_novas:
			var yb := b.position.y
			var tj := b.create_tween()
			tj.tween_interval(i * .06)
			tj.tween_property(b, "position:y", yb - 4, .1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tj.tween_property(b, "position:y", yb, .14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# confirmação: tocar escolhe (a carta sobe com moldura); joga tocando na mesa ou arrastando até ela
		var y0 := base_y + absf(k) * 3
		b.set_meta("y0", y0)
		b.set_meta("cid", cid)
		b.set_meta("idx", idx)
		var sel: bool = ok and cid == _sel_id
		if sel and n_novas == 0: b.position.y = y0 - SOBE_SEL
		b.pressed.connect(func(): _tocar_carta(idx, b))
		b.gui_input.connect(func(ev: InputEvent): _arrastar_carta(ev, idx, b))
		b.mouse_entered.connect(func(): if not b.disabled and _sel_id != b.get_meta("cid") and not _arrasto: create_tween().tween_property(b, "position:y", y0 - 4, .08))
		b.mouse_exited.connect(func(): if _sel_id != b.get_meta("cid") and not _arrasto and is_instance_valid(b): create_tween().tween_property(b, "position:y", y0, .08))
		if sel: _moldura(b)
		mao_ui.add_child(b)
	if _sel_id != null and vez:
		var ainda := false
		for c in cartas: if c.id == _sel_id: ainda = true
		if ainda: _alvo_mesa()
		else: _sel_id = null
	elif not vez: _sel_id = null
	# cartas espiadas aparecem pequenas na placa do rival
	for v in h.vistos[meu]:
		var ainda := false
		for c in h.hands[v.alvo]: if c.id == v.c.id: ainda = true
		if ainda:
			lb_status.set_meta("espiada", Cartas.nome(v.c))


## ---- escolher e confirmar a carta
const SOBE_SEL := 5
var _sel_id = null          # id da carta escolhida (null = nenhuma)
var _arrasto := false       # arrastando uma carta agora
var _arr_ini := Vector2.ZERO


func _tocar_carta(i: int, b: TextureButton) -> void:
	if b.disabled or p == null: return
	if b.get_meta("arrastou", false):
		b.set_meta("arrastou", false)
		return
	var cid = b.get_meta("cid")
	som("carta", -10, 1.4)
	_sel_id = null if _sel_id == cid else cid   # tocar de novo na escolhida devolve ela pra mão
	_render_mao()
	_render_status()


func _arrastar_carta(ev: InputEvent, i: int, b: TextureButton) -> void:
	if b.disabled or p == null: return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_arr_ini = ev.global_position
			b.set_meta("pos0", b.position)
		elif _arrasto:
			_arrasto = false
			b.set_meta("arrastou", true)
			b.z_index = 0
			# soltou em cima da mesa: joga; senão volta pra mão e fica escolhida
			if b.get_global_rect().get_center().y < vis_h() - 78:
				_sel_id = b.get_meta("cid")
				_jogar(i, b, true)
			else:
				_sel_id = b.get_meta("cid")
				_render_mao()
				_render_status()
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if not _arrasto and ev.global_position.distance_to(_arr_ini) > 6:
			_arrasto = true
			b.z_index = 5
			for c in mao_ui.get_children(): if c.name == "Mesa": c.visible = false
		if _arrasto:
			b.position = b.get_meta("pos0", b.position) + (ev.global_position - _arr_ini)


## moldura dourada pulsando em volta da carta escolhida
func _moldura(b: Control) -> void:
	var m := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = COR_OURO
	sb.set_border_width_all(1)
	m.add_theme_stylebox_override("panel", sb)
	m.position = Vector2(-2, -2)
	m.size = Vector2(44, 64)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var tw := m.create_tween().set_loops()
	tw.tween_property(m, "modulate:a", .35, .45)
	tw.tween_property(m, "modulate:a", 1.0, .45)


## a mesa inteira vira botão enquanto há carta escolhida, com a vaga dela marcada no feltro
func _alvo_mesa() -> void:
	var bt := Button.new()
	bt.name = "Mesa"
	bt.flat = true
	bt.focus_mode = Control.FOCUS_NONE
	var vazio := StyleBoxEmpty.new()
	for k in ["normal", "hover", "pressed", "focus", "disabled"]: bt.add_theme_stylebox_override(k, vazio)
	bt.position = Vector2(4, 112)
	bt.size = Vector2(W - 8, vis_h() - 78 - 112 - 20)
	bt.pressed.connect(func():
		for c in mao_ui.get_children():
			if c is TextureButton and c.get_meta("cid", -1) == _sel_id and not c.disabled:
				_jogar(c.get_meta("idx", 0), c, true)
				return)
	# vaga onde a carta vai cair
	var ti: int = p.h.tricks.size() - 1
	var vaga := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(COR_OURO, .12)
	sb.border_color = Color(COR_OURO, .8)
	sb.set_border_width_all(1)
	vaga.add_theme_stylebox_override("panel", sb)
	vaga.size = Vector2(40, 60)
	vaga.position = _slot_pos(ti, meu) - bt.position
	vaga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.add_child(vaga)
	var tw := vaga.create_tween().set_loops()
	tw.tween_property(vaga, "modulate:a", .3, .5)
	tw.tween_property(vaga, "modulate:a", 1.0, .5)
	mao_ui.add_child(bt)
	mao_ui.move_child(bt, 0)
	if _aula: _alvo_aula(bt)
	# no teste da aula o último botão aceso é o que se aperta: a mesa vai pro fim
	if _aula: mao_ui.move_child(bt, -1)


func _jogar(i: int, b: TextureButton, confirmado := false) -> void:
	if b.disabled: return
	if not confirmado: return
	_sel_id = null
	for c in mao_ui.get_children():
		if c is TextureButton: c.disabled = true
		elif c.name == "Mesa": c.queue_free()
	for c in caixa_acoes.get_children(): if c is Button: c.disabled = true
	if p and p.pode(meu):
		b.create_tween().tween_property(b, "position:y", b.position.y - 30, .08)
		await get_tree().create_timer(.08).timeout
		if p and p.pode(meu): _cmd(["acao", meu, "jogar", i])


const ROT := {"truco": "", "envido": "Envido", "real": "Real", "falta": "Falta", "quero": "Quero", "naoquero": "Não", "mazo": "Mazo", "sinal": "Sinal"}


func _render_acoes() -> void:
	for c in caixa_acoes.get_children(): c.queue_free()
	if _rapido: return
	var op := p.opcoes(meu)
	# a dupla pode fazer um sinal pro parceiro, uma vez por mão, na sua vez
	if lug >= 4 and p.fase == "jogo" and not p.h.ended and not p.h.get("ferro", false) and not p.h.get("sinais", {}).has(meu) and not op.is_empty() and not _aula:
		op = op.duplicate()
		op.append("sinal")
	for a in op:
		if a == "jogar": continue
		if _aula and _aula_passo != "livre" and a != _aula_acao(): continue
		var t: String = ROT[a]
		if a == "mazo" and p.modo != "gaucho": t = "Correr"
		var est := "normal"
		if a == "truco":
			var nv: int = (p.h.truco.pend.val if p.h.truco.pend != null else p.h.truco.val) + 1
			t = p.tn(nv).trim_suffix("!")
			est = "hot"
		elif a in ["envido", "real", "falta"]: est = "hot" if p.h.env.pend else "normal"
		elif a == "quero": est = "ok"
		var acao_: String = a
		var bt: Button
		if a == "mazo":
			# correr é sem volta: o 1º toque pede confirmação, o 2º corre (some sozinho em 2 s)
			bt = botao(t, est)
			bt.pressed.connect(func():
				if bt.get_meta("armado", false):
					_cmd(["acao", meu, "mazo", null])
					return
				bt.set_meta("armado", true)
				bt.text = "Certeza?"
				_pulo(bt)
				var ref: WeakRef = weakref(bt)
				get_tree().create_timer(2.0).timeout.connect(func():
					var b2: Button = ref.get_ref()
					if b2 and is_instance_valid(b2):
						b2.set_meta("armado", false)
						b2.text = ROT.mazo if p == null or p.modo == "gaucho" else "Correr"))
		elif a == "sinal":
			bt = botao(t, est, tela_sinal)
		else:
			bt = botao(t, est, func(): _cmd(["acao", meu, acao_, null]))
		bt.add_theme_stylebox_override("normal", _sb_compacto(est))
		bt.add_theme_stylebox_override("hover", _sb_compacto(est))
		bt.add_theme_stylebox_override("focus", _sb_compacto(est))
		bt.add_theme_stylebox_override("pressed", _sb_compacto("press"))
		if _aula: _pulsar(bt)
		caixa_acoes.add_child(bt)
	_ajustar_acoes.call_deferred()


func _sb_compacto(est: String) -> StyleBoxTexture:
	var sb := _sb("ui/botao_%s.png" % est, 4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 0
	sb.content_margin_bottom = 1
	return sb


func _ajustar_acoes() -> void:
	var h := vis_h()
	if deitado:
		# tela deitada: status e botões num painel à direita da mesa, embaixo, perto da mão
		var lw := _lado_w()
		caixa_acoes.reset_size()
		caixa_acoes.size.x = lw - 8
		var alt_d := caixa_acoes.get_combined_minimum_size().y if caixa_acoes.get_child_count() else 0.0
		caixa_acoes.position.y = h - 10 - alt_d
		lb_status.reset_size()
		var alt_s := lb_status.get_combined_minimum_size().y if lb_status.text != "" else 0.0
		lb_status.position.y = caixa_acoes.position.y - alt_s - (3 if alt_d > 0 else 0)
		var topo_p := lb_status.position.y - 5
		painel_dir.visible = alt_d + alt_s > 0
		painel_dir.position = Vector2(W + 6, topo_p)
		painel_dir.size = Vector2(lw, h - 4 - topo_p)
		return
	# cresce pra cima quando quebra em duas linhas; o status sobe junto
	caixa_acoes.reset_size()
	caixa_acoes.size.x = W - 4
	var alt := caixa_acoes.get_combined_minimum_size().y
	caixa_acoes.position.y = h - 66 - maxf(alt, 14)
	lb_status.position.y = caixa_acoes.position.y - 17
	if alt > 20:
		var fundo_st := StyleBoxFlat.new()
		fundo_st.bg_color = Color(.04, .02, .015, .85)
		lb_status.add_theme_stylebox_override("normal", fundo_st)
	else:
		lb_status.remove_theme_stylebox_override("normal")


func _render_status() -> void:
	var h := p.h
	var t := ""
	if p.fase != "jogo" or h.ended: t = ""
	elif p.pode(meu):
		if h.env.pend: t = "%s? Você tem %d." % [Partida.EN[h.env.calls.back()].trim_suffix("!"), Cartas.pontos_envido(h.orig[meu])]
		elif h.truco.pend != null: t = "%s? Responda." % p.tn(h.truco.pend.val).trim_suffix("!")
		elif _sel_id != null: t = "Toque na mesa ou arraste."
		elif "envido" in p.opcoes(meu): t = "Sua vez · envido %d" % Cartas.pontos_envido(h.orig[meu])
		elif h.get("ferro", false): t = "Mão de ferro: no escuro."
		else: t = "Sua vez."
	else:
		var q := p.quem()
		var x: int = q.seat if q.has("seat") else _respondente(q.team)
		if x < 0 and q.has("team"):
			for k in lug: if Partida.tm(k) == q.team and k != meu: x = k
		t = "%s pensando..." % curto_s(x) if x >= 0 else ""
	var ef := []
	if h.get("vira") != null: ef.append("manilha: " + Cartas.nome_num(Cartas.manilha_n))
	var eu_t := t_eu()
	var el_t := t_eles()
	if h.ef.mordaca[eu_t]: ef.append("mordaça em você")
	if h.ef.cabresto[eu_t]: ef.append("cabresto em você")
	if h.ef.mordaca[el_t]: ef.append("rival de mordaça")
	if h.ef.cabresto[el_t]: ef.append("rival de cabresto")
	if h.ef.seguro[eu_t]: ef.append("seguro ativo")
	for v in h.vistos[meu]:
		for c in h.hands[v.alvo]:
			if c.id == v.c.id: ef.append(("ele tem " if lug == 2 else curto_s(v.alvo) + ": ") + Cartas.nome(c))
	# sinais da dupla ficam até o fim da mão (o aviso passa, a dica fica)
	if _sinais_mao != p.mao_no:
		_sinais_mao = p.mao_no
		_sinais_vistos = {}
	for st in _sinais_vistos:
		var tem_carta := false
		for v in h.vistos[meu]: if v.alvo == st: tem_carta = true
		if not tem_carta:
			var sg := _gesto_sig(_sinais_vistos[st])
			ef.append("%s: %s" % [curto_s(st), {"nada que preste": "nada", "tenho um três": "um três"}.get(sg, sg)])
	_set_efeitos(ef)
	lb_status.text = t
	if deitado: _ajustar_acoes.call_deferred()


var _sinais_vistos := {}    # lugar -> gesto que você viu nesta mão
var _sinais_mao := -1


## faixa de avisos no alto do feltro: uma linha por aviso, centralizada, com fundo escuro
func _set_efeitos(ef: Array) -> void:
	var partes: Array = []
	for e in ef:
		var t: String = e
		partes.append(t.left(1).to_upper() + t.substr(1))
	var txt := " · ".join(partes)
	lb_efeitos.visible = txt != ""
	# cabe numa linha? senão quebra em duas, crescendo pra cima (o feltro e as cartas do rival ficam livres)
	lb_efeitos.autowrap_mode = TextServer.AUTOWRAP_OFF
	lb_efeitos.custom_minimum_size.x = 0
	if F_TXT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16)).x > W - 20:
		lb_efeitos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb_efeitos.custom_minimum_size.x = W - 12
	lb_efeitos.text = txt
	lb_efeitos.size = Vector2.ZERO
	lb_efeitos.reset_size()
	lb_efeitos.position = Vector2(int((W - lb_efeitos.size.x) / 2), 124 - int(lb_efeitos.size.y))
	if p and lug >= 4: _placas()   # os nomes dos lados sobem se a faixa ficar alta


# ---------------------------------------------------------------- efeitos
func balao(s: int, txt: String, grande := false) -> void:
	var r := rel(s) if p else (0 if s == 0 else 1)
	var b: Label = bub_r[r]
	b.text = txt
	b.add_theme_font_override("font", F_TXT)
	b.add_theme_font_size_override("font_size", fs(16))
	b.add_theme_color_override("font_color", Color("8a1418") if grande else Color("1e0c08"))
	b.visible = true
	b.modulate.a = 1.0
	# na dupla os balões dos lados dividem a largura: fala comprida quebra em duas linhas
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.custom_minimum_size.x = 0
	if lug >= 4 and r != 0 and F_TXT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16)).x > 92:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 92
	b.size = Vector2.ZERO
	b.reset_size()
	var y_rival := 26
	if _aula and coach.visible: y_rival = 86   # abaixo da caixa da aula (até 3 linhas)
	var a_direita := r == 0
	if r == 0: b.position = Vector2(W - int(b.size.x) - 4, vis_h() - 136)
	elif lug == 2: b.position = Vector2(mini(W - int(b.size.x) - 2, 140), y_rival)
	elif lug == 6:
		# trio: o balão nasce em cima da cabeça de quem fala, rabo apontando pra ela
		var cx: float = base_r[r].x + 26
		a_direita = cx > 120
		var bx: float = (cx - b.size.x + 7) if a_direita else (cx - 6)
		b.position = Vector2(clampf(bx, 2, W - b.size.x - 2), maxf(14, base_r[r].y + 2 - b.size.y))
	elif r == 2: b.position = Vector2(mini(W - int(b.size.x) - 2, 124), 20)
	elif r == 1:
		b.position = Vector2(W - int(b.size.x) - 2, 44)
		a_direita = true
	else: b.position = Vector2(2, 44)
	var rabo: TextureRect = b.get_node("rabo")
	rabo.flip_h = a_direita
	rabo.position = Vector2(b.size.x - 11 if a_direita else 4, b.size.y - 1)
	b.pivot_offset = Vector2(b.size.x / 2, b.size.y)
	b.scale = Vector2(.4, .4)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(1.15, 1.15) if grande else Vector2.ONE, .12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if grande: tw.tween_property(b, "scale", Vector2.ONE, .1)
	var g: int = b.get_meta("g", 0) + 1
	b.set_meta("g", g)
	# fala comprida fica mais tempo; some com um esmaecer curto
	var dur := clampf(2.0 + txt.length() * .06, 2.6, 5.0)
	get_tree().create_timer(dur).timeout.connect(func():
		if b.get_meta("g", 0) != g: return
		var tf := b.create_tween()
		tf.tween_property(b, "modulate:a", 0.0, .15)
		tf.tween_callback(func(): if b.get_meta("g", 0) == g: b.visible = false))


func tremer(forca := 3.0) -> void:
	if not _rapido and not mudo: Input.vibrate_handheld(int(forca * 30))   # celular treme junto (web e Android)
	var tw := create_tween()
	for i in 6:
		var o := Vector2(randf_range(-forca, forca), randf_range(-forca, forca)).round()
		tw.tween_property(mundo, "position", o, .03)
	tw.tween_property(mundo, "position", Vector2.ZERO, .04)


## contra O Dono a luz avermelha e a música arrasta
func _clima(chefe: bool) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(luz_lamp, "color", Color(1, .45, .32) if chefe else Color(1, .74, .42), 1.2)
	tw.tween_property(_musica, "pitch_scale", .86 if chefe else 1.0, 1.2)


## manias do rival entre uma jogada e outra (no offset, pra não brigar com a respiração)
const TIQUES := {"ze": ["hic!", "hic!", "*arrota*"], "brigida": ["tsc.", "hm."], "ramires": ["grr.", "*range*"], "dono": [""]}
func _tique() -> void:
	var cands: Array = []
	for r in range(1, lug):
		if eh_bot(lugar(r)) and retr[r].visible and not chave_r[r].ends_with("_x"): cands.append(r)
	if cands.is_empty(): return
	var rr: int = cands.pick_random()
	var rival_spr: Sprite2D = retr[rr]
	var id: String = perfil_s(lugar(rr)).id
	var tw := rival_spr.create_tween()
	match id:
		"ze":
			for k in 2:
				tw.tween_property(rival_spr, "offset:y", -2.0, .06)
				tw.tween_property(rival_spr, "offset:y", 0.0, .1)
		"ramires":
			for k in 3:
				tw.tween_property(rival_spr, "offset:x", 1.0, .04)
				tw.tween_property(rival_spr, "offset:x", -1.0, .04)
			tw.tween_property(rival_spr, "offset:x", 0.0, .04)
		"brigida":
			tw.tween_property(rival_spr, "offset:x", -1.0, .3).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(.6)
			tw.tween_property(rival_spr, "offset:x", 0.0, .3).set_trans(Tween.TRANS_SINE)
		_:
			# O Dono só ajeita o corpo, devagar
			tw.tween_property(rival_spr, "offset:y", -1.0, .5).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(1.0)
			tw.tween_property(rival_spr, "offset:y", 0.0, .5).set_trans(Tween.TRANS_SINE)
	var txt: String = TIQUES.get(id, [""]).pick_random()
	if txt == "": return
	if _foto_n > 0: printerr("FOTO tique ", _foto_n)
	var l := label(txt.to_upper(), F_ROT, 8, COR_OSSO)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color("0b0605"))
	l.position = base_r[rr] + Vector2(56, 18)
	l.position.x = minf(l.position.x, W - 30)
	toast_box.add_child(l)
	var tl := l.create_tween().set_parallel()
	tl.tween_property(l, "position:y", l.position.y - 12, 1.2)
	tl.tween_property(l, "modulate:a", 0.0, .5).set_delay(.7)
	tl.chain().tween_callback(l.queue_free)


## tempestade lá fora: clarão pelas frestas e o trovão chega depois
func _relampago() -> void:
	if p == null or not p.fase in ["jogo", "loja"] or flash.color.a > .01 or tunel.visible: return
	flash.color = Color(.75, .85, 1.0, 0)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", .2, .03)
	tw.tween_property(flash, "color:a", 0.0, .08)
	tw.tween_interval(.07)
	tw.tween_property(flash, "color:a", .28, .03)
	tw.tween_property(flash, "color:a", 0.0, .4)
	get_tree().create_timer(randf_range(.8, 1.8)).timeout.connect(func(): som("trovao", -9))


## fecha (raio pequeno) ou abre (raio >= 1.4 some) a visão
func _tunel(raio: float, dur: float, cor := Color(.02, .05, .01)) -> void:
	var m: ShaderMaterial = tunel.material
	m.set_shader_parameter("tam", Vector2(tela_w(), vis_h()))
	m.set_shader_parameter("cor", cor)
	if _tunel_tw: _tunel_tw.kill()
	if not tunel.visible:
		m.set_shader_parameter("raio", 1.4)
		if raio >= 1.4: return
	tunel.visible = true
	var atual: float = m.get_shader_parameter("raio")
	_tunel_tw = create_tween()
	_tunel_tw.tween_method(func(v: float): m.set_shader_parameter("raio", v), atual, raio, maxf(dur, .01))
	if raio >= 1.4: _tunel_tw.tween_callback(func(): tunel.visible = false)


## cachaça desce: o bar balança um pouco, mais a cada copo da noite
func _tontura() -> void:
	var n := p.copos_bebidos()
	var amp := 1.5 + n * .8
	var tw := create_tween()
	for i in 6:
		var o := Vector2(amp * (1 if i % 2 == 0 else -1), amp * .4 * (1 if i % 3 == 0 else -1)).round()
		tw.tween_property(mundo, "position", o, .22).set_trans(Tween.TRANS_SINE)
		amp *= .8
	tw.tween_property(mundo, "position", Vector2.ZERO, .2).set_trans(Tween.TRANS_SINE)


func piscar_vermelho(cor := Color(.75, .05, .05)) -> void:
	flash.color = Color(cor.r, cor.g, cor.b, .35)
	create_tween().tween_property(flash, "color:a", 0.0, .45)


func _pulo(c: Control) -> void:
	c.pivot_offset = c.size / 2
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2(.92, .92), .04)
	tw.tween_property(c, "scale", Vector2.ONE, .08)


func toast(txt: String, sub := "", cor := COR_OURO, segura := 1.7) -> void:
	var v := PanelContainer.new()
	var fundo_t := StyleBoxFlat.new()
	fundo_t.bg_color = Color(.04, .02, .015, .78)
	fundo_t.content_margin_left = 8
	fundo_t.content_margin_right = 8
	fundo_t.content_margin_top = 1
	fundo_t.content_margin_bottom = 3
	v.add_theme_stylebox_override("panel", fundo_t)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	v.add_child(vb)
	# título comprido não cabe em letra grande: cai pra letra de texto
	var largo := F_TIT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(24, F_TIT)).x > W - 20
	var l := label(txt, F_TXT if largo else F_TIT, 16 if largo else 24, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if largo:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = W - 28
	vb.add_child(l)
	if sub:
		var s := label(sub.left(1).to_upper() + sub.substr(1), F_TXT, 16, COR_OSSO)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(s)
	toast_box.add_child(v)
	# empilha: cada aviso vivo empurra o próximo pra baixo; com painel aberto, vai pro alto da tela
	_toasts = _toasts.filter(func(x): return is_instance_valid(x))
	var base := 22.0 if overlay.visible else vis_h() * .38
	var vivos := _toasts.duplicate()
	_toasts.append(v)
	await get_tree().process_frame
	if not is_instance_valid(v): return
	var y := base
	for o in vivos:
		if is_instance_valid(o): y = maxf(y, o.position.y + o.size.y + 3)
	y = minf(y, base + 110)   # não desce até os botões
	v.position = Vector2(int((W - v.size.x) / 2), int(y))
	v.pivot_offset = v.size / 2
	v.scale = Vector2(.3, .3)
	var tw := v.create_tween()
	tw.tween_property(v, "scale", Vector2(1.2, 1.2), .14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "scale", Vector2.ONE, .1)
	tw.tween_interval(segura if not _rapido else .6)
	tw.tween_property(v, "modulate:a", 0.0, .3)
	tw.tween_callback(v.queue_free)
	var fx := CPUParticles2D.new()
	fx.position = Vector2(W / 2.0, y + 10)
	fx.amount = 24
	fx.one_shot = true
	fx.explosiveness = .9
	fx.lifetime = .9
	fx.spread = 180
	fx.initial_velocity_min = 30
	fx.initial_velocity_max = 70
	fx.gravity = Vector2(0, 90)
	fx.color = COR_OURO
	fx.emitting = true
	toast_box.add_child(fx)
	get_tree().create_timer(1.5).timeout.connect(fx.queue_free)


func _banner_resultado() -> void:
	var res: Dictionary = p.h.res
	var fr := rival_frente()
	var f := frase_s(fr, "perde" if res.w == t_eu() else "ganha")
	if f != "": balao(fr, f)
	var nossa: bool = res.w == t_eu()
	var txt: String
	if lug == 2: txt = "Mão sua" if nossa else "Mão de " + nome_s(lugar(1))
	else: txt = "Mão nossa" if nossa else "Mão deles"
	var ganho := ("+%d %s" % [res.a, "ponto" if res.a == 1 else "pontos"]) if p.classico else "+%d moedas" % res.a
	toast(txt, ganho + (", e alguém vai beber" if res.castigo >= 0 else ""), COR_OSSO if nossa else COR_SANGUE)


# ---------------------------------------------------------------- loja
func tela_loja() -> void:
	if not p.coringa_pendente(meu).is_empty():
		tela_coringa()
		return
	var din: int = p.chips[t_eu()]
	var mais_barato := 9999
	for hb in Partida.HAB: mais_barato = mini(mais_barato, hb.c)
	if din <= mais_barato:
		_mostrado = "loja_esp"
		toast("Bolso vazio", "sem moedas pra loja", COR_DIM)
		_cmd(["pronto", meu])
		return
	var v := vbox()
	v.add_child(titulo("Loja da bodega", 24))
	if _aula: v.add_child(_dica_aula("loja"))
	else: v.add_child(texto("Uma compra por mão. Você tem %d moedas." % din, COR_DIM))
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 2)
	for hb in Partida.HAB:
		var b := botao("", "normal")
		b.custom_minimum_size = Vector2(188, 20)
		b.disabled = din <= hb.c or (_aula and hb.k != "espiar")
		if _aula and not b.disabled: _alvo_aula(b)
		var cor_n := COR_OSSO if not b.disabled else Color("6b5a40")
		var ic := TextureRect.new()
		ic.texture = T("ui/hab_%s.png" % hb.k)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = Vector2(4, 2)
		ic.modulate = Color.WHITE if not b.disabled else Color(.5, .45, .4)
		b.add_child(ic)
		var nm := label(hb.n, F_TXT, 16, cor_n)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.position = Vector2(24, 1)
		b.add_child(nm)
		var cs := label(str(hb.c), F_TXT, 16, COR_OURO if not b.disabled else Color("6b5a40"))
		cs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cs.position = Vector2(136, 1)
		cs.size = Vector2(36, 8)
		cs.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(cs)
		var mo := TextureRect.new()
		mo.texture = T("ui/moeda.png")
		mo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mo.position = Vector2(176, 6)
		b.add_child(mo)
		var k: String = hb.k
		b.pressed.connect(func(): _loja_ver(k))
		lista.add_child(b)
	v.add_child(centro(lista))
	var bn := botao("Não comprar e jogar", "ok", func(): _loja_sair(""))
	bn.disabled = _aula
	v.add_child(centro(bn))
	abrir(v, "loja", 208)


func _loja_ver(k: String) -> void:
	var hb := {}
	for x in Partida.HAB: if x.k == k: hb = x
	var v := vbox()
	var ic := TextureRect.new()
	ic.texture = T("ui/hab_%s.png" % k)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.custom_minimum_size = Vector2(32, 32)
	ic.scale = Vector2(2, 2)
	v.add_child(centro(ic))
	v.add_child(titulo(hb.n, 24))
	v.add_child(texto(hb.d, COR_OSSO))
	v.add_child(texto("Custa %d. Você fica com %d." % [hb.c, p.chips[t_eu()] - hb.c], COR_OURO))
	var hbx := HBoxContainer.new()
	hbx.alignment = BoxContainer.ALIGNMENT_CENTER
	hbx.add_child(botao("Voltar", "normal", tela_loja))
	var bc := botao("Comprar", "hot", func(): _loja_sair(k))
	if _aula: _alvo_aula(bc)
	hbx.add_child(bc)
	v.add_child(hbx)
	abrir(v, "loja", 190)


func _loja_sair(k: String) -> void:
	fechar()
	_mostrado = "loja_esp"
	if k == "":
		_cmd(["pronto", meu])
		return
	# o alvo é o rival da direita (o próximo a jogar); os efeitos aparecem quando o comando é aplicado
	_cmd(["comprar", meu, k, (meu + 1) % lug])
	_cmd(["pronto", meu])


## moedas vão pro balcão, o truque comprado cresce no meio da mesa e cai no seu bolso
func _compra_fx(k: String) -> void:
	var meio := Vector2(W / 2.0, 170)
	_moedas_voando(Vector2(10, vis_h() - 40), meio, 4, null)
	var ic := Sprite2D.new()
	ic.texture = T("ui/hab_%s.png" % k)
	ic.position = meio
	ic.scale = Vector2.ZERO
	toast_box.add_child(ic)
	var tw := ic.create_tween()
	tw.tween_interval(.3)
	tw.tween_property(ic, "scale", Vector2(4, 4), .16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): som("carta", -4, .8))
	tw.tween_property(ic, "scale", Vector2(3, 3), .1)
	tw.tween_interval(.45)
	tw.set_parallel()
	tw.tween_property(ic, "position", Vector2(22, vis_h() - 40), .35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ic, "scale", Vector2.ONE, .35)
	tw.tween_property(ic, "modulate:a", 0.0, .12).set_delay(.25)
	tw.chain().tween_callback(ic.queue_free)


func tela_coringa() -> void:
	var v := vbox()
	var cj := TextureRect.new()
	cj.texture = T("cartas/coringa.png")
	cj.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	v.add_child(centro(cj))
	v.add_child(titulo("Coringa!", 24, Color("9a4ad8")))
	if _coringa_naipe == "":
		v.add_child(texto("Você tirou o coringa. Ele vira a carta que você escolher. Primeiro o naipe:", COR_OSSO))
		var g := GridContainer.new()
		g.columns = 2
		for su in Cartas.NAIPES:
			var s: String = su
			var b := botao(Cartas.SN[su].capitalize(), "normal", func():
				_coringa_naipe = s
				tela_coringa())
			b.custom_minimum_size = Vector2(80, 18)
			g.add_child(b)
		v.add_child(centro(g))
	else:
		v.add_child(texto("Agora o número (de %s):" % Cartas.SN[_coringa_naipe], COR_OSSO))
		var g := GridContainer.new()
		g.columns = 5
		for n in Cartas.NUMS:
			var nn: int = n
			var b := TextureButton.new()
			b.texture_normal = T("cartas/%d_%s.png" % [n, _coringa_naipe])
			var naipe := _coringa_naipe
			b.pressed.connect(func():
				_cmd(["coringa", meu, nn, naipe])
				_coringa_naipe = ""
				toast("Coringa", "vira " + Cartas.nome({"n": nn, "s": naipe}), Color("9a4ad8"))
				tela_loja())
			b.mouse_entered.connect(func(): b.modulate = Color(1.2, 1.2, 1.1))
			b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
			g.add_child(b)
		v.add_child(centro(g))
		v.add_child(centro(botao("Outro naipe", "normal", func():
			_coringa_naipe = ""
			tela_coringa())))
	abrir(v, "coringa", 214)


# ---------------------------------------------------------------- copos
func tela_copos() -> void:
	abafar_musica(true)
	som("copo", -6)
	var c: Dictionary = p.castigo
	var eu: bool = c.seat == meu
	var r := perfil_s(c.seat)
	var v := vbox()
	if not eu:
		# o rosto de quem bebe fica no painel: suando antes, reage depois
		v.add_child(centro(_mini_rosto(r.get("id", "gente"), "preocupado", "rosto_copo")))
	var quem_bebe := nome_s(c.seat) + " vai beber"
	if F_TIT.get_string_size(quem_bebe, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(24, F_TIT)).x > 196: quem_bebe = curto_s(c.seat) + " vai beber"
	v.add_child(titulo("Escolha seu copo" if eu else quem_bebe, 24, COR_OSSO))
	# quem provoca: o rival da frente (se você bebe) ou o próprio que bebe
	var quem_fala: int = rival_frente() if eu else c.seat
	var frase := frase_s(quem_fala, "voce_bebe" if eu else "bebe")
	if frase != "": v.add_child(texto(("%s: “%s”" % [curto_s(quem_fala), frase]) if eu else "“%s”" % frase, COR_OURO))
	var parceiro: bool = not eu and Partida.tm(c.seat) == t_eu()
	var txt_perdeu := "Você perdeu a mão trucada." if eu else nome_s(c.seat) + (" aceitou o truco e a dupla perdeu." if parceiro else " perdeu a mão trucada.")
	if c.get("gritou", false): txt_perdeu = ("Você gritou e perdeu: bebe 2." if eu else curto_s(c.seat) + " gritou e perdeu: bebe 2.")
	var linhas: Array = [txt_perdeu]
	if c.get("derramou", 0) > 0:
		linhas.append("%s: %s pro chão." % [p.tn(c.nivel).trim_suffix("!"), "1 copo limpo foi" if c.derramou == 1 else "%d copos limpos foram" % c.derramou])
	if c.get("restam", 1) > 1 and (c.get("goles", 0) > 0 or c.get("pagou", 0) > 0 or not c.get("gritou", false)): linhas.append("Faltam %d copos." % c.restam)
	elif c.get("goles", 0) > 0 and c.copo < 0: linhas.append("Segundo copo.")
	linhas.append("Chance de veneno: 1 em %d." % p.copos_rest(c.seat))
	v.add_child(texto(" ".join(linhas), COR_DIM))
	if eh_gente(c.seat) and not eu: v.add_child(_linha_stats("escolhendo o copo..."))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 3)
	# só a sua fileira tem marcas que você conhece
	var m: Dictionary = p.marcas.get(meu, {}) if eu else {}
	var fl: Array = p.copos[c.seat]
	for i in fl.size():
		var cp: Dictionary = fl[i]
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		var b := TextureButton.new()
		b.texture_normal = T("cenario/copo_%s_g.png" % ("vazio" if cp.bebido and not cp.veneno else ("veneno" if cp.bebido else "cheio")))
		b.disabled = cp.bebido or not eu
		var no_chao: bool = cp.get("derramado", false)
		if no_chao: b.modulate = Color(1, 1, 1, .35)
		b.name = "copo%d" % i
		b.pivot_offset = Vector2(15, 42)
		var idx := i
		b.pressed.connect(func():
			if p.fase == "copo" and not b.disabled:
				for x in hb.get_children(): x.get_child(0).disabled = true
				_cmd(["beber", meu, idx]))
		b.mouse_entered.connect(func(): if not b.disabled: create_tween().tween_property(b, "rotation_degrees", -6.0, .1))
		b.mouse_exited.connect(func(): create_tween().tween_property(b, "rotation_degrees", 0.0, .1))
		vb.add_child(b)
		var mk := label("chão" if no_chao else ("veneno" if m.get(i, null) == true else ("limpo" if m.get(i, null) == false else "")), F_ROT, 8, Color("6aff3a") if m.get(i, null) == true else (COR_DIM if no_chao else COR_OSSO))
		mk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(mk)
		hb.add_child(vb)
	v.add_child(hb)
	# pagar a conta: moedas no lugar do gole
	if eu and p.fase == "copo" and c.copo < 0 and c.get("restam", 1) > 0:
		var pr := p.preco_conta(meu)
		if p.pode_pagar_conta(meu):
			var bp := botao("Pagar a conta · %d moedas" % pr, "normal", func():
				if p and p.pode_pagar_conta(meu): _cmd(["conta", meu]))
			bp.name = "pagar"
			v.add_child(centro(bp))
		else:
			v.add_child(_linha_stats("a conta custa %d moedas: não dá" % pr))
	var rev := label("", F_TIT, 24, COR_OSSO)
	rev.name = "rev"
	rev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rev)
	abrir(v, "copos", 214)
	if eu: _tunel(.82, 1.2, Color(.03, .015, .01))
	if not _rapido and not _coracao.playing:
		# coração acelera conforme a fileira de quem bebe esvazia
		_coracao.pitch_scale = 1.0 + (6 - p.copos_rest(c.seat)) * .09
		_coracao.play()
	if _auto and eu:
		get_tree().create_timer(.3 if _rapido else 1.6).timeout.connect(func():
			if p and p.fase == "copo" and p.castigo.copo < 0:
				if Bot.paga_conta(p, meu, Bot.PERFIL_PADRAO): _cmd(["conta", meu])
				else: _cmd(["beber", meu, Bot.copo(p, meu)]))
	elif eh_bot(c.seat):
		_rival_hesita()


## o rival passa a mão por cima de uns copos antes de escolher
func _rival_hesita() -> void:
	var quem: int = p.castigo.seat
	# bot com moeda sobrando paga a conta em vez de beber (só quem manda na mesa decide)
	if not _aula and (rede == null or rede.host) and Bot.paga_conta(p, quem, perfil_s(quem)):
		var mao := p.mao_no
		await get_tree().create_timer(.9 if not _rapido else .1).timeout
		if p and p.mao_no == mao and p.fase == "copo" and p.castigo.seat == quem: _cmd(["conta", quem])
		return
	var escolha: int = Bot.copo(p, quem) if not _aula else 0
	if _rapido:
		await get_tree().create_timer(.3).timeout
	else:
		var livres: Array[int] = []
		var fl: Array = p.copos[quem]
		for i in fl.size(): if not fl[i].bebido and i != escolha: livres.append(i)
		livres.shuffle()
		var ordem: Array[int] = livres.slice(0, mini(2, livres.size()))
		ordem.append(escolha)
		await get_tree().create_timer(.7).timeout
		for i in ordem:
			if p == null or p.fase != "copo" or _mostrado != "copos": return
			var b: TextureButton = painel_ov.find_child("copo%d" % i, true, false)
			if b:
				var tw := b.create_tween()
				tw.tween_property(b, "rotation_degrees", -9.0, .12)
				tw.tween_property(b, "rotation_degrees", 4.0, .12)
				tw.tween_property(b, "rotation_degrees", 0.0, .14)
				som("copo", -18, 1.4)
			await get_tree().create_timer(.55).timeout
	# só quem manda na mesa decide o copo do bot (no convidado a animação é só teatro)
	if p and p.fase == "copo" and (rede == null or rede.host): _cmd(["beber", quem, escolha])


func _revelar_copo() -> void:
	if _mostrado != "copos": tela_copos()
	var c: Dictionary = p.castigo
	var b: TextureButton = painel_ov.find_child("copo%d" % c.copo, true, false)
	var rev: Label = painel_ov.find_child("rev", true, false)
	if b:
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", b.position.y - 8, .25)
		tw.tween_property(b, "rotation_degrees", -35.0, .3)
		tw.tween_callback(func():
			_coracao.stop()
			som("gole", -8)
			b.texture_normal = T("cenario/copo_%s_g.png" % ("veneno" if c.veneno else "vazio")))
		tw.tween_property(b, "rotation_degrees", 0.0, .2)
		tw.tween_property(b, "position:y", b.position.y, .15)
	await get_tree().create_timer(.8).timeout
	if rev == null or not is_instance_valid(rev): return
	var rosto: TextureRect = painel_ov.find_child("rosto_copo", true, false)
	if rosto:
		(rosto.texture as AtlasTexture).atlas = T("rivais/%s_%s.png" % [perfil_s(c.seat).get("id", "gente"), "x" if c.veneno else "confiante"])
		_pulo(rosto)
	if c.veneno:
		som("veneno", -3)
		rev.text = "Veneno!"
		rev.add_theme_color_override("font_color", Color("6aff3a"))
		tremer(5.0)
		piscar_vermelho(Color(.2, .9, .1))
		if c.seat != meu: _rosto_r(rel(c.seat), perfil_s(c.seat).get("id", "gente"), "x")
		await get_tree().create_timer(1.2).timeout
		if p == null or p.fase != "bebeu": return
		fechar()
		_morte(c.seat)
	else:
		som("alivio", -4)
		rev.add_theme_font_override("font", F_TXT)
		rev.add_theme_font_size_override("font_size", fs(16))
		var sob := frase_s(c.seat, "sobrevive")
		rev.text = "Só cachaça. Ufa." if c.seat == meu else ("“%s”" % sob if sob != "" else "Só cachaça.")
		if c.get("restam", 0) > 0: rev.text += " Falta mais um."
		if c.seat == meu:
			_tontura()
			_tunel(1.4, .8)
		rev.add_theme_color_override("font_color", COR_OSSO)


func _pensar(r := 1) -> void:
	if r <= 0 or r >= lug or not retr[r].visible: return
	# olha pras próprias cartas: cabeça vai 1 px pra um lado e volta
	var sp: Sprite2D = retr[r]
	var x0: float = base_r[r].x
	var tw := sp.create_tween()
	var lado := 1.0 if randf() < .5 else -1.0
	tw.tween_property(sp, "position:x", x0 + lado, .18)
	tw.tween_interval(.35)
	tw.tween_property(sp, "position:x", x0 - lado, .2)
	tw.tween_interval(.2)
	tw.tween_property(sp, "position:x", x0, .15)


func _morte(seat: int) -> void:
	if _foto_n > 0: printerr("FOTO morte ", _foto_n)
	if seat != meu:
		var rr := rel(seat)
		var sp: Sprite2D = retr[rr]
		if _resp_r[rr]: _resp_r[rr].kill()
		for c in backs_r[rr].get_children(): c.queue_free()
		if perfil_s(seat).get("id", "") == "brigida": fumaca.emitting = false
		var y0: float = base_r[rr].y
		var tw := sp.create_tween()
		tw.tween_property(sp, "modulate", Color(.6, 1.05, .5), .4)
		tw.tween_property(sp, "position:y", y0 + 6, .2).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(.35)
		tw.tween_property(sp, "position:y", y0 + 86, .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			tremer(4.0)
			som("truco", -6, .6)
			_poeira(Vector2(base_r[rr].x + 36 * esc_r, 118)))
		var parceiro := Partida.tm(seat) == t_eu()
		toast(nome_s(seat) + " caiu", "seu parceiro bebeu o veneno" if parceiro else "a bandeja venceu", Color("6aff3a"))
	else:
		flash.color = Color(.03, .1, .02, 0)
		create_tween().tween_property(flash, "color:a", .72, 1.8)
		var i := 0
		for b in mao_ui.get_children():
			var tw := b.create_tween()
			tw.tween_interval(.25 + i * .15)
			tw.tween_property(b, "position:y", b.position.y + 140, .5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			i += 1
		var tm := create_tween()
		for k in 4:
			tm.tween_property(mundo, "position:x", 3.0 if k % 2 == 0 else -3.0, .35).set_trans(Tween.TRANS_SINE)
		tm.tween_property(mundo, "position:x", 0.0, .3)
		toast("Você caiu", "o veneno era seu", Color("6aff3a"))
		_tunel(.28, 2.4)


# ---------------------------------------------------------------- fim
func fim_duelo() -> void:
	fechar()
	var o: Dictionary = p.over
	var r := perfil()
	var perdeu: bool = o.loser == t_eu()
	som("derrota" if perdeu else "vitoria", -3)
	_tunel(.95 if perdeu else 1.4, .7, Color(.02, .01, .01))
	var bebidos := p.copos_bebidos()
	var stats := "%s · %s · %s" % [_pl(p.mao_no, "mão", "mãos"), _pl(bebidos, "copo bebido", "copos bebidos"), _pl(_facanhas_duelo, "façanha", "façanhas")]
	if p.classico: stats = "%s · %d a %d" % [_pl(p.mao_no, "mão", "mãos"), p.pontos[t_eu()], p.pontos[t_eles()]]
	var v := vbox()
	if _tipo != "campanha":
		var fr := rival_frente()
		var pa := TextureRect.new()
		pa.texture = T("rivais/%s_%s.png" % [perfil_s(fr).get("id", "gente"), "confiante" if perdeu else "x"])
		pa.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		v.add_child(centro(pa))
		var tit := ""
		if lug >= 4: tit = "Vocês perderam" if perdeu else "Vocês venceram"
		elif p.classico or o.why == "pontos": tit = "Você perdeu" if perdeu else "Você venceu"
		else: tit = "Você perdeu" if perdeu else nome_s(fr) + " está fora"
		v.add_child(titulo(tit, 24, COR_SANGUE if perdeu else COR_OURO))
		var motivo := ""
		var quem_bebeu: int = p.castigo.seat if p.castigo else -1
		match o.why:
			"veneno":
				if quem_bebeu == meu: motivo = "O veneno estava no seu copo."
				elif quem_bebeu >= 0: motivo = "%s bebeu o copo errado." % nome_s(quem_bebeu)
			"pontos": motivo = "Placar: %d a %d." % [p.pontos[t_eu()], p.pontos[t_eles()]]
			_: motivo = ("Suas moedas acabaram." if lug == 2 else ("As moedas da dupla acabaram." if lug == 4 else "As moedas do time acabaram.")) if perdeu else "Ficaram sem moedas."
		v.add_child(texto(motivo + (" Fora da campanha." if _tipo != "online" else ""), COR_DIM))
		v.add_child(_linha_stats(stats))
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		match _tipo:
			"online":
				hb.add_child(botao("Sair", "normal", _sair_online))
				if rede and rede.host: hb.add_child(botao("Revanche", "hot", _online_revanche))
				else: v.add_child(_linha_stats("o anfitrião decide a revanche"))
			"dupla":
				hb.add_child(botao("Voltar", "normal", tela_dupla))
				hb.add_child(botao("Revanche", "hot", func():
					_mostrado = ""
					comecar_duelo()))
			_:
				hb.add_child(botao("Outro rival", "normal", func(): tela_escolher(_tipo)))
				hb.add_child(botao("Revanche", "hot", func():
					moedas_eu = 150
					tela_rival()))
		v.add_child(hb)
		abrir(v, "fim")
		if not perdeu: _chuva_moedas()
		if _auto:
			print("FIM %s %s perdeu=%s loser=%s why=%s pontos=%s moedas=%s maos=%d" % [_tipo, ("host" if rede.host else "convidado") if rede else "-",
				perdeu, o.loser, o.why, var_to_str(p.pontos).replace("\n", ""), var_to_str(p.chips).replace("\n", ""), p.mao_no])
			get_tree().create_timer(3.0 if rede else .3).timeout.connect(func(): get_tree().quit())
		return
	if perdeu:
		var por := TextureRect.new()
		por.texture = T("rivais/%s_confiante.png" % r.id)
		por.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		v.add_child(centro(por))
		v.add_child(titulo("Fim da linha", 24, COR_SANGUE))
		v.add_child(texto(("O veneno estava no seu copo." if o.why == "veneno" else "Suas moedas acabaram.") + " %s recolhe a mesa." % r.nome))
		v.add_child(texto("Rivais derrubados: %d." % rival_i, COR_OURO))
		v.add_child(_linha_stats(stats))
		v.add_child(centro(botao("Tentar de novo", "hot", tela_inicio)))
		_salvar_campanha(false)
		abrir(v, "fim")
		if _auto: print("AUTO: perdeu para ", r.nome, " por ", o.why); get_tree().create_timer(.3 if _rapido else 3.0).timeout.connect(func(): get_tree().quit())
		return
	moedas_eu = p.chips.A + PREMIO
	rival_i += 1
	if rival_i > recorde:
		recorde = rival_i
		_salvar_recorde()
	if rival_i >= Rivais.LISTA.size():
		v.add_child(_minis())
		v.add_child(titulo("A mesa é sua", 24, COR_OURO))
		v.add_child(texto("Você derrubou os quatro, inclusive O Dono. Saiu com %d moedas e o fígado intacto." % moedas_eu, COR_OSSO))
		v.add_child(_linha_stats(stats))
		v.add_child(centro(botao("Jogar de novo", "hot", tela_inicio)))
		_salvar_campanha(false)
		abrir(v, "fim")
		_chuva_moedas()
		if _auto: print("AUTO: venceu tudo"); get_tree().create_timer(.3 if _rapido else 3.0).timeout.connect(func(): get_tree().quit())
		return
	var por := TextureRect.new()
	por.texture = T("rivais/%s_x.png" % r.id)
	por.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	v.add_child(centro(por))
	v.add_child(titulo(r.nome + " está fora", 24, COR_OSSO))
	v.add_child(texto(("Bebeu o copo errado." if o.why == "veneno" else "Ficou sem moedas.") + " A casa te paga %d moedas de prêmio." % PREMIO, COR_DIM))
	v.add_child(_linha_stats(stats))
	v.add_child(centro(botao("Próximo rival", "hot", tela_rival)))
	_salvar_campanha(true)
	abrir(v, "fim")
	if _auto: print("AUTO: derrubou ", r.nome); get_tree().create_timer(.3).timeout.connect(tela_rival)


func _pl(n: int, um: String, varios: String) -> String:
	return "%d %s" % [n, um if n == 1 else varios]


func _linha_stats(txt: String) -> Label:
	var t := txt.left(1).to_upper() + txt.substr(1)
	var l := label(t, F_TXT, 16, COR_DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if F_TXT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16)).x > 184:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 184
	return l


func _chuva_moedas() -> void:
	# o nó inteiro em escala 2: moedas grandes, ainda no grid de pixel (valores locais = metade)
	var fx := CPUParticles2D.new()
	fx.texture = T("ui/moeda.png")
	fx.scale = Vector2(2, 2)
	fx.local_coords = true
	fx.position = Vector2(tela_w() / 2.0, -10)
	fx.amount = 30 if not deitado else 60
	fx.lifetime = 4.0
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fx.emission_rect_extents = Vector2(tela_w() / 4.0, 1)
	fx.direction = Vector2(0, 1)
	fx.spread = 8
	fx.initial_velocity_min = 15
	fx.initial_velocity_max = 30
	fx.gravity = Vector2(0, 30)
	fx.emitting = true
	overlay.add_child(fx)
	overlay.move_child(fx, 1)   # entre o escurecido e o painel: chove em volta, não em cima do texto
	get_tree().create_timer(4.0).timeout.connect(func(): fx.emitting = false)
	get_tree().create_timer(9.0).timeout.connect(fx.queue_free)
	for i in 5:
		get_tree().create_timer(.3 + i * .25).timeout.connect(func(): som("moeda", -8, 1.0 + i * .08))


func _guardar_tela() -> bool:
	# lembra a tela de onde veio; no fim do duelo não abre nada por cima
	if _mostrado == "fim": return false
	if not _mostrado in ["regras", "historico", "largar"]: _antes_info = _mostrado
	return true


func tela_regras() -> void:
	if not _guardar_tela(): return
	var md: String = p.modo if p else modo
	var v := vbox()
	v.add_child(titulo("Regras da casa", 24))
	v.add_child(_linha_stats("Truco " + Cartas.MODO_NOME[md]))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(196, 220)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var corpo := VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 2)
	var intro := "Baralho espanhol, 40 cartas. As quatro mais fortes, em ordem:"
	var fortes := [{"n": 1, "s": "espadas"}, {"n": 1, "s": "bastos"}, {"n": 7, "s": "espadas"}, {"n": 7, "s": "oros"}]
	var depois := "Depois: 3, 2, 1 de copas e ouros, 12, 11, 10, 7 de copas e bastos, 6, 5, 4."
	if md == "paulista":
		var mn: int = Cartas.manilha_n if (p and p.h.get("vira") != null) else 4
		intro = "40 cartas. Depois de dar, uma carta fica virada (a vira). O número seguinte a ela é manilha e ganha de tudo, por naipe:"
		fortes = [{"n": mn, "s": "bastos"}, {"n": mn, "s": "copas"}, {"n": mn, "s": "espadas"}, {"n": mn, "s": "oros"}]
		depois = "Paus (zap), copas, espadas, ouros. Ordem dos números: 4, 5, 6, 7, dama, valete, rei, ás, 2, 3 (depois do 3 volta pro 4)."
	elif md == "mineiro":
		intro = "40 cartas. Manilhas fixas, em ordem: zap, sete copas, espadilha e pica-fumo:"
		fortes = [{"n": 4, "s": "bastos"}, {"n": 7, "s": "copas"}, {"n": 1, "s": "espadas"}, {"n": 7, "s": "oros"}]
		depois = "Depois: 3, 2, ás, rei, valete, dama, 7, 6, 5, 4."
	var l0 := label(intro, F_TXT, 16, COR_OSSO)
	l0.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l0.custom_minimum_size = Vector2(186, 0)
	corpo.add_child(l0)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	for i in fortes.size():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var tr := TextureRect.new()
		tr.texture = tex_carta(fortes[i])
		col.add_child(tr)
		var nl := label("%dº" % (i + 1), F_ROT, 8, COR_OURO)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nl)
		fila.add_child(col)
	corpo.add_child(centro(fila))
	var l := label("", F_TXT, 16, COR_OSSO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(186, 0)
	var linhas: Array = [depois, ""]
	if md == "gaucho":
		linhas.append_array([
			"Mão: 3 cartas, melhor de 3 vazas. Parda na 1ª: decide a 2ª. Tudo pardo: leva quem é mão.", "",
			"Aposta: sobe a cada 5 mãos. Truco dobra, retruco triplica, vale quatro quadruplica. Só quem aceitou pode subir de novo.", "",
			"Envido (antes de jogar sua 1ª carta): duas do mesmo naipe = 20 + valores, figuras valem 0. Envido 2, real 3, falta = all-in.", "",
			"Flor (três do mesmo naipe): vale 3 apostas e cancela o envido.", ""])
	else:
		var escada := "Truco 3×, seis 6×, nove 9×, doze 12×. A mão normal vale 1×." if md == "paulista" \
			else "A mão normal vale 2×. Truco 4×, seis 6×, dez 10×, doze 12×."
		linhas.append_array([
			"Mão: 3 cartas, melhor de 3 vazas. Empate na 1ª: decide a 2ª.", "",
			"Aposta: sobe a cada 5 mãos. " + escada + " Só quem aceitou pode subir de novo. Correr entrega a mão pelo valor de antes.", "",
			"Aqui não tem envido nem flor.", ""])
	linhas.append_array([
		"Castigo: perdeu mão com truco aceito, bebe 1 dos seus 6 copos. Cada um tem sua fileira, com 1 veneno.",
		"Grito maior, mais risco: no retruco 1 copo limpo da sua fileira vai pro chão antes de beber, no vale quatro 2 (no paulista e no mineiro, 1 a menos que o nível).",
		"Quem fez o último grito e perdeu bebe 2 copos.",
		"Pagar a conta: antes de cada copo dá pra pagar moedas pra não beber. Custa 30 × o nível do grito, e cada conta que você já pagou soma mais 30.", "",
		"Moedas: ganha nas apostas e com façanhas: blefe insano +50, virada +40, coragem +20, sobrevivente +25" + (", envido mentiroso +30." if md == "gaucho" else "."), "",
		"Loja: antes de cada mão, uma compra: espiar, mordaça, cabresto, mão nova, troca forçada, copo marcado ou seguro.", "",
		"Coringa: raro. Quem tira escolhe que carta ele vira."])
	l.text = "\n".join(linhas)
	corpo.add_child(l)
	sc.add_child(corpo)
	v.add_child(sc)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	if p != null:
		hb.add_child(botao("Largar a mesa", "normal", _confirmar_largar))
	hb.add_child(botao("Fechar", "ok", _fechar_info))
	v.add_child(hb)
	abrir(v, "regras", 210)


func _confirmar_largar() -> void:
	var v := vbox()
	v.add_child(titulo("Sair da aula?" if _aula else "Largar a mesa?", 24, COR_SANGUE))
	var aviso := "Você perde este duelo e volta pro começo da estrada."
	if _aula: aviso = "Você volta pra entrada do bar. A aula fica pra depois."
	elif _avulso: aviso = "Você perde este duelo avulso. A campanha fica como estava."
	v.add_child(texto(aviso, COR_OSSO))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(botao("Ficar", "ok", _fechar_info))
	hb.add_child(botao("Largar", "hot", func():
		fechar()
		if rede: _sair_online()
		elif not _avulso and not _aula: _salvar_campanha(false)
		tela_inicio()))
	v.add_child(hb)
	abrir(v, "largar", 196)
var _antes_info := ""


func _fechar_info() -> void:
	fechar()
	match _antes_info:
		"inicio": tela_inicio()
		"rival": tela_rival()
		"tutorial": tela_tutorial()
		"escolher": tela_escolher("classico" if _tipo == "classico" else "avulso")
		"aula": tela_aula()
		"aula_fim": tela_aula_fim()
		"dupla": tela_dupla()
		"online": tela_online()
		"sala": tela_sala()
		"entrar": tela_entrar()
		_:
			if p == null: return
			if p.fase == "onze" and p.h.get("onze", "") == t_eu(): tela_onze()
			elif p.fase == "loja" and not p.h.loja.pronto[meu]: tela_loja()
			elif p.fase == "copo" or p.fase == "bebeu": tela_copos()


func tela_historico() -> void:
	if not _guardar_tela(): return
	var v := vbox()
	v.add_child(titulo("Histórico", 24))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(196, 230)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var l := label("", F_TXT, 16, COR_DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(186, 0)
	l.text = "\n".join(p.registro) if p else "Nada ainda."
	sc.add_child(l)
	v.add_child(sc)
	v.add_child(centro(botao("Fechar", "ok", _fechar_info)))
	abrir(v, "historico", 210)


func _carregar_recorde() -> void:
	var f := FileAccess.open("user://recorde.txt", FileAccess.READ)
	if f: recorde = int(f.get_as_text())


## campanha salva no começo de cada duelo (rival e moedas); some quando a campanha acaba
func _salvar_campanha(ativa: bool) -> void:
	if _auto or _teste_tela != "": return
	var c := ConfigFile.new()
	if ativa:
		c.set_value("camp", "rival", rival_i)
		c.set_value("camp", "moedas", moedas_eu)
		c.set_value("camp", "modo", modo)
		c.save("user://campanha.cfg")
	elif FileAccess.file_exists("user://campanha.cfg"):
		DirAccess.remove_absolute("user://campanha.cfg")


func _campanha_salva() -> Dictionary:
	var c := ConfigFile.new()
	if c.load("user://campanha.cfg") != OK: return {}
	var ri: int = c.get_value("camp", "rival", 0)
	if ri <= 0 or ri >= Rivais.LISTA.size(): return {}
	return {"rival": ri, "moedas": int(c.get_value("camp", "moedas", 150)), "modo": str(c.get_value("camp", "modo", "gaucho"))}


func _salvar_recorde() -> void:
	var f := FileAccess.open("user://recorde.txt", FileAccess.WRITE)
	if f: f.store_string(str(recorde))
