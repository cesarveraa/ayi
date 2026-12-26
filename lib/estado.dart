import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'lugares.dart';
import 'modelo.dart';
import 'red.dart';
import 'servidor.dart';

/// Lo que comparten las pantallas: la cuenta, las líneas y si hay conexión.
class Estado extends ChangeNotifier {
  Estado._(this._guardado, this.servidor, this.lugares, this._tarifas, this._recorridos, this.fuente);

  static Future<Estado> abrir({Servidor? servidor}) async {
    final guardado = await SharedPreferences.getInstance();
    final textos = await Future.wait([
      rootBundle.loadString('datos/lugares.tsv'),
      rootBundle.loadString('datos/tarifas.json'),
      rootBundle.loadString('datos/red_ejemplo.json'),
    ]);
    var red = jsonDecode(textos[2]) as Map<String, dynamic>;
    try {
      if (guardado.getString('red') case final texto?) red = jsonDecode(texto) as Map<String, dynamic>;
    } on FormatException {
      await guardado.remove('red');
    }
    final e = Estado._(
      guardado,
      servidor ?? Servidor(Servidor.deCompilacion),
      Lugares.leer(textos[0]),
      Tarifas(jsonDecode(textos[1]) as Map<String, dynamic>),
      _leerRed(red),
      red['fuente'] as String,
    );
    e._recuperar();
    return e;
  }

  final SharedPreferences _guardado;
  final Servidor servidor;
  final Lugares lugares;
  final Tarifas _tarifas;
  List<Recorrido> _recorridos;
  String fuente;
  List<Linea> lineas = [];
  Cuenta? cuenta;
  bool conectado = false;
  Red? _red;

  bool get oscuro => _guardado.getBool('oscuro') ?? false;
  bool get yaEntro => _guardado.getBool('yaEntro') ?? false;

  static List<Recorrido> _leerRed(Map<String, dynamic> j) => [for (final r in j['recorridos'] as List) Recorrido.deJson(r as Map<String, dynamic>)];

  void _recuperar() {
    try {
      servidor.sesion = _guardado.getString('sesion');
      if (_guardado.getString('cuenta') case final c?) cuenta = Cuenta.deJson(jsonDecode(c) as Map<String, dynamic>);
      lineas = [for (final l in jsonDecode(_guardado.getString('lineas') ?? '[]') as List) Linea.deJson(l as Map<String, dynamic>)];
    } catch (_) {
      _olvidarSesion(); // Datos de otra versión.
    }
  }

  void cambiarTema() {
    _guardado.setBool('oscuro', !oscuro);
    notifyListeners();
  }

  void marcarEntrada() {
    _guardado.setBool('yaEntro', true);
    notifyListeners();
  }

  /// Trae lo nuevo del servidor. Si no hay conexión, queda lo último que se guardó.
  Future<void> actualizar() async {
    if (!servidor.hay) return;
    try {
      if (servidor.sesion != null) _guardarCuenta(await servidor.cuenta());
      final red = await servidor.red();
      fuente = red['fuente'] as String;
      _recorridos = _leerRed(red);
      await _guardado.setString('red', jsonEncode(red));
      await actualizarLineas();
    } on SinConexion {
      _conexion(false);
    } on Aviso catch (a) {
      if (a.estado == 401) {
        _olvidarSesion();
        return actualizar();
      }
    }
  }

  Future<void> actualizarLineas() async {
    lineas = await servidor.lineas();
    _red = null;
    await _guardado.setString('lineas', jsonEncode([for (final l in lineas) l.aJson()]));
    _conexion(true);
  }

  void _conexion(bool hay) {
    conectado = hay;
    notifyListeners();
  }

  /// Busca en el servidor y, si no responde, en el teléfono.
  Future<List<Viaje>> buscar(LatLng desde, LatLng hasta, Set<Modo> modos) async {
    if (servidor.hay) {
      try {
        final viajes = await servidor.viajes(desde, hasta, modos);
        if (!conectado) _conexion(true);
        return viajes;
      } on Aviso catch (a) {
        if (a.estado == 429) rethrow; // Responde, pero pide esperar.
        if (conectado) _conexion(false);
      }
    }
    return (_red ??= Red.con(_recorridos, lineas, _tarifas)).buscar(desde, hasta, modos);
  }

  Future<void> registrarse(String nombre, String correo, String clave) async => _entro(await servidor.registrarse(nombre, correo, clave));

  Future<void> entrar(String correo, String clave) async => _entro(await servidor.entrar(correo, clave));

  Future<void> _entro((String, Cuenta) datos) async {
    servidor.sesion = datos.$1;
    await _guardado.setString('sesion', datos.$1);
    _guardarCuenta(datos.$2);
    marcarEntrada();
    try {
      await actualizarLineas();
    } on Aviso {
      // La sesión ya quedó abierta; las líneas se traen después.
    }
  }

  void _guardarCuenta(Cuenta c) {
    cuenta = c;
    _guardado.setString('cuenta', jsonEncode(c.aJson()));
  }

  Future<void> salir() async {
    try {
      await servidor.salir();
    } on Aviso {
      // Sin conexión se cierra igual en este teléfono.
    }
    _olvidarSesion();
    await actualizar();
  }

  Future<void> borrarCuenta(String clave) async {
    await servidor.borrarCuenta(clave);
    _olvidarSesion();
    await actualizar();
  }

  void _olvidarSesion() {
    servidor.sesion = null;
    cuenta = null;
    lineas = [
      for (final l in lineas)
        if (l.publica) l,
    ];
    _red = null;
    for (final clave in ['sesion', 'cuenta', 'lineas']) {
      _guardado.remove(clave);
    }
    notifyListeners();
  }
}

/// Da el estado a todas las pantallas.
class ConEstado extends InheritedNotifier<Estado> {
  const ConEstado({super.key, required Estado estado, required super.child}) : super(notifier: estado);

  static Estado de(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ConEstado>()!.notifier!;
  static Estado leer(BuildContext context) => context.getInheritedWidgetOfExactType<ConEstado>()!.notifier!;
}
