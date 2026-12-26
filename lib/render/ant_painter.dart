import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/catalog.dart';

const Color ink = Color(0xFF3A2418);

final Paint _fill = Paint()..isAntiAlias = true;
final Paint _line = Paint()
  ..isAntiAlias = true
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint fillOf(Color c) => _fill
  ..shader = null
  ..color = c;
Paint lineOf(Color c, double w) => _line
  ..color = c
  ..strokeWidth = w;

/// 테두리가 있는 타원. 게임 속 캐릭터들이 같은 그림체로 보이게 한다.
void inkOval(Canvas c, Offset o, double w, double h, Color color,
    {double stroke = 2, Color? outline}) {
  final r = Rect.fromCenter(center: o, width: w, height: h);
  c.drawOval(r, fillOf(color));
  c.drawOval(r, lineOf(outline ?? ink, stroke));
}

/// 오른쪽을 보는 개미를 (0,0) 중심, 폭 약 56 크기로 그린다.
///
/// [t]는 흐른 시간, [sinceFlap]은 마지막 날갯짓 뒤 지난 시간.
void paintAnt(
  Canvas c, {
  required Skin skin,
  required double t,
  bool flying = true,
  double sinceFlap = 9,
  bool gliding = false,
  bool hurt = false,
  bool wings = true,
  ui.Image? custom,
}) {
  if (wings) _wings(c, t, flying, sinceFlap, gliding);

  if (custom != null) {
    paintImage(
      canvas: c,
      rect: Rect.fromCenter(center: Offset.zero, width: 56, height: 35),
      image: custom,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
    );
    return;
  }

  // 다리 여섯 개
  for (var i = 0; i < 3; i++) {
    final baseX = -7.0 + i * 6.5;
    final walk = flying
        ? -5 + math.sin(t * 6 + i) * 1.5
        : math.sin(t * 22 + i * 2.1) * 5;
    final far = Path()
      ..moveTo(baseX + 2, 5)
      ..quadraticBezierTo(baseX + 5 - walk * 0.4, 10, baseX + 2 - walk, 14);
    c.drawPath(far, lineOf(Color.lerp(skin.dark, ink, 0.4)!, 2.4));
    final near = Path()
      ..moveTo(baseX, 6)
      ..quadraticBezierTo(baseX + 3 + walk * 0.4, 11, baseX + walk, 15);
    c.drawPath(near, lineOf(ink, 2.6));
  }

  // 배, 가슴
  inkOval(c, const Offset(-17, 1), 24, 19, skin.body);
  c.save();
  c.clipPath(Path()
    ..addOval(Rect.fromCenter(
        center: const Offset(-17, 1), width: 22, height: 17)));
  c.drawArc(const Rect.fromLTWH(-26, -12, 14, 26), -1.4, 2.8, false,
      lineOf(skin.belly, 3.2));
  c.drawArc(const Rect.fromLTWH(-33, -12, 14, 26), -1.4, 2.8, false,
      lineOf(skin.dark, 3.2));
  c.restore();
  inkOval(c, const Offset(-1.5, 2), 14, 12, skin.body);

  // 더듬이
  final sway = math.sin(t * 5) * 2;
  for (final dx in const [0.0, 6.0]) {
    final p = Path()
      ..moveTo(12 + dx, -12)
      ..quadraticBezierTo(11 + dx, -22, 18 + dx + sway, -24);
    c.drawPath(p, lineOf(ink, 2.2));
    c.drawCircle(Offset(18 + dx + sway, -24), 2.4, fillOf(skin.dark));
  }

  // 머리
  inkOval(c, const Offset(14, -3), 25, 22, skin.body);
  c.drawOval(const Rect.fromLTWH(6, -12, 12, 6),
      fillOf(const Color(0x55FFFFFF)));

  // 얼굴
  if (hurt) {
    for (final x in const [14.0, 22.0]) {
      c.drawLine(Offset(x - 2.6, -6.6), Offset(x + 2.6, -1.4), lineOf(ink, 2));
      c.drawLine(Offset(x + 2.6, -6.6), Offset(x - 2.6, -1.4), lineOf(ink, 2));
    }
    c.drawOval(const Rect.fromLTWH(15.5, 1.5, 5, 4), fillOf(ink));
  } else {
    final blink = (t % 3.4) < 0.12;
    for (final x in const [13.5, 21.5]) {
      if (blink) {
        c.drawLine(Offset(x - 2.5, -4), Offset(x + 2.5, -4), lineOf(ink, 2));
      } else {
        c.drawOval(
            Rect.fromCenter(center: Offset(x, -4), width: 6.6, height: 8.4),
            fillOf(const Color(0xFFFFFFFF)));
        c.drawCircle(Offset(x + 0.9, -3.6), 2.5, fillOf(ink));
        c.drawCircle(
            Offset(x + 1.7, -4.8), 0.9, fillOf(const Color(0xFFFFFFFF)));
      }
    }
    c.drawArc(const Rect.fromLTWH(15, -1.5, 6, 5), 0.3, 2.5, false,
        lineOf(ink, 1.6));
  }
  c.drawCircle(const Offset(9.5, 1.5), 2.1, fillOf(const Color(0x66FF6B6B)));

  _accessory(c, skin.accessory, t);
}

