import 'dart:io';

import 'package:ayi/ciudad.dart';
import 'package:ayi/ruta.dart';
import 'package:flutter_test/flutter_test.dart';

String _json(String lineas) => '''
{"tamano":9000,"paradas":[{"nombre":"P","x":0,"y":0},{"nombre":"Q","x":3000,"y":0},{"nombre":"R","x":6000,"y":0},{"nombre":"S","x":3000,"y":3000}],
"tarifas":{"teleferico":{"primera":3,"transbordo":2,"kmh":18,"espera":1,"consumo":0.4,"energia":"electricidad","pasajeros":8},
"bus":{"primera":2,"kmh":16,"espera":8,"consumo":0.35,"energia":"diesel","pasajeros":30},
"minibus":{"primera":2.4,"kmh":14,"espera":4,"consumo":0.12,"energia":"gasolina","pasajeros":10},
"taxi":{"primera":10,"porKm":5,"kmh":20,"espera":5,"consumo":0.09,"energia":"gasolina","pasajeros":1.5}},"lineas":[$lineas]}''';

const _uno = '{"nombre":"1","tipo":"teleferico","color":"#112233","paradas":["P","Q","R"]}';
const _dos = '{"nombre":"2","tipo":"teleferico","color":"#445566","paradas":["Q","S"]}';
const _bus = '{"nombre":"3","tipo":"bus","color":"#778899","paradas":["Q","S"]}';

void main() {
  Viaje? opcion(Ciudad c, String nombre, Lugar a, Lugar b) => comparar(c, a, b).where((v) => v.nombre == nombre).firstOrNull;

  test('viaje directo: espera, recorrido, precio y CO₂', () {
    final c = Ciudad.leer(_json(_uno));
    final v = opcion(c, 'Teleférico', c.paradas[0], c.paradas[2])!;
    expect(v.tramos.single.puntos.map((p) => p.nombre), ['P', 'Q', 'R']);
    expect(v.minutos, 21); // 1 de espera y 6 km a 18 km/h
    expect(v.bolivianos, 3);
    expect(v.co2, closeTo(0.4 * 0.47 / 8 * 6, 1e-9));
  });

  test('el transbordo del teleférico cuesta menos que el primer viaje', () {
    final c = Ciudad.leer(_json('$_uno,$_dos'));
    final v = opcion(c, 'Teleférico', c.paradas[0], c.paradas[3])!;
    expect(v.tramos.map((t) => t.linea!.nombre), ['1', '2']);
    expect(v.bolivianos, 5);
  });

  test('combina medios solo si hace falta más de uno', () {
    final c = Ciudad.leer(_json('$_uno,$_bus'));
    final v = opcion(c, 'Combinado', c.paradas[0], c.paradas[3])!;
    expect(v.tramos.map((t) => t.linea!.tipo), [Tipo.teleferico, Tipo.bus]);
    expect(v.bolivianos, 5);
    expect(opcion(c, 'Teleférico', c.paradas[0], c.paradas[3]), isNull);
    expect(opcion(c, 'Combinado', c.paradas[0], c.paradas[2]), isNull);
  });

  test('camina hasta la parada y desde ella', () {
    final c = Ciudad.leer(_json(_uno));
    final v = opcion(c, 'Teleférico', const Lugar(0, 300), const Lugar(6000, 450))!;
    expect(v.tramos.map((t) => t.aPie), [true, false, true]);
    expect(v.metrosAPie, 750);
    expect(v.minutos, 31);
  });

  test('sin paradas cerca queda el taxi, con su mínimo', () {
    final c = Ciudad.leer(_json(_uno));
    expect(comparar(c, const Lugar(0, 8000), const Lugar(4000, 8000)).map((v) => v.nombre), ['Taxi']);
    expect(opcion(c, 'Taxi', c.paradas[0], const Lugar(500, 0))!.bolivianos, 10);
    expect(opcion(c, 'Taxi', c.paradas[0], c.paradas[1])!.bolivianos, 20);
  });

  test('en distancias cortas ofrece caminar y no sube a una línea para nada', () {
    final c = Ciudad.leer(_json(_uno));
    expect(comparar(c, c.paradas[0], const Lugar(700, 0)).map((v) => v.nombre).toSet(), {'A pie', 'Taxi'});
    expect(comparar(c, c.paradas[0], c.paradas[0]).first.minutos, 1);
  });

  test('en la ciudad de ejemplo se llega a todas partes, y los tramos se conectan', () {
    final c = Ciudad.leer(File('datos/ciudad.json').readAsStringSync());
    for (final a in c.paradas) {
      for (final b in c.paradas) {
        if (identical(a, b)) continue;
        final viajes = comparar(c, a, b);
        expect(viajes.where((v) => v.tramos.any((t) => t.linea != null)), isNotEmpty, reason: '${a.nombre} a ${b.nombre}');
        for (final v in viajes) {
          var donde = a;
          for (final t in v.tramos) {
            expect(donde.metrosA(t.puntos.first), lessThan(2), reason: v.nombre);
            donde = t.puntos.last;
          }
          expect(donde.metrosA(b), lessThan(2));
        }
      }
    }
  });

  test('una línea propia se guarda y se lee igual', () {
    const l = Linea(nombre: 'Mía', tipo: Tipo.minibus, color: 0xFF00796B, paradas: [Lugar(1, 2, 'A'), Lugar(3, 4, 'B')], propia: true);
    final x = Linea.propiaDeJson(l.aJson());
    expect((x.nombre, x.tipo, x.color, x.propia, x.paradas.last.y, x.paradas.last.nombre), ('Mía', Tipo.minibus, 0xFF00796B, true, 4.0, 'B'));
  });
}
