import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ciudad.dart';
import 'estilo.dart';
import 'inicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(App(ciudad: Ciudad.leer(await rootBundle.loadString('datos/ciudad.json'))));
}

class App extends StatelessWidget {
  const App({super.key, required this.ciudad});

  final Ciudad ciudad;

  @override
  Widget build(BuildContext context) =>
      MaterialApp(title: 'Ayi', debugShowCheckedModeBanner: false, theme: Estilo.tema(), home: Inicio(ciudad: ciudad));
}
