import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'game.dart';

/// صور الوحوش والزعماء (assets/mobs/<kind>.png و boss_<kind>.png)
class Mobs {
  static final _imgs = <String, ui.Image>{};

  static Future<void> load() async {
    for (final k in Kind.values) {
      for (final key in [k.name, 'boss_${k.name}']) {
        try {
          final data = await rootBundle.load('assets/mobs/$key.png');
          final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
          final frame = await codec.getNextFrame();
          _imgs[key] = frame.image;
        } catch (_) {
          // صورة مفقودة: يُرسم الوحش بدونها بدل أن تتوقف اللعبة
        }
      }
    }
  }

  static ui.Image? of(String key) => _imgs[key];
}
