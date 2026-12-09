class_name Rede
extends Node
## Online de 2 a 6 pessoas (1x1, 2x2 ou 3x3; lugar vazio vira bot). O host manda na mesa: roda os bots e
## o relógio, valida cada pedido do convidado e repassa os comandos aceitos. Todo mundo aplica
## os mesmos comandos na mesma ordem (lockstep), então ninguém precisa mandar o estado inteiro.
##
## Transporte: no navegador, PeerJS (WebRTC) pelo JavaScriptBridge; fora dele, ENet (UDP),
## que serve pro teste automático e pra rede local.

signal evento(tipo: String, info: String)   # aberto, conectou, saiu, erro
signal mensagem(msg: Dictionary, de: String)   # de: id de quem mandou

const PREFIXO := "truco-maldito-g1-"
const PORTA := 27615
const MAX_CONVIDADOS := 5

var host := false
var codigo := ""
var _web := false
var _enet: ENetMultiplayerPeer
var _outros: Array = []      # ids (texto) de quem está conectado


static func web() -> bool:
	return OS.has_feature("web")


func _init(sou_host: bool, cod: String) -> void:
	host = sou_host
	codigo = cod
	name = "Rede"


func _ready() -> void:
	_web = web()
	if _web:
		JavaScriptBridge.eval(JS, true)
		if host: JavaScriptBridge.eval("TM.hospedar(%s)" % JSON.stringify(PREFIXO + codigo), true)
		else: JavaScriptBridge.eval("TM.entrar(%s)" % JSON.stringify(PREFIXO + codigo), true)
	else:
		_enet = ENetMultiplayerPeer.new()
		var err: int
		if host: err = _enet.create_server(PORTA, MAX_CONVIDADOS)
		else: err = _enet.create_client(OS.get_environment("TRUCO_IP") if OS.has_environment("TRUCO_IP") else "127.0.0.1", PORTA)
		if err != OK:
			_avisar.call_deferred("erro", "porta %d ocupada" % PORTA if host else "não achei a sala")
			return
		_enet.peer_connected.connect(func(id: int):
			_outros.append(str(id))
			evento.emit("conectou", str(id)))
		_enet.peer_disconnected.connect(func(id: int):
			_outros.erase(str(id))
			evento.emit("saiu", str(id)))
		if host: _avisar.call_deferred("aberto", codigo)


func _avisar(t: String, i: String) -> void:
	evento.emit(t, i)


func _process(_dt: float) -> void:
	if _web:
		var s = JavaScriptBridge.eval("window.TM ? TM.puxar() : '[]'", true)
		if s == null or s == "[]": return
		var l = JSON.parse_string(str(s))
		if typeof(l) != TYPE_ARRAY: return
		for item in l:
			var e = JSON.parse_string(str(item))
			if typeof(e) != TYPE_DICTIONARY: continue
			match e.get("ev", ""):
				"dados": _receber(str(e.get("d", "")), str(e.get("x", "")))
				"conectou":
					_outros.append(str(e.get("x", "")))
					evento.emit("conectou", str(e.get("x", "")))
				"saiu":
					_outros.erase(str(e.get("x", "")))
					evento.emit("saiu", str(e.get("x", "")))
				var t: evento.emit(t, str(e.get("x", "")))
	elif _enet:
		_enet.poll()
		while _enet and _enet.get_available_packet_count() > 0:
			var de := str(_enet.get_packet_peer())
			_receber(_enet.get_packet().get_string_from_utf8(), de)


func _receber(txt: String, de: String) -> void:
	# só dados simples: nada que construa objeto ou carregue recurso vindo do outro lado
	for proibido in ["Object(", "Resource(", "ExtResource", "SubResource", "Callable(", "Signal("]:
		if txt.contains(proibido): return
	var m = str_to_var(txt)
	if typeof(m) == TYPE_DICTIONARY: mensagem.emit(m, de)


func enviar(msg: Dictionary) -> void:
	enviar_para("*", msg)


## host: manda só pra um convidado ("*" = todos)
func enviar_para(para: String, msg: Dictionary) -> void:
	var txt := var_to_str(msg)
	if _web:
		JavaScriptBridge.eval("TM.enviar(%s, %s)" % [JSON.stringify(para), JSON.stringify(txt)], true)
	elif _enet and _enet.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		var alvo := MultiplayerPeer.TARGET_PEER_SERVER
		if host: alvo = MultiplayerPeer.TARGET_PEER_BROADCAST if para == "*" else int(para)
		_enet.set_target_peer(alvo)
		_enet.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_RELIABLE)
		_enet.put_packet(txt.to_utf8_buffer())


