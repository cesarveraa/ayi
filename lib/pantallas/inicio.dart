import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../estado.dart';
import '../estilo.dart';
import '../geo.dart';
import '../mapa.dart';
import '../modelo.dart';
import 'elegir_punto.dart';
import 'lineas.dart';
import 'perfil.dart';
import 'ruta.dart';

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final _mapa = MapController();
  Modo _modo = Modo.minibus;
  LatLng? _aqui;
  Lugar? _desde;
  Lugar? _hasta;

  @override
  void initState() {
    super.initState();
    _ubicar(avisando: false);
  }

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  Future<void> _ubicar({required bool avisando}) async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        throw const PermissionDeniedException(null);
      }
      // La última conocida aparece al instante; la de ahora puede tardar.
      if (!kIsWeb) {
        if (await Geolocator.getLastKnownPosition() case final p?) _estoyEn(p);
      }
      _estoyEn(await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 15))));
    } catch (_) {
      if (avisando && _aqui == null && mounted) avisar(context, 'No se pudo saber dónde estás. Revisa el permiso y que la ubicación esté encendida.');
    }
  }

  void _estoyEn(Position p) {
    if (!mounted) return;
    final punto = LatLng(p.latitude, p.longitude), antes = _aqui;
    setState(() {
      _aqui = punto;
      if (_desde == null || _desde!.punto == antes) _desde = Lugar('Mi ubicación', punto);
    });
    // Fuera de la ciudad no hay líneas que mostrar, así que el mapa se queda en La Paz.
    if (metrosEntre(punto, laPaz) < 40000) _mapa.move(punto, 15);
  }

  Future<void> _abrirBusqueda() async {
    final pedido = await showModalBottomSheet<(Modo, Lugar, Lugar)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Estilo.redondo)),
      builder: (_) => _Busqueda(
        modo: _modo,
        desde: _desde,
        hasta: _hasta,
        aqui: _aqui,
        alCambiar: (modo, desde, hasta) => setState(() {
          _modo = modo;
          _desde = desde;
          _hasta = hasta;
        }),
      ),
    );
    if (pedido == null || !mounted) return;
    final (modo, desde, hasta) = pedido;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => Ruta(modo: modo, desde: desde, hasta: hasta),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = ConEstado.de(context);
    void ir(Widget pantalla) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Logo(alto: 38),
        leading: IconButton(tooltip: 'Mi cuenta', icon: const Icon(Icons.account_circle, size: 28), onPressed: () => ir(const Perfil())),
        actions: [
          IconButton(tooltip: 'Cambiar tema', icon: const Icon(Icons.brightness_6), onPressed: estado.cambiarTema),
          IconButton(tooltip: 'Líneas registradas', icon: const Icon(Icons.route), onPressed: () => ir(const Lineas())),
        ],
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Estilo.redondo)),
      ),
      body: Mapa(
        control: _mapa,
        creditoAbajo: 104,
        alTocar: (punto) {
          setState(() => _hasta = estado.lugares.nombrar(punto));
          _abrirBusqueda();
        },
        marcas: [
          if (_aqui != null) parada(_aqui!, const Color(0xFF1E88E5)),
          if (_desde != null && _desde!.punto != _aqui) origen(_desde!.punto),
          if (_hasta != null) destino(_hasta!.punto),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ir a mi ubicación',
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.primary,
        onPressed: () => _ubicar(avisando: true),
        child: const Icon(Icons.my_location),
      ),
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Estilo.redondo),
        child: PestanasDeModo(
          elegido: _modo,
          alElegir: (m) {
            setState(() => _modo = m);
            _abrirBusqueda();
          },
        ),
      ),
    );
  }
}

class PestanasDeModo extends StatelessWidget {
  const PestanasDeModo({super.key, required this.elegido, required this.alElegir});

  final Modo elegido;
  final ValueChanged<Modo> alElegir;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: elegido.index,
    onDestinationSelected: (i) => alElegir(Modo.values[i]),
    destinations: [for (final m in Modo.values) NavigationDestination(icon: Icon(m.icono), label: m.nombre)],
  );
}

class _Busqueda extends StatefulWidget {
  const _Busqueda({required this.modo, required this.desde, required this.hasta, required this.aqui, required this.alCambiar});

  final Modo modo;
  final Lugar? desde;
  final Lugar? hasta;
  final LatLng? aqui;
  final void Function(Modo, Lugar?, Lugar?) alCambiar;

