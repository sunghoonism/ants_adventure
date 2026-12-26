import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../engine/run_config.dart';
import '../engine/run_engine.dart';
import 'ant_painter.dart';

class _Look {
  final Color skyTop, skyBottom, far, mid, ground, soil;
  const _Look(
      this.skyTop, this.skyBottom, this.far, this.mid, this.ground, this.soil);

  _Look mix(_Look o, double k) => _Look(
        Color.lerp(skyTop, o.skyTop, k)!,
        Color.lerp(skyBottom, o.skyBottom, k)!,
        Color.lerp(far, o.far, k)!,
        Color.lerp(mid, o.mid, k)!,
        Color.lerp(ground, o.ground, k)!,
        Color.lerp(soil, o.soil, k)!,
      );
}

const Map<Zone, _Look> _looks = {
  Zone.forest: _Look(Color(0xFF4FB6F2), Color(0xFFD9F6FF), Color(0xFF9ADFAE),
      Color(0xFF4DB45E), Color(0xFF6CCB4B), Color(0xFF8A5A34)),
  Zone.sunset: _Look(Color(0xFFFF7E67), Color(0xFFFFE3A3), Color(0xFFE88B70),
      Color(0xFFB65A5E), Color(0xFFE0A93F), Color(0xFF8B4B35)),
  Zone.city: _Look(Color(0xFF6BC4FF), Color(0xFFF3FBFF), Color(0xFFB9CFE8),
      Color(0xFF7FA3CF), Color(0xFF9AA6B2), Color(0xFF6C7480)),
  Zone.night: _Look(Color(0xFF1B1E54), Color(0xFF5B4B9E), Color(0xFF2F3472),
      Color(0xFF1F2A56), Color(0xFF2F6E5B), Color(0xFF3A2C48)),
  Zone.candy: _Look(Color(0xFFFFA6D5), Color(0xFFFFF4D6), Color(0xFFFFC7E6),
      Color(0xFFFF8FC0), Color(0xFFFFF0F6), Color(0xFFC47A4A)),
};

double _hash(int i) {
  final v = math.sin(i * 127.1 + 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

/// 배경 전체. [view]는 가상 좌표로 본 화면 범위다.
void paintScenery(
  Canvas c,
  Rect view, {
  required double distance,
  required double t,
  required Zone Function(double d) zoneAt,
}) {
  final now = zoneAt(distance), next = zoneAt(distance + 900);
  var look = _looks[now]!;
  var night = now == Zone.night ? 1.0 : 0.0;
  if (next != now) {
    final edge = RunEngine.zoneLength - distance % RunEngine.zoneLength;
    final k = (1 - edge / 900).clamp(0.0, 1.0);
    look = look.mix(_looks[next]!, k);
    night += ((next == Zone.night ? 1 : 0) - night) * k;
  }

  c.drawRect(
    view,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, view.top),
        const Offset(0, RunEngine.groundY),
        [look.skyTop, look.skyBottom],
      ),
  );

  if (night > 0) _stars(c, view, t, night);
  _sun(c, view, night);

  _layer(c, view, distance, 0.06, 210, zoneAt, (x, i, z) {
    final y = 80 + _hash(i) * 190;
    _cloud(c, Offset(x, y), 0.7 + _hash(i + 9) * 0.6, z, night);
  });
  _layer(c, view, distance, 0.16, 190, zoneAt,
      (x, i, z) => _far(c, x, i, z, look.far));
  _layer(c, view, distance, 0.42, 128, zoneAt,
      (x, i, z) => _mid(c, x, i, z, look.mid));

  // 땅
  final ground = Rect.fromLTRB(
      view.left, RunEngine.groundY - 2, view.right, view.bottom + 2);
  c.drawRect(ground, Paint()..color = look.soil);
  c.drawRect(
      Rect.fromLTRB(
          view.left, RunEngine.groundY - 2, view.right, RunEngine.groundY + 16),
      Paint()..color = look.ground);
  c.drawLine(
      Offset(view.left, RunEngine.groundY - 2),
      Offset(view.right, RunEngine.groundY - 2),
      lineOf(Color.lerp(look.ground, ink, 0.45)!, 2.4));
  _layer(c, view, distance, 1, 46, zoneAt,
      (x, i, z) => _groundDetail(c, x, i, z, look, view.bottom));

  if (night > 0.3) _fireflies(c, view, t, distance, night);
}

