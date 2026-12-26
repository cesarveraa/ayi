import 'package:flutter/material.dart';

/// Los colores de la app de 2024: barras celestes, botones verdes y el logo menta.
abstract final class Estilo {
  static const verde = Color(0xFF00796B);
  static const menta = Color(0xFF3FCBAA);
  static const rojo = Color(0xFFC62828);
  static const _celeste = Color(0xFFB3E5FC);
  static const _celesteFuerte = Color(0xFF81D4FA);
  static const redondo = Radius.circular(30);

  static ThemeData claro() => _tema(
    ColorScheme.fromSeed(seedColor: verde, primary: verde, surface: Colors.white, onSurface: const Color(0xFF212121), error: rojo),
    barra: _celeste,
    abajo: _celesteFuerte,
    elegido: const Color(0xFF0D47A1),
  );

  static ThemeData oscuro() => _tema(
    ColorScheme.fromSeed(
      seedColor: verde,
      brightness: Brightness.dark,
      primary: const Color(0xFF26A69A),
      onPrimary: Colors.black,
      surface: const Color(0xFF212121),
    ),
    barra: Colors.black,
    abajo: Colors.black,
    elegido: const Color(0xFF64B5F6),
  );

  static ThemeData _tema(ColorScheme colores, {required Color barra, required Color abajo, required Color elegido}) {
    const letra = TextStyle(fontFamily: 'Dosis', fontWeight: FontWeight.w700, fontSize: 18);
    final sobreAbajo = colores.onSurface.withValues(alpha: .75);
    return ThemeData(
      fontFamily: 'Dosis',
      colorScheme: colores,
      scaffoldBackgroundColor: colores.surface,
      textTheme: const TextTheme(
        bodySmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        bodyMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, height: 1.3),
        bodyLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        titleMedium: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
      ).apply(bodyColor: colores.onSurface, displayColor: colores.onSurface, fontFamily: 'Dosis'),
      appBarTheme: AppBarTheme(backgroundColor: barra, foregroundColor: colores.onSurface, centerTitle: true, scrolledUnderElevation: 0),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: abajo,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.white.withValues(alpha: colores.brightness == Brightness.light ? .55 : .14),
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? elegido : sobreAbajo)),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => letra.copyWith(fontSize: 14, color: s.contains(WidgetState.selected) ? elegido : sobreAbajo)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: BorderSide(color: colores.outline),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: BorderSide(color: elegido, width: 3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(textStyle: letra, shape: const StadiumBorder(), minimumSize: const Size(64, 52)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: letra, minimumSize: const Size(48, 48)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// El logo de 2024: la A es un bus de frente.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.alto});

  final double alto;

  @override
  Widget build(BuildContext context) => Image.asset(
    'imagenes/logo.png',
    height: alto,
    semanticLabel: 'AYI',
    // El menta sobre celeste casi no se ve: en claro va en el verde de los botones.
    color: Theme.of(context).brightness == Brightness.light ? Estilo.verde : Estilo.menta,
  );
}

void avisar(BuildContext context, Object texto) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text('$texto')));
