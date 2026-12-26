import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../estado.dart';
import '../estilo.dart';
import '../geo.dart';
import '../mapa.dart';
import '../modelo.dart';
import '../servidor.dart';

enum _Herramienta {
  parada('Agregar parada', Icons.add_location_alt, Color(0xFF1565C0)),
  mover('Mover parada', Icons.open_with, Color(0xFF2E7D32)),
  borrar('Borrar parada', Icons.delete, Color(0xFFC62828));

  const _Herramienta(this.nombre, this.icono, this.color);

  final String nombre;
  final IconData icono;
  final Color color;
}

/// Registra o corrige una línea tocando sus paradas en el mapa, en orden.
class Registrar extends StatefulWidget {
  const Registrar({super.key, this.linea});

  final Linea? linea;

  @override
  State<Registrar> createState() => _RegistrarState();
}

class _RegistrarState extends State<Registrar> {
  late final List<Lugar> _paradas = [...?widget.linea?.paradas];
  var _herramienta = _Herramienta.parada;

  /// La parada que se está moviendo.
  int? _tomada;
  bool _cambio = false;

  Lugar _nombrar(LatLng p) => ConEstado.leer(context).lugares.nombrar(p);

  void _tocar(LatLng p) {
    if (_herramienta == _Herramienta.parada) {
      if (_paradas.length >= 200) return avisar(context, 'Una línea puede tener hasta 200 paradas.');
      return _editar(() => _paradas.add(_nombrar(p)));
    }
    if (_tomada case final i?) {
      return _editar(() {
        _paradas[i] = _nombrar(p);
        _tomada = null;
      });
    }
    if (_paradas.isEmpty) return;
    var cual = 0;
    for (var i = 1; i < _paradas.length; i++) {
      if (metrosEntre(p, _paradas[i].punto) < metrosEntre(p, _paradas[cual].punto)) cual = i;
    }
    if (_herramienta == _Herramienta.borrar) {
      if (metrosEntre(p, _paradas[cual].punto) < 250) _editar(() => _paradas.removeAt(cual));
    } else {
      setState(() => _tomada = cual);
    }
  }

  void _editar(VoidCallback f) => setState(() {
    f();
    _cambio = true;
  });

  Future<void> _guardar() async {
    final guardo = await showDialog<bool>(
      context: context,
      builder: (_) => _Datos(linea: widget.linea, paradas: _paradas),
    );
    if (guardo != true || !mounted) return;
    setState(() => _cambio = false);
    avisar(context, 'Línea guardada. Ya aparece en tus búsquedas.');
    // Espera a que PopScope se entere de que ya no hay cambios.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _salir() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Salir sin guardar?'),
        content: const Text('Se perderán las paradas que marcaste.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Seguir editando')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salir')),
        ],
      ),
    );
    if (si == true && mounted) {
      setState(() => _cambio = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  String get _ayuda {
    if (_tomada case final i?) return 'Toca dónde va la parada ${i + 1}.';
    if (_herramienta == _Herramienta.mover) return 'Toca la parada que quieres mover.';
    if (_herramienta == _Herramienta.borrar) return 'Toca la parada que quieres borrar.';
    return switch (_paradas.length) {
      0 => 'Toca el mapa en cada parada, en orden.',
      1 => 'Falta al menos otra parada.',
      final n => '$n paradas. La última: ${_paradas.last.nombre}.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.linea == null ? Modo.minibus.color : colorDeLinea(widget.linea!.modo, widget.linea!.nombre);
    final puntos = [for (final p in _paradas) p.punto];
    return PopScope(
      canPop: !_cambio,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _salir();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.linea == null ? 'Registrar línea' : 'Corregir ${widget.linea!.nombre}')),
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Mapa(
                    encuadre: widget.linea?.puntos,
                    alTocar: _tocar,
                    lineas: [if (puntos.length > 1) trazo(puntos, color)],
                    marcas: [for (final (i, p) in puntos.indexed) parada(p, i == _tomada ? _Herramienta.mover.color : color, i + 1)],
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Column(
                      children: [
                        for (final h in _Herramienta.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: FloatingActionButton(
                              heroTag: h,
                              tooltip: h.nombre,
                              backgroundColor: h == _herramienta ? h.color : const Color(0xFF616161),
                              foregroundColor: Colors.white,
                              onPressed: () => setState(() {
                                _herramienta = h;
                                _tomada = null;
                              }),
                              child: Icon(h.icono),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(child: Semantics(liveRegion: true, child: Text(_ayuda))),
                    const SizedBox(width: 12),
                    FilledButton.icon(onPressed: _paradas.length < 2 ? null : _guardar, icon: const Icon(Icons.save), label: const Text('Guardar')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Datos extends StatefulWidget {
  const _Datos({required this.linea, required this.paradas});

  final Linea? linea;
  final List<Lugar> paradas;

  @override
  State<_Datos> createState() => _DatosState();
}

class _DatosState extends State<_Datos> {
  late final _nombre = TextEditingController(text: widget.linea?.nombre);
  late final _sindicato = TextEditingController(text: widget.linea?.sindicato);
  late var _modo = widget.linea?.modo ?? Modo.minibus;
  late var _sentido = widget.linea?.sentido ?? Linea.sentidos.first;
  late var _vigente = widget.linea?.vigente ?? true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _sindicato.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nombre.text.trim().isEmpty) return setState(() => _error = 'Escribe el nombre o número de la línea.');
    setState(() {
      _enviando = true;
      _error = null;
    });
    final estado = ConEstado.leer(context), navegador = Navigator.of(context);
    try {
      await estado.servidor.guardar(
        Linea(
          id: widget.linea?.id,
          nombre: _nombre.text.trim(),
          modo: _modo,
          sindicato: _sindicato.text.trim(),
          sentido: _sentido,
          vigente: _vigente,
          paradas: widget.paradas,
        ),
      );
    } on Aviso catch (a) {
      if (mounted) {
        setState(() {
          _error = a.texto;
          _enviando = false;
        });
      }
      return;
    }
    try {
      await estado.actualizarLineas();
    } on Aviso {
      // Ya se guardó en el servidor; la lista se trae después.
    }
    navegador.pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Guardar línea'),
    scrollable: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [for (final m in Modo.conLineas) ChoiceChip(label: Text(m.nombre), selected: _modo == m, onSelected: (_) => setState(() => _modo = m))],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nombre,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Línea', hintText: 'Nombre o número', counterText: ''),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _sindicato,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Sindicato u operador', helperText: 'Opcional', counterText: ''),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _sentido,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Sentido'),
          items: [for (final s in Linea.sentidos) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (s) => setState(() => _sentido = s!),
        ),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Vigente'), value: _vigente, onChanged: (v) => setState(() => _vigente = v)),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ],
    ),
    actions: [
      TextButton(onPressed: _enviando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: _enviando ? null : _guardar, child: Text(_enviando ? 'Guardando…' : 'Guardar')),
    ],
  );
}
