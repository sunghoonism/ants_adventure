import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/art_store.dart';
import '../services/audio.dart';
import '../services/game_store.dart';
import 'widgets.dart';

/// 픽셀 그림판의 데이터. 0은 투명, 나머지는 ARGB 색.
class PixelGrid {
  static const int w = 32, h = 20;
  final Uint32List cells;
  PixelGrid() : cells = Uint32List(w * h);
  PixelGrid.of(PixelGrid o) : cells = Uint32List.fromList(o.cells);

  bool get isEmpty => cells.every((c) => c == 0);
  int at(int x, int y) => cells[y * w + x];

  /// 바뀐 것이 있으면 true.
  bool put(int x, int y, int color) {
    if (x < 0 || y < 0 || x >= w || y >= h || at(x, y) == color) return false;
    cells[y * w + x] = color;
    return true;
  }

  /// 손가락이 빨리 움직여도 끊기지 않게 두 칸 사이를 잇는다.
  void line(int x0, int y0, int x1, int y1, int color) {
    final n = [(x1 - x0).abs(), (y1 - y0).abs(), 1].reduce((a, b) => a > b ? a : b);
    for (var i = 0; i <= n; i++) {
      put((x0 + (x1 - x0) * i / n).round(), (y0 + (y1 - y0) * i / n).round(), color);
    }
  }

  void fill(int x, int y, int color) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final from = at(x, y);
    if (from == color) return;
    final stack = [(x, y)];
    while (stack.isNotEmpty) {
      final (px, py) = stack.removeLast();
      if (px < 0 || py < 0 || px >= w || py >= h || at(px, py) != from) continue;
      cells[py * w + px] = color;
      stack.addAll([(px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)]);
    }
  }

  /// 픽셀이 또렷하게 보이도록 [scale]배 크기의 PNG로 만든다.
  Future<Uint8List> toPng({int scale = 4}) async {
    final r = ui.PictureRecorder();
    final c = Canvas(r);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final v = at(x, y);
        if (v == 0) continue;
        c.drawRect(
            Rect.fromLTWH(x * scale.toDouble(), y * scale.toDouble(),
                scale.toDouble(), scale.toDouble()),
            Paint()
              ..isAntiAlias = false
              ..color = Color(v));
      }
    }
    final picture = r.endRecording();
    final img = await picture.toImage(w * scale, h * scale);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    img.dispose();
    return data!.buffer.asUint8List();
  }

  /// 사진이나 예전 그림을 32x20 픽셀 그림으로 바꾼다.
  static Future<PixelGrid> fromImage(ui.Image image) async {
    final r = ui.PictureRecorder();
    paintImage(
      canvas: Canvas(r),
      rect: Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      image: image,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    );
    final picture = r.endRecording();
    final small = await picture.toImage(w, h);
    final data = (await small.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba))!;
    picture.dispose();
    small.dispose();
    final g = PixelGrid();
    // 색 단계를 줄여 만화 같은 느낌을 낸다.
    int step(int v) => ((v / 36).round() * 36).clamp(0, 255);
    for (var i = 0; i < w * h; i++) {
      if (data.getUint8(i * 4 + 3) < 110) continue;
      g.cells[i] = 0xFF000000 |
          step(data.getUint8(i * 4)) << 16 |
          step(data.getUint8(i * 4 + 1)) << 8 |
          step(data.getUint8(i * 4 + 2));
    }
    return g;
  }
}

enum _Tool { pen, eraser, fill }

class DrawScreen extends StatefulWidget {
  final GameStore store;
  final ArtTarget target;
  const DrawScreen(this.store, this.target, {super.key});
  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  PixelGrid _grid = PixelGrid();
  final List<PixelGrid> _undo = [];
  _Tool _tool = _Tool.pen;
  int _color = 0xFF3A2418;
  (int, int)? _last;
  bool _busy = false;

  static const _palette = [
    0xFF3A2418, 0xFFFFFFFF, 0xFF9AA0A8, 0xFFE8443A, 0xFFFF8A3C, 0xFFFFCB3D, //
    0xFF7ED348, 0xFF2F8F46, 0xFF6FD6F5, 0xFF2F7BD9, 0xFF8A63E0, 0xFFFF7FB4, //
    0xFFF7C9A0, 0xFFA5673F,
  ];

  @override
  void initState() {
    super.initState();
    final old = widget.store.art.images[widget.target];
    if (old != null) {
      PixelGrid.fromImage(old).then((g) {
        if (mounted) setState(() => _grid = g);
      });
    }
  }

  void _remember() {
    _undo.add(PixelGrid.of(_grid));
    if (_undo.length > 30) _undo.removeAt(0);
  }

  void _touch(Offset p, double cell, {required bool start}) {
    final x = (p.dx / cell).floor(), y = (p.dy / cell).floor();
    if (start) {
      _remember();
      _last = null;
    }
    setState(() {
      if (_tool == _Tool.fill) {
        if (start) _grid.fill(x, y, _color);
      } else {
        final (lx, ly) = _last ?? (x, y);
        _grid.line(lx, ly, x, y, _tool == _Tool.eraser ? 0 : _color);
      }
      _last = (x, y);
    });
  }

