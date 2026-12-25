import 'dart:math';

import 'package:flutter/material.dart';

import 'ciudad.dart';
import 'estilo.dart';
import 'ruta.dart';

/// La hoyada con sus líneas. Tocar el mapa devuelve el punto en metros.
class Mapa extends StatelessWidget {
  const Mapa({super.key, required this.ciudad, required this.alTocar, this.desde, this.hasta, this.viaje, this.dibujo = const []});

  final Ciudad ciudad;
  final ValueChanged<Lugar> alTocar;
  final Lugar? desde;
  final Lugar? hasta;
  final Viaje? viaje;

  /// Paradas de la línea que se está dibujando.
  final List<Lugar> dibujo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, espacio) {
      final marco = Marco(espacio.biggest, ciudad.tamano);
      return Semantics(
        label: 'Mapa de la ciudad. También puedes elegir los lugares de una lista.',
        child: InteractiveViewer(
          maxScale: 4,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // Un toque desde el lector de pantalla llegaría siempre al centro del mapa; para eso está la lista.
            excludeFromSemantics: true,
            onTapUp: (t) {
              final p = marco.aMetros(t.localPosition);
              if (p != null) alTocar(p);
            },
            child: CustomPaint(size: espacio.biggest, painter: _Pintor(marco, ciudad, desde, hasta, viaje, dibujo)),
          ),
        ),
      );
    },
  );
}

/// Pasa de metros a pantalla y al revés, con la ciudad entera a la vista.
class Marco {
  Marco(this.pantalla, this.metros) : escala = pantalla.shortestSide / metros;

  final Size pantalla;
  final double metros;
  final double escala;

  Offset get _origen => Offset((pantalla.width - metros * escala) / 2, (pantalla.height - metros * escala) / 2);

  Offset aPantalla(Lugar p) => _origen + Offset(p.x, p.y) * escala;

  Lugar? aMetros(Offset o) {
    final p = (o - _origen) / escala;
    return p.dx < 0 || p.dy < 0 || p.dx > metros || p.dy > metros ? null : Lugar(p.dx, p.dy);
  }
}

class _Pintor extends CustomPainter {
  _Pintor(this.marco, this.ciudad, this.desde, this.hasta, this.viaje, this.dibujo);

