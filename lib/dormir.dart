// "Os desenhos foram dormir": céu estrelado, sem nada para apertar.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'pin.dart';

class TelaDormir extends StatelessWidget {
  final String motivo;
  const TelaDormir({super.key, required this.motivo});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await pedirPin(context)) SystemNavigator.pop();
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: const Color(0xFF0B1033),
          body: Stack(fit: StackFit.expand, children: [
            CustomPaint(painter: _Ceu()),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.nightlight_round, size: 120, color: Color(0xFFFFE9A8)),
                const SizedBox(height: 24),
                const Text('Os desenhos foram dormir, Guel!',
                    style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 10),
                const Text('Amanhã tem mais.', style: TextStyle(fontSize: 30, color: Color(0xFFCFD8FF))),
                const SizedBox(height: 30),
                Text(
                  motivo == 'limite'
                      ? 'O tempo de hoje acabou'
                      : motivo == 'horario'
                          ? 'Fora do horário de assistir'
                          : '',
                  style: const TextStyle(fontSize: 16, color: Color(0x88FFFFFF)),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Ceu extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(7);
    final p = Paint();
    for (var i = 0; i < 160; i++) {
      p.color = Colors.white.withOpacity(0.3 + r.nextDouble() * 0.7);
      canvas.drawCircle(Offset(r.nextDouble() * size.width, r.nextDouble() * size.height), 0.6 + r.nextDouble() * 2.2, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
