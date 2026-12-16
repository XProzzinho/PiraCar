import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'comum/firebase_conf.dart';
import 'comum/modelos.dart';
import 'dados.dart';
import 'dormir.dart';
import 'home.dart';
import 'player.dart';
import 'tema.dart';

final navegador = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  var ok = false;
  try {
    ok = await iniciarFirebase();
    if (ok) {
      FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
      Dados.eu.iniciar();
      Dados.eu.comandos.listen(_abrirPeloCelular);
    }
  } catch (_) {
    ok = false;
  }
  runApp(MundoDoGuelTV(configurado: ok));
}

/// O celular dos pais mandou abrir um vídeo.
void _abrirPeloCelular(ComandoRemoto c) {
  if (c.acao != 'abrir' || c.videoId.isEmpty) return;
  final d = Dados.eu;
  VideoItem? v;
  for (final x in [...d.avulsos, ...d.cache.values.expand((e) => e)]) {
    if (x.id == c.videoId) {
      v = x;
      break;
    }
  }
  v ??= VideoItem(id: c.videoId, titulo: '');
  if (!d.podeVer(v)) return;
  final nav = navegador.currentState;
  if (nav == null) return;
  nav.popUntil((r) => r.isFirst);
  nav.push(MaterialPageRoute(builder: (_) => Player(lista: [v!], indice: 0)));
}

class MundoDoGuelTV extends StatelessWidget {
  final bool configurado;
  const MundoDoGuelTV({super.key, required this.configurado});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mundo do Guel',
      debugShowCheckedModeBanner: false,
      navigatorKey: navegador,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFA0C4FF),
        fontFamily: 'sans-serif',
        scaffoldBackgroundColor: Cores.fundo1,
      ),
      shortcuts: {
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.select): const ActivateIntent(),
      },
      builder: (context, child) {
        if (!configurado) return const _SemFirebase();
        return ListenableBuilder(
          listenable: Dados.eu,
          builder: (context, _) {
            final m = Dados.eu.motivoDormir;
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 1500),
              child: m != null ? TelaDormir(key: const ValueKey('dormir'), motivo: m) : KeyedSubtree(key: const ValueKey('app'), child: child!),
            );
          },
        );
      },
      home: const Home(),
    );
  }
}

class _SemFirebase extends StatelessWidget {
  const _SemFirebase();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: fundoDegrade(),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(60),
        child: const Text(
          'Mundo do Guel ainda não está ligado ao Firebase.\n'
          'Coloque o arquivo google-services.json no repositório e gere o app de novo.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Cores.texto),
        ),
      ),
    );
  }
}
