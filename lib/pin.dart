// Teclado numérico na tela, usado com as setas do controle.
import 'package:flutter/material.dart';
import 'comum/regras_util.dart';
import 'dados.dart';
import 'foco.dart';
import 'tema.dart';

/// Pede o PIN dos pais. Sem PIN cadastrado, vale 1234.
Future<bool> pedirPin(BuildContext context) async {
  final ok = await showDialog<bool>(context: context, barrierDismissible: true, builder: (_) => const _PinDialog());
  return ok == true;
}

class _PinDialog extends StatefulWidget {
  const _PinDialog();
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  String _pin = '';
  bool _erro = false;

  void _tecla(String t) {
    setState(() {
      _erro = false;
      if (t == '⌫') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (t == 'OK') {
        final salvo = Dados.eu.regras.pinHash.isEmpty ? hashPin('1234') : Dados.eu.regras.pinHash;
        if (hashPin(_pin) == salvo) {
          Navigator.pop(context, true);
        } else {
          _erro = true;
          _pin = '';
        }
      } else if (_pin.length < 8) {
        _pin += t;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const teclas = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '⌫', '0', 'OK'];
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(raio)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 340,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Só para os papais', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Cores.texto)),
            const SizedBox(height: 6),
            Text(_erro ? 'PIN errado, tente de novo' : 'Digite o PIN',
                style: TextStyle(fontSize: 16, color: _erro ? Colors.red : Colors.black54)),
            const SizedBox(height: 14),
            Text(_pin.isEmpty ? '— — — —' : '●' * _pin.length,
                style: const TextStyle(fontSize: 30, letterSpacing: 6, color: Cores.texto)),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
              children: [
                for (var i = 0; i < teclas.length; i++)
                  Focavel(
                    autofocus: i == 0,
                    raioBorda: 16,
                    onSelect: () => _tecla(teclas[i]),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: teclas[i] == 'OK' ? Cores.verde : Cores.fundo1,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(teclas[i],
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Cores.texto)),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}
