import 'package:flutter/material.dart';

import '../estado.dart';
import '../estilo.dart';
import '../servidor.dart';
import 'ingreso.dart';
import 'lineas.dart';

class Perfil extends StatelessWidget {
  const Perfil({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = ConEstado.de(context);
    final cuenta = estado.cuenta;
    void ir(Widget pantalla) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));
    final mias = estado.lineas.where((l) => l.mia).length;
    final porRevisar = estado.lineas.where((l) => !l.publica).length;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF00695C), Color(0xFF26A69A)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              CircleAvatar(
                radius: 46,
                backgroundColor: Colors.white,
                child: Image.asset('imagenes/icono.png', height: 52, color: Estilo.verde, excludeFromSemantics: true),
              ),
              const SizedBox(height: 12),
              Text(
                cuenta?.nombre ?? 'Sin cuenta',
                style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w700),
              ),
              if (cuenta != null) Text(cuenta.correo, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 24),
              Expanded(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Color(0xFF00695C),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTileTheme(
                      iconColor: Colors.white,
                      textColor: Colors.white,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (cuenta == null && estado.servidor.hay)
                            ListTile(
                              leading: const Icon(Icons.login),
                              title: const Text('Iniciar sesión o registrarse'),
                              onTap: () => ir(const Ingreso(nueva: false)),
                            ),
                          ListTile(
                            leading: const Icon(Icons.directions_bus),
                            title: const Text('Líneas registradas'),
                            subtitle: cuenta == null
                                ? null
                                : Text(cuenta.admin ? 'Por revisar: $porRevisar' : (mias == 1 ? 'Registraste 1' : 'Registraste $mias')),
                            onTap: () => ir(const Lineas()),
                          ),
                          ListTile(
                            leading: Icon(estado.conectado ? Icons.cloud_done : Icons.cloud_off),
                            title: Text(estado.conectado ? 'Conectado' : 'Sin conexión con el servidor'),
                            subtitle: Text(switch (estado.fuente) {
                              'osm' => 'Recorridos de colaboradores de OpenStreetMap, con licencia ODbL',
                              'ejemplo' => 'Red de ejemplo: las líneas son inventadas',
                              _ => 'Recorridos del servidor',
                            }),
                            onTap: estado.servidor.hay ? estado.actualizar : null,
                          ),
                          if (cuenta != null) ...[
                            const Divider(color: Color(0xFF80CBC4), height: 32),
                            ListTile(leading: const Icon(Icons.logout), title: const Text('Cerrar sesión'), onTap: estado.salir),
                            ListTile(
                              leading: const Icon(Icons.person_remove),
                              title: const Text('Borrar mi cuenta'),
                              onTap: () => showDialog<void>(context: context, builder: (_) => const _BorrarCuenta()),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BorrarCuenta extends StatefulWidget {
  const _BorrarCuenta();

  @override
  State<_BorrarCuenta> createState() => _BorrarCuentaState();
}

class _BorrarCuentaState extends State<_BorrarCuenta> {
  final _clave = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _borrar() async {
    final navegador = Navigator.of(context);
    try {
      await ConEstado.leer(context).borrarCuenta(_clave.text);
      navegador.pop();
    } on Aviso catch (a) {
      if (mounted) setState(() => _error = a.texto);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¿Borrar tu cuenta?'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Se borran tus datos y las líneas que nadie revisó. Las ya publicadas se quedan, sin tu nombre.'),
        const SizedBox(height: 14),
        TextField(
          controller: _clave,
          obscureText: true,
          decoration: InputDecoration(labelText: 'Contraseña', errorText: _error),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
        onPressed: _borrar,
        child: const Text('Borrar cuenta'),
      ),
    ],
  );
}