void _wings(
    Canvas c, double t, bool flying, double sinceFlap, bool gliding) {
  double angle;
  if (!flying) {
    angle = -0.1;
  } else if (gliding) {
    angle = -0.55 + math.sin(t * 9) * 0.06;
  } else if (sinceFlap < 0.32) {
    angle = -0.9 + math.sin(sinceFlap / 0.32 * math.pi * 3) * 0.75;
  } else {
    angle = -0.6 + math.sin(t * 26) * 0.35;
  }
  for (final (i, len) in const [(1, 26.0), (0, 32.0)]) {
    c.save();
    c.translate(-2, -4);
    c.rotate(math.pi + 0.55 - angle * 0.9 + i * -0.42);
    final wing = Path()
      ..moveTo(0, 0)
      ..cubicTo(len * 0.35, -11, len, -9, len, 0)
      ..cubicTo(len, 7, len * 0.4, 6, 0, 0);
    c.drawPath(wing, fillOf(Color(i == 0 ? 0xD9F4FBFF : 0xA8DDF0FA)));
    c.drawPath(wing, lineOf(const Color(0xB05B7C90), 1.4));
    c.drawLine(Offset.zero, Offset(len * 0.8, -1),
        lineOf(const Color(0x705B7C90), 1));
    c.restore();
  }
}

void _accessory(Canvas c, Accessory a, double t) {
  switch (a) {
    case Accessory.none:
      break;
    case Accessory.headband:
      c.drawPath(
          Path()
            ..moveTo(3, -9)
            ..quadraticBezierTo(14, -14, 26, -8.5),
          lineOf(const Color(0xFFE8443A), 4));
      final wave = math.sin(t * 12) * 3;
      for (final dy in const [0.0, 4.0]) {
        c.drawPath(
            Path()
              ..moveTo(3, -9)
              ..quadraticBezierTo(-4, -12 + dy, -11, -8 + dy + wave),
            lineOf(const Color(0xFFE8443A), 3));
      }
    case Accessory.cap:
      final cap = Path()
        ..moveTo(3, -9)
        ..quadraticBezierTo(5, -20, 15, -19)
        ..quadraticBezierTo(24, -18, 25, -9)
        ..quadraticBezierTo(33, -9, 34, -6)
        ..quadraticBezierTo(18, -10, 3, -9)
        ..close();
      c.drawPath(cap, fillOf(const Color(0xFFFFFFFF)));
      c.drawPath(cap, lineOf(ink, 1.8));
      c.drawCircle(const Offset(14, -14), 3, fillOf(const Color(0xFFE8443A)));
    case Accessory.leaf:
      final s = math.sin(t * 4) * 0.12;
      c.save();
      c.translate(13, -13);
      c.rotate(s);
      c.drawLine(Offset.zero, const Offset(0, -8),
          lineOf(const Color(0xFF3F7A1D), 2.4));
      for (final sx in const [1.0, -1.0]) {
        final leaf = Path()
          ..moveTo(0, -8)
          ..quadraticBezierTo(sx * 6, -18, sx * 14, -14)
          ..quadraticBezierTo(sx * 9, -6, 0, -8);
        c.drawPath(leaf, fillOf(const Color(0xFF7ED348)));
        c.drawPath(leaf, lineOf(const Color(0xFF3F7A1D), 1.6));
      }
      c.restore();
    case Accessory.strawberry:
      final hat = Path()
        ..moveTo(2, -10)
        ..quadraticBezierTo(4, -26, 14, -27)
        ..quadraticBezierTo(24, -26, 26, -10)
        ..quadraticBezierTo(14, -5, 2, -10);
      c.drawPath(hat, fillOf(const Color(0xFFFF4468)));
      c.drawPath(hat, lineOf(ink, 1.8));
      for (final o in const [
        Offset(8, -14), Offset(15, -12), Offset(21, -15), //
        Offset(12, -20), Offset(18, -20)
      ]) {
        c.drawCircle(o, 1.1, fillOf(const Color(0xFFFFE58A)));
      }
      c.drawPath(
          Path()
            ..moveTo(6, -25)
            ..lineTo(14, -29)
            ..lineTo(22, -25)
            ..lineTo(14, -23)
            ..close(),
          fillOf(const Color(0xFF5DB636)));
    case Accessory.headphones:
      c.drawArc(const Rect.fromLTWH(1, -20, 24, 26), math.pi, math.pi, false,
          lineOf(const Color(0xFF26E0D0), 4));
      final beat = 1 + math.max(0, math.sin(t * 9)) * 0.12;
      inkOval(c, const Offset(3, -4), 8 * beat, 11 * beat,
          const Color(0xFF26E0D0), stroke: 1.6);
    case Accessory.sunglasses:
      for (final x in const [13.0, 22.0]) {
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, -4), width: 9, height: 7),
                const Radius.circular(3)),
            fillOf(const Color(0xFF1B1B22)));
        c.drawLine(Offset(x - 2.4, -5.6), Offset(x, -5.6),
            lineOf(const Color(0xCCFFFFFF), 1.4));
      }
      c.drawLine(const Offset(3, -6), const Offset(26, -5),
          lineOf(const Color(0xFF1B1B22), 2));
    case Accessory.astronaut:
      c.drawCircle(
          const Offset(14, -5), 18, fillOf(const Color(0x40BFE8FF)));
      c.drawCircle(const Offset(14, -5), 18,
          lineOf(const Color(0xFFDDE8F2), 3));
      c.drawArc(const Rect.fromLTWH(1, -18, 26, 26), 3.6, 0.9, false,
          lineOf(const Color(0xCCFFFFFF), 2.6));
    case Accessory.robot:
      c.drawLine(const Offset(14, -14), const Offset(14, -21),
          lineOf(ink, 2.4));
      final on = (t * 2).floor().isEven;
      c.drawCircle(const Offset(14, -23), 3.6,
          fillOf(on ? const Color(0xFFFF5C5C) : const Color(0xFF8A2E2E)));
      c.drawCircle(const Offset(5, -2), 1.8, fillOf(ink));
      c.drawCircle(const Offset(-17, -4), 1.5, fillOf(ink));
      c.drawCircle(const Offset(-12, 5), 1.5, fillOf(ink));
    case Accessory.wizard:
      final hat = Path()
        ..moveTo(-1, -9)
        ..quadraticBezierTo(14, -15, 29, -9)
        ..quadraticBezierTo(22, -12, 21, -14)
        ..lineTo(9, -34)
        ..lineTo(6, -13)
        ..close();
      c.drawPath(hat, fillOf(const Color(0xFF6B3FD4)));
      c.drawPath(hat, lineOf(ink, 1.8));
      _star(c, const Offset(12, -18), 3.6, const Color(0xFFFFE27A));
    case Accessory.crown:
      final crown = Path()
        ..moveTo(4, -11)
        ..lineTo(2, -23)
        ..lineTo(9, -17)
        ..lineTo(14, -26)
        ..lineTo(19, -17)
        ..lineTo(26, -23)
        ..lineTo(24, -11)
        ..quadraticBezierTo(14, -14, 4, -11)
        ..close();
      c.drawPath(crown, fillOf(const Color(0xFFFFE04A)));
      c.drawPath(crown, lineOf(ink, 1.8));
      c.drawCircle(const Offset(14, -16), 2.2, fillOf(const Color(0xFFFF4468)));
    case Accessory.star:
      final glow = 5 + math.sin(t * 5) * 0.8;
      c.drawCircle(Offset(13, -20), glow + 4, fillOf(const Color(0x44FFE27A)));
      _star(c, const Offset(13, -20), glow + 2, const Color(0xFFFFE27A));
      for (final o in const [Offset(-20, 0), Offset(-14, 5), Offset(-15, -4)]) {
        c.drawCircle(o, 1.3, fillOf(const Color(0xFFFFF6C9)));
      }
  }
}