void _layer(Canvas c, Rect view, double distance, double factor, double gap,
    Zone Function(double) zoneAt, void Function(double x, int i, Zone z) draw) {
  final offset = distance * factor;
  final first = ((offset + view.left - gap) / gap).floor();
  final last = ((offset + view.right + gap) / gap).ceil();
  for (var i = first; i <= last; i++) {
    final wx = i * gap + (_hash(i * 3 + (factor * 100).round()) - 0.5) * gap * 0.5;
    // 화면 가운데에 올 때의 무대에 맞는 그림을 쓴다. 그래서 풍경이 자연스럽게 바뀐다.
    final at = math.max(0.0, (wx - 200) / factor);
    draw(wx - offset, i, zoneAt(at));
  }
}

void _stars(Canvas c, Rect view, double t, double k) {
  for (var i = 0; i < 46; i++) {
    final x = view.left + _hash(i) * view.width;
    final y = view.top + _hash(i + 50) * (RunEngine.groundY - view.top) * 0.75;
    final tw = 0.5 + 0.5 * math.sin(t * 2 + i);
    c.drawCircle(Offset(x, y), 0.9 + _hash(i + 99) * 1.3,
        fillOf(Color.fromRGBO(255, 255, 230, (0.35 + tw * 0.6) * k)));
  }
}

void _sun(Canvas c, Rect view, double night) {
  final o = Offset(view.right - 78, 118);
  if (night < 1) {
    final a = 1 - night;
    c.drawCircle(o, 54, fillOf(Color.fromRGBO(255, 250, 210, 0.28 * a)));
    c.drawCircle(o, 34, fillOf(Color.fromRGBO(255, 240, 160, 0.95 * a)));
  }
  if (night > 0) {
    c.drawCircle(o, 46, fillOf(Color.fromRGBO(255, 250, 210, 0.14 * night)));
    c.drawCircle(o, 29, fillOf(Color.fromRGBO(255, 248, 214, night)));
    for (final (dx, dy, r) in const [(-9.0, -6.0, 6.0), (8.0, 8.0, 4.5), (6.0, -12.0, 3.0)]) {
      c.drawCircle(o + Offset(dx, dy), r,
          fillOf(Color.fromRGBO(232, 218, 170, night)));
    }
  }
}

void _cloud(Canvas c, Offset o, double s, Zone z, double night) {
  final color = switch (z) {
    Zone.sunset => const Color(0xB8FFE0C2),
    Zone.night => const Color(0x337F86D8),
    Zone.candy => const Color(0xE6FFFFFF),
    _ => const Color(0xD9FFFFFF),
  };
  final p = Path()
    ..addOval(Rect.fromCenter(center: o, width: 92 * s, height: 32 * s))
    ..addOval(Rect.fromCenter(
        center: o + Offset(-16 * s, -13 * s), width: 44 * s, height: 38 * s))
    ..addOval(Rect.fromCenter(
        center: o + Offset(15 * s, -18 * s), width: 52 * s, height: 46 * s));
  c.drawPath(p, fillOf(color));
}

const double _g = RunEngine.groundY;

void _far(Canvas c, double x, int i, Zone z, Color color) {
  final h = 120 + _hash(i + 5) * 110;
  switch (z) {
    case Zone.city:
      for (var k = 0; k < 3; k++) {
        final bh = h * (0.65 + _hash(i * 7 + k) * 0.7);
        c.drawRect(Rect.fromLTWH(x - 90 + k * 62, _g - bh, 54, bh), fillOf(color));
      }
    case Zone.candy:
      // 아이스크림 산
      c.drawPath(
          Path()
            ..moveTo(x - 130, _g)
            ..quadraticBezierTo(x - 40, _g - h * 1.5, x, _g - h * 1.4)
            ..quadraticBezierTo(x + 50, _g - h * 1.4, x + 130, _g)
            ..close(),
          fillOf(color));
      c.drawPath(
          Path()
            ..moveTo(x - 52, _g - h * 0.98)
            ..quadraticBezierTo(x - 30, _g - h * 1.42, x, _g - h * 1.4)
            ..quadraticBezierTo(x + 36, _g - h * 1.4, x + 56, _g - h * 0.95)
            ..quadraticBezierTo(x + 36, _g - h * 0.8, x + 20, _g - h * 0.98)
            ..quadraticBezierTo(x, _g - h * 0.78, x - 18, _g - h * 0.98)
            ..quadraticBezierTo(x - 34, _g - h * 0.82, x - 52, _g - h * 0.98),
          fillOf(const Color(0xCCFFFFFF)));
    default:
      c.drawOval(Rect.fromCenter(center: Offset(x, _g + 14), width: 340, height: h * 2),
          fillOf(color));
  }
}

