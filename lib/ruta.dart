import 'dart:math';

import 'ciudad.dart';

/// Un pedazo del viaje. Sin línea es una caminata, salvo en el taxi.
class Tramo {
  const Tramo(this.puntos, this.minutos, {this.linea, this.taxi = false});

  final List<Lugar> puntos;
  final double minutos;
  final Linea? linea;
  final bool taxi;

  bool get aPie => linea == null && !taxi;

  double get metros {
    var m = 0.0;
    for (var i = 1; i < puntos.length; i++) {
      m += puntos[i - 1].metrosA(puntos[i]);
    }
    return m;
  }
}

class Viaje {
  const Viaje({required this.nombre, required this.tramos, required this.bolivianos, required this.co2});

  final String nombre;
  final List<Tramo> tramos;
  final double bolivianos;

  /// Kilos por pasajero.
  final double co2;

  int get minutos => max(1, tramos.fold(0.0, (s, t) => s + t.minutos).round());

  double get metrosAPie => tramos.where((t) => t.aPie).fold(0.0, (s, t) => s + t.metros);
}

const _metrosPorMinutoAPie = 75.0;
const _maximoAPie = 1500.0;
const _maximoTransbordo = 400.0;

/// Cambiar de línea cuesta esfuerzo además de tiempo: solo se hace si ahorra más que esto.
const _molestia = 3.0;

/// Las calles no van en línea recta.
const _desvioTaxi = 1.35;

/// Compara las formas de llegar, de la más rápida a la más lenta.
List<Viaje> comparar(Ciudad c, Lugar desde, Lugar hasta) {
  final opciones = <Viaje>[];
  for (final tipo in [Tipo.teleferico, Tipo.bus, Tipo.minibus]) {
    final v = _viaje(c, tipo.nombre, desde, hasta, c.lineas.where((l) => l.tipo == tipo).toList());
    if (v != null) opciones.add(v);
  }
  final mixto = _viaje(c, 'Combinado', desde, hasta, c.lineas);
  if (mixto != null && {for (final t in mixto.tramos) ?t.linea?.tipo}.length > 1) opciones.add(mixto);

  final metros = desde.metrosA(hasta);
  if (metros <= _maximoAPie) {
    opciones.add(Viaje(nombre: 'A pie', tramos: [Tramo([desde, hasta], metros / _metrosPorMinutoAPie)], bolivianos: 0, co2: 0));
  }
  final taxi = c.tarifas[Tipo.taxi]!, km = metros * _desvioTaxi / 1000;
  opciones.add(Viaje(
    nombre: Tipo.taxi.nombre,
    tramos: [Tramo([desde, hasta], taxi.espera + km / taxi.kmh * 60, taxi: true)],
    bolivianos: max(taxi.primera, (taxi.porKm * km).roundToDouble()),
    co2: taxi.co2PorKm * km,
  ));
  return opciones..sort((a, b) => a.minutos.compareTo(b.minutos));
}

Viaje? _viaje(Ciudad c, String nombre, Lugar desde, Lugar hasta, List<Linea> lineas) {
  final tramos = _masRapido(c, desde, hasta, lineas);
  if (tramos == null) return null;
  var precio = 0.0, co2 = 0.0;
  final pagados = <Tipo>{};
  for (final t in tramos) {
    final tarifa = c.tarifas[t.linea?.tipo];
    if (tarifa == null) continue;
    precio += pagados.add(t.linea!.tipo) ? tarifa.primera : tarifa.transbordo;
    co2 += tarifa.co2PorKm * t.metros / 1000;
  }
  return Viaje(nombre: nombre, tramos: tramos, bolivianos: precio, co2: co2);
}

/// Dijkstra sobre «estar en la parada i de la línea l». Devuelve null si no se llega con esas líneas.
List<Tramo>? _masRapido(Ciudad c, Lugar desde, Lugar hasta, List<Linea> lineas) {
  final nodos = <(Linea, int)>[
    for (final l in lineas)
      for (var i = 0; i < l.paradas.length; i++) (l, i),
  ];
  Lugar lugar(int n) => nodos[n].$1.paradas[nodos[n].$2];
  double espera(int n) => c.tarifas[nodos[n].$1.tipo]!.espera;

  final costo = List.filled(nodos.length, double.infinity);
  final previo = List<int?>.filled(nodos.length, null);
  final listo = List.filled(nodos.length, false);
  for (var n = 0; n < nodos.length; n++) {
    final m = desde.metrosA(lugar(n));
    if (m <= _maximoAPie) costo[n] = m / _metrosPorMinutoAPie + espera(n);
  }

  while (true) {
    int? u;
    for (var n = 0; n < nodos.length; n++) {
      if (!listo[n] && costo[n].isFinite && (u == null || costo[n] < costo[u])) u = n;
    }
    if (u == null) break;
    listo[u] = true;
    final (linea, i) = nodos[u];
    for (var v = 0; v < nodos.length; v++) {
      if (listo[v]) continue;
      final (otra, j) = nodos[v];
      final m = lugar(u).metrosA(lugar(v));
      final double paso;
      if (identical(otra, linea)) {
        if ((i - j).abs() != 1) continue;
        paso = m / 1000 / c.tarifas[linea.tipo]!.kmh * 60;
      } else {
        if (m > _maximoTransbordo) continue;
        paso = m / _metrosPorMinutoAPie + espera(v) + _molestia;
      }
      if (costo[u] + paso < costo[v]) {
        costo[v] = costo[u] + paso;
        previo[v] = u;
      }
    }
  }

  int? fin;
  var mejor = double.infinity;
  for (var n = 0; n < nodos.length; n++) {
    final m = lugar(n).metrosA(hasta);
    final total = costo[n] + m / _metrosPorMinutoAPie;
    // Sin previo en la misma línea, solo se habría esperado para volver a caminar.
    final viajo = previo[n] != null && identical(nodos[previo[n]!].$1, nodos[n].$1);
    if (viajo && m <= _maximoAPie && total < mejor) {
      mejor = total;
      fin = n;
    }
  }
  if (fin == null) return null;

  final camino = <int>[];
  for (int? n = fin; n != null; n = previo[n]) {
    camino.insert(0, n);
  }
  final tramos = <Tramo>[];
  void caminar(Lugar a, Lugar b) {
    if (a.metrosA(b) > 1) tramos.add(Tramo([a, b], a.metrosA(b) / _metrosPorMinutoAPie));
  }

  caminar(desde, lugar(camino.first));
  for (var k = 0; k < camino.length;) {
    final linea = nodos[camino[k]].$1;
    var f = k;
    while (f + 1 < camino.length && identical(nodos[camino[f + 1]].$1, linea)) {
      f++;
    }
    final puntos = [for (var n = k; n <= f; n++) lugar(camino[n])];
    final t = Tramo(puntos, 0, linea: linea);
    tramos.add(Tramo(puntos, espera(camino[k]) + t.metros / 1000 / c.tarifas[linea.tipo]!.kmh * 60, linea: linea));
    caminar(puntos.last, f + 1 < camino.length ? lugar(camino[f + 1]) : hasta);
    k = f + 1;
  }
  return tramos;
}
