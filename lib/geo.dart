import 'dart:math';

import 'package:latlong2/latlong.dart';

/// En línea recta, con la misma fórmula que usa el servidor.
double metrosEntre(LatLng a, LatLng b) {
  final lat = sin((b.latitudeInRad - a.latitudeInRad) / 2), lng = sin((b.longitudeInRad - a.longitudeInRad) / 2);
  return 2 * 6371000 * asin(sqrt(lat * lat + cos(a.latitudeInRad) * cos(b.latitudeInRad) * lng * lng));
}

String enMetros(double m) => m < 1000 ? '${(m / 10).round() * 10} m' : '${_coma(m / 1000, 1)} km';

String enBolivianos(double bs) => 'Bs ${_coma(bs, bs % 1 == 0 ? 0 : 2)}';

String _coma(double n, int decimales) => n.toStringAsFixed(decimales).replaceAll('.', ',');
