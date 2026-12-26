import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../engine/entities.dart';
import 'ant_painter.dart';

const Color _white = Color(0xFFFFFFFF);

/// 직접 그린 그림이 있을 때 차지하는 크기(폭, 높이, 중심의 y 위치).
const Map<Kind, (double, double, double)> _customSize = {
  Kind.bee: (46, 30, 0),
  Kind.anteater: (92, 56, -26),
  Kind.car: (84, 50, -23),
  Kind.airplane: (84, 50, 0),
};

/// 왼쪽을 보며 다가오는 등장물을 (0,0) 기준으로 그린다. 땅에 있는 것은 발이 y=0.
void paintEntity(Canvas c, Entity e, {Map<Kind, ui.Image> custom = const {}}) {
  final image = custom[e.kind];
  final size = _customSize[e.kind];
  if (image != null && size != null) {
    if (e.kind == Kind.anteater) _tongue(c, e);
    paintImage(
      canvas: c,
      rect: Rect.fromCenter(
          center: Offset(0, size.$3), width: size.$1, height: size.$2),
      image: image,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
    );
    if (e.isWarning) _alert(c, const Offset(-30, -62));
    return;
  }
  switch (e.kind) {
    case Kind.bee:
      _bee(c, e.t);
    case Kind.anteater:
      _anteater(c, e);
    case Kind.spider:
      _spider(c, e.t);
    case Kind.frog:
      _frog(c, e);
    case Kind.car:
      _car(c, e.t);
    case Kind.airplane:
      _airplane(c, e.t);
    case Kind.crumb:
      _crumb(c, e.t);
    case Kind.cookie:
      _cookie(c, e.t);
    case Kind.buddy:
      _bubble(c, e.t, const Color(0x55A8F0FF));
      paintBuddy(c, e.t, (e.baseY / 7).floor());
    case Kind.magnet:
      _bubble(c, e.t, const Color(0x55FFE08A));
      _honeyJar(c);
    case Kind.bread:
      _bubble(c, e.t, const Color(0x55FFC09A));
      _bread(c);
    case Kind.dandelion:
      _bubble(c, e.t, const Color(0x55D8FFD0));
      _dandelion(c, e.t);
  }
}

void _alert(Canvas c, Offset o) {
  c.drawCircle(o, 13, fillOf(const Color(0xFFFF4B3E)));
  c.drawCircle(o, 13, lineOf(_white, 2.5));
  c.drawLine(o + const Offset(0, -6), o + const Offset(0, 1.5),
      lineOf(_white, 3.6));
  c.drawCircle(o + const Offset(0, 6.5), 2, fillOf(_white));
}

void _bee(Canvas c, double t) {
  final flap = math.sin(t * 60) * 0.35;
  for (final (s, a) in const [(1, -1.9), (-1, -1.3)]) {
    c.save();
    c.translate(3, -7);
    c.rotate(a + flap * s);
    c.drawOval(const Rect.fromLTWH(0, -5, 19, 11), fillOf(const Color(0xCCEAF8FF)));
    c.drawOval(const Rect.fromLTWH(0, -5, 19, 11), lineOf(const Color(0x905B7C90), 1.3));
    c.restore();
  }
  c.drawPath(
      Path()
        ..moveTo(15, -3)
        ..lineTo(23, 1)
        ..lineTo(15, 4)
        ..close(),
      fillOf(ink));
  inkOval(c, const Offset(2, 0), 31, 22, const Color(0xFFFFCB2E));
  c.save();
  c.clipPath(Path()
    ..addOval(
        Rect.fromCenter(center: const Offset(2, 0), width: 29, height: 20)));
  for (final x in const [3.0, 11.0]) {
    c.drawRect(Rect.fromLTWH(x, -12, 4.4, 24), fillOf(ink));
  }
  c.restore();
  // 화난 눈
  for (final x in const [-9.0, -3.0]) {
    c.drawCircle(Offset(x, -1.5), 3, fillOf(_white));
    c.drawCircle(Offset(x - 0.8, -1), 1.6, fillOf(ink));
  }
  c.drawLine(const Offset(-12, -6), const Offset(-7, -4), lineOf(ink, 1.8));
  c.drawLine(const Offset(0, -6.5), const Offset(-4.5, -4), lineOf(ink, 1.8));
  c.drawArc(const Rect.fromLTWH(-9, 2.5, 6, 5), 3.5, 2.4, false, lineOf(ink, 1.5));
}

