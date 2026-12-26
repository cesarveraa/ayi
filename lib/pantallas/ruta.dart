import 'package:flutter/material.dart';

import '../estado.dart';
import '../geo.dart';
import '../mapa.dart';
import '../modelo.dart';
import '../servidor.dart';

/// Una forma de llegar. Sin modo combina todos los transportes.
class _Forma {
  const _Forma(this.nombre, this.icono, this.modos);

  final String nombre;
  final IconData icono;
  final Set<Modo> modos;
}

final _formas = [
  for (final m in Modo.values) _Forma(m.nombre, m.icono, {m}),
  _Forma('Combinado', Icons.alt_route, Modo.conLineas.toSet()),
];

/// El viaje en el mapa, comparado entre transportes.
class Ruta extends StatefulWidget {
  const Ruta({super.key, required this.modo, required this.desde, required this.hasta});

  final Modo modo;
  final Lugar desde;
  final Lugar hasta;

  @override
  State<Ruta> createState() => _RutaState();
}

class _RutaState extends State<Ruta> {
  late int _forma = widget.modo.index;
  int _opcion = 0;

  /// Por forma de llegar: null mientras se busca, vacía si no se llega así.
  final _viajes = List<List<Viaje>?>.filled(_formas.length, null);

  /// Lo que dijo el servidor si pidió esperar.
  String? _tope;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _formas.length; i++) {
      _buscar(i);
    }
  }

  Future<void> _buscar(int i) async {
    final modos = _formas[i].modos;
    var viajes = <Viaje>[];
    try {
      viajes = await ConEstado.leer(context).buscar(widget.desde.punto, widget.hasta.punto, modos);
    } on Aviso catch (a) {
      _tope = a.texto;
    }
    // Caminar siempre es una opción, pero no cuenta como llegar en ese transporte.
    viajes = [
      for (final v in viajes)
        if (modos.length > 1 ? v.modos.length > 1 : v.modos.isNotEmpty) v,
    ];
    if (mounted) setState(() => _viajes[i] = viajes);
  }

  @override
  Widget build(BuildContext context) {
    final opciones = _viajes[_forma];
    final viaje = opciones == null || opciones.isEmpty ? null : opciones[_opcion];
    final forma = _formas[_forma];
    return Scaffold(
      appBar: AppBar(title: Text(_forma == _formas.length - 1 ? 'Ruta combinada' : 'Ruta en ${forma.nombre}')),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Mapa(
              key: ValueKey((_forma, _opcion, viaje == null)),
              encuadre: viaje == null ? [widget.desde.punto, widget.hasta.punto] : [for (final t in viaje.tramos) ...t.trazo],
              lineas: viaje == null ? const [] : trazos(viaje),
              marcas: [
                for (final t in viaje?.tramos ?? const <Tramo>[])
                  if (t.linea != null) ...[parada(t.trazo.first, t.color), parada(t.trazo.last, t.color)],
                origen(widget.desde.punto),
                destino(widget.hasta.punto),
              ],
            ),
          ),
          Expanded(
            flex: 6,
            child: Column(
              children: [
                _Comparacion(
                  viajes: _viajes,
                  elegida: _forma,
                  alElegir: (i) => setState(() {
                    _forma = i;
                    _opcion = 0;
                  }),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: switch (opciones) {
                      null => const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      [] when _tope != null => Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text(_tope!)),
                      [] => _SinRuta(forma: forma.nombre, conectado: ConEstado.de(context).conectado),
                      _ => _Detalle(
                        desde: widget.desde,
                        hasta: widget.hasta,
                        opciones: opciones,
                        opcion: _opcion,
                        alElegir: (i) => setState(() => _opcion = i),
                      ),
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Los transportes con el tiempo y el precio de su mejor opción.
class _Comparacion extends StatelessWidget {
  const _Comparacion({required this.viajes, required this.elegida, required this.alElegir});

  final List<List<Viaje>?> viajes;
  final int elegida;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final barra = Theme.of(context).navigationBarTheme;
    return Material(
      color: barra.backgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (final (i, f) in _formas.indexed)
              // Si nada se combina, esa pestaña no aporta.
              if (i < Modo.values.length || (viajes[i]?.isNotEmpty ?? false))
                Expanded(
                  child: Semantics(
                    selected: i == elegida,
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => alElegir(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        decoration: BoxDecoration(color: i == elegida ? colores.surface : null, borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          children: [
                            Icon(f.icono, size: 22),
                            FittedBox(
                              child: Text(f.nombre, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            ),
                            FittedBox(
                              child: Text(switch (viajes[i]) {
                                null => '…',
                                [] => 'No llega',
                                [final v, ...] => '${v.minutos} min',
                              }, style: const TextStyle(fontSize: 14)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _SinRuta extends StatelessWidget {
  const _SinRuta({required this.forma, required this.conectado});

  final String forma;
  final bool conectado;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('No hay una ruta en $forma', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text('Ninguna línea registrada pasa a menos de 800 m a pie de los dos puntos. Prueba con otro transporte.'),
        if (!conectado) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Estás sin conexión: se buscó en las líneas guardadas en el teléfono.')),
      ],
    ),
  );
}

class _Detalle extends StatelessWidget {
  const _Detalle({required this.desde, required this.hasta, required this.opciones, required this.opcion, required this.alElegir});

  final Lugar desde;
  final Lugar hasta;
  final List<Viaje> opciones;
  final int opcion;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final v = opciones[opcion];
    final estado = ConEstado.de(context);
    final esTaxi = v.modos.contains(Modo.taxi);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (opciones.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final (i, o) in opciones.indexed)
                  ChoiceChip(
                    label: Text('${[for (final t in o.tramos) ?t.linea].join(' + ')}: ${o.minutos} min'),
                    selected: i == opcion,
                    onSelected: (_) => alElegir(i),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              _Dato('${v.minutos} min', enMetros(v.metros)),
              _Dato(enBolivianos(v.bolivianos), 'Precio'),
              _Dato('${(v.co2 * 1000).round()} g', 'CO₂ por persona'),
            ],
          ),
        ),
        for (final t in v.tramos)
          if (!t.aPie || t.metros > 15) _Paso(t),
        const SizedBox(height: 10),
        Text('De ${desde.nombre} a ${hasta.nombre}.', style: textos.bodySmall),
        Text(
          esTaxi ? 'El taxi se estima en línea recta con un rodeo promedio, sin tráfico.' : 'El tiempo, el precio y el CO₂ son estimados.',
          style: textos.bodySmall,
        ),
        if (!estado.conectado)
          Text(
            estado.fuente == 'ejemplo' ? 'Red de ejemplo: estas líneas son inventadas.' : 'Sin conexión: se usaron las líneas guardadas en el teléfono.',
            style: textos.bodySmall,
          )
        else if (estado.fuente == 'ejemplo')
          Text('Red de ejemplo: estas líneas son inventadas.', style: textos.bodySmall),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.valor, this.nombre);

  final String valor;
  final String nombre;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(valor, style: Theme.of(context).textTheme.titleLarge),
        Text(nombre, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _Paso extends StatelessWidget {
  const _Paso(this.t);

  final Tramo t;

  @override
  Widget build(BuildContext context) {
    final minutos = t.minutos < 1 ? 1 : t.minutos.round();
    final espera = t.espera.round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: t.color,
            child: Icon(t.aPie ? Icons.directions_walk : t.modo!.icono, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.aPie
                      ? 'Camina ${enMetros(t.metros)}'
                      : (t.linea == null ? 'Taxi, ${enMetros(t.metros)}' : '${t.modo!.nombre} ${t.linea}, ${enMetros(t.metros)}'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (t.sentido?.startsWith('hacia') ?? false) Text(t.sentido!),
                if (t.tambien.isNotEmpty) Text('También te sirve: ${t.tambien.take(8).join(', ')}${t.tambien.length > 8 ? ' y ${t.tambien.length - 8} más' : ''}'),
                Text('$minutos min${espera > 0 ? ' y unos $espera de espera' : ''}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
