import 'dart:convert';
import 'dart:io';

import 'package:ayi/geo.dart';
import 'package:ayi/lugares.dart';
import 'package:ayi/modelo.dart';
import 'package:ayi/red.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

/// Un punto a tantos metros al este y al norte de una esquina de referencia.
LatLng punto(double este, double norte) => LatLng(-16.5 + norte / 111320, -68.13 + este / 106740);

Recorrido linea(String nombre, LatLng a, LatLng b, {Modo modo = Modo.minibus, int partes = 50}) => Recorrido(nombre, modo, 'Ida', [
  for (var i = 0; i <= partes; i++) LatLng(a.latitude + (b.latitude - a.latitude) * i / partes, a.longitude + (b.longitude - a.longitude) * i / partes),
]);

void main() {
  final tarifas = Tarifas(jsonDecode(File('datos/tarifas.json').readAsStringSync()) as Map<String, dynamic>);
  final red = Red([
    linea('A', punto(0, 0), punto(5000, 0)),
    linea('B', punto(5000, 100), punto(5000, 5000)),
    linea('Roja', punto(0, 0), punto(0, 5000), modo: Modo.teleferico, partes: 5),
  ], tarifas);
  final todos = Modo.conLineas.toSet();
  List<String> lineas(Viaje v) => [for (final t in v.tramos) ?t.linea];

  test('llega con una línea', () {
    final [v, ...] = red.buscar(punto(0, 50), punto(4000, 50), todos);
    expect(lineas(v), ['A']);
    expect([for (final t in v.tramos) t.modo], [null, Modo.minibus, null]);
    expect(v.tramos[1].metros, closeTo(4000, 150));
    expect(v.bolivianos, 3);
  });

  test('combina dos líneas caminando entre ellas', () {
    expect(lineas(red.buscar(punto(0, 0), punto(5000, 4500), todos).first), ['A', 'B']);
  });

  test('respeta el sentido y el transporte elegido', () {
    expect(red.buscar(punto(4000, 0), punto(0, 0), todos), isEmpty);
    expect(red.buscar(punto(0, 0), punto(4000, 0), {Modo.teleferico}), isEmpty);
    expect(lineas(red.buscar(punto(0, 0), punto(0, 4000), {Modo.teleferico}).first), ['Roja']);
  });

  test('ofrece caminar si es cerca', () {
    expect(red.buscar(punto(0, 0), punto(300, 0), todos).first.modos, isEmpty);
  });

  test('el taxi cobra un mínimo y después por kilómetro', () {
    expect(red.buscar(punto(0, 0), punto(500, 0), {Modo.taxi}).single.bolivianos, 10);
    final largo = red.buscar(punto(0, 0), punto(6000, 0), {Modo.taxi}).single;
    expect(largo.bolivianos, (largo.metros / 1000 * 5).round());
  });

  test('una línea registrada entra en la búsqueda, en sus dos sentidos', () {
    Linea registrada(String sentido, {bool vigente = true, Modo modo = Modo.minibus}) =>
        Linea(nombre: 'Nueva', modo: modo, sindicato: '', sentido: sentido, vigente: vigente, paradas: [Lugar('', punto(0, 0)), Lugar('', punto(3000, 0))]);
    List<Viaje> buscar(Linea l, LatLng a, LatLng b) => Red.con([], [l], tarifas).buscar(a, b, todos);
    final ida = (punto(0, 0), punto(3000, 0));
    expect(buscar(registrada('Ida'), ida.$1, ida.$2), hasLength(1));
    expect(buscar(registrada('Ida'), ida.$2, ida.$1), isEmpty);
    expect(buscar(registrada('Vuelta'), ida.$1, ida.$2), hasLength(1));
    expect(buscar(registrada('Ida y vuelta'), ida.$2, ida.$1), hasLength(1));
    expect(buscar(registrada('Ida', vigente: false), ida.$1, ida.$2), isEmpty);
    // Al minibús se sube a medio camino; al teleférico solo en las estaciones.
    expect(buscar(registrada('Ida'), punto(1500, 0), ida.$2), hasLength(1));
    expect(buscar(registrada('Ida', modo: Modo.teleferico), punto(1500, 0), ida.$2), isEmpty);
  });

  test('coincide con lo que calcula el servidor', () {
    // Respuestas de POST /viajes con la misma red de ejemplo.
    final casos = jsonDecode(File('test/servidor.json').readAsStringSync()) as List;
    final ejemplo = jsonDecode(File('datos/red_ejemplo.json').readAsStringSync()) as Map<String, dynamic>;
    final red = Red([for (final r in ejemplo['recorridos'] as List) Recorrido.deJson(r as Map<String, dynamic>)], tarifas);
    for (final c in casos) {
      LatLng p(String clave) => LatLng((c[clave][0] as num).toDouble(), (c[clave][1] as num).toDouble());
      final aqui = red.buscar(p('origen'), p('destino'), {for (final m in c['modos'] as List) Modo.values.byName(m as String)});
      final alla = [for (final v in c['viajes'] as List) Viaje.deJson(v as Map<String, dynamic>)];
      expect([for (final v in aqui) lineas(v)], [for (final v in alla) lineas(v)], reason: '$c');
      for (final (i, v) in aqui.indexed) {
        expect(v.minutos, closeTo(alla[i].minutos, 1));
        expect(v.bolivianos, alla[i].bolivianos);
        expect(v.co2, closeTo(alla[i].co2, .01));
        expect(v.metros, closeTo(alla[i].metros, 30));
      }
    }
  });

  group('lugares', () {
    final lugares = Lugares.leer(File('datos/lugares.tsv').readAsStringSync());

    test('busca sin tildes ni mayúsculas', () {
      expect(lugares.buscar('PLAZA espana').first.nombre, 'Plaza España');
      expect(lugares.buscar('zzzz'), isEmpty);
      expect(lugares.buscar(' '), isEmpty);
    });

    test('pone nombre a un punto del mapa', () {
      final plaza = lugares.buscar('plaza murillo').first;
      expect(lugares.nombrar(plaza.punto).nombre, plaza.nombre);
      expect(lugares.nombrar(const LatLng(0, 0)).nombre, 'Punto en el mapa');
    });
  });

  test('escribe las distancias y los precios', () {
    expect([enMetros(84), enMetros(1540), enBolivianos(3), enBolivianos(3.5)], ['80 m', '1,5 km', 'Bs 3', 'Bs 3,50']);
  });
}