void _tongue(Canvas c, Entity e) {
  final tg = e.tongue;
  if (tg <= 0) return;
  c.drawLine(const Offset(-40, -9), Offset(-42 - tg, -9), lineOf(ink, 8));
  c.drawLine(const Offset(-40, -9), Offset(-42 - tg, -9),
      lineOf(const Color(0xFFFF7A9A), 5));
}

void _anteater(Canvas c, Entity e) {
  const fur = Color(0xFF9A6A45), dark = Color(0xFF5E3C26);
  final walk = math.sin(e.t * 9);
  // 꼬리
  final tail = Path()
    ..moveTo(26, -26)
    ..quadraticBezierTo(48, -50 + walk * 2, 56, -20)
    ..quadraticBezierTo(44, -18, 26, -14)
    ..close();
  c.drawPath(tail, fillOf(dark));
  c.drawPath(tail, lineOf(ink, 2));
  for (final (x, p) in const [(-12.0, 1.0), (18.0, -1.0), (-4.0, -1.0), (26.0, 1.0)]) {
    c.drawLine(Offset(x, -14), Offset(x + walk * 4 * p, -2), lineOf(ink, 9));
    c.drawLine(Offset(x, -14), Offset(x + walk * 4 * p, -2), lineOf(dark, 5.5));
  }
  _tongue(c, e);
  // 긴 주둥이
  final head = Path()
    ..moveTo(-8, -38)
    ..quadraticBezierTo(-26, -34, -44, -13)
    ..quadraticBezierTo(-46, -6, -38, -7)
    ..quadraticBezierTo(-22, -12, -6, -14)
    ..close();
  c.drawPath(head, fillOf(fur));
  c.drawPath(head, lineOf(ink, 2));
  inkOval(c, const Offset(9, -24), 48, 28, fur);
  final stripe = Path()
    ..moveTo(-12, -22)
    ..quadraticBezierTo(4, -14, 26, -34)
    ..quadraticBezierTo(8, -28, -10, -32)
    ..close();
  c.drawPath(stripe, fillOf(const Color(0xFFF3E3CD)));
  inkOval(c, const Offset(-7, -39), 9, 11, dark, stroke: 1.8);
  c.drawCircle(const Offset(-18, -26), 3.8, fillOf(_white));
  c.drawCircle(const Offset(-19, -25.5), 2, fillOf(ink));
  c.drawLine(const Offset(-23, -32), const Offset(-15, -30), lineOf(ink, 2));
  c.drawCircle(const Offset(-43, -10), 2.6, fillOf(ink));
  if (e.isWarning) _alert(c, const Offset(-30, -58));
}

void _spider(Canvas c, double t) {
  c.drawLine(const Offset(0, -700), const Offset(0, -12),
      lineOf(const Color(0xAAFFFFFF), 1.8));
  for (var i = 0; i < 4; i++) {
    for (final s in const [-1.0, 1.0]) {
      final w = math.sin(t * 7 + i) * 2;
      final leg = Path()
        ..moveTo(s * 10, -4.0 + i * 4)
        ..quadraticBezierTo(s * (24 + i), -15.0 + i * 8 + w, s * (25 - i),
            2.0 + i * 7 + w);
      c.drawPath(leg, lineOf(ink, 2.6));
    }
  }
  inkOval(c, Offset.zero, 34, 31, const Color(0xFF7A4FBF));
  c.drawOval(const Rect.fromLTWH(-10, -12, 12, 6), fillOf(const Color(0x44FFFFFF)));
  for (final (x, y, r) in const [(-6.0, 0.0, 5.0), (6.0, 0.0, 5.0), (-11.0, -6.0, 2.4), (11.0, -6.0, 2.4)]) {
    c.drawCircle(Offset(x, y), r, fillOf(_white));
    c.drawCircle(Offset(x - 1, y + 1), r * 0.5, fillOf(ink));
  }
  c.drawPath(
      Path()
        ..moveTo(-4, 8)
        ..lineTo(-2, 12)
        ..lineTo(0, 8)
        ..lineTo(2, 12)
        ..lineTo(4, 8),
      fillOf(_white));
}

