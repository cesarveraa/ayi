import 'package:flutter/material.dart';

import 'ciudad.dart';
import 'estilo.dart';
import 'guardadas.dart';
import 'mapa.dart';
import 'panel.dart';
import 'ruta.dart';

class Inicio extends StatefulWidget {
  const Inicio({super.key, required this.ciudad});

  final Ciudad ciudad;

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  late Lugar _desde = widget.ciudad.paradas.first;
  late Lugar _hasta = widget.ciudad.paradas.firstWhere((p) => p.nombre == 'Campus Sur', orElse: () => widget.ciudad.paradas.last);
  bool _tocaDestino = false;
  List<Linea> _propias = [];
  List<Viaje> _viajes = [];
  int _elegido = 0;

  /// Distinto de null mientras se dibuja una línea.
  List<Lugar>? _dibujo;

  Ciudad get _ciudad => widget.ciudad.con(_propias);

  @override
  void initState() {
    super.initState();
    _viajes = comparar(_ciudad, _desde, _hasta);
    Guardadas.leer().then((l) {
      if (mounted && l.isNotEmpty) _cambiar(() => _propias = l);
    });
  }

  void _cambiar(VoidCallback f) => setState(() {
    f();
    _viajes = comparar(_ciudad, _desde, _hasta);
    _elegido = 0;
  });

  void _tocar(Lugar p) {
    if (_dibujo != null) {
      setState(() => _dibujo!.add(_pegar(p)));
    } else if (_tocaDestino) {
      _cambiar(() => _hasta = _pegar(p));
    } else {
      _cambiar(() {
        _desde = _pegar(p);
        _tocaDestino = true;
      });
    }
  }

  /// Un toque cerca de una parada cuenta como esa parada.
  Lugar _pegar(Lugar p) {
    final c = _ciudad.paradas.reduce((a, b) => p.metrosA(a) <= p.metrosA(b) ? a : b);
    return p.metrosA(c) < 170 ? c : Lugar(p.x, p.y, _ciudad.describir(p));
  }