## convidado: pede um comando pro host
func pedir(c: Array) -> void:
	enviar({"t": "pede", "c": c})


## host: manda um comando aceito pra todo mundo
func difundir(c: Array) -> void:
	enviar({"t": "cmd", "c": c})


func conectado() -> bool:
	return not _outros.is_empty()


func outros() -> Array:
	return _outros.duplicate()


## host: derruba um convidado (sala cheia ou partida já começou)
func expulsar(id: String) -> void:
	if _web: JavaScriptBridge.eval("TM.expulsar(%s)" % JSON.stringify(id), true)
	elif _enet and host: _enet.disconnect_peer(int(id))


func fechar() -> void:
	if _web:
		JavaScriptBridge.eval("window.TM && TM.fechar()", true)
	elif _enet:
		_enet.close()
		_enet = null
	_outros = []
	queue_free()


## Ponte com o PeerJS. O Godot puxa a fila a cada quadro (sem callbacks presos no JS).
## ?peer=host:porta aponta pra um PeerServer local (teste); sem isso, usa o servidor público.
const JS := """
window.TM = window.TM || {
  fila: [], conns: {}, peer: null,
  ev: function (e, x) { TM.fila.push(JSON.stringify({ev: e, x: x || ''})); },
  carregar: function (cb) {
    if (window.Peer) return cb();
    // primeiro a cópia que vai junto do jogo; se faltar, a do unpkg
    var fontes = ['peerjs.min.js', 'https://unpkg.com/peerjs@1.5.4/dist/peerjs.min.js'];
    var tenta = function (i) {
      if (i >= fontes.length) return TM.ev('erro', 'sem internet pro PeerJS');
      var s = document.createElement('script');
      s.src = fontes[i];
      s.onload = function () { if (window.Peer) cb(); else tenta(i + 1); };
      s.onerror = function () { tenta(i + 1); };
      document.head.appendChild(s);
    };
    tenta(0);
  },
  opcoes: function () {
    var q = new URLSearchParams(location.search).get('peer');
    if (q) { var a = q.split(':'); return {host: a[0], port: +(a[1] || 9000), path: '/', secure: false, debug: 0}; }
    return {debug: 0};
  },
  ligar: function (c) {
    c.on('open', function () { TM.conns[c.peer] = c; TM.ev('conectou', c.peer); });
    c.on('data', function (d) { TM.fila.push(JSON.stringify({ev: 'dados', d: d, x: c.peer})); });
    c.on('close', function () { delete TM.conns[c.peer]; TM.ev('saiu', c.peer); });
    c.on('error', function () {});
  },
  hospedar: function (id) {
    if (!window.RTCPeerConnection) return TM.ev('erro', 'sem-webrtc');
    TM.carregar(function () {
      TM.peer = new Peer(id, TM.opcoes());
      TM.peer.on('open', function () { TM.ev('aberto', id); });
      TM.peer.on('connection', function (c) { TM.ligar(c); });
      TM.peer.on('error', function (e) { TM.ev('erro', e.type); });
    });
  },
  entrar: function (id) {
    if (!window.RTCPeerConnection) return TM.ev('erro', 'sem-webrtc');
    TM.carregar(function () {
      TM.peer = new Peer(undefined, TM.opcoes());
      TM.peer.on('open', function () { TM.ligar(TM.peer.connect(id, {reliable: true})); });
      TM.peer.on('error', function (e) { TM.ev('erro', e.type); });
    });
  },
  enviar: function (para, d) {
    if (para === '*') { for (var k in TM.conns) TM.conns[k].send(d); }
    else if (TM.conns[para]) TM.conns[para].send(d);
  },
  expulsar: function (id) { var c = TM.conns[id]; if (c) { delete TM.conns[id]; setTimeout(function () { try { c.close(); } catch (e) {} }, 400); } },
  puxar: function () { var f = TM.fila; TM.fila = []; return JSON.stringify(f); },
  fechar: function () { try { if (TM.peer) TM.peer.destroy(); } catch (e) {} TM.peer = null; TM.conns = {}; TM.fila = []; }
};
"""