void _frog(Canvas c, Entity e) {
  const green = Color(0xFF5CBF4A), dark = Color(0xFF2F7F2B);
  final air = e.y < e.baseY - 4;
  if (air) {
    for (final x in const [8.0, 15.0]) {
      c.drawLine(Offset(x, -8), Offset(x + 14, 8), lineOf(ink, 8));
      c.drawLine(Offset(x, -8), Offset(x + 14, 8), lineOf(dark, 5));
    }
  } else {
    inkOval(c, const Offset(14, -8), 22, 16, dark);
  }
  inkOval(c, const Offset(0, -16), 40, 29, green);
  c.drawOval(const Rect.fromLTWH(-15, -15, 24, 13), fillOf(const Color(0xFFDDF5B8)));
  for (final x in const [-10.0, 5.0]) {
    inkOval(c, Offset(x, -30), 13, 13, green);
    c.drawCircle(Offset(x - 1, -30), 4.2, fillOf(_white));
    c.drawCircle(Offset(x - 2, -29.5), 2.3, fillOf(ink));
  }
  c.drawArc(const Rect.fromLTWH(-16, -22, 22, 12), 0.3, 2.5, false, lineOf(ink, 2));
  inkOval(c, Offset(-10, air ? -2 : -2), 12, 7, dark, stroke: 1.8);
}

void _car(Canvas c, double t) {
  final bounce = math.sin(t * 26) * 0.8;
  c.save();
  c.translate(0, bounce);
  final body = Path()
    ..moveTo(-42, -8)
    ..quadraticBezierTo(-43, -22, -28, -23)
    ..quadraticBezierTo(-20, -43, -4, -43)
    ..lineTo(18, -43)
    ..quadraticBezierTo(32, -42, 35, -24)
    ..quadraticBezierTo(43, -22, 42, -8)
    ..close();
  c.drawPath(body, fillOf(const Color(0xFFF0463C)));
  c.drawPath(
      Path()
        ..moveTo(-20, -24)
        ..quadraticBezierTo(-14, -38, -3, -38)
        ..lineTo(3, -38)
        ..lineTo(3, -24)
        ..close(),
      fillOf(const Color(0xFFBFEFFF)));
  c.drawPath(
      Path()
        ..moveTo(9, -24)
        ..lineTo(9, -38)
        ..lineTo(17, -38)
        ..quadraticBezierTo(26, -37, 28, -24)
        ..close(),
      fillOf(const Color(0xFFBFEFFF)));
  c.drawRect(const Rect.fromLTWH(-41, -14, 82, 4), fillOf(const Color(0xFFFFD84A)));
  c.drawPath(body, lineOf(ink, 2.4));
  inkOval(c, const Offset(-37, -18), 9, 8, const Color(0xFFFFF3A6), stroke: 1.8);
  c.restore();
  for (final x in const [-23.0, 23.0]) {
    inkOval(c, Offset(x, -9), 19, 19, const Color(0xFF34343C));
    c.drawCircle(Offset(x, -9), 4.6, fillOf(const Color(0xFFDADDE2)));
    final a = -t * 20;
    c.drawLine(Offset(x, -9), Offset(x + math.cos(a) * 7, -9 + math.sin(a) * 7),
        lineOf(const Color(0xFFDADDE2), 2));
  }
}

void _airplane(Canvas c, double t) {
  final body = Path()
    ..moveTo(-40, 2)
    ..quadraticBezierTo(-34, -14, -12, -13)
    ..lineTo(26, -11)
    ..lineTo(36, -26)
    ..lineTo(43, -25)
    ..lineTo(39, 0)
    ..quadraticBezierTo(16, 12, -20, 12)
    ..quadraticBezierTo(-36, 12, -40, 2)
    ..close();
  c.drawPath(body, fillOf(const Color(0xFFF7F9FC)));
  c.drawPath(
      Path()
        ..moveTo(26, -11)
        ..lineTo(36, -26)
        ..lineTo(43, -25)
        ..lineTo(41, -11)
        ..close(),
      fillOf(const Color(0xFF3F8CF0)));
  c.drawPath(body, lineOf(ink, 2.2));
  final wing = Path()
    ..moveTo(-8, 1)
    ..lineTo(14, 20)
    ..lineTo(24, 19)
    ..lineTo(13, 0)
    ..close();
  c.drawPath(wing, fillOf(const Color(0xFF3F8CF0)));
  c.drawPath(wing, lineOf(ink, 2));
  for (final x in const [-6.0, 4.0, 14.0]) {
    c.drawCircle(Offset(x, -5), 2.6, fillOf(const Color(0xFF9ADFFF)));
  }
  c.drawPath(
      Path()
        ..moveTo(-33, -3)
        ..quadraticBezierTo(-28, -10, -17, -10)
        ..lineTo(-17, -3)
        ..close(),
      fillOf(const Color(0xFF9ADFFF)));
  final s = math.sin(t * 50) * 14;
  c.drawLine(Offset(-43, 2 - s), Offset(-43, 2 + s), lineOf(const Color(0xAA3A2418), 3));
  c.drawCircle(const Offset(-42, 2), 3.2, fillOf(const Color(0xFFF0463C)));
}

