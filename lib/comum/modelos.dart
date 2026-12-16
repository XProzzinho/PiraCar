// Modelos do Mundo do Guel (iguais nos dois apps: TV e Admin).
import 'package:cloud_firestore/cloud_firestore.dart';

const categorias = ['Músicas', 'Desenhos', 'Educativo', 'Histórias', 'Ninar'];

class Col {
  static const canais = 'canais_aprovados';
  static const bloqueados = 'videos_bloqueados';
  static const playlists = 'playlists_aprovadas';
  static const avulsos = 'videos_avulsos';
  static const historico = 'historico_assistido';
  static const cache = 'cache_videos';
  static const uso = 'uso_diario';
  static const config = 'config';
  static const privado = 'config_privado';
  static const admins = 'admins';
  static const sistema = 'sistema';
}

String _s(Object? v) => v == null ? '' : v.toString();
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
bool _b(Object? v, [bool padrao = false]) => v is bool ? v : padrao;
DateTime? _t(Object? v) => v is Timestamp ? v.toDate() : null;

class CanalAprovado {
  final String id, nome, handle, thumbnailUrl, uploadsPlaylistId, categoria;
  final bool ativo;
  final int ordem;
  final DateTime? adicionadoEm;
  CanalAprovado({required this.id, required this.nome, this.handle = '', this.thumbnailUrl = '',
      this.uploadsPlaylistId = '', this.categoria = 'Desenhos', this.ativo = true, this.ordem = 0, this.adicionadoEm});
  factory CanalAprovado.fromMap(String id, Map<String, dynamic> m) => CanalAprovado(
      id: id, nome: _s(m['nome']), handle: _s(m['handle']), thumbnailUrl: _s(m['thumbnailUrl']),
      uploadsPlaylistId: _s(m['uploadsPlaylistId']), categoria: _s(m['categoria']).isEmpty ? 'Desenhos' : _s(m['categoria']),
      ativo: _b(m['ativo'], true), ordem: _i(m['ordem']), adicionadoEm: _t(m['adicionadoEm']));
  Map<String, dynamic> toMap() => {
        'nome': nome, 'handle': handle, 'thumbnailUrl': thumbnailUrl, 'uploadsPlaylistId': uploadsPlaylistId,
        'categoria': categoria, 'ativo': ativo, 'ordem': ordem,
        'adicionadoEm': adicionadoEm == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(adicionadoEm!),
      };
}

class PlaylistAprovada {
  final String id, titulo, channelId, canalNome, thumbnailUrl, categoria;
  final bool ativo;
  PlaylistAprovada({required this.id, required this.titulo, this.channelId = '', this.canalNome = '',
      this.thumbnailUrl = '', this.categoria = 'Desenhos', this.ativo = true});
  factory PlaylistAprovada.fromMap(String id, Map<String, dynamic> m) => PlaylistAprovada(
      id: id, titulo: _s(m['titulo']), channelId: _s(m['channelId']), canalNome: _s(m['canalNome']),
      thumbnailUrl: _s(m['thumbnailUrl']), categoria: _s(m['categoria']).isEmpty ? 'Desenhos' : _s(m['categoria']),
      ativo: _b(m['ativo'], true));
  Map<String, dynamic> toMap() => {
        'titulo': titulo, 'channelId': channelId, 'canalNome': canalNome, 'thumbnailUrl': thumbnailUrl,
        'categoria': categoria, 'ativo': ativo,
      };
}