void _mid(Canvas c, double x, int i, Zone z, Color color) {
  final r = _hash(i + 21);
  final dark = Color.lerp(color, ink, 0.22)!;
  final light = Color.lerp(color, const Color(0xFFFFFFFF), 0.2)!;
  switch (z) {
    case Zone.forest:
      if (r < 0.62) {
        final h = 110 + r * 170;
        c.drawRect(Rect.fromLTWH(x - 8, _g - h, 16, h),
            fillOf(const Color(0xFF8A6242)));
        for (final (dx, dy, s) in const [(-26.0, 8.0, 38.0), (26.0, 4.0, 40.0), (0.0, -24.0, 48.0)]) {
          c.drawCircle(Offset(x + dx, _g - h + dy), s, fillOf(color));
        }
        c.drawCircle(Offset(x - 10, _g - h - 34), 20, fillOf(light));
      } else {
        // 커다란 버섯: 개미의 눈높이라 풀숲의 것들이 크게 보인다
        c.drawRect(Rect.fromLTWH(x - 9, _g - 66, 18, 66),
            fillOf(const Color(0xFFF7E6CF)));
        final cap = Path()
          ..moveTo(x - 48, _g - 62)
          ..quadraticBezierTo(x, _g - 144, x + 48, _g - 62)
          ..close();
        c.drawPath(cap, fillOf(const Color(0xFFE8604E)));
        for (final (dx, dy, s) in const [(-18.0, -76.0, 7.0), (8.0, -92.0, 8.0), (26.0, -72.0, 5.0)]) {
          c.drawCircle(Offset(x + dx, _g + dy), s, fillOf(const Color(0xE6FFFFFF)));
        }
      }
    case Zone.sunset:
      // 키 큰 억새와 해바라기
      if (r < 0.6) {
        for (var k = 0; k < 5; k++) {
          final h = 90 + _hash(i * 5 + k) * 110;
          final bx = x - 34 + k * 17;
          c.drawLine(Offset(bx, _g), Offset(bx + 12, _g - h), lineOf(dark, 3));
          c.drawOval(Rect.fromCenter(center: Offset(bx + 13, _g - h - 12), width: 11, height: 36),
              fillOf(const Color(0xFFF3C37A)));
        }
      } else {
        final h = 150 + r * 70;
        c.drawLine(Offset(x, _g), Offset(x, _g - h), lineOf(const Color(0xFF7D7A3A), 7));
        for (var k = 0; k < 12; k++) {
          final a = k / 12 * math.pi * 2;
          c.drawCircle(Offset(x + math.cos(a) * 27, _g - h + math.sin(a) * 27), 10,
              fillOf(const Color(0xFFFFC533)));
        }
        c.drawCircle(Offset(x, _g - h), 23, fillOf(const Color(0xFF6B3F22)));
      }
    case Zone.city:
      if (r < 0.4) {
        // 벤치
        final seat = lineOf(const Color(0xFFC98A52), 9);
        c.drawLine(Offset(x - 46, _g - 46), Offset(x + 46, _g - 46), seat);
        c.drawLine(Offset(x - 46, _g - 74), Offset(x + 46, _g - 74), seat);
        c.drawLine(Offset(x - 36, _g), Offset(x - 36, _g - 78), lineOf(const Color(0xFF5B6673), 6));
        c.drawLine(Offset(x + 36, _g), Offset(x + 36, _g - 78), lineOf(const Color(0xFF5B6673), 6));
      } else if (r < 0.7) {
        c.drawLine(Offset(x, _g), Offset(x, _g - 190), lineOf(const Color(0xFF5B6673), 7));
        c.drawCircle(Offset(x, _g - 200), 17, fillOf(const Color(0xFFFFF3B8)));
        c.drawCircle(Offset(x, _g - 200), 17, lineOf(const Color(0xFF5B6673), 4));
      } else {
        c.drawRect(Rect.fromLTWH(x - 6, _g - 70, 12, 70), fillOf(const Color(0xFF8A6242)));
        c.drawCircle(Offset(x, _g - 100), 46, fillOf(const Color(0xFF79C77A)));
        c.drawCircle(Offset(x - 12, _g - 114), 17, fillOf(const Color(0xFF9ADC95)));
      }
    case Zone.night:
      final h = 150 + r * 170;
      c.drawRect(Rect.fromLTWH(x - 10, _g - h * 0.6, 20, h * 0.6), fillOf(dark));
      for (var k = 0; k < 3; k++) {
        c.drawPath(
            Path()
              ..moveTo(x - 58 + k * 9, _g - h * 0.45 - k * 40)
              ..lineTo(x, _g - h * 0.45 - k * 40 - 78)
              ..lineTo(x + 58 - k * 9, _g - h * 0.45 - k * 40)
              ..close(),
            fillOf(Color.lerp(color, light, k * 0.25)!));
      }
      if (r > 0.55) {
        final cap = Path()
          ..moveTo(x + 30, _g - 34)
          ..quadraticBezierTo(x + 52, _g - 78, x + 74, _g - 34)
          ..close();
        c.drawRect(Rect.fromLTWH(x + 47, _g - 36, 10, 36), fillOf(const Color(0xFFBFE9E2)));
        c.drawPath(cap, fillOf(const Color(0xFF58E6D0)));
        c.drawCircle(Offset(x + 52, _g - 48), 44, fillOf(const Color(0x2258E6D0)));
      }
    case Zone.candy:
      if (r < 0.5) {
        final h = 130 + r * 150;
        c.drawLine(Offset(x, _g), Offset(x, _g - h), lineOf(const Color(0xFFFFFFFF), 8));
        const colors = [Color(0xFFFF5F8F), Color(0xFF7BD8FF), Color(0xFFFFD34D), Color(0xFFB089FF)];
        final base = colors[i.abs() % 4];
        c.drawCircle(Offset(x, _g - h), 36, fillOf(base));
        for (var k = 3; k > 0; k--) {
          c.drawCircle(Offset(x, _g - h), k * 9.0, lineOf(const Color(0xCCFFFFFF), 4));
        }
      } else {
        // 지팡이 사탕
        final cane = Path()
          ..moveTo(x, _g)
          ..lineTo(x, _g - 120)
          ..arcToPoint(Offset(x + 46, _g - 120), radius: const Radius.circular(23))
          ..lineTo(x + 46, _g - 104);
        c.drawPath(cane, lineOf(const Color(0xFFFFFFFF), 15));
        for (var k = 0; k < 6; k++) {
          c.drawLine(Offset(x - 7, _g - 8 - k * 20), Offset(x + 7, _g - 17 - k * 20),
              lineOf(const Color(0xFFFF4F6E), 6));
        }
      }
  }
}

