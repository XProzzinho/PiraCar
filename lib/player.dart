// Player em tela cheia: só o vídeo escolhido, sem sair para o YouTube.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'comum/modelos.dart';
import 'dados.dart';
import 'foco.dart';
import 'home.dart' show CartaoVideo;
import 'tema.dart';

const _base = 'https://mundodoguel.app/';

const _html = '''
<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;background:#000;width:100%;height:100%;overflow:hidden}#p{width:100%;height:100%}</style></head>
<body><div id="p"></div>
<script>
var player=null,pronto=false,fila=null;
var tag=document.createElement('script');tag.src='https://www.youtube.com/iframe_api';document.head.appendChild(tag);
function onYouTubeIframeAPIReady(){
  player=new YT.Player('p',{width:'100%',height:'100%',
    playerVars:{autoplay:1,controls:0,disablekb:1,fs:0,playsinline:1,rel:0,iv_load_policy:3,modestbranding:1,origin:location.origin},
    events:{
      onReady:function(){pronto=true;App.postMessage('pronto');if(fila){load(fila);fila=null;}},
      onStateChange:function(e){App.postMessage('estado:'+e.data);},
      onError:function(e){App.postMessage('erro:'+e.data);}
    }});
}
function load(id){if(!pronto){fila=id;return;}player.loadVideoById({videoId:id});}
function play(){if(pronto)player.playVideo();}
function pause(){if(pronto)player.pauseVideo();}
function toggle(){if(!pronto)return;if(player.getPlayerState()==1)player.pauseVideo();else player.playVideo();}
function pulo(s){if(!pronto)return;var t=player.getCurrentTime()+s;if(t<0)t=0;player.seekTo(t,true);}
function parar(){if(pronto)player.stopVideo();}
</script></body></html>
''';

class Player extends StatefulWidget {
  final List<VideoItem> lista;
  final int indice;
  const Player({super.key, required this.lista, required this.indice});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  final d = Dados.eu;
  late final WebViewController _web;
  final _focoPlayer = FocusNode();
  late int _i = widget.indice;
  int _estado = -1;
  bool _gaveta = false;
  DateTime? _ultimoVoltar;
  String? _aviso;
  Timer? _avisoTimer, _contador;
  String? _historicoId;
  int _segundosVideo = 0;
  StreamSubscription? _cmd;
  bool _saindo = false;

