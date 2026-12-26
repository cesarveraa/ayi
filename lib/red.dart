import 'dart:math';

import 'package:latlong2/latlong.dart';

import 'geo.dart';
import 'modelo.dart';

/// Búsqueda de viajes en el teléfono, para cuando no hay conexión.
///
/// Es el mismo cálculo del servidor (RAPTOR): cada ronda agrega un vehículo y guarda
/// lo más temprano que se puede llegar a cada nodo.

const _ladoCelda = 80.0;
const _caminataTransbordo = 250.0;
const _rodeoAPie = 1.3;
const _rodeoPorCalle = 1.35;
const _maximoSoloAPie = 1500.0;
const _maximaCaminata = 800.0;
const _velocidadAPie = 1.2;
const _transbordos = 2;
const _opciones = 3;

/// Segundos que alguien prefiere viajar de más antes que cambiar de vehículo.
const _costoTransbordo = 480.0;

/// Un viaje directo se ofrece aunque tarde más, hasta este límite.
const _maximoDirecto = 1.6;

/// Para que otra línea sirva igual: parar cerca y no dar mucha vuelta.
const _cercaDeLaParada = 150.0;
const _rodeoIgual = 1.25;

/// Metros por segundo y segundos de espera. Son estimaciones.
const _velocidad = {Modo.minibus: 4.2, Modo.pumakatari: 4.5, Modo.teleferico: 5.0, Modo.taxi: 5.6};
const _espera = {Modo.minibus: 300.0, Modo.pumakatari: 600.0, Modo.teleferico: 60.0, Modo.taxi: 300.0};

class Tarifas {
  Tarifas(this._datos);

  /// Kilos de CO₂ por litro de combustible o por kWh.
  static const _kgCo2 = {'gasolina': 2.31, 'diesel': 2.68, 'electricidad': 0.47};

  final Map<String, dynamic> _datos;

  Viaje viaje(List<Tramo> tramos) {
    var bs = 0.0, co2 = 0.0;
    final pagados = <Modo>{};
    for (final t in tramos) {
      if (t.modo == null) continue;
      final tarifa = _datos[t.modo!.name] as Map<String, dynamic>;
      double de(String clave) => (tarifa[clave] as num).toDouble();
      final km = t.metros / 1000;
      if (t.modo == Modo.taxi) {
        bs += max(de('primera'), (de('por_km') * km).roundToDouble());
      } else if (tarifa.containsKey('largo') && km > de('largo_desde_km')) {
        bs += de('largo');
      } else {
        bs += de(pagados.contains(t.modo) ? 'transbordo' : 'primera');
      }
      pagados.add(t.modo!);
      co2 += de('consumo_km') * km * _kgCo2[tarifa['energia']]! / de('pasajeros');
    }
    final minutos = tramos.fold(0.0, (s, t) => s + t.minutos + t.espera);
    return Viaje(tramos: tramos, minutos: max(1, minutos.round()), bolivianos: bs, co2: co2);
  }

  Viaje taxi(LatLng desde, LatLng hasta) {
    final metros = metrosEntre(desde, hasta) * _rodeoPorCalle;
    return viaje([
      Tramo(modo: Modo.taxi, trazo: [desde, hasta], metros: metros, minutos: metros / _velocidad[Modo.taxi]! / 60, espera: _espera[Modo.taxi]! / 60),
    ]);
  }
}

class _Camino {
  _Camino(this.recorrido);

  final Recorrido recorrido;

  /// Metros desde el inicio hasta cada punto.
  final acumulado = <double>[];

  /// Los nodos por los que pasa, en orden, con el punto en que entra a cada uno.
  final visitas = <(int nodo, int punto)>[];
}

class _Ronda {
  final listo = <int, double>{};
  final enVehiculo = <int, double>{};
  final subida = <int, (int camino, int sube, int baja)>{};
  final aPieDesde = <int, int>{};
}

