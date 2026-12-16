// Filtros e utilidades comuns (TV e Admin).
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'modelos.dart';

/// "Impressão digital" do PIN. O número em si nunca vai para a internet.
String hashPin(String pin) => sha256.convert(utf8.encode('mundo-do-guel:${pin.trim()}')).toString();

String semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = de.indexOf(c);
    b.write(i >= 0 ? para[i] : c);
  }
  return b.toString();
}

/// Motivo pelo qual o vídeo NÃO pode aparecer, ou null se pode.
String? motivoCorte(VideoItem v, RegrasParentais r, Set<String> bloqueados) {
  if (bloqueados.contains(v.id)) return 'Bloqueado';
  final d = v.duracaoSegundos;
  if (d > 0) {
    if (r.bloquearShorts && d <= 60) return 'Short';
    if (r.duracaoMinimaSegundos > 0 && d < r.duracaoMinimaSegundos) return 'Curto demais';
    if (r.duracaoMaximaSegundos > 0 && d > r.duracaoMaximaSegundos) return 'Longo demais';
  }
  final t = semAcento(v.titulo);
  if (r.bloquearShorts && t.contains('#shorts')) return 'Short';
  for (final p in r.palavrasBloqueadas) {
    final pp = semAcento(p.trim());
    if (pp.isNotEmpty && t.contains(pp)) return 'Palavra bloqueada: $p';
  }
  return null;
}

int _min(String hhmm) {
  final p = hhmm.split(':');
  if (p.length != 2) return -1;
  final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
  if (h == null || m == null) return -1;
  return h * 60 + m;
}

bool dentroDoHorario(RegrasParentais r, DateTime agora) {
  final ini = _min(r.horarioInicioPermitido), fim = _min(r.horarioFimPermitido);
  if (ini < 0 || fim < 0) return true;
  final n = agora.hour * 60 + agora.minute;
  return ini <= fim ? (n >= ini && n < fim) : (n >= ini || n < fim);
}

bool horaNoturna(RegrasParentais r, DateTime agora) {
  if (!r.gradeNoturnaAtiva) return false;
  final h = _min(r.horaNoturna);
  return h >= 0 && agora.hour * 60 + agora.minute >= h;
}

String diaHoje([DateTime? d]) {
  final a = d ?? DateTime.now();
  return '${a.year}-${a.month.toString().padLeft(2, '0')}-${a.day.toString().padLeft(2, '0')}';
}
