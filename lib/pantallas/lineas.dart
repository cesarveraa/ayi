import 'package:flutter/material.dart';

import '../estado.dart';
import '../estilo.dart';
import '../geo.dart';
import '../lugares.dart';
import '../mapa.dart';
import '../modelo.dart';
import '../servidor.dart';
import 'ingreso.dart';
import 'registrar.dart';

class Lineas extends StatefulWidget {
  const Lineas({super.key});

  @override
  State<Lineas> createState() => _LineasState();
}

class _LineasState extends State<Lineas> {
  String _texto = '';
  Modo? _modo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _traer());
  }

  Future<void> _traer() async {
    if (!mounted) return;
    try {
      await ConEstado.leer(context).actualizarLineas();
    } on Aviso catch (a) {
      if (mounted) avisar(context, a);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ConEstado.de(context);
    final buscado = Lugares.simple(_texto);
    final lineas = [
      for (final l in estado.lineas)
        if ((_modo == null || l.modo == _modo) &&
            Lugares.simple('${l.nombre} ${l.sindicato} ${[for (final p in l.paradas) p.nombre].join(' ')}').contains(buscado))
          l,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Líneas registradas')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Registrar línea', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        onPressed: () =>
            Navigator.push(context, MaterialPageRoute<void>(builder: (_) => estado.cuenta == null ? const Ingreso(nueva: true) : const Registrar())),
      ),
      body: RefreshIndicator(
        onRefresh: _traer,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Buscar por línea, sindicato o parada', prefixIcon: Icon(Icons.search)),
              onChanged: (t) => setState(() => _texto = t),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final m in Modo.conLineas)
                  ChoiceChip(label: Text(m.nombre), selected: _modo == m, onSelected: (si) => setState(() => _modo = si ? m : null)),
              ],
            ),
            const SizedBox(height: 8),
            if (lineas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  estado.lineas.isNotEmpty
                      ? 'Ninguna línea coincide con la búsqueda.'
                      : estado.cuenta == null
                      ? 'Todavía no hay líneas registradas. Con una cuenta puedes agregar las que conoces, parada por parada.'
                      : 'Todavía no hay líneas registradas. Agrega una que conozcas, parada por parada.',
                ),
              ),
            for (final l in lineas)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: colorDeLinea(l.modo, l.nombre),
                  child: Icon(l.modo.icono, color: Colors.white),
                ),
                title: Text('${l.modo.nombre} ${l.nombre}', style: Theme.of(context).textTheme.titleMedium),
                subtitle: Text([if (l.sindicato.isNotEmpty) l.sindicato, if (!l.vigente) 'Ya no pasa', if (!l.publica) 'Por revisar'].join('. ')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _VerLinea(id: l.id!))),
              ),
          ],
        ),
      ),
    );
  }
}

class _VerLinea extends StatefulWidget {
  const _VerLinea({required this.id});

  final int id;

  @override
  State<_VerLinea> createState() => _VerLineaState();
}

class _VerLineaState extends State<_VerLinea> {
  bool _ocupado = false;

  Future<void> _hacer(Future<void> Function() accion, String listo, {bool salir = false}) async {
    setState(() => _ocupado = true);
    final estado = ConEstado.leer(context), navegador = Navigator.of(context);
    try {
      await accion();
      if (mounted) avisar(context, listo);
      if (salir) navegador.pop();
      await estado.actualizarLineas();
    } on Aviso catch (a) {
      if (mounted) avisar(context, a);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _borrar(Linea l) async {
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Borrar la línea ${l.nombre}?'),
        content: Text(l.publica ? 'Dejará de aparecer en las búsquedas de todos.' : 'No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (si == true && mounted) {
      await _hacer(() => ConEstado.leer(context).servidor.borrar(l), 'Línea borrada.', salir: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ConEstado.de(context);
    final l = estado.lineas.where((l) => l.id == widget.id).firstOrNull;
    if (l == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Esta línea ya no existe.')),
      );
    }
    final color = colorDeLinea(l.modo, l.nombre);
    final admin = estado.cuenta?.admin ?? false;
    var metros = 0.0;
    for (var i = 1; i < l.paradas.length; i++) {
      metros += metrosEntre(l.puntos[i - 1], l.puntos[i]);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('${l.modo.nombre} ${l.nombre}'),
        actions: [
          if (l.mia || admin) ...[
            IconButton(
              tooltip: 'Corregir',
              icon: const Icon(Icons.edit),
              onPressed: _ocupado ? null : () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Registrar(linea: l))),
            ),
            IconButton(tooltip: 'Borrar', icon: const Icon(Icons.delete), onPressed: _ocupado ? null : () => _borrar(l)),
          ],
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Mapa(
              key: ValueKey(Object.hashAll(l.puntos)),
              encuadre: l.puntos,
              lineas: [trazo(l.puntos, color)],
              marcas: [for (final (i, p) in l.puntos.indexed) parada(p, color, i + 1)],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text([if (l.sindicato.isNotEmpty) l.sindicato, l.sentido, enMetros(metros), if (!l.vigente) 'Ya no pasa'].join(', ')),
                if (l.autor != null) Text('Registrada por ${l.autor}', style: Theme.of(context).textTheme.bodySmall),
                if (!l.publica)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: admin
                        ? FilledButton(
                            onPressed: _ocupado ? null : () => _hacer(() => estado.servidor.publicar(l), 'Línea publicada para todos.'),
                            child: const Text('Publicar para todos'),
                          )
                        : const Text('Por revisar: ya aparece en tus búsquedas. Las demás personas la verán cuando se apruebe.'),
                  ),
                const SizedBox(height: 12),
                for (final (i, p) in l.paradas.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text('${i + 1}', style: Theme.of(context).textTheme.titleMedium!.copyWith(color: Theme.of(context).colorScheme.primary)),
                        ),
                        Expanded(child: Text(p.nombre.isEmpty ? 'Parada ${i + 1}' : p.nombre)),
                      ],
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