class Red {
  Red(Iterable<Recorrido> recorridos, this.tarifas) {
    for (final r in recorridos) {
      if (r.puntos.length < 2) continue;
      _factorLng ??= cos(r.puntos.first.latitudeInRad);
      _agregar(_Camino(r));
    }
    for (var n = 0; n < _suma.length; n++) {
      final (lat, lng, cuantos) = _suma[n];
      _nodos.add(LatLng(lat / cuantos, lng / cuantos));
    }
    for (var c = 0; c < _caminos.length; c++) {
      for (final (i, (nodo, _)) in _caminos[c].visitas.indexed) {
        _pasanPor[nodo].add((c, i));
      }
    }
  }

  factory Red.con(List<Recorrido> base, List<Linea> registradas, Tarifas tarifas) => Red([
    ...base,
    for (final l in registradas)
      if (l.vigente) ...deLinea(l),
  ], tarifas);

  final Tarifas tarifas;
  final _caminos = <_Camino>[];
  final _nodos = <LatLng>[];
  final _suma = <(double, double, int)>[];
  final _celdas = <(int, int), int>{};
  final _pasanPor = <List<(int, int)>>[];
  final _vecinos = <int, List<(int, double)>>{};
  double? _factorLng;

  static List<Recorrido> deLinea(Linea l) {
    final puntos = l.modo == Modo.minibus ? _enCualquierEsquina(l.puntos) : l.puntos;
    return [
      if (l.sentido != 'Vuelta') Recorrido(l.nombre, l.modo, 'Ida', puntos),
      if (l.sentido == 'Vuelta') Recorrido(l.nombre, l.modo, 'Vuelta', puntos),
      if (l.sentido == 'Ida y vuelta') Recorrido(l.nombre, l.modo, 'Vuelta', puntos.reversed.toList()),
    ];
  }

  /// Al minibús se sube en todo el camino, así que se agregan puntos entre parada y parada.
  static List<LatLng> _enCualquierEsquina(List<LatLng> puntos) => [
    puntos.first,
    for (var i = 1; i < puntos.length; i++)
      ...() {
        final a = puntos[i - 1], b = puntos[i];
        final partes = max(1, (metrosEntre(a, b) / _ladoCelda).ceil());
        return [
          for (var k = 1; k <= partes; k++) LatLng(a.latitude + (b.latitude - a.latitude) * k / partes, a.longitude + (b.longitude - a.longitude) * k / partes),
        ];
      }(),
  ];

  void _agregar(_Camino c) {
    var total = 0.0;
    final puntos = c.recorrido.puntos;
    for (var i = 0; i < puntos.length; i++) {
      if (i > 0) total += metrosEntre(puntos[i - 1], puntos[i]);
      c.acumulado.add(total);
      final nodo = _celdas.putIfAbsent(_celda(puntos[i]), () {
        _suma.add((0, 0, 0));
        _pasanPor.add([]);
        return _suma.length - 1;
      });
      final (lat, lng, n) = _suma[nodo];
      _suma[nodo] = (lat + puntos[i].latitude, lng + puntos[i].longitude, n + 1);
      if (c.visitas.isEmpty || c.visitas.last.$1 != nodo) c.visitas.add((nodo, i));
    }
    _caminos.add(c);
  }

  (int, int) _celda(LatLng p) {
    const lado = _ladoCelda / 111320;
    return ((p.latitude / lado).floor(), (p.longitude * _factorLng! / lado).floor());
  }

  List<(int, double)> _cerca(LatLng p, double radio) {
    final (f, c) = _celda(p);
    final alcance = radio ~/ _ladoCelda + 2;
    return [
      for (var i = f - alcance; i <= f + alcance; i++)
        for (var j = c - alcance; j <= c + alcance; j++)
          if (_celdas[(i, j)] case final nodo?)
            if (metrosEntre(p, _nodos[nodo]) * _rodeoAPie case final a when a <= radio) (nodo, a),
    ];
  }

  List<(int, double)> _vecinosDe(int nodo) => _vecinos[nodo] ??= [
    for (final v in _cerca(_nodos[nodo], _caminataTransbordo))
      if (v.$1 != nodo) v,
  ];

