import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'modelo.dart';

/// Lo que el servidor respondió que no, con un texto para mostrar.
class Aviso implements Exception {
  const Aviso(this.texto, [this.estado = 0]);

  final String texto;
  final int estado;

  @override
  String toString() => texto;
}

class SinConexion extends Aviso {
  const SinConexion() : super('No hay conexión con el servidor. Revisa tu internet y vuelve a probar.');
}

/// Cliente de la API de ChaskiRoute.
class Servidor {
  Servidor(this.direccion, [http.Client? cliente]) : _cliente = cliente ?? http.Client();

  /// Se da al compilar: --dart-define=SERVIDOR=https://...
  static const deCompilacion = String.fromEnvironment('SERVIDOR');

  final String direccion;
  final http.Client _cliente;
  String? sesion;

  bool get hay => direccion.isNotEmpty;

  Future<dynamic> _pedir(String metodo, String ruta, [Object? cuerpo]) async {
    if (!hay) throw const SinConexion();
    final pedido = http.Request(metodo, Uri.parse('$direccion$ruta'));
    if (sesion != null) pedido.headers['Authorization'] = 'Bearer $sesion';
    if (cuerpo != null) {
      pedido.headers['Content-Type'] = 'application/json';
      pedido.body = jsonEncode(cuerpo);
    }
    final http.Response r;
    try {
      r = await _cliente.send(pedido).then(http.Response.fromStream).timeout(const Duration(seconds: 12));
    } on Exception {
      throw const SinConexion();
    }
    if (r.statusCode >= 500) throw const SinConexion();
    final Object? datos;
    try {
      datos = r.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      throw const SinConexion();
    }
    if (r.statusCode < 400) return datos;
    final detalle = datos is Map ? datos['detail'] : null;
    throw Aviso(detalle is String ? detalle : 'Revisa los datos e inténtalo de nuevo.', r.statusCode);
  }

  Future<List<Viaje>> viajes(LatLng desde, LatLng hasta, Set<Modo> modos) async {
    try {
      final lista =
          await _pedir('POST', '/viajes', {
                'origen': [desde.latitude, desde.longitude],
                'destino': [hasta.latitude, hasta.longitude],
                'modos': [for (final m in modos) m.name],
                'max_caminata_m': 800,
              })
              as List;
      return [for (final v in lista) Viaje.deJson(v as Map<String, dynamic>)];
    } on Aviso catch (a) {
      if (a.estado == 404) return [];
      rethrow;
    }
  }

  Future<(String, Cuenta)> registrarse(String nombre, String correo, String clave) async =>
      _sesion(await _pedir('POST', '/cuentas', {'nombre': nombre, 'correo': correo, 'clave': clave}));

  Future<(String, Cuenta)> entrar(String correo, String clave) async => _sesion(await _pedir('POST', '/sesiones', {'correo': correo, 'clave': clave}));

  (String, Cuenta) _sesion(dynamic j) => (j['sesion'] as String, Cuenta.deJson(j['cuenta'] as Map<String, dynamic>));

  Future<void> salir() => _pedir('DELETE', '/sesiones');

  Future<void> borrarCuenta(String clave) => _pedir('POST', '/cuenta/borrar', {'clave': clave});

  Future<Cuenta> cuenta() async => Cuenta.deJson(await _pedir('GET', '/cuenta') as Map<String, dynamic>);

  /// La red sin procesar, para guardarla tal como llega.
  Future<Map<String, dynamic>> red() async => await _pedir('GET', '/red') as Map<String, dynamic>;

  Future<List<Linea>> lineas() async => [for (final l in await _pedir('GET', '/lineas/registradas') as List) Linea.deJson(l as Map<String, dynamic>)];

  Future<void> guardar(Linea l) => l.id == null ? _pedir('POST', '/lineas/registradas', l.aJson()) : _pedir('PUT', '/lineas/registradas/${l.id}', l.aJson());

  Future<void> publicar(Linea l) => _pedir('POST', '/lineas/registradas/${l.id}/publicar');

  Future<void> borrar(Linea l) => _pedir('DELETE', '/lineas/registradas/${l.id}');
}