/// Um vídeo (avulso, do cache de um canal/playlist ou do histórico).
class VideoItem {
  final String id, titulo, channelId, canalNome, thumbnailUrl, categoria;
  final int duracaoSegundos;
  final bool ativo;
  final DateTime? publicadoEm;
  VideoItem({required this.id, required this.titulo, this.channelId = '', this.canalNome = '',
      this.thumbnailUrl = '', this.duracaoSegundos = 0, this.ativo = true, this.categoria = '', this.publicadoEm});
  String get thumb => thumbnailUrl.isNotEmpty ? thumbnailUrl : 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
  factory VideoItem.fromMap(String id, Map<String, dynamic> m) => VideoItem(
      id: id, titulo: _s(m['titulo']), channelId: _s(m['channelId']), canalNome: _s(m['canalNome']),
      thumbnailUrl: _s(m['thumbnailUrl']), duracaoSegundos: _i(m['duracaoSegundos']), ativo: _b(m['ativo'], true),
      categoria: _s(m['categoria']), publicadoEm: _t(m['publicadoEm']));
  Map<String, dynamic> toMap() => {
        'titulo': titulo, 'channelId': channelId, 'canalNome': canalNome, 'thumbnailUrl': thumbnailUrl,
        'duracaoSegundos': duracaoSegundos, 'ativo': ativo, 'categoria': categoria,
      };
  // formato curto usado dentro de cache_videos (uma lista num documento só)
  factory VideoItem.doCache(Map<String, dynamic> m) => VideoItem(
      id: _s(m['v']), titulo: _s(m['t']), channelId: _s(m['c']), canalNome: _s(m['cn']), thumbnailUrl: _s(m['th']),
      duracaoSegundos: _i(m['d']), publicadoEm: m['p'] is num ? DateTime.fromMillisecondsSinceEpoch(_i(m['p'])) : null);
  Map<String, dynamic> paraCache() => {
        'v': id, 't': titulo, 'c': channelId, 'cn': canalNome, 'th': thumbnailUrl, 'd': duracaoSegundos,
        if (publicadoEm != null) 'p': publicadoEm!.millisecondsSinceEpoch,
      };
  String get duracaoTexto {
    if (duracaoSegundos <= 0) return '';
    final h = duracaoSegundos ~/ 3600, m = (duracaoSegundos % 3600) ~/ 60, s = duracaoSegundos % 60;
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
  }
}

class VideoBloqueado {
  final String id, titulo, channelId, motivo;
  final DateTime? bloqueadoEm;
  VideoBloqueado({required this.id, this.titulo = '', this.channelId = '', this.motivo = '', this.bloqueadoEm});
  factory VideoBloqueado.fromMap(String id, Map<String, dynamic> m) => VideoBloqueado(
      id: id, titulo: _s(m['titulo']), channelId: _s(m['channelId']), motivo: _s(m['motivo']), bloqueadoEm: _t(m['bloqueadoEm']));
  Map<String, dynamic> toMap() => {
        'titulo': titulo, 'channelId': channelId, 'motivo': motivo, 'bloqueadoEm': FieldValue.serverTimestamp(),
      };
}

class HistoricoAssistido {
  final String docId, videoId, titulo, channelId, canalNome, thumbnailUrl;
  final DateTime? assistidoEm;
  final int duracaoAssistidaSegundos;
  HistoricoAssistido({this.docId = '', required this.videoId, this.titulo = '', this.channelId = '', this.canalNome = '',
      this.thumbnailUrl = '', this.assistidoEm, this.duracaoAssistidaSegundos = 0});
  factory HistoricoAssistido.fromMap(String id, Map<String, dynamic> m) => HistoricoAssistido(
      docId: id, videoId: _s(m['videoId']), titulo: _s(m['titulo']), channelId: _s(m['channelId']),
      canalNome: _s(m['canalNome']), thumbnailUrl: _s(m['thumbnailUrl']), assistidoEm: _t(m['assistidoEm']),
      duracaoAssistidaSegundos: _i(m['duracaoAssistidaSegundos']));
}

