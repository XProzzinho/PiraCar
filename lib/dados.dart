// Tudo o que a TV precisa, ouvido do Firestore em tempo real.
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'comum/modelos.dart';
import 'comum/regras_util.dart';

/// Uma "fileira" da tela inicial.
class Trilho {
  final String titulo, categoria, canalId, imagem;
  final List<VideoItem> videos;
  Trilho(this.titulo, this.videos, {this.categoria = '', this.canalId = '', this.imagem = ''});
}

class Dados extends ChangeNotifier {
  Dados._();
  static final Dados eu = Dados._();
  final _db = FirebaseFirestore.instance;
  final List<StreamSubscription> _subs = [];

  RegrasParentais regras = const RegrasParentais();
  List<CanalAprovado> canais = [];
  List<PlaylistAprovada> playlists = [];
  List<VideoItem> avulsos = [];
  Set<String> bloqueados = {};
  Map<String, List<VideoItem>> cache = {};
  int segundosHoje = 0;
  bool carregou = false;
  String _dia = diaHoje();
  StreamSubscription? _usoSub;
  Timer? _relogio;

  final _comandos = StreamController<ComandoRemoto>.broadcast();
  Stream<ComandoRemoto> get comandos => _comandos.stream;
  String? _ultimoComando;

  void iniciar() {
    if (_subs.isNotEmpty) return;
    _subs.add(_db.collection(Col.config).doc('regras_parentais').snapshots().listen((s) {
      regras = RegrasParentais.fromMap(s.data());
      carregou = true;
      notifyListeners();
    }, onError: (_) {}));
    _subs.add(_db.collection(Col.canais).snapshots().listen((s) {
      canais = s.docs.map((d) => CanalAprovado.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.ordem.compareTo(b.ordem));
      notifyListeners();
    }, onError: (_) {}));
    _subs.add(_db.collection(Col.playlists).snapshots().listen((s) {
      playlists = s.docs.map((d) => PlaylistAprovada.fromMap(d.id, d.data())).toList();
      notifyListeners();
    }, onError: (_) {}));
    _subs.add(_db.collection(Col.avulsos).snapshots().listen((s) {
      avulsos = s.docs.map((d) => VideoItem.fromMap(d.id, d.data())).toList();
      notifyListeners();
    }, onError: (_) {}));
    _subs.add(_db.collection(Col.bloqueados).snapshots().listen((s) {
      bloqueados = s.docs.map((d) => d.id).toSet();
      notifyListeners();
    }, onError: (_) {}));
    _subs.add(_db.collection(Col.cache).snapshots().listen((s) {
      cache = {
        for (final d in s.docs)
          d.id: ((d.data()['itens'] as List?) ?? const [])
              .whereType<Map>()
              .map((m) => VideoItem.doCache(Map<String, dynamic>.from(m)))
              .toList()
      };
      notifyListeners();
    }, onError: (_) {}));
    _subs.add(_db.collection(Col.config).doc('comando_remoto').snapshots().listen((s) {
      final c = ComandoRemoto.fromMap(s.data());
      final primeiro = _ultimoComando == null;
      _ultimoComando = c.id;
      // o comando que já estava lá quando a TV ligou não vale
      if (!primeiro && c.id.isNotEmpty) _comandos.add(c);
    }, onError: (_) {}));
    _ouvirUso();
    _relogio = Timer.periodic(const Duration(seconds: 30), (_) {
      if (diaHoje() != _dia) _ouvirUso();
      notifyListeners(); // reavalia horário permitido
    });
  }

  void _ouvirUso() {
    _dia = diaHoje();
    _usoSub?.cancel();
    segundosHoje = 0;
    _usoSub = _db.collection(Col.uso).doc(_dia).snapshots().listen((s) {
      final v = s.data()?['segundos'];
      segundosHoje = v is num ? v.toInt() : 0;
      notifyListeners();
    }, onError: (_) {});
  }

