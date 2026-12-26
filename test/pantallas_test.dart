import 'dart:convert';

import 'package:ayi/estado.dart';
import 'package:ayi/main.dart';
import 'package:ayi/mapa.dart';
import 'package:ayi/pantallas/registrar.dart';
import 'package:ayi/servidor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Un servidor mínimo: guarda en memoria las líneas que le mandan.
class Falso {
  Falso({this.caido = false});

  bool caido;
  bool tope = false;
  final lineas = <Map<String, dynamic>>[];
  final pedidos = <String>[];

  late final cliente = MockClient((r) async {
    pedidos.add('${r.method} ${r.url.path}');
    if (caido) throw http.ClientException('sin red');
    http.Response json(Object? cuerpo, [int estado = 200]) => http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), estado);
    final cuenta = {'id': 1, 'nombre': 'Ana', 'correo': 'ana@ejemplo.com', 'admin': false};
    switch ('${r.method} ${r.url.path}') {
      case 'POST /cuentas':
        return json({'sesion': 's', 'cuenta': cuenta}, 201);
      case 'POST /sesiones':
        return json({'detail': 'El correo o la contraseña no coinciden.'}, 401);
      case 'GET /cuenta':
        return json(cuenta);
      case 'GET /red':
        return json({'fuente': 'osm', 'recorridos': []});
      case 'GET /lineas/registradas':
        return json(lineas);
      case 'POST /lineas/registradas':
        lineas.add({...jsonDecode(r.body) as Map<String, dynamic>, 'id': 1, 'publica': false, 'mia': true, 'autor': 'Ana'});
        return json(lineas.last, 201);
      default:
        return tope ? json({'detail': 'Espera un minuto.'}, 429) : json({'detail': 'No hay viajes.'}, 404);
    }
  });
}

Future<Estado> abrir(WidgetTester t, Falso falso, {Map<String, Object> guardado = const {}}) async {
  Mapa.conFondo = false;
  t.view.physicalSize = const Size(412, 892);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues(guardado);
  final estado = (await t.runAsync(() async {
    final e = await Estado.abrir(servidor: Servidor('http://prueba', falso.cliente));
    await e.actualizar();
    return e;
  }))!;
  await t.pumpWidget(Ayi(estado: estado));
  await t.pumpAndSettle();
  return estado;
}

Future<void> escribir(WidgetTester t, String campo, String texto) => t.enterText(find.widgetWithText(TextField, campo), texto);

