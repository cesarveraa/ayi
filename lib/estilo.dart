import 'package:flutter/material.dart';

/// Colores de la app de 2024: pizarra y crema del logo, y el verde de sus botones.
abstract final class Estilo {
  static const pizarra = Color(0xFF4E5555);
  static const crema = Color(0xFFF3E8C4);
  static const verde = Color(0xFF00796B);
  static const tinta = Color(0xFF263238);

  static ThemeData tema() {
    const letra = TextStyle(fontFamily: 'Dosis', fontWeight: FontWeight.w700, fontSize: 19);
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return ThemeData(
      fontFamily: 'Dosis',
      colorScheme: ColorScheme.fromSeed(seedColor: verde, primary: verde, surface: Colors.white, onSurface: tinta),
      scaffoldBackgroundColor: Colors.white,
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, height: 1.3),
        bodyLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w500),
        titleLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ).apply(bodyColor: tinta, displayColor: tinta, fontFamily: 'Dosis'),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(textStyle: letra, shape: forma, minimumSize: const Size(48, 48))),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: letra, foregroundColor: verde, minimumSize: const Size(48, 48))),
      dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white),
    );
  }
}

/// El logo de Ayi: un bus de frente que también es una A.
class Logo extends StatelessWidget {
  const Logo({super.key, this.lado = 40});

  final double lado;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(lado), painter: const _Bus());
}

class _Bus extends CustomPainter {
  const _Bus();

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 100);
    final fondo = Paint()..color = Estilo.crema, bus = Paint()..color = Estilo.pizarra;
    c.drawRRect(RRect.fromLTRBR(0, 0, 100, 100, const Radius.circular(20)), fondo);
    c.drawRRect(
      RRect.fromLTRBAndCorners(16, 14, 84, 84, topLeft: const Radius.circular(16), topRight: const Radius.circular(16)),
      bus,
    );
    for (final r in const [Rect.fromLTRB(39, 19, 61, 24), Rect.fromLTRB(29, 28, 71, 31), Rect.fromLTRB(29, 34, 71, 49), Rect.fromLTRB(29, 61, 71, 85), Rect.fromLTRB(16, 74, 84, 76)]) {
      c.drawRect(r, fondo);
    }
    for (final x in [22.5, 77.5]) {
      c.drawCircle(Offset(x, 55), 3.6, fondo);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 81), width: 13, height: 10), const Radius.circular(2.5)), bus);
    }
  }

  @override
  bool shouldRepaint(_Bus v) => false;
}
