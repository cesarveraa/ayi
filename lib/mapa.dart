import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'modelo.dart';

const laPaz = LatLng(-16.5040, -68.1310);

/// El mapa de OpenStreetMap con las líneas y marcas que le pasen.
class Mapa extends StatelessWidget {
  const Mapa({
    super.key,
    this.control,
    this.alTocar,
    this.lineas = const [],
    this.marcas = const [],
    this.encuadre,
    this.margen = const EdgeInsets.all(48),
    this.creditoAbajo = 0,
  });

  final MapController? control;
  final ValueChanged<LatLng>? alTocar;
  final List<Polyline> lineas;
  final List<Marker> marcas;

  /// Puntos que deben entrar en la pantalla.
  final List<LatLng>? encuadre;
  final EdgeInsets margen;
  final double creditoAbajo;

  /// Las pruebas lo apagan para no salir a internet.
  static bool conFondo = true;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final ver = encuadre;
    return FlutterMap(
      mapController: control,
      options: MapOptions(
        initialCenter: laPaz,
        initialZoom: 13.5,
        minZoom: 10,
        maxZoom: 19,
        backgroundColor: oscuro ? const Color(0xFF2B2B2B) : const Color(0xFFE8EAE6),
        initialCameraFit: ver == null || ver.length < 2 ? null : CameraFit.coordinates(coordinates: ver, padding: margen, maxZoom: 17),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onTap: alTocar == null ? null : (_, punto) => alTocar!(punto),
      ),
      children: [
        if (conFondo)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'app.ayi.ayi',
            maxNativeZoom: 19,
            tileBuilder: oscuro ? darkModeTileBuilder : null,
          ),
        if (lineas.isNotEmpty) PolylineLayer(polylines: lineas),
        if (marcas.isNotEmpty) MarkerLayer(markers: marcas),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.only(bottom: creditoAbajo),
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: .8),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                child: Text('© colaboradores de OpenStreetMap', style: TextStyle(fontSize: 12)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Marker pin(LatLng punto, Color color, IconData icono, String nombre) => Marker(
  point: punto,
  width: 44,
  height: 44,
  alignment: Alignment.topCenter,
  child: Semantics(
    label: nombre,
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Icon(
          Icons.location_on,
          size: 44,
          color: color,
          shadows: const [Shadow(blurRadius: 5, color: Colors.black38)],
        ),
        Positioned(
          top: 7,
          child: CircleAvatar(
            radius: 9,
            backgroundColor: Colors.white,
            child: Icon(icono, size: 13, color: color),
          ),
        ),
      ],
    ),
  ),
);

Marker origen(LatLng p) => pin(p, const Color(0xFF2E7D32), Icons.place, 'Origen');
Marker destino(LatLng p) => pin(p, const Color(0xFFC62828), Icons.flag, 'Destino');

/// Una parada, numerada si se está registrando la línea.
Marker parada(LatLng p, Color color, [int? numero]) => Marker(
  point: p,
  width: numero == null ? 14 : 28,
  height: numero == null ? 14 : 28,
  child: DecoratedBox(
    decoration: BoxDecoration(
      color: numero == null ? Colors.white : color,
      shape: BoxShape.circle,
      border: Border.all(color: numero == null ? color : Colors.white, width: 3),
    ),
    child: numero == null
        ? null
        : Center(
            child: Text(
              '$numero',
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
  ),
);

Polyline trazo(List<LatLng> puntos, Color color) => Polyline(points: puntos, color: color, strokeWidth: 6, borderColor: Colors.white, borderStrokeWidth: 2);

List<Polyline> trazos(Viaje v) => [
  for (final t in v.tramos)
    if (t.aPie || t.modo == Modo.taxi)
      Polyline(points: t.trazo, color: t.color, strokeWidth: 5, pattern: const StrokePattern.dotted(spacingFactor: 2))
    else
      trazo(t.trazo, t.color),
];
