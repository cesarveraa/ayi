import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'estado.dart';
import 'estilo.dart';
import 'pantallas/bienvenida.dart';
import 'pantallas/inicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final estado = await Estado.abrir();
  runApp(Ayi(estado: estado));
  unawaited(estado.actualizar());
}

class Ayi extends StatelessWidget {
  const Ayi({super.key, required this.estado});

  final Estado estado;

  @override
  Widget build(BuildContext context) => ConEstado(
    estado: estado,
    child: Builder(
      builder: (context) {
        final e = ConEstado.de(context);
        return MaterialApp(
          title: 'AYI',
          debugShowCheckedModeBanner: false,
          locale: const Locale('es', 'BO'),
          supportedLocales: const [Locale('es', 'BO')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, pantalla) => AnnotatedRegion(value: _barrasDelSistema(Theme.of(context)), child: pantalla!),
          theme: Estilo.claro(),
          darkTheme: Estilo.oscuro(),
          themeMode: e.oscuro ? ThemeMode.dark : ThemeMode.light,
          home: e.yaEntro ? const Inicio() : const Bienvenida(),
        );
      },
    ),
  );
}

SystemUiOverlayStyle _barrasDelSistema(ThemeData tema) {
  final iconos = tema.brightness == Brightness.light ? Brightness.dark : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconos,
    systemNavigationBarColor: tema.colorScheme.surface,
    systemNavigationBarIconBrightness: iconos,
  );
}
