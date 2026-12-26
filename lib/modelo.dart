import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum Modo {
  minibus('Minibús', Icons.directions_bus, Color(0xFF1E88E5)),
  pumakatari('PumaKatari', Icons.directions_transit, Color(0xFF00796B)),
  teleferico('Teleférico', Icons.cable, Color(0xFFD81B60)),
  taxi('Taxi', Icons.local_taxi, Color(0xFFE65100));

  const Modo(this.nombre, this.icono, this.color);

  final String nombre;
  final IconData icono;
  final Color color;

  static const conLineas = [minibus, pumakatari, teleferico];
}

const _telefericos = {
  'Roja': Color(0xFFD32F2F),
  'Amarilla': Color(0xFFF9A825),
  'Verde': Color(0xFF388E3C),
  'Azul': Color(0xFF1565C0),
  'Naranja': Color(0xFFEF6C00),
  'Blanca': Color(0xFF78909C),
  'Celeste': Color(0xFF039BE5),
  'Morada': Color(0xFF7B1FA2),
  'Café': Color(0xFF6D4C41),
  'Plateada': Color(0xFF757575),
};

Color colorDeLinea(Modo modo, String? linea) => (modo == Modo.teleferico ? _telefericos[linea] : null) ?? modo.color;

LatLng _punto(dynamic p) => LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble());

class Lugar {
  const Lugar(this.nombre, this.punto, [this.tipo = '']);

  final String nombre;
  final LatLng punto;
  final String tipo;
}

/// El camino de una línea en un solo sentido.
class Recorrido {
  Recorrido(this.linea, this.modo, this.sentido, this.puntos);

  Recorrido.deJson(Map<String, dynamic> j)
    : linea = j['linea'] as String,
      modo = Modo.values.byName(j['modo'] as String),
      sentido = j['sentido'] as String,
      puntos = [for (final p in j['trazo'] as List) _punto(p)];

  final String linea;
  final Modo modo;
  final String sentido;
  final List<LatLng> puntos;
}

/// Un pedazo del viaje. Sin modo es una caminata.
class Tramo {
  const Tramo({required this.modo, required this.trazo, required this.metros, required this.minutos, this.espera = 0, this.linea, this.sentido, this.tambien = const []});

  factory Tramo.deJson(Map<String, dynamic> j) => Tramo(
    modo: j['tipo'] == 'caminata' ? null : Modo.values.byName(j['tipo'] as String),
    trazo: [for (final p in j['trazo'] as List) _punto(p)],
    metros: (j['distancia_m'] as num).toDouble(),
    minutos: (j['duracion_min'] as num).toDouble(),
    espera: (j['espera_min'] as num).toDouble(),
    linea: j['linea'] as String?,
    sentido: j['sentido'] as String?,
    tambien: [...?(j['tambien'] as List?)?.cast<String>()],
  );

  final Modo? modo;
  final List<LatLng> trazo;
  final double metros;
  final double minutos;
  final double espera;
  final String? linea;
  final String? sentido;

  /// Otras líneas que hacen el mismo tramo.
  final List<String> tambien;

  bool get aPie => modo == null;
  Color get color => aPie ? const Color(0xFF546E7A) : colorDeLinea(modo!, linea);
}

class Viaje {
  const Viaje({required this.tramos, required this.minutos, required this.bolivianos, required this.co2});

  factory Viaje.deJson(Map<String, dynamic> j) => Viaje(
    tramos: [for (final t in j['tramos'] as List) Tramo.deJson(t as Map<String, dynamic>)],
    minutos: j['duracion_min'] as int,
    bolivianos: (j['precio_bs'] as num).toDouble(),
    co2: (j['co2_kg'] as num).toDouble(),
  );

  final List<Tramo> tramos;
  final int minutos;
  final double bolivianos;

  /// Kilos por persona.
  final double co2;

  double get metros => tramos.fold(0, (s, t) => s + t.metros);
  Set<Modo> get modos => {for (final t in tramos) ?t.modo};
}

/// Una línea que registró alguien, parada por parada.
class Linea {
  const Linea({
    this.id,
    required this.nombre,
    required this.modo,
    required this.sindicato,
    required this.sentido,
    required this.vigente,
    required this.paradas,
    this.publica = false,
    this.mia = true,
    this.autor,
  });

  factory Linea.deJson(Map<String, dynamic> j) => Linea(
    id: j['id'] as int,
    nombre: j['nombre'] as String,
    modo: Modo.values.byName(j['modo'] as String),
    sindicato: j['sindicato'] as String,
    sentido: j['sentido'] as String,
    vigente: j['vigente'] as bool,
    publica: j['publica'] as bool,
    mia: j['mia'] as bool,
    autor: j['autor'] as String?,
    paradas: [for (final p in j['paradas'] as List) Lugar(p['nombre'] as String, LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()))],
  );

  static const sentidos = ['Ida y vuelta', 'Ida', 'Vuelta'];

  final int? id;
  final String nombre;
  final Modo modo;
  final String sindicato;
  final String sentido;
  final bool vigente;
  final List<Lugar> paradas;
  final bool publica;
  final bool mia;
  final String? autor;

  List<LatLng> get puntos => [for (final p in paradas) p.punto];

  Map<String, dynamic> aJson() => {
    'id': id,
    'nombre': nombre,
    'modo': modo.name,
    'sindicato': sindicato,
    'sentido': sentido,
    'vigente': vigente,
    'publica': publica,
    'mia': mia,
    'autor': autor,
    'paradas': [
      for (final p in paradas) {'nombre': p.nombre, 'lat': p.punto.latitude, 'lng': p.punto.longitude},
    ],
  };
}

class Cuenta {
  const Cuenta({required this.nombre, required this.correo, required this.admin});

  Cuenta.deJson(Map<String, dynamic> j) : nombre = j['nombre'] as String, correo = j['correo'] as String, admin = j['admin'] as bool;

  final String nombre;
  final String correo;
  final bool admin;

  Map<String, dynamic> aJson() => {'nombre': nombre, 'correo': correo, 'admin': admin};
}