  /// Opciones con líneas distintas, de la más rápida a la más lenta.
  List<Viaje> buscar(LatLng desde, LatLng hasta, Set<Modo> modos) {
    if (modos.contains(Modo.taxi)) return [tarifas.taxi(desde, hasta)];
    var viajes = <List<Tramo>>[];
    final evitar = <String>{};
    while (viajes.length < _opciones && _caminos.isNotEmpty) {
      final tramos = _mejor(desde, hasta, modos, evitar);
      if (tramos == null) break;
      viajes.add(tramos);
      final principal = tramos.where((t) => !t.aPie).reduce((a, b) => b.metros > a.metros ? b : a);
      evitar.addAll([principal.linea!, ...principal.tambien]);
    }
    if (viajes.isNotEmpty && viajes.every((v) => _cambios(v) > 0)) {
      final directo = _mejor(desde, hasta, modos, {}, transbordos: 0);
      if (directo != null && _segundos(directo) <= _segundos(viajes.first) * _maximoDirecto) {
        viajes = [...viajes.take(_opciones - 1), directo];
      }
    }
    if (metrosEntre(desde, hasta) * _rodeoAPie <= _maximoSoloAPie) viajes.add([_caminar(desde, hasta)]);
    double costo(List<Tramo> v) => _segundos(v) + _costoTransbordo * _cambios(v);
    viajes.sort((a, b) => costo(a).compareTo(costo(b)));
    return [for (final v in viajes.take(_opciones)) tarifas.viaje(v)];
  }

  static int _cambios(List<Tramo> tramos) => max(0, tramos.where((t) => !t.aPie).length - 1);

  static double _segundos(List<Tramo> tramos) => tramos.fold(0, (s, t) => s + (t.minutos + t.espera) * 60);

