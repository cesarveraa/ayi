import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../estado.dart';
import '../mapa.dart';
import '../modelo.dart';

class ElegirPunto extends StatefulWidget {
  const ElegirPunto({super.key, required this.titulo, this.inicial});

  final String titulo;
  final LatLng? inicial;

  @override
  State<ElegirPunto> createState() => _ElegirPuntoState();
}

class _ElegirPuntoState extends State<ElegirPunto> {
  Lugar? _lugar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.titulo} en el mapa')),
    body: Column(
      children: [
        Expanded(
          child: Mapa(
            alTocar: (p) => setState(() => _lugar = ConEstado.leer(context).lugares.nombrar(p)),
            marcas: [if (_lugar?.punto ?? widget.inicial case final p?) widget.titulo == 'Origen' ? origen(p) : destino(p)],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: Text(_lugar?.nombre ?? 'Toca el mapa')),
                const SizedBox(width: 12),
                FilledButton(onPressed: _lugar == null ? null : () => Navigator.pop(context, _lugar), child: const Text('Usar este punto')),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