  Future<void> _photo() async {
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
      if (file == null) return;
      final image = await ArtStore.decode(await file.readAsBytes());
      final grid = await PixelGrid.fromImage(image);
      image.dispose();
      _remember();
      _grid = grid;
    } catch (e) {
      debugPrint('사진 오류: $e');
      if (mounted) showToast(context, '이 사진은 열 수 없어요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await widget.store.art.save(widget.target, await _grid.toPng());
      widget.store.update((p) => p.drawings++);
      Audio.instance.play(Sfx.buy);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('그림 저장 오류: $e');
      if (mounted) {
        setState(() => _busy = false);
        showToast(context, '그림을 저장하지 못했어요.');
      }
    }
  }

  Future<void> _reset() async {
    await widget.store.art.remove(widget.target);
    widget.store.update((_) {});
    if (mounted) Navigator.of(context).pop();
  }

  Widget _toolButton(_Tool t, IconData icon, String label) => ChunkyButton(
        color: _tool == t ? Palette.orange : Colors.white,
        radius: 14,
        label: label,
        padding: const EdgeInsets.all(9),
        onTap: () => setState(() => _tool = t),
        child: Icon(icon, color: Palette.ink, size: 22),
      );

  @override
  Widget build(BuildContext context) => MenuScaffold(
        title: '${widget.target.label} 그리기',
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
          child: Column(children: [
            Text(
                widget.target == ArtTarget.ant
                    ? '오른쪽을 보게 그려요 👉'
                    : '왼쪽을 보게 그려요 👈',
                style: const TextStyle(
                    color: Palette.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Panel(
              padding: const EdgeInsets.all(6),
              child: AspectRatio(
                aspectRatio: PixelGrid.w / PixelGrid.h,
                child: LayoutBuilder(builder: (_, box) {
                  final cell = box.maxWidth / PixelGrid.w;
                  // 그림판 위의 손가락은 바로 차지해서, 세로로 그어도 화면이
                  // 스크롤되지 않는다.
                  return RawGestureDetector(
                    gestures: {
                      EagerGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                                  EagerGestureRecognizer>(
                              EagerGestureRecognizer.new, (_) {}),
                    },
                    child: Listener(
                      onPointerDown: (d) =>
                          _touch(d.localPosition, cell, start: true),
                      onPointerMove: (d) =>
                          _touch(d.localPosition, cell, start: false),
                      child: CustomPaint(
                          size: box.biggest, painter: _GridPainter(_grid)),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 4, alignment: WrapAlignment.center, children: [
              _toolButton(_Tool.pen, Icons.edit_rounded, '연필'),
              _toolButton(_Tool.fill, Icons.format_color_fill_rounded, '채우기'),
              _toolButton(_Tool.eraser, Icons.auto_fix_normal_rounded, '지우개'),
              ChunkyButton(
                color: Colors.white,
                radius: 14,
                label: '되돌리기',
                padding: const EdgeInsets.all(9),
                onTap: _undo.isEmpty
                    ? null
                    : () => setState(() => _grid = _undo.removeLast()),
                child: const Icon(Icons.undo_rounded, color: Palette.ink, size: 22),
              ),
              ChunkyButton(
                color: Colors.white,
                radius: 14,
                label: '모두 지우기',
                padding: const EdgeInsets.all(9),
                onTap: () {
                  _remember();
                  setState(() => _grid = PixelGrid());
                },
                child: const Icon(Icons.delete_rounded,
                    color: Palette.ink, size: 22),
              ),
            ]),
            const SizedBox(height: 8),
            Panel(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final c in _palette)
                    GestureDetector(
                      onTap: () => setState(() {
                        _color = c;
                        if (_tool == _Tool.eraser) _tool = _Tool.pen;
                      }),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Palette.ink,
                              width: _color == c ? 5 : 1.6),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ChunkyButton(
                color: Palette.purple,
                onTap: _busy ? null : _photo,
                child: const Center(
                    child: InkText('📷 사진을 픽셀 그림으로', size: 17, stroke: 4)),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: ChunkyButton(
                color: Palette.green,
                onTap: _busy || _grid.isEmpty ? null : _save,
                child: const Center(
                    child: InkText('다 그렸어요!', size: 21, stroke: 4.5)),
              ),
            ),
            if (widget.store.art.images.containsKey(widget.target))
              TextButton(
                onPressed: _busy ? null : _reset,
                child: const Text('원래 모습으로 돌리기',
                    style: TextStyle(
                        color: Palette.ink, fontWeight: FontWeight.w800)),
              ),
          ]),
        ),
      );
}

class _GridPainter extends CustomPainter {
  final PixelGrid grid;
  _GridPainter(this.grid);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / PixelGrid.w;
    final p = Paint()..isAntiAlias = false;
    for (var y = 0; y < PixelGrid.h; y++) {
      for (var x = 0; x < PixelGrid.w; x++) {
        final v = grid.at(x, y);
        p.color = v == 0
            ? ((x + y).isEven ? const Color(0xFFFFFFFF) : const Color(0xFFEFF3F6))
            : Color(v);
        canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), p);
      }
    }
  }

  // 같은 격자를 고쳐 쓰므로 늘 다시 그린다.
  @override
  bool shouldRepaint(_GridPainter old) => true;
}
