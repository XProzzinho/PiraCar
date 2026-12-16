import 'package:flutter/material.dart';

class Cores {
  static const fundo1 = Color(0xFFBDE0FE); // azul bebê
  static const fundo2 = Color(0xFFE2CFEA); // lilás
  static const card = Colors.white;
  static const texto = Color(0xFF2B2D42);
  static const foco = Color(0xFFFFC300); // dourado do foco
  static const rosa = Color(0xFFFFAFCC);
  static const verde = Color(0xFFB9FBC0);
  static const amarelo = Color(0xFFFFF1A8);
  static const laranja = Color(0xFFFFD6A5);
}

const raio = 24.0;

const coresCategoria = {
  'Todos': Cores.amarelo,
  'Músicas': Cores.rosa,
  'Desenhos': Color(0xFFA0C4FF),
  'Educativo': Cores.verde,
  'Histórias': Cores.laranja,
  'Ninar': Color(0xFFCDB4DB),
};

const iconesCategoria = {
  'Todos': Icons.star_rounded,
  'Músicas': Icons.music_note_rounded,
  'Desenhos': Icons.brush_rounded,
  'Educativo': Icons.school_rounded,
  'Histórias': Icons.auto_stories_rounded,
  'Ninar': Icons.nightlight_round,
};

BoxDecoration fundoDegrade() => const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Cores.fundo1, Cores.fundo2]),
    );