void _crumb(Canvas c, double t) {
  c.save();
  c.rotate(math.sin(t * 3) * 0.2);
  final p = Path()
    ..moveTo(-7, 1)
    ..lineTo(-4, -6)
    ..lineTo(3, -7)
    ..lineTo(8, -1)
    ..lineTo(5, 6)
    ..lineTo(-3, 7)
    ..close();
  c.drawPath(p, fillOf(const Color(0xFFFFC96B)));
  c.drawPath(p, lineOf(const Color(0xFF9A5B1E), 1.8));
  c.drawCircle(const Offset(-2, -2), 1.8, fillOf(const Color(0xAAFFFFFF)));
  c.restore();
}

void _cookie(Canvas c, double t) {
  c.save();
  c.rotate(math.sin(t * 2) * 0.25);
  c.drawCircle(Offset.zero, 17, fillOf(const Color(0xFFE0A050)));
  c.drawCircle(Offset.zero, 17, lineOf(const Color(0xFF8A5220), 2.4));
  for (final o in const [
    Offset(-7, -5), Offset(4, -8), Offset(9, 3), Offset(-2, 4), Offset(-9, 7), Offset(4, 11) //
  ]) {
    c.drawCircle(o, 2.6, fillOf(const Color(0xFF5B3216)));
  }
  c.restore();
}

void _bubble(Canvas c, double t, Color color) {
  final r = 25 + math.sin(t * 4) * 1.2;
  c.drawCircle(Offset.zero, r, fillOf(color));
  c.drawCircle(Offset.zero, r, lineOf(const Color(0xDDFFFFFF), 2.4));
  c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r - 5), 3.5, 0.9,
      false, lineOf(const Color(0xDDFFFFFF), 3));
}

void _honeyJar(Canvas c) {
  final jar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -8, 22, 21), const Radius.circular(7));
  c.drawRRect(jar, fillOf(const Color(0xFFFFB727)));
  c.drawRRect(jar, lineOf(ink, 2));
  c.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-9, -14, 18, 7), const Radius.circular(3)),
      fillOf(const Color(0xFFE8443A)));
  c.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-9, -14, 18, 7), const Radius.circular(3)),
      lineOf(ink, 1.8));
  c.drawArc(const Rect.fromLTWH(-5, -2, 10, 11), 0, math.pi, false,
      lineOf(_white, 3.4));
}

void _bread(Canvas c) {
  final loaf = Path()
    ..moveTo(-15, 9)
    ..quadraticBezierTo(-19, -10, -6, -11)
    ..quadraticBezierTo(0, -16, 7, -11)
    ..quadraticBezierTo(19, -10, 15, 9)
    ..close();
  c.drawPath(loaf, fillOf(const Color(0xFFE79B4B)));
  c.drawPath(loaf, lineOf(ink, 2));
  for (final x in const [-6.0, 1.0, 8.0]) {
    c.drawLine(Offset(x, -7), Offset(x - 4, 0),
        lineOf(const Color(0xFFFFE0AE), 2.6));
  }
}

void _dandelion(Canvas c, double t) {
  c.drawLine(const Offset(0, 0), Offset(math.sin(t * 3) * 2, 17),
      lineOf(const Color(0xFF4E9A32), 2.6));
  for (var i = 0; i < 12; i++) {
    final a = i / 12 * math.pi * 2;
    final o = Offset(math.cos(a) * 12, -3 + math.sin(a) * 12);
    c.drawLine(const Offset(0, -3), o, lineOf(const Color(0xCCFFFFFF), 1.3));
    c.drawCircle(o, 2.4, fillOf(_white));
  }
  c.drawCircle(const Offset(0, -3), 3, fillOf(const Color(0xFFB98A4A)));
}
