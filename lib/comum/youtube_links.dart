// Entende links do YouTube: canal (@handle, /channel/), playlist e vídeo.
enum TipoLink { canalHandle, canalId, playlist, video, nada }

class LinkYouTube {
  final TipoLink tipo;
  final String valor;
  const LinkYouTube(this.tipo, this.valor);
  @override
  String toString() => '$tipo:$valor';
}

LinkYouTube lerLink(String texto) {
  final m = RegExp(r'https?://\S+').firstMatch(texto);
  final bruto = (m?.group(0) ?? texto).trim();
  if (bruto.startsWith('@') && !bruto.contains(' ')) return LinkYouTube(TipoLink.canalHandle, bruto);
  Uri? u = Uri.tryParse(bruto.contains('://') ? bruto : 'https://$bruto');
  if (u == null || !(u.host.contains('youtube.com') || u.host.contains('youtu.be'))) {
    if (RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(bruto)) return LinkYouTube(TipoLink.video, bruto);
    return const LinkYouTube(TipoLink.nada, '');
  }
  final seg = u.pathSegments.where((s) => s.isNotEmpty).toList();
  if (u.host.contains('youtu.be') && seg.isNotEmpty) return LinkYouTube(TipoLink.video, seg.first);
  final v = u.queryParameters['v'];
  if (v != null && v.isNotEmpty) return LinkYouTube(TipoLink.video, v);
  if (seg.isNotEmpty && (seg.first == 'shorts' || seg.first == 'live' || seg.first == 'embed') && seg.length > 1) {
    return LinkYouTube(TipoLink.video, seg[1]);
  }
  final list = u.queryParameters['list'];
  if (list != null && list.isNotEmpty) return LinkYouTube(TipoLink.playlist, list);
  if (seg.isNotEmpty && seg.first.startsWith('@')) return LinkYouTube(TipoLink.canalHandle, Uri.decodeComponent(seg.first));
  if (seg.length > 1 && seg.first == 'channel') return LinkYouTube(TipoLink.canalId, seg[1]);
  if (seg.length > 1 && (seg.first == 'c' || seg.first == 'user')) return LinkYouTube(TipoLink.canalHandle, '@${seg[1]}');
  return const LinkYouTube(TipoLink.nada, '');
}
