import 'package:latlong2/latlong.dart';

import 'geo.dart';
import 'modelo.dart';

/// Buscador de lugares guardado en la app: funciona sin conexión y no envía lo que se escribe.
class Lugares {
  Lugares.leer(String texto) {
    for (final fila in texto.split('\n')) {
      final [nombre, tipo, orden, lat, lng] = switch (fila.split('\t')) {
        final p when p.length == 5 => p,
        _ => ['', '', '', '', ''],
      };
      if (nombre.isNotEmpty) _todos.add((' ${simple(nombre)}', int.parse(orden), Lugar(nombre, LatLng(double.parse(lat), double.parse(lng)), tipo)));
    }
  }

  static const _cerca = 400.0;
  final _todos = <(String, int, Lugar)>[];

  static String simple(String texto) {
    const con = 'áéíóúüñ', sin = 'aeiouun';
    final letras = texto.toLowerCase().split('').map((c) => con.contains(c) ? sin[con.indexOf(c)] : c).join();
    return letras.replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
  }

  List<Lugar> buscar(String texto) {
    final palabras = simple(texto).split(' ').where((p) => p.isNotEmpty).toList();
    if (palabras.isEmpty || texto.trim().length < 2) return [];
    final hallados = [
      for (final (nombre, orden, lugar) in _todos)
        if (palabras.every((p) => nombre.contains(' $p'))) (2 * orden + (nombre.startsWith(' ${palabras.first}') ? 0 : 1), nombre.length, lugar),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final h in hallados.take(8)) h.$3];
  }

  /// Un punto del mapa con nombre: el del lugar conocido más cercano.
  Lugar nombrar(LatLng punto) {
    Lugar? mejor;
    var peso = double.infinity, metros = double.infinity;
    for (final (_, orden, lugar) in _todos) {
      final m = metrosEntre(punto, lugar.punto);
      if (m * orden < peso) (mejor, peso, metros) = (lugar, m * orden, m);
    }
    if (mejor == null || metros > _cerca) return Lugar('Punto en el mapa', punto);
    return Lugar(metros < 40 ? mejor.nombre : 'Cerca de ${mejor.nombre}', punto, mejor.tipo);
  }
}