  @override
  State<_Busqueda> createState() => _BusquedaState();
}

class _BusquedaState extends State<_Busqueda> {
  late Modo _modo = widget.modo;
  late Lugar? _desde = widget.desde;
  late Lugar? _hasta = widget.hasta;

  void _cambiar(VoidCallback f) {
    setState(f);
    widget.alCambiar(_modo, _desde, _hasta);
  }

  @override
  Widget build(BuildContext context) {
    final listo = _desde != null && _hasta != null;
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: PestanasDeModo(elegido: _modo, alElegir: (m) => _cambiar(() => _modo = m)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CampoDeLugar(titulo: 'Origen', icono: Icons.location_on, lugar: _desde, aqui: widget.aqui, alElegir: (l) => _cambiar(() => _desde = l)),
                Align(
                  child: IconButton(
                    tooltip: 'Invertir origen y destino',
                    icon: const Icon(Icons.swap_vert),
                    onPressed: () => _cambiar(() {
                      final antes = _desde;
                      _desde = _hasta;
                      _hasta = antes;
                    }),
                  ),
                ),
                CampoDeLugar(titulo: 'Destino', icono: Icons.flag, lugar: _hasta, aqui: widget.aqui, alElegir: (l) => _cambiar(() => _hasta = l)),
                const SizedBox(height: 20),
                FilledButton(onPressed: listo ? () => Navigator.pop(context, (_modo, _desde!, _hasta!)) : null, child: const Text('Buscar ruta')),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Escribe un lugar y muestra sugerencias, o lo marca en el mapa.
class CampoDeLugar extends StatefulWidget {
  const CampoDeLugar({super.key, required this.titulo, required this.icono, required this.lugar, required this.aqui, required this.alElegir});

  final String titulo;
  final IconData icono;
  final Lugar? lugar;
  final LatLng? aqui;
  final ValueChanged<Lugar> alElegir;

  @override
  State<CampoDeLugar> createState() => _CampoDeLugarState();
}

class _CampoDeLugarState extends State<CampoDeLugar> {
  late final _texto = TextEditingController(text: widget.lugar?.nombre);
  final _foco = FocusNode();
  List<Lugar> _hallados = [];

  @override
  void initState() {
    super.initState();
    _foco.addListener(() {
      if (_foco.hasFocus) {
        _texto.selection = TextSelection(baseOffset: 0, extentOffset: _texto.text.length);
      } else {
        // Un texto a medias no es un lugar: vuelve el que estaba.
        setState(() => _hallados = []);
        _texto.text = widget.lugar?.nombre ?? '';
      }
    });
  }

  @override
  void didUpdateWidget(CampoDeLugar antes) {
    super.didUpdateWidget(antes);
    if (antes.lugar != widget.lugar) _texto.text = widget.lugar?.nombre ?? '';
  }

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _elegir(Lugar l) {
    widget.alElegir(l);
    _foco.unfocus();
  }

  Future<void> _enElMapa() async {
    _foco.unfocus();
    final l = await Navigator.push(
      context,
      MaterialPageRoute<Lugar>(
        builder: (_) => ElegirPunto(titulo: widget.titulo, inicial: widget.lugar?.punto ?? widget.aqui),
      ),
    );
    if (l != null) widget.alElegir(l);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _texto,
              focusNode: _foco,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: widget.titulo, hintText: 'Plaza, zona, avenida…', prefixIcon: Icon(widget.icono)),
              onChanged: (t) => setState(() => _hallados = ConEstado.leer(context).lugares.buscar(t)),
              onSubmitted: (_) {
                if (_hallados.isNotEmpty) _elegir(_hallados.first);
              },
            ),
          ),
          IconButton(tooltip: '${widget.titulo} en el mapa', icon: const Icon(Icons.edit_location_alt), onPressed: _enElMapa),
        ],
      ),
      if (_foco.hasFocus && widget.aqui != null && _hallados.isEmpty)
        ListTile(leading: const Icon(Icons.my_location), title: const Text('Mi ubicación'), onTap: () => _elegir(Lugar('Mi ubicación', widget.aqui!))),
      for (final l in _hallados.take(5))
        ListTile(
          dense: true,
          title: Text(l.nombre, style: Theme.of(context).textTheme.bodyLarge),
          subtitle: Text(l.tipo),
          onTap: () => _elegir(l),
        ),
    ],
  );
}