  final Marco marco;
  final Ciudad ciudad;
  final Lugar? desde;
  final Lugar? hasta;
  final Viaje? viaje;
  final List<Lugar> dibujo;

  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    _relieve(c, s);
    final hay = viaje != null;
    for (final l in ciudad.lineas) {
      _linea(c, l.paradas, Color(l.color).withValues(alpha: hay ? .3 : 1), l.tipo == Tipo.teleferico ? 4.5 : 3);
    }
    for (final p in {for (final l in ciudad.lineas) ...l.paradas}) {
      _parada(c, p, hay ? const Color(0xFF9AA09C) : Estilo.pizarra, 3.2);
    }
    if (hay) _viaje(c, viaje!);
    if (dibujo.isNotEmpty) {
      _linea(c, dibujo, Estilo.verde, 5);
      for (final p in dibujo) {
        _parada(c, p, Estilo.verde, 6);
      }
    }
    if (desde != null) _marca(c, desde!, Estilo.pizarra, 'A');
    if (hasta != null) _marca(c, hasta!, Estilo.verde, 'B');
  }

  void _relieve(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE2D29C));
    const alturas = [Color(0xFFE8DAA9), Color(0xFFEDE1B6), Color(0xFFF3E8C4), Color(0xFFF7EFD3), Color(0xFFFBF6E3)];
    for (final (n, color) in alturas.indexed) {
      final curva = _curva(3050.0 - n * 520);
      c.drawPath(curva, Paint()..color = color);
      c.drawPath(
        curva,
        Paint()
          ..color = const Color(0xFFCDB978)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    final rio = [for (final (x, y) in const [(2500.0, -1500.0), (2650.0, 900.0), (2500.0, 2200.0), (2750.0, 3300.0), (2900.0, 4300.0), (3300.0, 6500.0)]) marco.aPantalla(Lugar(x, y))];
    final p = Path()..moveTo(rio[0].dx, rio[0].dy);
    for (var i = 1; i < rio.length - 1; i++) {
      final medio = (rio[i] + rio[i + 1]) / 2;
      p.quadraticBezierTo(rio[i].dx, rio[i].dy, medio.dx, medio.dy);
    }
    c.drawPath(
      p,
      Paint()
        ..color = const Color(0xFFB3E5FC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 170 * marco.escala,
    );
  }

  /// Curva de nivel: un círculo deformado, más hondo hacia el sur.
  Path _curva(double radio) {
    final p = Path();
    for (var i = 0; i <= 120; i++) {
      final a = i * 2 * pi / 120;
      final r = radio * (1 + .13 * sin(3 * a + 1) + .08 * sin(5 * a) + .05 * sin(8 * a + radio / 400) + .16 * max(0, sin(a)));
      final o = marco.aPantalla(Lugar(2700 + r * cos(a), 2550 + r * sin(a)));
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  void _linea(Canvas c, List<Lugar> puntos, Color color, double ancho) {
    if (puntos.length < 2) return;
    c.drawPath(
      Path()..addPolygon([for (final p in puntos) marco.aPantalla(p)], false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..strokeWidth = ancho,
    );
  }

  void _parada(Canvas c, Lugar p, Color color, double radio) {
    final o = marco.aPantalla(p);
    c.drawCircle(o, radio + 2, Paint()..color = color);
    c.drawCircle(o, radio, Paint()..color = Colors.white);
  }

  void _viaje(Canvas c, Viaje v) {
    for (final t in v.tramos) {
      if (t.aPie) {
        _punteada(c, marco.aPantalla(t.puntos.first), marco.aPantalla(t.puntos.last));
      } else {
        _linea(c, t.puntos, Colors.white, 11);
        _linea(c, t.puntos, Color(t.linea?.color ?? 0xFF263238), 7);
      }
    }
    final nombrados = <String>{};
    for (final t in v.tramos.where((t) => t.linea != null)) {
      for (final p in t.puntos) {
        _parada(c, p, Color(t.linea!.color), 4);
      }
      for (final p in [t.puntos.first, t.puntos.last]) {
        if (nombrados.add(p.nombre)) _nombre(c, p);
      }
    }
  }

  void _punteada(Canvas c, Offset a, Offset b) {
    final largo = (b - a).distance;
    for (var d = 0.0; d < largo; d += 9) {
      c.drawCircle(Offset.lerp(a, b, d / largo)!, 2.4, Paint()..color = Estilo.pizarra);
    }
  }

  void _nombre(Canvas c, Lugar p) {
    final t = _texto(p.nombre, 16, Estilo.tinta);
    final o = marco.aPantalla(p);
    // A la derecha, salvo que se salga del mapa.
    final x = o.dx + 14 + t.width > marco.pantalla.width ? o.dx - 14 - t.width : o.dx + 14;
    final caja = Rect.fromLTWH(x - 4, o.dy - t.height / 2, t.width + 8, t.height);
    c.drawRRect(RRect.fromRectAndRadius(caja, const Radius.circular(4)), Paint()..color = const Color(0xE6FFFFFF));
    t.paint(c, Offset(x, o.dy - t.height / 2));
  }

  void _marca(Canvas c, Lugar p, Color color, String letra) {
    final o = marco.aPantalla(p);
    final cuerpo = RRect.fromRectAndCorners(
      Rect.fromCenter(center: o - const Offset(0, 24), width: 32, height: 30),
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    final punta = Path()..addPolygon([o, o - const Offset(8, 11), o + const Offset(8, -11)], true);
    for (final (color, borde) in [(Colors.white, 4.0), (color, 0.0)]) {
      final pintura = Paint()
        ..color = color
        ..style = borde > 0 ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = borde;
      c.drawRRect(cuerpo, pintura);
      c.drawPath(punta, pintura);
    }
    final t = _texto(letra, 21, Colors.white);
    t.paint(c, o - Offset(t.width / 2, 24 + t.height / 2));
  }

  TextPainter _texto(String s, double tamano, Color color) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontFamily: 'Dosis', fontWeight: FontWeight.w700, fontSize: tamano, color: color),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(_Pintor v) => true;
}