  List<Tramo>? _mejor(LatLng desde, LatLng hasta, Set<Modo> modos, Set<String> evitar, {int transbordos = _transbordos}) {
    final salida = {for (final (n, m) in _cerca(desde, _maximaCaminata)) n: m / _velocidadAPie};
    final llegada = {for (final (n, m) in _cerca(hasta, _maximaCaminata)) n: m / _velocidadAPie};
    if (salida.isEmpty || llegada.isEmpty) return null;

    final rondas = [_Ronda()..listo.addAll(salida)];
    final mejor = {...salida};
    for (var k = 0; k <= transbordos; k++) {
      final r = _ronda(rondas.last, mejor, modos, evitar);
      if (r.enVehiculo.isEmpty) break;
      rondas.add(r);
    }

    final finales = [
      for (final (k, r) in rondas.indexed)
        for (final MapEntry(key: nodo, value: tiempo) in r.enVehiculo.entries)
          if (llegada[nodo] case final resto?) (tiempo + resto + _costoTransbordo * (k - 1), k, nodo),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, k, nodo) in finales) {
      final tramos = _reconstruir(rondas, k, nodo, desde, hasta);
      final lineas = [for (final t in tramos) ?t.linea];
      if (lineas.toSet().length == lineas.length) return tramos;
    }
    return null;
  }

  _Ronda _ronda(_Ronda previa, Map<int, double> mejor, Set<Modo> modos, Set<String> evitar) {
    final inicio = <int, int>{};
    for (final nodo in previa.listo.keys) {
      for (final (c, i) in _pasanPor[nodo]) {
        final antes = inicio[c];
        if (antes == null || i < antes) inicio[c] = i;
      }
    }

    final r = _Ronda();
    for (final MapEntry(key: c, value: desde) in inicio.entries) {
      final camino = _caminos[c];
      final Recorrido(:modo, :linea) = camino.recorrido;
      if (!modos.contains(modo) || evitar.contains(linea)) continue;
      final velocidad = _velocidad[modo]!, espera = _espera[modo]!;
      var sube = -1;
      var partida = double.infinity, llegada = double.infinity;
      for (var i = desde; i < camino.visitas.length; i++) {
        final (nodo, punto) = camino.visitas[i];
        final metros = camino.acumulado[punto];
        if (sube >= 0) {
          llegada = partida + metros / velocidad;
          if (llegada < (mejor[nodo] ?? double.infinity)) {
            mejor[nodo] = r.enVehiculo[nodo] = llegada;
            r.subida[nodo] = (c, sube, i);
          }
        }
        final enParada = previa.listo[nodo];
        if (enParada != null && enParada + espera < llegada) {
          sube = i;
          partida = enParada + espera - metros / velocidad;
        }
      }
    }

    r.listo.addAll(r.enVehiculo);
    for (final MapEntry(key: nodo, value: tiempo) in r.enVehiculo.entries) {
      for (final (vecino, metros) in _vecinosDe(nodo)) {
        final aPie = tiempo + metros / _velocidadAPie;
        if (aPie < (mejor[vecino] ?? double.infinity)) {
          mejor[vecino] = r.listo[vecino] = aPie;
          r.aPieDesde[vecino] = nodo;
        }
      }
    }
    return r;
  }

  List<Tramo> _reconstruir(List<_Ronda> rondas, int k, int nodo, LatLng desde, LatLng hasta) {
    final vehiculos = <Tramo>[];
    while (k > 0) {
      final (c, sube, baja) = rondas[k].subida[nodo]!;
      final camino = _caminos[c];
      final (nodoA, a) = camino.visitas[sube];
      final (_, b) = camino.visitas[baja];
      final metros = camino.acumulado[b] - camino.acumulado[a];
      final modo = camino.recorrido.modo;
      vehiculos.add(
        Tramo(
          modo: modo,
          trazo: camino.recorrido.puntos.sublist(a, b + 1),
          metros: metros,
          minutos: metros / _velocidad[modo]! / 60,
          espera: _espera[modo]! / 60,
          linea: camino.recorrido.linea,
          sentido: camino.recorrido.sentido,
          tambien: _hacenLoMismo(camino, a, b),
        ),
      );
      k--;
      nodo = rondas[k].aPieDesde[nodoA] ?? nodoA;
    }
    final tramos = <Tramo>[];
    var donde = desde;
    for (final v in vehiculos.reversed) {
      tramos.addAll([_caminar(donde, v.trazo.first), v]);
      donde = v.trazo.last;
    }
    return [...tramos, _caminar(donde, hasta)];
  }

  /// Otras líneas que paran cerca de las dos esquinas y llegan sin dar mucha vuelta.
  List<String> _hacenLoMismo(_Camino elegido, int a, int b) {
    final maximo = (elegido.acumulado[b] - elegido.acumulado[a]) * _rodeoIgual;
    final suben = _pasanCerca(elegido.recorrido.puntos[a]), bajan = _pasanCerca(elegido.recorrido.puntos[b]);
    final lineas = <String>{
      for (final MapEntry(key: c, value: inicios) in suben.entries)
        if (_caminos[c].recorrido case final otro when otro.modo == elegido.recorrido.modo && otro.linea != elegido.recorrido.linea)
          if (inicios.any((i) => bajan[c]?.any((f) => f > i && f - i <= maximo) ?? false)) otro.linea,
    };
    return lineas.toList()..sort((x, y) => x.length == y.length ? x.compareTo(y) : x.length - y.length);
  }

  /// Recorridos que pasan por ahí, con los metros que llevan andados.
  Map<int, List<double>> _pasanCerca(LatLng punto) {
    final pasan = <int, List<double>>{};
    for (final (nodo, _) in _cerca(punto, _cercaDeLaParada)) {
      for (final (c, i) in _pasanPor[nodo]) {
        (pasan[c] ??= []).add(_caminos[c].acumulado[_caminos[c].visitas[i].$2]);
      }
    }
    return pasan;
  }

  static Tramo _caminar(LatLng a, LatLng b) {
    final metros = metrosEntre(a, b) * _rodeoAPie;
    return Tramo(modo: null, trazo: [a, b], metros: metros, minutos: metros / _velocidadAPie / 60);
  }
}