void main() {
  testWidgets('se entra sin cuenta y se busca sin conexión con la red de ejemplo', (t) async {
    await abrir(t, Falso(caido: true));
    await t.tap(find.text('Continuar sin iniciar sesión'));
    await t.pumpAndSettle();
    await t.tap(find.text('Teleférico'));
    await t.pumpAndSettle();
    await escribir(t, 'Origen', 'cementerio general de la paz');
    await t.pumpAndSettle();
    await t.tap(find.text('Cementerio General de La Paz'));
    await t.pumpAndSettle();
    await escribir(t, 'Destino', 'plaza espana');
    await t.pumpAndSettle();
    await t.tap(find.text('Plaza España'));
    await t.pumpAndSettle();
    await t.tap(find.text('Buscar ruta'));
    await t.pumpAndSettle();
    expect(find.text('Ruta en Teleférico'), findsOneWidget);
    await t.tap(find.text('Taxi'));
    await t.pumpAndSettle();
    expect(find.textContaining('Bs '), findsOneWidget);
    expect(find.text('Red de ejemplo: estas líneas son inventadas.'), findsOneWidget);
  });

  testWidgets('crear una cuenta valida los datos y abre el mapa', (t) async {
    final estado = await abrir(t, Falso());
    await t.tap(find.text('Registrarse con correo electrónico'));
    await t.pumpAndSettle();
    final boton = find.widgetWithText(FilledButton, 'Crear cuenta');
    await t.tap(boton);
    await t.pumpAndSettle();
    expect(find.text('Escribe tu nombre'), findsOneWidget);
    await escribir(t, 'Nombre', 'Ana');
    await escribir(t, 'Correo', 'ana@ejemplo.com');
    await escribir(t, 'Contraseña', 'clave-de-prueba');
    await t.tap(boton);
    await t.pumpAndSettle();
    expect(find.byTooltip('Ir a mi ubicación'), findsOneWidget);
    expect(estado.cuenta?.nombre, 'Ana');
  });

  testWidgets('una contraseña equivocada muestra lo que dijo el servidor', (t) async {
    await abrir(t, Falso());
    await t.tap(find.text('Iniciar sesión'));
    await t.pumpAndSettle();
    await escribir(t, 'Correo', 'ana@ejemplo.com');
    await escribir(t, 'Contraseña', 'otra');
    await t.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await t.pumpAndSettle();
    expect(find.text('El correo o la contraseña no coinciden.'), findsOneWidget);
  });

  testWidgets('registrar una línea la deja en la lista', (t) async {
    final falso = Falso();
    const cuenta = '{"nombre":"Ana","correo":"ana@ejemplo.com","admin":false}';
    await abrir(t, falso, guardado: {'yaEntro': true, 'sesion': 's', 'cuenta': cuenta});
    await t.tap(find.byTooltip('Líneas registradas'));
    await t.pumpAndSettle();
    await t.tap(find.text('Registrar línea'));
    await t.pumpAndSettle();
    final mapa = t.getRect(find.descendant(of: find.byType(Registrar), matching: find.byType(FlutterMap)));
    for (final d in const [Offset(-100, -150), Offset(-60, 0), Offset(-20, 150)]) {
      await t.tapAt(mapa.center + d);
      await t.pump(const Duration(milliseconds: 400)); // El mapa espera por si es un doble toque.
    }
    await t.pumpAndSettle();
    expect(find.textContaining('3 paradas'), findsOneWidget);
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    await escribir(t, 'Línea', '273');
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Guardar')));
    await t.pumpAndSettle();
    expect(find.text('Minibús 273'), findsOneWidget);
    expect(falso.lineas.single['paradas'], hasLength(3));
  });

  testWidgets('sin conexión quedan la cuenta y las líneas guardadas', (t) async {
    const linea =
        '[{"id":1,"nombre":"273","modo":"minibus","sindicato":"","sentido":"Ida","vigente":true,"publica":true,"mia":false,"autor":"Beto",'
        '"paradas":[{"nombre":"A","lat":-16.5,"lng":-68.13},{"nombre":"B","lat":-16.52,"lng":-68.1}]}]';
    final estado = await abrir(
      t,
      Falso(caido: true),
      guardado: {'yaEntro': true, 'sesion': 's', 'cuenta': '{"nombre":"Ana","correo":"ana@ejemplo.com","admin":false}', 'lineas': linea},
    );
    expect(estado.conectado, isFalse);
    expect(estado.cuenta?.nombre, 'Ana');
    await t.tap(find.byTooltip('Líneas registradas'));
    await t.pumpAndSettle();
    expect(find.text('Minibús 273'), findsOneWidget);
  });

  testWidgets('si el servidor pide esperar, muestra su mensaje', (t) async {
    await abrir(t, Falso()..tope = true);
    await t.tap(find.text('Continuar sin iniciar sesión'));
    await t.pumpAndSettle();
    await t.tap(find.text('Teleférico'));
    await t.pumpAndSettle();
    for (final (campo, texto, lugar) in [('Origen', 'cementerio general de la paz', 'Cementerio General de La Paz'), ('Destino', 'plaza espana', 'Plaza España')]) {
      await escribir(t, campo, texto);
      await t.pumpAndSettle();
      await t.tap(find.text(lugar));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Buscar ruta'));
    await t.pumpAndSettle();
    expect(find.text('Espera un minuto.'), findsOneWidget);
    expect(find.textContaining('Red de ejemplo'), findsNothing);
  });
}
