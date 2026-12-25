import 'dart:io';

import 'package:ayi/ciudad.dart';
import 'package:ayi/main.dart';
import 'package:ayi/mapa.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final ciudad = Ciudad.leer(File('datos/ciudad.json').readAsStringSync());

  Future<void> abrir(WidgetTester t, Size s) async {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(App(key: UniqueKey(), ciudad: ciudad));
    await t.pumpAndSettle();
  }

  Future<void> tocarParada(WidgetTester t, String nombre) async {
    final caja = t.getRect(find.byType(Mapa));
    final p = ciudad.paradas.firstWhere((p) => p.nombre == nombre);
    await t.tapAt(caja.topLeft + Marco(caja.size, ciudad.tamano).aPantalla(p));
    await t.pumpAndSettle();
  }

  for (final s in const [Size(360, 740), Size(1280, 800)]) {
    testWidgets('elige salida y destino en el mapa, ${s.width.toInt()} de ancho', (t) async {
      SharedPreferences.setMockInitialValues({});
      await abrir(t, s);
      expect(find.text('Campus Sur'), findsOneWidget);
      await tocarParada(t, 'Barrio Nuevo');
      expect(find.text('Barrio Nuevo'), findsOneWidget);
      await tocarParada(t, 'Terminal');
      expect(find.text('Terminal'), findsOneWidget);
      expect(find.text('Teleférico'), findsOneWidget);
    });
  }

  testWidgets('el destino también sale de una lista', (t) async {
    SharedPreferences.setMockInitialValues({});
    await abrir(t, const Size(1280, 1000));
    await t.tap(find.byTooltip('Elegir destino de una lista'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cementerio'));
    await t.pumpAndSettle();
    expect(find.text('Cementerio'), findsOneWidget);
  });

  testWidgets('dibuja una línea, la usa al volver y la borra', (t) async {
    SharedPreferences.setMockInitialValues({});
    await abrir(t, const Size(1280, 1400));
    await t.tap(find.text('Líneas'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Dibujar una línea nueva'), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Dibujar una línea nueva'));
    await t.pumpAndSettle();
    await tocarParada(t, 'Mirador Norte');
    await tocarParada(t, 'Campus Sur');
    await t.tap(find.text('Guardar línea'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '900');
    await t.pump();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();

    await abrir(t, const Size(1280, 1400));
    await t.tap(find.text('Minibús').first);
    await t.pumpAndSettle();
    expect(find.textContaining('Minibús 900 hasta Campus Sur'), findsOneWidget);

    await t.tap(find.text('Líneas'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byTooltip('Borrar 900'), 200, scrollable: find.byType(Scrollable).last);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Borrar 900'));
    await t.pumpAndSettle();
    expect(find.text('Minibús 900'), findsNothing);
  });
}
