import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/entities.dart';

/// 직접 꾸밀 수 있는 것들. [key]는 예전 버전에서 저장한 그림과 같은 이름이라
/// 업데이트해도 그림이 사라지지 않는다.
enum ArtTarget {
  ant('개미', null),
  bee('꿀벌', Kind.bee),
  anteater('개미핥기', Kind.anteater),
  car('자동차', Kind.car),
  airplane('비행기', Kind.airplane);

  final String label;
  final Kind? kind;
  const ArtTarget(this.label, this.kind);

  String get key => 'GameObjectType.$name';
}

/// 직접 그린 그림 보관함. 그림은 기기 안에만 저장하고 어디에도 보내지 않는다.
class ArtStore {
  final Map<ArtTarget, ui.Image> images = {};

  Map<Kind, ui.Image> get enemies => {
        for (final e in images.entries)
          if (e.key.kind != null) e.key.kind!: e.value,
      };

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final t in ArtTarget.values) {
      final path = prefs.getString(t.key);
      if (path == null) continue;
      try {
        final file = File(path);
        if (await file.exists()) {
          images[t] = await decode(await file.readAsBytes());
        }
      } catch (e) {
        debugPrint('그림 불러오기 오류: $e');
      }
    }
  }

  static Future<ui.Image> decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    return (await codec.getNextFrame()).image;
  }

  Future<void> save(ArtTarget t, Uint8List png) async {
    final dir = await getApplicationDocumentsDirectory();
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getString(t.key);
    final path =
        '${dir.path}/art_${t.name}_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(path).writeAsBytes(png);
    await prefs.setString(t.key, path);
    images[t] = await decode(png);
    if (old != null) await _delete(old);
  }

  Future<void> remove(ArtTarget t) async {
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getString(t.key);
    await prefs.remove(t.key);
    images.remove(t);
    if (old != null) await _delete(old);
  }

  Future<void> _delete(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (e) {
      debugPrint('그림 삭제 오류: $e');
    }
  }
}
