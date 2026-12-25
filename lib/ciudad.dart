import 'dart:convert';
import 'dart:math';

/// Posición en metros desde la esquina de arriba a la izquierda del mapa.
class Lugar {
  const Lugar(this.x, this.y, [this.nombre = '']);

  final double x;
  final double y;
  final String nombre;

  double metrosA(Lugar o) => sqrt(pow(x - o.x, 2) + pow(y - o.y, 2));
}

enum Tipo {
  teleferico('Teleférico'),
  bus('Bus'),
  minibus('Minibús'),
  taxi('Taxi');

  const Tipo(this.nombre);

  final String nombre;
}

class Linea {
  const Linea({required this.nombre, required this.tipo, required this.color, required this.paradas, this.propia = false});

  final String nombre;
  final Tipo tipo;
  final int color;
  final List<Lugar> paradas;

  /// La dibujó la persona en este dispositivo.
  final bool propia;

  Map<String, dynamic> aJson() => {
    'nombre': nombre,
    'tipo': tipo.name,
    'color': color,
    'paradas': [for (final p in paradas) {'nombre': p.nombre, 'x': p.x, 'y': p.y}],
  };

  factory Linea.propiaDeJson(Map<String, dynamic> j) => Linea(
    nombre: j['nombre'] as String,
    tipo: Tipo.values.byName(j['tipo'] as String),
    color: j['color'] as int,
    paradas: [for (final p in j['paradas'] as List) _lugar(p as Map<String, dynamic>)],
    propia: true,
  );
}

Lugar _lugar(Map<String, dynamic> j) => Lugar((j['x'] as num).toDouble(), (j['y'] as num).toDouble(), j['nombre'] as String);

class Tarifa {
  Tarifa.deJson(Map<String, dynamic> j)
    : primera = (j['primera'] as num).toDouble(),
      transbordo = ((j['transbordo'] ?? j['primera']) as num).toDouble(),
      porKm = ((j['porKm'] ?? 0) as num).toDouble(),
      kmh = (j['kmh'] as num).toDouble(),
      espera = (j['espera'] as num).toDouble(),
      co2PorKm = (j['consumo'] as num) * _kgCo2[j['energia']]! / (j['pasajeros'] as num);

  /// Kilos de CO₂ por litro de combustible o por kWh.
  static const _kgCo2 = {'gasolina': 2.31, 'diesel': 2.68, 'electricidad': 0.47};

  final double primera;
  final double transbordo;
  final double porKm;
  final double kmh;

  /// Minutos que se espera, en promedio.
  final double espera;

  /// Kilos por pasajero.
  final double co2PorKm;
}

class Ciudad {
  const Ciudad({required this.tamano, required this.paradas, required this.lineas, required this.tarifas});

  factory Ciudad.leer(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    final paradas = {for (final p in j['paradas'] as List) p['nombre'] as String: _lugar(p as Map<String, dynamic>)};
    return Ciudad(
      tamano: (j['tamano'] as num).toDouble(),
      paradas: paradas.values.toList(),
      tarifas: {for (final e in (j['tarifas'] as Map<String, dynamic>).entries) Tipo.values.byName(e.key): Tarifa.deJson(e.value as Map<String, dynamic>)},
      lineas: [
        for (final l in j['lineas'] as List)
          Linea(
            nombre: l['nombre'] as String,
            tipo: Tipo.values.byName(l['tipo'] as String),
            color: 0xFF000000 | int.parse((l['color'] as String).substring(1), radix: 16),
            paradas: [for (final n in l['paradas'] as List) paradas[n]!],
          ),
      ],
    );
  }

  final double tamano;
  final List<Lugar> paradas;
  final List<Linea> lineas;
  final Map<Tipo, Tarifa> tarifas;

  Ciudad con(List<Linea> propias) => Ciudad(tamano: tamano, paradas: paradas, tarifas: tarifas, lineas: [...lineas, ...propias]);

  /// «Mercado» si el punto está ahí, «cerca de Mercado» si no.
  String describir(Lugar p) {
    final c = paradas.reduce((a, b) => p.metrosA(a) <= p.metrosA(b) ? a : b);
    return p.metrosA(c) < 60 ? c.nombre : 'cerca de ${c.nombre}';
  }
}
