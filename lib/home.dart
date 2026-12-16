// Tela inicial da TV: mensagem, categorias, canais e fileiras de vídeos.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'comum/modelos.dart';
import 'dados.dart';
import 'foco.dart';
import 'pin.dart';
import 'player.dart';
import 'tema.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final d = Dados.eu;
  String _categoria = 'Todos';
  String? _canal;

  @override
  void initState() {
    super.initState();
    d.addListener(_mudou);
  }

  @override
  void dispose() {
    d.removeListener(_mudou);
    super.dispose();
  }

  void _mudou() {
    if (!mounted) return;
    if (_categoria != 'Todos' && !d.categoriasVisiveis.contains(_categoria)) _categoria = 'Todos';
    if (_canal != null && !d.canaisAtivos.any((c) => c.id == _canal)) _canal = null;
    setState(() {});
  }

  void _abrir(List<VideoItem> lista, int i) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Player(lista: lista, indice: i)));
  }

  @override
  Widget build(BuildContext context) {
    final trilhos = d.trilhos(categoria: _categoria, canalId: _canal);
    final cats = ['Todos', ...d.categoriasVisiveis];
    final canais = d.canaisAtivos;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_canal != null) {
          setState(() => _canal = null);
          return;
        }
        if (await pedirPin(context)) SystemNavigator.pop();
      },
      child: Scaffold(
        body: Container(
          decoration: fundoDegrade(),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(48, 24, 48, 48),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(color: Cores.amarelo, shape: BoxShape.circle),
                    child: const Icon(Icons.public_rounded, size: 50, color: Color(0xFF4CC9F0)),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Mundo do Guel',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.black45)),
                      Text(d.regras.mensagemBoasVindas,
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Cores.texto)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 22),
                FocusTraversalGroup(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(children: [
                      for (var i = 0; i < cats.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Focavel(
                            autofocus: i == 0,
                            onSelect: () => setState(() {
                              _categoria = cats[i];
                              _canal = null;
                            }),
                            child: _BotaoCategoria(cats[i], selecionado: _categoria == cats[i] && _canal == null),
                          ),
                        ),
                    ]),
                  ),
                ),
                if (canais.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  FocusTraversalGroup(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(children: [
                        for (final c in canais)
                          Padding(
                            padding: const EdgeInsets.only(right: 22),
                            child: Column(children: [
                              Focavel(
                                circulo: true,
                                onSelect: () => setState(() => _canal = _canal == c.id ? null : c.id),
                                child: _Avatar(c.thumbnailUrl, selecionado: _canal == c.id),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: 110,
                                child: Text(c.nome,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Cores.texto)),
                              ),
                            ]),
                          ),
                      ]),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (trilhos.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(
                      child: Text(
                        d.carregou ? 'Ainda não tem desenhos aqui.\nPeça para o papai ou a mamãe escolher!' : 'Carregando…',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Cores.texto),
                      ),
                    ),
                  ),
                for (final t in trilhos) _Fileira(trilho: t, abrir: _abrir),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _BotaoCategoria extends StatelessWidget {
  final String nome;
  final bool selecionado;
  const _BotaoCategoria(this.nome, {required this.selecionado});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
      decoration: BoxDecoration(
        color: coresCategoria[nome] ?? Cores.amarelo,
        borderRadius: BorderRadius.circular(raio),
        border: Border.all(color: selecionado ? Cores.texto : Colors.transparent, width: 2),
      ),
      child: Row(children: [
        Icon(iconesCategoria[nome] ?? Icons.star_rounded, size: 34, color: Cores.texto),
        const SizedBox(width: 10),
        Text(nome, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Cores.texto)),
      ]),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String url;
  final bool selecionado;
  const _Avatar(this.url, {required this.selecionado});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: selecionado ? Cores.texto : Colors.white, width: 4),
      ),
      child: ClipOval(
        child: url.isEmpty
            ? const Icon(Icons.tv_rounded, size: 50)
            : CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.tv_rounded)),
      ),
    );
  }
}

class _Fileira extends StatelessWidget {
  final Trilho trilho;
  final void Function(List<VideoItem>, int) abrir;
  const _Fileira({required this.trilho, required this.abrir});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(trilho.titulo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Cores.texto)),
        const SizedBox(height: 10),
        FocusTraversalGroup(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(children: [
              for (var i = 0; i < trilho.videos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Focavel(
                    onSelect: () => abrir(trilho.videos, i),
                    child: CartaoVideo(trilho.videos[i]),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class CartaoVideo extends StatelessWidget {
  final VideoItem v;
  final double largura;
  const CartaoVideo(this.v, {super.key, this.largura = 300});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: largura,
      decoration: BoxDecoration(color: Cores.card, borderRadius: BorderRadius.circular(raio)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(fit: StackFit.expand, children: [
            CachedNetworkImage(
              imageUrl: v.thumb,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: Cores.fundo1),
              errorWidget: (_, __, ___) => Container(color: Cores.fundo1, child: const Icon(Icons.movie_rounded, size: 48)),
            ),
            if (v.duracaoTexto.isNotEmpty)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                  child: Text(v.duracaoTexto, style: const TextStyle(color: Colors.white, fontSize: 14)),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: Text(v.titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, height: 1.2, fontWeight: FontWeight.w700, color: Cores.texto)),
        ),
      ]),
    );
  }
}
