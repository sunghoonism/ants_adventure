import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/run_config.dart';
import '../model/catalog.dart';
import '../render/ant_painter.dart';
import '../render/scenery_painter.dart';
import '../services/audio.dart';

class Palette {
  static const ink = Color(0xFF3A2418);
  static const cream = Color(0xFFFFF8E8);
  static const sand = Color(0xFFF3E1BE);
  static const orange = Color(0xFFFF8A3C);
  static const green = Color(0xFF58B947);
  static const blue = Color(0xFF3FA2F0);
  static const pink = Color(0xFFFF6B9A);
  static const purple = Color(0xFF8A63E0);
  static const yellow = Color(0xFFFFCB3D);
  static const grey = Color(0xFFB9AE9F);
  static const soft = Color(0xFF8C7663);
}

String comma(int n) => n.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// 두꺼운 테두리가 있는 게임용 글자.
class InkText extends StatelessWidget {
  final String text;
  final double size;
  final Color color, outline;
  final double stroke;
  final TextAlign align;

  const InkText(this.text,
      {super.key,
      this.size = 20,
      this.color = Colors.white,
      this.outline = Palette.ink,
      this.stroke = 5,
      this.align = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    final base =
        TextStyle(fontSize: size, fontWeight: FontWeight.w900, height: 1.2);
    return Stack(alignment: Alignment.center, children: [
      ExcludeSemantics(
        child: Text(text,
            textAlign: align,
            style: base.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = stroke
                  ..strokeJoin = StrokeJoin.round
                  ..color = outline)),
      ),
      Text(text, textAlign: align, style: base.copyWith(color: color)),
    ]);
  }
}

/// 누르면 쏙 들어가는 통통한 버튼.
class ChunkyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final EdgeInsets padding;
  final double radius;
  final String? label;

  const ChunkyButton(
      {super.key,
      required this.child,
      required this.onTap,
      this.color = Palette.orange,
      this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      this.radius = 20,
      this.label});

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    final color = on ? widget.color : Palette.grey;
    final r = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      enabled: on,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => setState(() => _down = true) : null,
        onTapCancel: on ? () => setState(() => _down = false) : null,
        onTapUp: on ? (_) => setState(() => _down = false) : null,
        onTap: on
            ? () {
                Audio.instance.play(Sfx.tap);
                Audio.instance.buzz();
                widget.onTap!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          margin: EdgeInsets.only(top: _down ? 4 : 0, bottom: _down ? 1 : 5),
          padding: widget.padding,
          decoration: BoxDecoration(
            borderRadius: r,
            border: Border.all(color: Palette.ink, width: 2.6),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(color, Colors.white, 0.22)!, color],
            ),
            boxShadow: [
              BoxShadow(
                  color: Color.lerp(color, Palette.ink, 0.55)!,
                  offset: Offset(0, _down ? 1 : 5)),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color border;
  const Panel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(14),
      this.color = Palette.cream,
      this.border = Palette.ink});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border, width: 2.6),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), offset: Offset(0, 4))
          ],
        ),
        child: child,
      );
}

class FoodIcon extends StatelessWidget {
  final double size;
  const FoodIcon({super.key, this.size = 20});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: Text('🍪', style: TextStyle(fontSize: size, height: 1.1)));
}

class FoodBadge extends StatelessWidget {
  final int food;
  const FoodBadge(this.food, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
        label: '먹이 $food개',
        child: ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
            decoration: BoxDecoration(
              color: Palette.cream,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Palette.ink, width: 2.4),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const FoodIcon(size: 17),
              const SizedBox(width: 5),
              TweenAnimationBuilder<double>(
                tween: Tween(end: food.toDouble()),
                duration: const Duration(milliseconds: 500),
                builder: (_, v, _) => Text(comma(v.round()),
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: Palette.ink)),
              ),
            ]),
          ),
        ),
      );
}

/// 가격이 적힌 구매 버튼.
class PriceButton extends StatelessWidget {
  final int price;
  final bool affordable;
  final VoidCallback onTap;
  const PriceButton(
      {super.key,
      required this.price,
      required this.affordable,
      required this.onTap});

  @override
  Widget build(BuildContext context) => ChunkyButton(
        color: Palette.green,
        radius: 14,
        label: '먹이 $price개로 사기',
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        onTap: affordable ? onTap : null,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const FoodIcon(size: 14),
          const SizedBox(width: 4),
          Text(comma(price),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900)),
        ]),
      );
}

class ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const ProgressBar(this.value,
      {super.key, this.color = Palette.green, this.height = 12});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: const Color(0x33000000),
          borderRadius: BorderRadius.circular(height),
          border: Border.all(color: Palette.ink, width: 1.8),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: color),
        ),
      );
}

/// 시간이 흐르는 그림. [paint]는 매 프레임 (캔버스, 크기, 초)로 불린다.
class LivePaint extends StatefulWidget {
  final void Function(Canvas c, Size s, double t) paint;
  final Widget? child;
  const LivePaint(this.paint, {super.key, this.child});

  @override
  State<LivePaint> createState() => _LivePaintState();
}

class _LivePaintState extends State<LivePaint>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _t = ValueNotifier(0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _t.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _FnPainter(widget.paint, _t),
          size: Size.infinite,
          child: widget.child,
        ),
      );
}

class _FnPainter extends CustomPainter {
  final void Function(Canvas, Size, double) fn;
  final ValueNotifier<double> t;
  _FnPainter(this.fn, this.t) : super(repaint: t);
  @override
  void paint(Canvas canvas, Size size) => fn(canvas, size, t.value);
  @override
  bool shouldRepaint(_FnPainter old) => old.fn != fn;
}

/// 움직이는 개미 한 마리.
class AntView extends StatelessWidget {
  final Skin skin;
  final double scale;
  final bool flying;
  final ui.Image? custom;
  const AntView(this.skin,
      {super.key, this.scale = 1.2, this.flying = true, this.custom});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 74 * scale,
        height: 66 * scale,
        child: LivePaint((c, s, t) {
          c.translate(s.width / 2, s.height * 0.58);
          c.scale(scale);
          paintAnt(c, skin: skin, t: t, flying: flying, custom: custom);
        }),
      );
}

/// 메뉴 화면들의 공통 틀. 제목, 뒤로 가기, 가진 먹이를 보여 준다.
class MenuScaffold extends StatelessWidget {
  final String title;
  final int? food;
  final Widget child;
  final Zone zone;

  const MenuScaffold(
      {super.key,
      required this.title,
      required this.child,
      this.food,
      this.zone = Zone.forest});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          Positioned.fill(
            child: LivePaint((c, s, t) => paintMenuSky(c, s, t, zone)),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0x33FFFFFF))),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: Row(children: [
                      ChunkyButton(
                        color: Palette.yellow,
                        radius: 16,
                        label: '뒤로',
                        padding: const EdgeInsets.all(7),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const Icon(Icons.arrow_back_rounded,
                            color: Palette.ink, size: 24),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: InkText(title, size: 25))),
                      if (food != null) FoodBadge(food!),
                    ]),
                  ),
                  Expanded(child: child),
                ]),
              ),
            ),
          ),
        ]),
      );
}

void paintMenuSky(Canvas c, Size s, double t, Zone zone) {
  final scale = s.height / 760;
  c.save();
  c.scale(scale);
  // 땅은 화면 맨 아래에만 살짝 보이게 한다.
  c.translate(0, 150);
  paintScenery(c, Rect.fromLTWH(0, -150, s.width / scale, 760),
      distance: 300 + t * 26, t: t, zoneAt: (_) => zone);
  c.restore();
}

void showToast(BuildContext context, String text) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
      builder: (_) => _Toast(text: text, onDone: () => entry.remove()));
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  final String text;
  final VoidCallback onDone;
  const _Toast({required this.text, required this.onDone});
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1900))
    ..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
        left: 24,
        right: 24,
        top: MediaQuery.sizeOf(context).height * 0.2,
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _a,
            builder: (_, child) => Opacity(
              opacity: (_a.value < 0.1
                      ? _a.value * 10
                      : _a.value > 0.8
                          ? (1 - _a.value) * 5
                          : 1.0)
                  .clamp(0.0, 1.0),
              child: Transform.translate(
                  offset: Offset(0, 18 * (1 - (_a.value * 8).clamp(0.0, 1.0))),
                  child: child),
            ),
            child: Center(
              child: Material(
                type: MaterialType.transparency,
                child: Panel(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Text(widget.text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Palette.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ),
        ),
      );
}
