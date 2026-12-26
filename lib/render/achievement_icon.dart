import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../engine/entities.dart';
import '../model/catalog.dart';
import 'ant_painter.dart';
import 'creature_painter.dart';

/// 햇살 무늬 바탕. 원으로 잘려도 어색하지 않게 가운데를 기준으로 그린다.
void _sunburst(Canvas c, Color a, Color b) {
  c.drawRect(const Rect.fromLTWH(0, 0, 512, 512), Paint()..color = a);
  const o = Offset(256, 256);
  for (var i = 0; i < 12; i++) {
    final s = i * math.pi / 6;
    c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..lineTo(o.dx + math.cos(s) * 500, o.dy + math.sin(s) * 500)
          ..lineTo(o.dx + math.cos(s + math.pi / 12) * 500,
              o.dy + math.sin(s + math.pi / 12) * 500)
          ..close(),
        Paint()..color = b);
  }
  c.drawCircle(o, 170, Paint()..color = const Color(0x44FFFFFF));
}

void _at(Canvas c, double x, double y, double s, void Function() f,
    [double turn = 0]) {
  c.save();
  c.translate(x, y);
  c.rotate(turn);
  c.scale(s);
  f();
  c.restore();
}

void _thing(Canvas c, Kind k, double x, double y, double s,
        {double turn = 0, double baseY = 0, double attack = 0}) =>
    _at(c, x, y, s, () {
      paintEntity(c, Entity(k, 0, baseY)
        ..t = 0.4
        ..attack = attack);
    }, turn);

void _ant(Canvas c, int skin, double x, double y, double s,
        {double turn = 0, bool fly = true, bool wings = true}) =>
    _at(c, x, y, s, () {
      paintAnt(c, skin: skins[skin], t: 1.1, flying: fly, gliding: fly, wings: wings);
    }, turn);

void _text(Canvas c, String s, double y, double size) {
  for (final stroke in [true, false]) {
    final p = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: size,
              foreground: Paint()
                ..style = stroke ? PaintingStyle.stroke : PaintingStyle.fill
                ..strokeWidth = size * 0.22
                ..strokeJoin = StrokeJoin.round
                ..color = stroke ? ink : const Color(0xFFFFFFFF))),
    )..layout();
    p.paint(c, Offset(256 - p.width / 2, y - p.height / 2));
  }
}

const _sky = (Color(0xFF58BDF2), Color(0xFF74CBF7));
const _dusk = (Color(0xFFFF8A6B), Color(0xFFFFA57F));
const _pink = (Color(0xFFFF9CCB), Color(0xFFFFB3D8));
const _gold = (Color(0xFFFFC83D), Color(0xFFFFD766));
const _green = (Color(0xFF6CC76A), Color(0xFF86D683));
const _violet = (Color(0xFF7D5BD9), Color(0xFF9272E6));
const _night = (Color(0xFF33397F), Color(0xFF434A98));
const _brown = (Color(0xFFB07B4C), Color(0xFFC08E60));

