import 'dart:math';

import 'package:flutter/material.dart';

import 'estilo.dart';
import 'ruta.dart';

/// Origen, destino y las formas de llegar.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.desde,
    required this.hasta,
    required this.tocaDestino,
    required this.alElegirCampo,
    required this.alAbrirLista,
    required this.alInvertir,
    required this.viajes,
    required this.elegido,
    required this.alElegir,
  });

  final String desde;
  final String hasta;
  final bool tocaDestino;
  final ValueChanged<bool> alElegirCampo;
  final ValueChanged<bool> alAbrirLista;
  final VoidCallback alInvertir;
  final List<Viaje> viajes;
  final int elegido;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final mayorCo2 = viajes.fold(0.001, (m, v) => max(m, v.co2));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _campo('A', 'Salgo de', desde, false),
                  const SizedBox(height: 8),
                  _campo('B', 'Voy a', hasta, true),
                ],
              ),
            ),
            IconButton(tooltip: 'Invertir el viaje', icon: const Icon(Icons.swap_vert, size: 28), onPressed: alInvertir),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 14),
          child: Text('Toca el mapa para cambiar ${tocaDestino ? 'el destino' : 'la salida'}.', style: const TextStyle(fontSize: 16)),
        ),
        for (final (i, v) in viajes.indexed) _Opcion(viaje: v, elegida: i == elegido, mayorCo2: mayorCo2, alTocar: () => alElegir(i)),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('La ciudad, las líneas y las tarifas son inventadas.', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }

  Widget _campo(String letra, String titulo, String valor, bool destino) {
    final activo = tocaDestino == destino;
    final color = destino ? Estilo.verde : Estilo.pizarra;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: activo ? color : const Color(0xFFBDBDBD), width: activo ? 2.5 : 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => alElegirCampo(destino),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 54,
              alignment: Alignment.center,
              color: color,
              child: Text(letra, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 21)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontSize: 15, height: 1.1)),
                  Text(valor[0].toUpperCase() + valor.substring(1), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19, height: 1.15)),
                ],
              ),
            ),
            IconButton(tooltip: destino ? 'Elegir destino de una lista' : 'Elegir salida de una lista', icon: const Icon(Icons.list), onPressed: () => alAbrirLista(destino)),
          ],
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.viaje, required this.elegida, required this.mayorCo2, required this.alTocar});

  final Viaje viaje;
  final bool elegida;
  final double mayorCo2;
  final VoidCallback alTocar;

  static String _bs(double v) => '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2).replaceAll('.', ',')} Bs';

  @override
  Widget build(BuildContext context) {
    final gramos = (viaje.co2 * 1000).round();
    return Semantics(
      selected: elegida,
      button: true,
      child: Material(
        color: elegida ? Estilo.crema : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SizedBox(width: 92, child: Text('${viaje.minutos} min', style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w700))),
                    Expanded(child: Text(viaje.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
                    Text(_bs(viaje.bolivianos), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    SizedBox(width: 92, child: Text('$gramos g CO₂', style: const TextStyle(fontSize: 16))),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: max(.012, viaje.co2 / mayorCo2),
                          child: Container(height: 8, decoration: BoxDecoration(color: Estilo.pizarra, borderRadius: BorderRadius.circular(4))),
                        ),
                      ),
                    ),
                  ],
                ),
                if (elegida) ...[const SizedBox(height: 12), for (final t in viaje.tramos) _paso(t)],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paso(Tramo t) {
    final min = max(1, t.minutos.round());
    final (color, texto) = switch (t) {
      Tramo(aPie: true) => (null, 'Camina ${(t.metros / 10).round() * 10} m, $min min'),
      Tramo(taxi: true) => (Estilo.tinta, 'Taxi directo, $min min con la espera'),
      _ => (Color(t.linea!.color), '${t.linea!.tipo.nombre} ${t.linea!.nombre} hasta ${t.puntos.last.nombre}, $min min'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: color == null
                ? const Icon(Icons.directions_walk, size: 22, color: Estilo.pizarra)
                : Center(child: Container(width: 22, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)))),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }
}