void _groundDetail(
    Canvas c, double x, int i, Zone z, _Look look, double bottom) {
  final r = _hash(i + 77);
  final dark = Color.lerp(look.ground, ink, 0.25)!;
  switch (z) {
    case Zone.city:
      c.drawLine(Offset(x, _g + 1), Offset(x - 5, _g + 15), lineOf(dark, 2));
    case Zone.candy:
      const colors = [Color(0xFFFF5F8F), Color(0xFF7BD8FF), Color(0xFFFFD34D), Color(0xFF9BE15D)];
      c.save();
      c.translate(x, _g + 7);
      c.rotate(r * 3);
      c.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -2, 12, 4), const Radius.circular(2)),
          fillOf(colors[i.abs() % 4]));
      c.restore();
    default:
      for (final dx in const [-5.0, 0.0, 5.0]) {
        c.drawLine(Offset(x + dx * 0.6, _g), Offset(x + dx * 1.5, _g - 7 - r * 9),
            lineOf(dark, 2.6));
      }
      if (r > 0.8 && z != Zone.night) {
        c.drawLine(Offset(x + 12, _g), Offset(x + 12, _g - 18), lineOf(dark, 2.2));
        for (var k = 0; k < 5; k++) {
          final a = k / 5 * math.pi * 2;
          c.drawCircle(Offset(x + 12 + math.cos(a) * 4.4, _g - 20 + math.sin(a) * 4.4), 3.2,
              fillOf(const Color(0xFFFFFFFF)));
        }
        c.drawCircle(Offset(x + 12, _g - 20), 2.6, fillOf(const Color(0xFFFFC533)));
      }
  }
  // 흙 속 조약돌과 개미굴
  final depth = bottom - _g;
  if (depth > 34) {
    final y = _g + 28 + _hash(i + 31) * (depth - 30);
    final tone = Color.lerp(look.soil, r > 0.5 ? ink : const Color(0xFFFFFFFF), 0.16)!;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 12 + r * 14, height: 8 + r * 6),
        fillOf(tone));
  }
}

void _fireflies(Canvas c, Rect view, double t, double d, double k) {
  for (var i = 0; i < 14; i++) {
    final span = view.width + 60;
    final x = view.left +
        (_hash(i) * span - d * (0.3 + _hash(i + 4) * 0.5) + math.sin(t + i) * 14) % span -
        30;
    final y = 190 + _hash(i + 8) * 330 + math.sin(t * 1.4 + i * 2) * 18;
    final a = (0.5 + 0.5 * math.sin(t * 3 + i * 1.7)) * k;
    c.drawCircle(Offset(x, y), 9, fillOf(Color.fromRGBO(220, 255, 120, 0.22 * a)));
    c.drawCircle(Offset(x, y), 2.6, fillOf(Color.fromRGBO(240, 255, 170, a)));
  }
}