  /// Soma tempo assistido hoje.
  Future<void> somarUso(int segundos) async {
    try {
      await _db.collection(Col.uso).doc(diaHoje()).set({'segundos': FieldValue.increment(segundos)}, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Motivo da tela de dormir, ou null se pode assistir.
  String? get motivoDormir {
    if (!carregou) return null;
    if (regras.modoDormirAtivo) return 'modo';
    if (!dentroDoHorario(regras, DateTime.now())) return 'horario';
    if (regras.limiteDiarioMinutos > 0 && segundosHoje >= regras.limiteDiarioMinutos * 60) return 'limite';
    return null;
  }

  bool podeVer(VideoItem v) => motivoCorte(v, regras, bloqueados) == null;

  Set<String> get _categoriasDaHora {
    if (horaNoturna(regras, DateTime.now())) return regras.categoriasNoturnas.toSet();
    return categorias.toSet();
  }

  List<String> get categoriasVisiveis => categorias.where(_categoriasDaHora.contains).toList();

  List<CanalAprovado> get canaisAtivos =>
      canais.where((c) => c.ativo && _categoriasDaHora.contains(c.categoria)).toList();

  /// O vídeo ainda pode tocar? (canal desligado, bloqueio novo...)
  bool aindaPermitido(VideoItem v) {
    if (!podeVer(v)) return false;
    if (v.channelId.isEmpty) return true;
    final c = canais.where((c) => c.id == v.channelId).toList();
    if (c.isNotEmpty && !c.first.ativo) {
      // canal desligado: só continua se o vídeo foi liberado sozinho ou por playlist ativa
      final avulso = avulsos.any((a) => a.id == v.id && a.ativo);
      return avulso;
    }
    return true;
  }

  List<Trilho> trilhos({String categoria = 'Todos', String? canalId}) {
    final cats = _categoriasDaHora;
    bool catOk(String c) => (categoria == 'Todos' ? cats.contains(c) : c == categoria) && cats.contains(c);
    final out = <Trilho>[];
    if (canalId == null) {
      final esc = avulsos.where((v) => v.ativo && catOk(v.categoria.isEmpty ? 'Desenhos' : v.categoria) && podeVer(v)).toList();
      if (esc.isNotEmpty) out.add(Trilho('Escolhidos para você', esc));
    }
    for (final c in canaisAtivos) {
      if (canalId != null && c.id != canalId) continue;
      if (!catOk(c.categoria)) continue;
      final vs = (cache[c.id] ?? const <VideoItem>[]).where(podeVer).toList()
        ..sort((a, b) => (b.publicadoEm ?? DateTime(2000)).compareTo(a.publicadoEm ?? DateTime(2000)));
      if (vs.isNotEmpty) out.add(Trilho(c.nome, vs, categoria: c.categoria, canalId: c.id, imagem: c.thumbnailUrl));
    }
    for (final p in playlists) {
      if (!p.ativo || !catOk(p.categoria)) continue;
      if (canalId != null && p.channelId != canalId) continue;
      final vs = (cache[p.id] ?? const <VideoItem>[]).where(podeVer).toList();
      if (vs.isNotEmpty) out.add(Trilho(p.titulo, vs, categoria: p.categoria, imagem: p.thumbnailUrl));
    }
    return out;
  }

  /// Grava/atualiza o histórico. Devolve o id do registro.
  Future<String?> registrarHistorico(VideoItem v, {String? docId, int segundos = 0}) async {
    try {
      final dados = {
        'videoId': v.id, 'titulo': v.titulo, 'channelId': v.channelId, 'canalNome': v.canalNome,
        'thumbnailUrl': v.thumb, 'assistidoEm': FieldValue.serverTimestamp(), 'duracaoAssistidaSegundos': segundos,
      };
      if (docId == null) {
        final r = await _db.collection(Col.historico).add(dados);
        return r.id;
      }
      await _db.collection(Col.historico).doc(docId).set(dados);
      return docId;
    } catch (_) {
      return docId;
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _usoSub?.cancel();
    _relogio?.cancel();
    super.dispose();
  }
}