Path starPath(Offset o, double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final rr = i.isEven ? r : r * 0.48;
    final pt = o + Offset(math.cos(a), math.sin(a)) * rr;
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  return p..close();
}

void _star(Canvas c, Offset o, double r, Color color) {
  c.drawPath(starPath(o, r), fillOf(color));
  c.drawPath(starPath(o, r), lineOf(ink, 1.4));
}

/// 뒤를 따라오는 작은 친구 개미.
void paintBuddy(Canvas c, double t, int index, {bool flying = true}) {
  const colors = [
    Color(0xFFFFB347),
    Color(0xFF8BD450),
    Color(0xFF6FC3FF),
    Color(0xFFFF8FB1),
    Color(0xFFC79BFF),
    Color(0xFFFFE066),
    Color(0xFF5FE0C0),
    Color(0xFFFF9466),
  ];
  final color = colors[index % colors.length];
  c.save();
  c.scale(0.56);
  _wings(c, t + index * 0.3, flying, 9, false);
  for (var i = 0; i < 3; i++) {
    final x = -6.0 + i * 6;
    final w = math.sin(t * 20 + i * 2 + index) * 4;
    c.drawLine(Offset(x, 6), Offset(x + w, 14), lineOf(ink, 2.8));
  }
  inkOval(c, const Offset(-12, 2), 20, 17, color, stroke: 2.4);
  inkOval(c, const Offset(9, -2), 25, 22, color, stroke: 2.4);
  for (final dx in const [4.0, 11.0]) {
    c.drawLine(Offset(dx, -11), Offset(dx + 4, -21), lineOf(ink, 2.4));
    c.drawCircle(Offset(dx + 4, -21), 2.4, fillOf(ink));
  }
  for (final x in const [9.0, 17.0]) {
    c.drawCircle(Offset(x, -2), 2.9, fillOf(ink));
    c.drawCircle(Offset(x + 1, -3), 1.1, fillOf(const Color(0xFFFFFFFF)));
  }
  c.drawCircle(const Offset(5, 3), 2.2, fillOf(const Color(0x77FF6B6B)));
  c.restore();
}
