import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'ciudad.dart';

/// Las líneas que dibujó la persona, guardadas en su dispositivo.
abstract final class Guardadas {
  static Future<List<Linea>> leer() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final l in p.getStringList('lineas') ?? const <String>[]) Linea.propiaDeJson(jsonDecode(l) as Map<String, dynamic>)];
    } catch (_) {
      return []; // Datos de otra versión.
    }
  }

  static Future<void> escribir(List<Linea> lineas) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('lineas', [for (final l in lineas) jsonEncode(l.aJson())]);
  }
}