/// config/regras_parentais. Este documento é público (a TV lê sem login),
/// então NÃO guarda as chaves da API (ficam em config_privado/youtube) e o
/// PIN fica só como "hash" (impressão digital), nunca o número.
class RegrasParentais {
  final bool bloquearShorts;
  final int duracaoMinimaSegundos, duracaoMaximaSegundos, limiteDiarioMinutos;
  final List<String> palavrasBloqueadas;
  final String pinHash, horarioInicioPermitido, horarioFimPermitido, mensagemBoasVindas;
  final bool modoDormirAtivo;
  final bool gradeNoturnaAtiva;
  final String horaNoturna;
  final List<String> categoriasNoturnas;
  const RegrasParentais({
    this.bloquearShorts = true, this.duracaoMinimaSegundos = 65, this.duracaoMaximaSegundos = 2400,
    this.palavrasBloqueadas = const ['terror', 'susto', 'aranha', 'monstro', 'zumbi', 'sangue', 'creepypasta', 'briga'],
    this.pinHash = '', this.horarioInicioPermitido = '07:00', this.horarioFimPermitido = '20:30',
    this.modoDormirAtivo = false, this.limiteDiarioMinutos = 90,
    this.mensagemBoasVindas = 'Olá, Guel! O que vamos assistir hoje?',
    this.gradeNoturnaAtiva = false, this.horaNoturna = '19:00',
    this.categoriasNoturnas = const ['Histórias', 'Ninar'],
  });
  factory RegrasParentais.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const RegrasParentais();
    const p = RegrasParentais();
    List<String> l(Object? v, List<String> d) => v is List ? v.map((e) => e.toString()).toList() : d;
    return RegrasParentais(
      bloquearShorts: _b(m['bloquearShorts'], p.bloquearShorts),
      duracaoMinimaSegundos: m.containsKey('duracaoMinimaSegundos') ? _i(m['duracaoMinimaSegundos']) : p.duracaoMinimaSegundos,
      duracaoMaximaSegundos: m.containsKey('duracaoMaximaSegundos') ? _i(m['duracaoMaximaSegundos']) : p.duracaoMaximaSegundos,
      palavrasBloqueadas: l(m['palavrasBloqueadas'], p.palavrasBloqueadas),
      pinHash: _s(m['pinHash']),
      horarioInicioPermitido: _s(m['horarioInicioPermitido']).isEmpty ? p.horarioInicioPermitido : _s(m['horarioInicioPermitido']),
      horarioFimPermitido: _s(m['horarioFimPermitido']).isEmpty ? p.horarioFimPermitido : _s(m['horarioFimPermitido']),
      modoDormirAtivo: _b(m['modoDormirAtivo']),
      limiteDiarioMinutos: m.containsKey('limiteDiarioMinutos') ? _i(m['limiteDiarioMinutos']) : p.limiteDiarioMinutos,
      mensagemBoasVindas: _s(m['mensagemBoasVindas']).isEmpty ? p.mensagemBoasVindas : _s(m['mensagemBoasVindas']),
      gradeNoturnaAtiva: _b(m['gradeNoturnaAtiva']),
      horaNoturna: _s(m['horaNoturna']).isEmpty ? p.horaNoturna : _s(m['horaNoturna']),
      categoriasNoturnas: l(m['categoriasNoturnas'], p.categoriasNoturnas),
    );
  }
  Map<String, dynamic> toMap() => {
        'bloquearShorts': bloquearShorts, 'duracaoMinimaSegundos': duracaoMinimaSegundos,
        'duracaoMaximaSegundos': duracaoMaximaSegundos, 'palavrasBloqueadas': palavrasBloqueadas, 'pinHash': pinHash,
        'horarioInicioPermitido': horarioInicioPermitido, 'horarioFimPermitido': horarioFimPermitido,
        'modoDormirAtivo': modoDormirAtivo, 'limiteDiarioMinutos': limiteDiarioMinutos,
        'mensagemBoasVindas': mensagemBoasVindas, 'gradeNoturnaAtiva': gradeNoturnaAtiva,
        'horaNoturna': horaNoturna, 'categoriasNoturnas': categoriasNoturnas,
      };
}

/// config/comando_remoto: o celular dos pais manda, a TV obedece.
class ComandoRemoto {
  final String id, acao, videoId;
  ComandoRemoto({required this.id, required this.acao, this.videoId = ''});
  factory ComandoRemoto.fromMap(Map<String, dynamic>? m) =>
      ComandoRemoto(id: _s(m?['id']), acao: _s(m?['acao']), videoId: _s(m?['videoId']));
}