  VideoItem get _atual => widget.lista[_i];

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('App', onMessageReceived: (m) => _msg(m.message))
      ..setNavigationDelegate(NavigationDelegate(
        // nada de sair do player: links, canal, termos, sugestões...
        onNavigationRequest: (r) =>
            r.isMainFrame && !r.url.startsWith(_base) ? NavigationDecision.prevent : NavigationDecision.navigate,
      ));
    final p = _web.platform;
    if (p is AndroidWebViewController) p.setMediaPlaybackRequiresUserGesture(false);
    _web.loadHtmlString(_html, baseUrl: _base);
    _carregar();
    d.addListener(_conferir);
    _cmd = d.comandos.listen(_comando);
    _contador = Timer.periodic(const Duration(seconds: 15), (_) => _contar());
  }

  void _carregar() {
    _segundosVideo = 0;
    _historicoId = null;
    _web.runJavaScript("load('${_atual.id}')");
    d.registrarHistorico(_atual).then((id) => _historicoId = id);
  }

  void _contar() {
    if (_estado != 1) return;
    _segundosVideo += 15;
    d.somarUso(15);
    d.registrarHistorico(_atual, docId: _historicoId, segundos: _segundosVideo);
  }

  void _msg(String m) {
    if (m.startsWith('estado:')) {
      final e = int.tryParse(m.substring(7)) ?? -1;
      setState(() => _estado = e);
      if (e == 0) _proximo();
    } else if (m.startsWith('erro:')) {
      _mostrarAviso('Esse vídeo não abriu');
      Future.delayed(const Duration(seconds: 2), _proximo);
    }
  }

  void _proximo() {
    if (!mounted || _saindo) return;
    for (var j = _i + 1; j < widget.lista.length; j++) {
      if (d.aindaPermitido(widget.lista[j])) {
        setState(() => _i = j);
        _carregar();
        return;
      }
    }
    _sair();
  }

  void _trocar(int j) {
    setState(() {
      _i = j;
      _gaveta = false;
    });
    _carregar();
    _focoPlayer.requestFocus();
  }

  void _conferir() {
    if (!mounted || _saindo) return;
    if (d.motivoDormir != null) return; // a tela de dormir assume
    if (!d.aindaPermitido(_atual)) {
      _web.runJavaScript('parar()');
      _sair();
    }
  }

  void _comando(ComandoRemoto c) {
    switch (c.acao) {
      case 'pausar':
        _web.runJavaScript('pause()');
      case 'tocar':
        _web.runJavaScript('play()');
      case 'avancar':
        _web.runJavaScript('pulo(10)');
      case 'voltar':
        _web.runJavaScript('pulo(-10)');
      case 'parar':
        _web.runJavaScript('parar()');
        _sair();
    }
  }

  void _sair() {
    if (_saindo || !mounted) return;
    _saindo = true;
    Navigator.of(context).maybePop();
  }

  void _mostrarAviso(String t) {
    _avisoTimer?.cancel();
    setState(() => _aviso = t);
    _avisoTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _aviso = null);
    });
  }

  KeyEventResult _tecla(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.select || k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.mediaPlayPause ||
        k == LogicalKeyboardKey.numpadEnter) {
      _web.runJavaScript('toggle()');
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.mediaFastForward) {
      _web.runJavaScript('pulo(10)');
      _mostrarAviso('+10 segundos');
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.mediaRewind) {
      _web.runJavaScript('pulo(-10)');
      _mostrarAviso('−10 segundos');
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowDown) {
      setState(() => _gaveta = true);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowUp) return KeyEventResult.handled;
    return KeyEventResult.ignored;
  }

  void _voltar() {
    if (_gaveta) {
      setState(() => _gaveta = false);
      _focoPlayer.requestFocus();
      return;
    }
    final agora = DateTime.now();
    if (_ultimoVoltar != null && agora.difference(_ultimoVoltar!) < const Duration(milliseconds: 1500)) {
      _sair();
    } else {
      _ultimoVoltar = agora;
      _mostrarAviso('Aperte voltar de novo para sair');
    }
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    d.removeListener(_conferir);
    _cmd?.cancel();
    _contador?.cancel();
    _avisoTimer?.cancel();
    _focoPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final proximos = <int>[
      for (var j = 0; j < widget.lista.length; j++)
        if (j != _i && d.aindaPermitido(widget.lista[j])) j
    ];
    return PopScope(
      canPop: _saindo,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          // o vídeo não recebe foco nem toque: quem manda é o controle
          ExcludeFocus(child: IgnorePointer(child: WebViewWidget(controller: _web))),
          Focus(autofocus: true, focusNode: _focoPlayer, onKeyEvent: _tecla, child: const SizedBox.expand()),
          if (_estado == 2)
            const Center(child: Icon(Icons.pause_circle_filled_rounded, size: 140, color: Colors.white70)),
          if (_estado == -1 || _estado == 3)
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          if (_aviso != null)
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(raio)),
                  child: Text(_aviso!, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          if (_gaveta)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(40, 20, 40, 30),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87]),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  const Text('Próximos', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  if (proximos.isEmpty)
                    Focus(
                      autofocus: true,
                      child: const Text('Não tem mais vídeos aqui', style: TextStyle(color: Colors.white70, fontSize: 18)),
                    ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(children: [
                      for (var n = 0; n < proximos.length; n++)
                        Padding(
                          padding: const EdgeInsets.only(right: 18),
                          child: Focavel(
                            autofocus: n == 0,
                            onSelect: () => _trocar(proximos[n]),
                            child: CartaoVideo(widget.lista[proximos[n]], largura: 240),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}