/// 바탕색과 그림. 두 번째 값은 10배 업적인지.
final Map<String, ((Color, Color), void Function(Canvas c, bool x))> _icons = {
  'first_flight': (_sky, (c, x) => _ant(c, 0, 256, 270, 5.6, turn: -0.2)),
  'sunset': (_dusk, (c, x) {
    c.drawCircle(const Offset(256, 330), 130, Paint()..color = const Color(0xFFFFE08A));
    _ant(c, 0, 256, 215, 4.8, turn: -0.12);
    _text(c, '400m', 385, 76);
  }),
  'candy': (_pink, (c, x) {
    _thing(c, Kind.cookie, 150, 155, 4);
    _thing(c, Kind.cookie, 375, 150, 3.2, turn: 0.4);
    _ant(c, 4, 256, 260, 4.6);
    _text(c, '1600m', 395, 72);
  }),
  'score10k': (_gold, (c, x) {
    _ant(c, 11, 256, 215, 4.9);
    _text(c, '10,000', 385, 78);
  }),
  'friends10': (_green, (c, x) {
    for (final (i, p) in const [Offset(165, 190), Offset(350, 190), Offset(256, 310)].indexed) {
      _at(c, p.dx, p.dy, 5, () => paintBuddy(c, 0.4, i));
    }
    _text(c, '×10', 410, 72);
  }),
  'friends100': (_violet, (c, x) {
    for (var i = 0; i < 7; i++) {
      final a = i * math.pi * 2 / 7 - math.pi / 2;
      _at(c, 256 + math.cos(a) * 145, 235 + math.sin(a) * 125, 3.6,
          () => paintBuddy(c, i * 0.2, i));
    }
    _text(c, x ? '×1000' : '×100', 245, x ? 72 : 84);
  }),
  'near50': (_dusk, (c, x) {
    _thing(c, Kind.bee, 335, 175, 4.4);
    _ant(c, 2, 200, 330, 4.4, turn: 0.15);
  }),
  'smash30': (_sky, (c, x) {
    _thing(c, Kind.bee, 390, 140, 2.8, turn: 0.9);
    _ant(c, 0, 225, 285, 6);
  }),
  'fever20': (_violet, (c, x) {
    _ant(c, 5, 256, 265, 5.4, turn: -0.1);
    for (final p in const [Offset(130, 130), Offset(390, 120), Offset(395, 390), Offset(120, 385)]) {
      c.drawPath(starPath(p, 34), Paint()..color = const Color(0xFFFFE066));
    }
  }),
  'food1000': (_brown, (c, x) {
    _thing(c, Kind.cookie, 180, 215, 6);
    _thing(c, Kind.cookie, 335, 215, 6, turn: 0.5);
    _thing(c, Kind.crumb, 256, 130, 5);
    _text(c, x ? '×10000' : '×1000', 370, x ? 66 : 76);
  }),
  'nest10': (_brown, (c, x) {
    final hole = Paint()..color = const Color(0xFF5B3A22);
    c.drawLine(const Offset(256, 60), const Offset(256, 370),
        Paint()..color = hole.color..strokeWidth = 44);
    for (final o in const [Offset(170, 200), Offset(345, 250), Offset(240, 375)]) {
      c.drawOval(Rect.fromCenter(center: o, width: 190, height: 125), hole);
    }
    _at(c, 170, 205, 3.3, () => paintBuddy(c, 0.2, 0, flying: false));
    _at(c, 345, 255, 3.3, () => paintBuddy(c, 0.5, 2, flying: false));
    _ant(c, 11, 240, 380, 2.3, fly: false, wings: false);
  }),
  'codex': (_green, (c, x) {
    _thing(c, Kind.frog, 165, 195, 2.8);
    _thing(c, Kind.spider, 350, 180, 2.8);
    _thing(c, Kind.anteater, 180, 360, 2.4);
    _thing(c, Kind.bee, 355, 345, 3);
  }),
  'closet5': (_pink, (c, x) {
    _ant(c, 9, 256, 175, 3);
    _ant(c, 6, 165, 330, 3);
    _ant(c, 8, 352, 330, 3);
  }),
  'artist': (_gold, (c, x) {
    final paper = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(256, 256), width: 300, height: 250),
        const Radius.circular(20));
    c.drawRRect(paper, Paint()..color = const Color(0xFFFFFFFF));
    c.drawRRect(paper, lineOf(ink, 9));
    _ant(c, 0, 250, 265, 3.7, wings: false, fly: false);
    _at(c, 385, 370, 1, () {
      c.drawRect(const Rect.fromLTWH(-17, -110, 34, 130), Paint()..color = const Color(0xFF4DA3FF));
      c.drawPath(Path()..moveTo(-17, 20)..lineTo(17, 20)..lineTo(0, 58)..close(),
          Paint()..color = const Color(0xFFFFE0B0));
      c.drawRect(const Rect.fromLTWH(-17, -110, 34, 130), lineOf(ink, 7));
      c.drawPath(Path()..moveTo(-17, 20)..lineTo(0, 58)..lineTo(17, 20), lineOf(ink, 7));
    }, 0.6);
  }),
  'lb_best': (_gold, (c, x) {
    _ant(c, 11, 256, 215, 4.9);
    _text(c, '최고 점수', 385, 62);
  }),
  'lb_daily': (_night, (c, x) {
    _ant(c, 10, 256, 215, 4.9);
    _text(c, '오늘의 도전', 385, 58);
  }),
  'game_icon': (_sky, (c, x) {
    _thing(c, Kind.cookie, 395, 150, 3);
    _ant(c, 0, 250, 270, 6, turn: -0.15);
  }),
};

const _neon = Color(0xFF39FF14);

// Play 게임즈는 아이콘을 원으로 잘라 보여 주므로 테두리도 원으로 두른다.
void _neonRing(Canvas c) {
  const o = Offset(256, 256);
  Paint ring(double w, Color color, [double blur = 0]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = color
    ..maskFilter = blur == 0 ? null : MaskFilter.blur(BlurStyle.normal, blur);
  c.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(const Rect.fromLTWH(0, 0, 512, 512))
        ..addOval(Rect.fromCircle(center: o, radius: 226)),
      Paint()..color = const Color(0xFF14241A));
  c.drawCircle(o, 228, ring(46, _neon.withValues(alpha: 0.75), 16));
  c.drawCircle(o, 230, ring(24, _neon));
  c.drawCircle(o, 230, ring(7, const Color(0xFFE9FFE0)));
}

/// 512x512 크기로 업적이나 순위표 아이콘을 그린다.
void paintGameIcon(Canvas c, String id) {
  final base = achievements
      .where((a) => a.id == id)
      .map((a) => a.tenfoldOf)
      .firstOrNull;
  final (bg, draw) = _icons[base ?? id]!;
  c.save();
  c.clipRect(const Rect.fromLTWH(0, 0, 512, 512));
  _sunburst(c, bg.$1, bg.$2);
  draw(c, base != null);
  if (base != null) _neonRing(c);
  c.restore();
}

class AchievementIcon extends StatelessWidget {
  final String id;
  final double size;

  /// 아직 달성하지 못한 업적은 흐리게 보여 준다.
  final bool on;
  const AchievementIcon(this.id, {super.key, this.size = 52, this.on = true});

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: on ? 1 : 0.45,
        child: ClipOval(
          child: RepaintBoundary(
            child: CustomPaint(size: Size.square(size), painter: _IconPainter(id)),
          ),
        ),
      );
}

class _IconPainter extends CustomPainter {
  final String id;
  const _IconPainter(this.id);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512);
    paintGameIcon(canvas, id);
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.id != id;
}
