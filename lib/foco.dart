// Item que o controle remoto (setas + OK) consegue escolher.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tema.dart';

class Focavel extends StatefulWidget {
  final Widget child;
  final VoidCallback? onSelect;
  final bool autofocus;
  final double raioBorda;
  final FocusNode? focusNode;
  final ValueChanged<bool>? onFoco;
  final bool circulo;
  const Focavel({super.key, required this.child, this.onSelect, this.autofocus = false, this.raioBorda = raio,
      this.focusNode, this.onFoco, this.circulo = false});
  @override
  State<Focavel> createState() => _FocavelState();
}

class _FocavelState extends State<Focavel> {
  bool _foco = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.gameButtonA): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.mediaPlayPause): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onSelect?.call();
          return null;
        }),
      },
      onShowFocusHighlight: (_) {},
      onFocusChange: (f) {
        setState(() => _foco = f);
        widget.onFoco?.call(f);
        if (f) {
          Scrollable.ensureVisible(context,
              alignment: 0.5, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
        }
      },
      child: GestureDetector(
        onTap: widget.onSelect, // só por garantia (TV de toque/mouse)
        child: AnimatedScale(
          scale: _foco ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 160),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              shape: widget.circulo ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: widget.circulo ? null : BorderRadius.circular(widget.raioBorda + 3),
              border: Border.all(color: _foco ? Cores.foco : Colors.transparent, width: 3),
              boxShadow: _foco
                  ? [BoxShadow(color: Cores.foco.withOpacity(0.55), blurRadius: 22, spreadRadius: 2)]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