  Future<void> _elegirDeLista(bool destino) async {
    final p = await showModalBottomSheet<Lugar>(
      context: context,
      builder: (context) => ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(destino ? '¿A dónde vas?' : '¿De dónde sales?', style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final p in [...widget.ciudad.paradas]..sort((a, b) => a.nombre.compareTo(b.nombre)))
            ListTile(title: Text(p.nombre), onTap: () => Navigator.pop(context, p)),
        ],
      ),
    );
    if (p != null) _cambiar(() => destino ? _hasta = p : _desde = p);
  }

  Future<void> _guardarDibujo() async {
    final datos = await showDialog<(String, Tipo)>(context: context, builder: (_) => const _DatosDeLinea());
    if (datos == null) return;
    const colores = [0xFF00796B, 0xFFAD1457, 0xFF5D4037, 0xFF283593, 0xFFBF360C];
    final linea = Linea(nombre: datos.$1, tipo: datos.$2, color: colores[_propias.length % colores.length], paradas: _dibujo!, propia: true);
    _cambiar(() {
      _propias = [..._propias, linea];
      _dibujo = null;
    });
    await Guardadas.escribir(_propias);
  }

  Future<void> _verLineas() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (hoja) => StatefulBuilder(
        builder: (context, refrescar) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text('Líneas', style: Theme.of(context).textTheme.titleLarge)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(hoja);
                  setState(() => _dibujo = []);
                },
                child: const Text('Dibujar una línea nueva'),
              ),
            ),
            for (final l in _ciudad.lineas)
              ListTile(
                leading: Container(width: 14, height: 38, decoration: BoxDecoration(color: Color(l.color), borderRadius: BorderRadius.circular(7))),
                title: Text('${l.tipo.nombre} ${l.nombre}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('De ${l.paradas.first.nombre} a ${l.paradas.last.nombre}'),
                trailing: !l.propia
                    ? null
                    : IconButton(
                        tooltip: 'Borrar ${l.nombre}',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          _cambiar(() => _propias = [..._propias]..remove(l));
                          Guardadas.escribir(_propias);
                          refrescar(() {});
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tamano = MediaQuery.sizeOf(context);
    final ancha = tamano.width > 860;
    final dibujo = _dibujo;
    final mapa = Mapa(
      ciudad: _ciudad,
      alTocar: _tocar,
      desde: dibujo == null ? _desde : null,
      hasta: dibujo == null ? _hasta : null,
      viaje: dibujo == null && _viajes.isNotEmpty ? _viajes[_elegido] : null,
      dibujo: dibujo ?? const [],
    );
    final panel = dibujo != null
        ? _Dibujando(
            paradas: dibujo.length,
            deshacer: dibujo.isEmpty ? null : () => setState(dibujo.removeLast),
            cancelar: () => setState(() => _dibujo = null),
            guardar: dibujo.length < 2 ? null : _guardarDibujo,
          )
        : Panel(
            desde: _ciudad.describir(_desde),
            hasta: _ciudad.describir(_hasta),
            tocaDestino: _tocaDestino,
            alElegirCampo: (destino) => setState(() => _tocaDestino = destino),
            alAbrirLista: _elegirDeLista,
            alInvertir: () => _cambiar(() {
              final antes = _desde;
              _desde = _hasta;
              _hasta = antes;
            }),
            viajes: _viajes,
            elegido: _elegido,
            alElegir: (i) => setState(() => _elegido = i),
          );
    final barra = Row(
      children: [
        const Logo(),
        const SizedBox(width: 10),
        Text('Ayi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 30)),
        const Spacer(),
        if (dibujo == null) TextButton(onPressed: _verLineas, child: const Text('Líneas')),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: ancha
            ? Row(
                children: [
                  SizedBox(
                    width: 430,
                    child: Column(
                      children: [
                        Padding(padding: const EdgeInsets.fromLTRB(24, 18, 16, 8), child: barra),
                        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), child: panel)),
                      ],
                    ),
                  ),
                  Expanded(child: mapa),
                ],
              )
            : Column(
                children: [
                  Padding(padding: const EdgeInsets.fromLTRB(16, 8, 8, 8), child: barra),
                  SizedBox(height: tamano.height * .42, child: mapa),
                  Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), child: panel)),
                ],
              ),
      ),
    );
  }
}

class _Dibujando extends StatelessWidget {
  const _Dibujando({required this.paradas, required this.deshacer, required this.cancelar, required this.guardar});

  final int paradas;
  final VoidCallback? deshacer;
  final VoidCallback cancelar;
  final VoidCallback? guardar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Dibuja la línea', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 6),
      Text(paradas == 0 ? 'Toca el mapa en cada parada, en orden.' : paradas == 1 ? 'Va una parada. Falta al menos otra.' : 'Van $paradas paradas.'),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton(onPressed: guardar, child: const Text('Guardar línea')),
          TextButton(onPressed: deshacer, child: const Text('Quitar la última')),
          TextButton(onPressed: cancelar, child: const Text('Cancelar')),
        ],
      ),
    ],
  );
}

class _DatosDeLinea extends StatefulWidget {
  const _DatosDeLinea();

  @override
  State<_DatosDeLinea> createState() => _DatosDeLineaState();
}

class _DatosDeLineaState extends State<_DatosDeLinea> {
  final _nombre = TextEditingController();
  Tipo _tipo = Tipo.minibus;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _aceptar() {
    final n = _nombre.text.trim();
    if (n.isNotEmpty) Navigator.pop(context, (n, _tipo));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¿Qué línea es?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nombre,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(labelText: 'Nombre o número'),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _aceptar(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in [Tipo.minibus, Tipo.bus, Tipo.teleferico])
              ChoiceChip(label: Text(t.nombre), selected: _tipo == t, onSelected: (_) => setState(() => _tipo = t)),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: _nombre.text.trim().isEmpty ? null : _aceptar, child: const Text('Guardar')),
    ],
  );
}
