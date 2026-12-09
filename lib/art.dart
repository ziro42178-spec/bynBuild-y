import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'game.dart';
import 'mobs.dart';

const _ink = Color(0xff05090d);

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Path _poly(List<double> p) {
  final path = Path()..moveTo(p[0], p[1]);
  for (var i = 2; i < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  return path..close();
}

/// شكل كرتوني: تدرّج لوني مع حدّ داكن
void _shape(Canvas c, Path p, Color a, Color b, [double outline = 2.5]) {
  final r = p.getBounds();
  c.drawPath(p, Paint()..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [a, b]));
  c.drawPath(p, _line(_ink, outline));
}

Path _oval(double x, double y, double w, double h) => Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h));

void _glow(Canvas c, Offset o, double r, Color color, [double a = .5]) {
  c.drawCircle(
      o,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(o, r, [color.withValues(alpha: a), color.withValues(alpha: a * .35), color.withValues(alpha: 0)], [0, .45, 1]));
}

void _limb(Canvas c, Offset a, Offset b, Offset d, double w, Color color) {
  final p = Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(d.dx, d.dy);
  c.drawPath(p, _line(_ink, w + 4));
  c.drawPath(p, _line(color, w));
}

void _shadow(Canvas c, double x, double y, double w) {
  final r = Rect.fromCenter(center: Offset.zero, width: w, height: w);
  c.save();
  c.translate(x, y + 3);
  c.scale(1, .2);
  c.drawOval(r, Paint()..shader = ui.Gradient.radial(Offset.zero, w / 2, [const Color(0xcc000000), const Color(0x00000000)]));
  c.restore();
}

/// الخلفية الثابتة تُرسم مرة واحدة لكل مرحلة
class Scenery {
  late final ui.Picture far, near;
  final Stage s;
  final int index;
  final int v; // شكل الديكور: 0 حجر، 1 كهف، 2 قلعة، 3 عرين الزعيم
  Scenery(this.index, List<Rect> ledges)
      : s = stageAt(index),
        v = (index % 10 == 9) ? 3 : (index ~/ 100) % 3 {
    far = _record((c) => _far(c));
    near = _record((c) => _near(c, ledges));
  }

  ui.Picture _record(void Function(Canvas) draw) {
    final rec = ui.PictureRecorder();
    draw(Canvas(rec));
    return rec.endRecording();
  }

  void dispose() {
    far.dispose();
    near.dispose();
  }

  void _stone(Canvas c, Rect r, Color base, Random rnd) {
    final col = Color.lerp(base, _ink, rnd.nextDouble() * .45)!;
    final rr = RRect.fromRectAndRadius(r.deflate(1.5), Radius.circular(5 + rnd.nextDouble() * 6));
    c.drawRRect(rr, Paint()..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [Color.lerp(col, Colors.white, .09)!, Color.lerp(col, _ink, .35)!]));
    c.drawLine(r.topLeft + const Offset(7, 4), r.topRight + const Offset(-9, 4), _line(Colors.white.withValues(alpha: .09), 2));
    if (rnd.nextDouble() < .4) {
      var p = Offset(r.left + rnd.nextDouble() * r.width, r.top + 3);
      for (var i = 0; i < 4; i++) {
        final n = Offset((p.dx + rnd.nextDouble() * 24 - 12).clamp(r.left, r.right), min(r.bottom - 3, p.dy + rnd.nextDouble() * 14));
        c.drawLine(p, n, _line(_ink.withValues(alpha: .75), 1.5));
        p = n;
      }
    }
    for (var i = 0; i < 5; i++) {
      c.drawCircle(Offset(r.left + rnd.nextDouble() * r.width, r.top + rnd.nextDouble() * r.height), rnd.nextDouble() * 2.2, _fill(_ink.withValues(alpha: .35)));
    }
  }

  void _far(Canvas c) {
    final rnd = Random(index * 31 + 1);
    final len = s.length;
    c.drawRect(Rect.fromLTWH(0, 0, len, viewH), _fill(s.deep));
    final base = Color.lerp(s.wall, s.deep, .35)!;
    for (var row = 0; row < 11; row++) {
      for (var x = -(row % 2) * 40.0; x < len;) {
        final w = 60 + rnd.nextDouble() * 55;
        _stone(c, Rect.fromLTWH(x, row * 42.0, w, 42), base, rnd);
        x += w;
      }
    }
    for (var x = 160.0; x < len; x += 360) {
      final arch = Path()
        ..moveTo(x, 440)
        ..lineTo(x, 220)
        ..quadraticBezierTo(x + 75, 100, x + 150, 220)
        ..lineTo(x + 150, 440)
        ..close();
      if (v == 1) {
        c.drawPath(_oval(x + 75, 320, 190, 260), _fill(_ink.withValues(alpha: .75)));
      } else {
        c.drawPath(arch, Paint()..shader = ui.Gradient.linear(Offset(x, 150), Offset(x, 440), [_ink, Color.lerp(s.deep, s.glow, .18)!]));
        c.drawPath(arch, _line(Color.lerp(s.wall, _ink, .3)!, 14));
        c.drawPath(arch, _line(_ink, 3));
      }
      if (v == 2) {
        _shape(c, _poly([x + 190, 130, x + 240, 130, x + 240, 290, x + 215, 260, x + 190, 290]), const Color(0xff3b2a72), const Color(0xff120c2c));
        c.drawCircle(Offset(x + 215, 185), 13, _line(const Color(0xffb7a04f), 3));
      }
      if (v == 3) {
        final o = Offset(x + 220, 300);
        c.drawOval(Rect.fromCenter(center: o, width: 44, height: 50), _fill(const Color(0xff8d8778)));
        c.drawCircle(o + const Offset(-10, 0), 7, _fill(_ink));
        c.drawCircle(o + const Offset(10, 0), 7, _fill(_ink));
        c.drawPath(_poly([o.dx - 18, o.dy - 20, o.dx - 40, o.dy - 55, o.dx - 6, o.dy - 24]), _fill(const Color(0xff8d8778)));
        c.drawPath(_poly([o.dx + 18, o.dy - 20, o.dx + 40, o.dy - 55, o.dx + 6, o.dy - 24]), _fill(const Color(0xff8d8778)));
      }
    }
  }

  void _near(Canvas c, List<Rect> ledges) {
    final rnd = Random(index * 77 + 5);
    final len = s.length;
    // السقف الحجري والصواعد
    for (var x = 0.0; x < len;) {
      final w = 55 + rnd.nextDouble() * 60, h = 34 + rnd.nextDouble() * 24;
      _stone(c, Rect.fromLTWH(x, -6, w, h), s.wall, rnd);
      if (rnd.nextDouble() < (v == 1 ? .8 : .25)) {
        final l = 25 + rnd.nextDouble() * 70;
        _shape(c, _poly([x + 8, h - 8, x + 36, h - 8, x + 22, h + l]), s.wall, _ink);
      }
      x += w;
    }
    // خيوط العنكبوت
    for (var x = 90.0; x < len; x += 280 + rnd.nextDouble() * 200) {
      final o = Offset(x, 38);
      final web = _line(const Color(0x55cfeee8), 1);
      final ends = List.generate(7, (i) => o + Offset(cos(i * pi / 6) * 85, sin(i * pi / 6) * 85));
      for (final e in ends) {
        c.drawLine(o, e, web);
      }
      for (var k = 1; k <= 4; k++) {
        for (var i = 0; i < 6; i++) {
          final a = Offset.lerp(o, ends[i], k / 4.5)!, b = Offset.lerp(o, ends[i + 1], k / 4.5)!;
          final m = Offset.lerp(Offset.lerp(a, b, .5)!, o, .15)!;
          c.drawPath(Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(m.dx, m.dy, b.dx, b.dy), web);
        }
      }
      c.drawLine(o + const Offset(60, 0), o + Offset(60, 60 + rnd.nextDouble() * 90), web);
    }
    // الأرضية
    c.drawRect(Rect.fromLTWH(0, ground, len, viewH - ground), _fill(_ink));
    for (var row = 0; row < 3; row++) {
      for (var x = -row * 37.0; x < len;) {
        final w = 80 + rnd.nextDouble() * 70;
        _stone(c, Rect.fromLTWH(x, ground + row * 35, w, 36), Color.lerp(s.wall, s.deep, row * .3)!, rnd);
        x += w;
      }
    }
    // حجارة مكسورة وأخشاب وعظام
    for (var x = 60.0; x < len; x += 130 + rnd.nextDouble() * 190) {
      final kind = rnd.nextInt(4);
      if (kind == 0) {
        for (var i = 0; i < 4; i++) {
          final px = x + i * 13, sz = 7 + rnd.nextDouble() * 12;
          _shape(c, _poly([px - sz, ground, px - sz * .5, ground - sz, px + sz * .6, ground - sz * .8, px + sz, ground]), s.wall, _ink, 1.5);
        }
      } else if (kind == 1) {
        _limb(c, Offset(x, ground - 4), Offset(x + 30, ground - 18), Offset(x + 62, ground - 34), 7, const Color(0xff4a3524));
        _limb(c, Offset(x + 8, ground - 30), Offset(x + 32, ground - 17), Offset(x + 60, ground - 3), 7, const Color(0xff3a2a1d));
      } else if (kind == 3) {
        final barrel = RRect.fromRectAndRadius(Rect.fromLTWH(x - 18, ground - 46, 36, 46), const Radius.circular(10));
        c.drawRRect(barrel, Paint()..shader = ui.Gradient.linear(Offset(x - 18, 0), Offset(x + 18, 0), const [Color(0xff4a2e18), Color(0xff9a6a36), Color(0xff4a2e18)], const [0, .5, 1]));
        c.drawRRect(barrel, _line(_ink, 2.5));
        for (final hy in [ground - 35, ground - 11]) {
          c.drawLine(Offset(x - 18, hy), Offset(x + 18, hy), _line(const Color(0xff2a2a2e), 3));
        }
      } else {
        c.drawCircle(Offset(x, ground - 9), 9, _fill(const Color(0xffa8a28c)));
        c.drawCircle(Offset(x - 3, ground - 10), 2.5, _fill(_ink));
        c.drawCircle(Offset(x + 4, ground - 10), 2.5, _fill(_ink));
        c.drawLine(Offset(x + 12, ground - 3), Offset(x + 38, ground - 6), _line(const Color(0xffa8a28c), 4));
      }
    }
    for (final l in ledges) {
      _stone(c, l, Color.lerp(s.wall, Colors.white, .1)!, rnd);
      c.drawRRect(RRect.fromRectAndRadius(l, const Radius.circular(5)), _line(_ink, 3));
      c.drawLine(l.topLeft + const Offset(5, 1), l.topRight + const Offset(-5, 1), _line(s.glow.withValues(alpha: .4), 3));
    }
    // العمود الحجري ذو الضوء الأخضر
    final px = len / 2;
    for (var y = 40.0; y < ground - 20; y += 40) {
      if (y > 170 && y < 280) continue;
      _stone(c, Rect.fromLTWH(px - 42, y, 84, 40), s.wall, rnd);
    }
    _stone(c, Rect.fromLTWH(px - 62, ground - 30, 124, 30), s.wall, rnd);
    _stone(c, Rect.fromLTWH(px - 58, 150, 116, 26), s.wall, rnd);
    _stone(c, Rect.fromLTWH(px - 58, 278, 116, 26), s.wall, rnd);
    _limb(c, Offset(px - 38, 176), Offset(px - 46, 228), Offset(px - 38, 278), 11, Color.lerp(s.wall, _ink, .2)!);
    _limb(c, Offset(px + 38, 176), Offset(px + 46, 228), Offset(px + 38, 278), 11, Color.lerp(s.wall, _ink, .2)!);
  }
}

/// يرسم أي شخصية من شخصيات اللعبة (تُستخدم في اللعب وفي شاشة الاختيار)
void drawHero(Canvas c, Knight h, {required double time, bool lost = false, double endT = 0}) {
  final d = h.def;
  _shadow(c, h.x, h.grounded ? h.y : ground, 76);
  c.save();
  c.translate(h.x, h.y);
  c.scale(h.dir.toDouble(), 1);
  if (d.id == 'guardian') c.scale(1.12);
  if (lost) {
    c.rotate(-pi / 2 * min(1.0, endT * 3));
  } else if (h.roll > 0) {
    c.translate(0, -32);
    c.rotate((1 - h.roll / .38) * pi * 2);
    c.scale(.82);
    c.translate(0, 38);
  }
  if (h.inv > 0 && h.roll == 0 && h.spin == 0 && h.ward == 0 && (time * 18).floor().isOdd) {
    c.saveLayer(const Rect.fromLTRB(-120, -150, 120, 30), _fill(const Color(0x77ffffff)));
  } else {
    c.save();
  }
  final run = h.grounded && h.vx.abs() > 40;
  final sw = run ? sin(h.anim) : 0.0;
  final bob = run ? cos(h.anim * 2).abs() * 3 : sin(h.anim) * 1.5;
  final air = !h.grounded;
  final wave = sin(time * 7) * 6 + (run ? 14 : 0);
  // لون الدروع
  final tier = min(Save.armor, 8) / 8;
  Color light, dark;
  if (d.id == 'knight') {
    light = Color.lerp(const Color(0xff9fb4bc), const Color(0xffffe9a8), tier)!;
    dark = Color.lerp(const Color(0xff33454f), const Color(0xff6e5018), tier)!;
  } else {
    light = Color.lerp(Color.lerp(d.cloak, Colors.white, .45)!, const Color(0xffffe9a8), tier * .4)!;
    dark = Color.lerp(d.cloakDark, _ink, .25)!;
  }
  const skin = Color(0xffe3b48c);
  // القوس على الظهر
  if (d.id == 'archer' && h.shoot == 0) {
    c.drawArc(const Rect.fromLTWH(-30, -80, 24, 58), pi / 2, pi, false, _line(const Color(0xff9a6a34), 4));
  }
  // العباءة
  _shape(c, Path()
    ..moveTo(-4, -56 - bob)
    ..quadraticBezierTo(-28 - wave, -40, -30 - wave, -8)
    ..lineTo(-20 - wave * .5, -14)
    ..lineTo(-12, -6)
    ..lineTo(6, -30)
    ..close(), d.cloak, d.cloakDark);
  // الساقان
  _limb(c, const Offset(-6, -26), Offset(-8 - sw * 11, air ? -16 : -13), Offset(-7 - sw * 19, air ? -8 : -3.0 - max(0.0, -sw) * 7), 9, Color.lerp(d.cloakDark, const Color(0xff2b3a44), .5)!);
  _limb(c, const Offset(7, -26), Offset(10 + sw * 11, air ? -18 : -13), Offset(8 + sw * 19, air ? -3 : -3.0 - max(0.0, sw) * 7), 9, Color.lerp(d.cloakDark, const Color(0xff3c505c), .5)!);
  c.translate(0, -bob);
  // الصدر
  _shape(c, _poly([-15, -54, 15, -54, 13, -28, 0, -20, -13, -28]), light, dark);
  _shape(c, _poly([-13, -30, 13, -30, 15, -22, -15, -22]), const Color(0xff6a4a2c), const Color(0xff2c1c10), 1.5);
  c.drawLine(const Offset(0, -52), const Offset(0, -32), _line(dark, 2));
  c.drawLine(const Offset(5, -47), const Offset(10, -39), _line(_ink.withValues(alpha: .5), 1));
  if (d.id == 'guardian') {
    _shape(c, _poly([-14, -54, -24, -60, -20, -46, -13, -48]), light, dark, 2);
    _glow(c, const Offset(0, -42), 12, d.accent, .7);
  }
  // الرأس
  switch (d.head) {
    case 1:
    case 3:
      final mask = d.head == 3;
      _shape(c, Path()
        ..moveTo(-17, -54)
        ..quadraticBezierTo(-24, -94, 3, -93)
        ..quadraticBezierTo(25, -88, 18, -54)
        ..close(), d.cloak, d.cloakDark);
      _shape(c, _oval(9, -68, 15, 18), mask ? d.cloakDark : skin, mask ? _ink : const Color(0xffb07c58), 1.5);
      if (mask) {
        _shape(c, _poly([-1, -66, 18, -66, 17, -56, 0, -56]), d.cloakDark, _ink, 1);
        _shape(c, _poly([-10, -60, -42 - wave, -57, -36 - wave, -46, -8, -52]), d.accent, d.cloakDark, 1.5);
        _glow(c, const Offset(9, -69), 8, d.accent, .95);
        _glow(c, const Offset(15, -69), 7, d.accent, .95);
      } else {
        c.drawCircle(const Offset(12, -69), 1.8, _fill(_ink));
        _shape(c, _poly([-14, -90, -34 - wave * .3, -84, -12, -80]), d.cloak, d.cloakDark, 1.5);
      }
    case 2:
      _shape(c, _oval(5, -64, 22, 24), skin, const Color(0xffb07c58), 1.5);
      _shape(c, _poly([-2, -58, 14, -58, 6, -42]), const Color(0xffeeeeee), const Color(0xff9a9a9a), 1.5);
      c.drawCircle(const Offset(11, -66), 1.8, _fill(_ink));
      _shape(c, Path()
        ..moveTo(-16, -74)
        ..quadraticBezierTo(0, -108, -22 - wave * .3, -124)
        ..quadraticBezierTo(14, -112, 24, -74)
        ..close(), d.cloak, d.cloakDark);
      _shape(c, _oval(4, -75, 48, 11), d.cloak, d.cloakDark, 2);
      c.drawLine(const Offset(-14, -80), const Offset(20, -80), _line(d.accent, 3));
      _glow(c, Offset(-22 - wave * .3, -124), 11, d.accent, .9);
    case 4:
      _shape(c, Path()
        ..moveTo(-19, -54)
        ..quadraticBezierTo(-26, -92, 2, -93)
        ..quadraticBezierTo(28, -90, 21, -54)
        ..close(), light, dark);
      _shape(c, _poly([-2, -72, 21, -72, 20, -64, 8, -63, 8, -56, 1, -56, 1, -64, -2, -65]), _ink, _ink, 1);
      _glow(c, const Offset(12, -68), 9, d.accent, .9);
      _shape(c, _poly([-16, -82, -34, -100, -24, -76]), d.accent, dark, 1.5);
      _shape(c, _poly([14, -86, 30, -108, 22, -80]), d.accent, dark, 1.5);
      c.drawLine(const Offset(2, -93), const Offset(2, -73), _line(d.accent, 3));
    default:
      _shape(c, Path()
        ..moveTo(-15, -56)
        ..quadraticBezierTo(-19, -86, 2, -87)
        ..quadraticBezierTo(21, -84, 17, -56)
        ..close(), light, dark);
      _shape(c, _poly([-2, -70, 18, -70, 17, -63, 6, -62, 6, -57, 1, -57, 1, -63, -2, -64]), _ink, _ink, 1);
      _glow(c, const Offset(11, -67), 8, const Color(0xff6ffff0), .9);
      _shape(c, Path()
        ..moveTo(2, -85)
        ..quadraticBezierTo(-10, -104, -30 - wave * .3, -88)
        ..quadraticBezierTo(-14, -92, -8, -80)
        ..close(), const Color(0xffe04848), const Color(0xff5a1020));
      for (final dx in [-10.0, 0.0, 10.0]) {
        c.drawCircle(Offset(dx, -76), 1.4, _fill(light));
      }
  }
  _shape(c, _oval(-11, -51, 16, 13), light, dark);

  final metal = d.weapon == 3
      ? Color.lerp(const Color(0xffeaf6ff), d.accent, .35)!
      : Color.lerp(const Color(0xffeaf6ff), const Color(0xff7dffe4), min(Save.sword, 8) / 8)!;
  if (h.shoot > 0) {
    if (d.id == 'mage') {
      _limb(c, const Offset(6, -48), const Offset(18, -46), const Offset(32, -47), 7, dark);
      _glow(c, const Offset(38, -47), 30, d.accent, .9);
      c.drawCircle(const Offset(38, -47), 7, _fill(Colors.white));
    } else {
      _limb(c, const Offset(6, -48), const Offset(16, -45), const Offset(28, -47), 7, dark);
      c.drawArc(const Rect.fromLTWH(10, -74, 28, 54), -pi / 2, pi, false, _line(const Color(0xff9a6a34), 5));
      c.drawPath(Path()
        ..moveTo(24, -74)
        ..lineTo(12, -47)
        ..lineTo(24, -20), _line(Colors.white70, 1.2));
    }
  } else {
    // زاوية السلاح
    var a = .75 + sw * .15;
    var p = 0.0;
    if (h.atk > 0) {
      p = 1 - h.atk / h.atkLen;
      final e = Curves.easeOutCubic.transform(p);
      a = switch (h.combo) { 0 => -2.2 + e * 3.4, 1 => 1.5 - e * 3.2, _ => -2.9 + e * 4.4 };
    }
    if (h.spin > 0) a = time * 28;
    if (h.block) a = -1.3;
    if (h.atk > 0 || h.spin > 0) {
      final rect = Rect.fromCircle(center: const Offset(6, -42), radius: h.spin > 0 ? 96 : (h.combo == 2 ? 70 : 58));
      final start = h.combo == 0 ? -2.2 : (h.combo == 1 ? a : -2.9);
      final sweep = h.spin > 0 ? pi * 2 : (a - start).abs().clamp(0.0, 2.6);
      c.drawArc(rect, h.spin > 0 ? 0 : (h.combo == 1 ? start : a - sweep), sweep, false,
          _line((d.weapon == 1 ? d.accent : metal).withValues(alpha: .65 * (1 - p * .6)), 13)..blendMode = BlendMode.plus);
    }
    final hand = Offset(6 + cos(a) * 17, -42 + sin(a) * 17);
    _limb(c, const Offset(6, -49), Offset(8 + cos(a) * 6, -39 + sin(a) * 6), hand, 7, dark);
    c.save();
    c.translate(hand.dx, hand.dy);
    c.rotate(a);
    if (d.weapon == 1) {
      _shape(c, _poly([-12, -2.5, 46, -2.5, 46, 2.5, -12, 2.5]), const Color(0xff9a6e3c), const Color(0xff3a2410), 1.5);
      _shape(c, _poly([44, -7, 54, -3, 54, 3, 44, 7]), d.accent, d.cloakDark, 1.5);
      _glow(c, const Offset(52, 0), 22, d.accent, .75);
      c.drawCircle(const Offset(52, 0), 4, _fill(Colors.white));
    } else if (d.weapon == 2) {
      _shape(c, _poly([-10, -3, 36, -3, 36, 3, -10, 3]), const Color(0xff6a4a2c), const Color(0xff2c1c10), 1.5);
      _shape(c, Path()..addRRect(RRect.fromLTRBR(30, -16, 56, 16, const Radius.circular(6))), light, dark, 2.5);
      c.drawLine(const Offset(36, -10), const Offset(50, -10), _line(d.accent, 2.5));
      _glow(c, const Offset(43, 0), 18, d.accent, .35);
    } else {
      final len = d.weapon == 3 ? 28.0 : 40.0;
      _shape(c, _poly([5, -4, len, -4, len + 10, 0, len, 4, 5, 4]), metal, const Color(0xff5d7884), 2);
      _shape(c, Path()..addRect(const Rect.fromLTWH(1, -9, 5, 18)), const Color(0xffffd77a), const Color(0xff7a5414), 1.5);
      c.drawLine(const Offset(-7, 0), const Offset(1, 0), _line(const Color(0xff5a3a20), 5));
      _glow(c, Offset(len - 10, 0), 14.0 + Save.sword * 2, d.weapon == 3 ? d.accent : metal, .25);
    }
    c.restore();
  }
  final bigShield = d.id == 'guardian';
  if (h.block) {
    _shape(c, _poly([20, -70, 38, -66, 37, -32, 28, -17, 19, -32]), light, dark, 3);
    c.drawCircle(const Offset(28, -46), 6, _fill(d.accent));
    _glow(c, const Offset(28, -46), 34, d.accent, .35);
  } else if (h.shoot == 0 && (d.id == 'knight' || bigShield)) {
    if (bigShield) {
      _shape(c, _poly([-26, -66, -2, -62, -4, -26, -14, -12, -24, -26]), light, dark, 3);
      c.drawCircle(const Offset(-14, -42), 6, _fill(d.accent));
    } else {
      _shape(c, _oval(-14, -39, 18, 24), const Color(0xff5d7480), const Color(0xff1d2c36));
      c.drawCircle(const Offset(-14, -39), 3.5, _fill(const Color(0xffc9a04a)));
    }
  }
  if (h.specFlash > 0) _glow(c, const Offset(0, -48), 70 + (1 - h.specFlash / .7) * 90, d.accent, h.specFlash.clamp(0.0, 1.0));
  if (h.ward > 0) {
    final r = 78 + sin(time * 10) * 4;
    _glow(c, const Offset(0, -48), r + 20, d.accent, .55);
    c.drawCircle(const Offset(0, -48), r, _line(d.accent.withValues(alpha: .85), 3));
  }
  if (h.flash > 0) _glow(c, const Offset(0, -44), 55, Colors.red, h.flash * 4);
  c.restore();
  c.restore();
}

class GamePainter extends CustomPainter {
  final Game g;
  final Scenery scene;
  GamePainter(this.g, this.scene) : super(repaint: g);

  @override
  bool shouldRepaint(GamePainter old) => old.g != g;

  @override
  void paint(Canvas c, Size size) {
    final k = size.height / viewH;
    g.viewW = size.width / k;
    final t = g.time, glow = g.stage.glow;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);
    if (g.shake > 0) c.translate(sin(t * 90) * g.shake * 22, cos(t * 77) * g.shake * 16);

    c.save();
    c.translate(-g.cam * .5, 0);
    c.drawPicture(scene.far);
    c.restore();
    c.drawRect(Rect.fromLTWH(-20, -20, g.viewW + 40, viewH + 40), _fill(const Color(0x33000308)));

    c.save();
    c.translate(-g.cam, 0);
    c.drawPicture(scene.near);

    // الضوء السحري
    final px = g.stage.length / 2, pulse = 1 + sin(t * 2.4) * .06;
    final core = Offset(px, 227 + sin(t * 2) * 4);
    _glow(c, core, 430 * pulse, glow, .28);
    _glow(c, core, 90 * pulse, glow, .85);
    _shape(c, _poly([px, core.dy - 36, px + 18, core.dy, px, core.dy + 36, px - 18, core.dy]), Colors.white, glow);
    c.save();
    c.translate(px, ground + 8);
    c.scale(1, .18);
    _glow(c, Offset.zero, 260, glow, .5);
    c.restore();
    for (var x = 330.0; x < g.stage.length; x += 520) {
      if (x < g.cam - 200 || x > g.cam + g.viewW + 200) continue;
      final f = 1 + sin(t * 11 + x) * .1;
      _limb(c, Offset(x, 236), Offset(x, 222), Offset(x, 208), 6, const Color(0xff5a4630));
      _glow(c, Offset(x, 194), 120 * f, const Color(0xff2b9dff), .4);
      _shape(c, Path()
        ..moveTo(x - 10, 204)
        ..quadraticBezierTo(x - 14, 188, x + sin(t * 9 + x) * 5, 170 - 6 * f)
        ..quadraticBezierTo(x + 14, 188, x + 10, 204)
        ..close(), const Color(0xffd8fbff), const Color(0xff1678d0), 1);
    }

    _portal(c, t);
    for (final i in g.items) {
      if (!i.taken) _item(c, i, t);
    }
    for (final f in g.foes) {
      if (f.x > g.cam - 250 && f.x < g.cam + g.viewW + 250) _foe(c, f, t);
    }
    _hero(c, g.hero);
    for (final s in g.shots) {
      _shot(c, s, t);
    }
    for (final s in g.strikes) {
      _strike(c, s, t);
    }
    for (final s in g.sparks) {
      final a = (s.life / s.max).clamp(0.0, 1.0);
      c.drawLine(Offset(s.x, s.y), Offset(s.x - s.vx * .02, s.y - s.vy * .02), _line(s.color.withValues(alpha: a), s.size)..blendMode = BlendMode.plus);
    }
    for (final p in g.pops) {
      final tp = TextPainter(
        text: TextSpan(
            text: p.text,
            style: TextStyle(
                color: p.color.withValues(alpha: min(1.0, p.life * 2)),
                fontSize: 19,
                fontWeight: FontWeight.w900,
                shadows: const [Shadow(color: Colors.black, blurRadius: 3, offset: Offset(1, 2))])),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(c, Offset(p.x - tp.width / 2, p.y - tp.height / 2));
      tp.dispose();
    }
    c.restore();

    // ضباب وجزيئات مضيئة
    for (var i = 0; i < 9; i++) {
      final x = (i * 190 + t * (12 + i % 3 * 7) - g.cam * .8) % (g.viewW + 400) - 200;
      c.save();
      c.translate(x, 420.0 + (i % 3) * 28);
      c.scale(1, .3);
      c.drawCircle(Offset.zero, 170, Paint()..shader = ui.Gradient.radial(Offset.zero, 170, [glow.withValues(alpha: .11), glow.withValues(alpha: 0)]));
      c.restore();
    }
    for (var i = 0; i < 45; i++) {
      final x = (i * 137.0 + sin(t * .7 + i) * 30 - g.cam * (.4 + i % 4 * .2)) % g.viewW;
      final y = 450 - (i * 53.0 + t * (9 + i % 5 * 4)) % 420;
      _glow(c, Offset(x, y), 3.0 + i % 3 * 2, glow, .35 + .35 * sin(t * 3 + i).abs());
    }
    final center = Offset(g.viewW / 2, viewH / 2);
    c.drawRect(Rect.fromLTWH(-20, -20, g.viewW + 40, viewH + 40),
        Paint()..shader = ui.Gradient.radial(center, g.viewW * .68, [const Color(0x00000000), const Color(0x22000000), const Color(0xd0000000)], [0, .6, 1]));
    c.restore();
  }

  void _portal(Canvas c, double t) {
    final x = g.stage.length - 80, open = g.remaining == 0;
    final color = open ? g.stage.glow : const Color(0xff9a2b2b);
    final p = Path()
      ..moveTo(x - 48, ground)
      ..lineTo(x - 48, ground - 100)
      ..quadraticBezierTo(x, ground - 185, x + 48, ground - 100)
      ..lineTo(x + 48, ground)
      ..close();
    _shape(c, p, Color.lerp(color, _ink, .5)!, _ink);
    c.drawPath(p, _line(const Color(0xff52686e), 11));
    _glow(c, Offset(x, ground - 70), open ? 120 + sin(t * 4) * 12 : 60, color, .55);
    if (open) {
      for (var i = 0; i < 4; i++) {
        c.drawArc(Rect.fromCircle(center: Offset(x, ground - 70), radius: 12.0 + i * 8), t * (3 - i * .5) + i, 3, false, _line(Colors.white70, 2.5));
      }
    } else {
      for (var i = -2; i <= 2; i++) {
        c.drawLine(Offset(x + i * 17, ground - 120), Offset(x + i * 17, ground), _line(const Color(0xff2e3538), 6));
      }
    }
  }

  void _item(Canvas c, Item i, double t) {
    if (i.chest) {
      _glow(c, Offset(i.x, i.y - 18), 55, const Color(0xffffb52e), .4);
      _shape(c, Path()..addRRect(RRect.fromLTRBR(i.x - 24, i.y - 26, i.x + 24, i.y, const Radius.circular(4))), const Color(0xff8a5a2c), const Color(0xff3a2210));
      _shape(c, Path()
        ..moveTo(i.x - 24, i.y - 26)
        ..quadraticBezierTo(i.x, i.y - 50, i.x + 24, i.y - 26)
        ..close(), const Color(0xffa06a33), const Color(0xff4a2c14));
      _shape(c, Path()..addRect(Rect.fromLTWH(i.x - 5, i.y - 30, 10, 13)), const Color(0xffffe08a), const Color(0xffa9791c), 1.5);
    } else {
      final y = i.y - 24 + sin(t * 4) * 4;
      _glow(c, Offset(i.x, y), 34, const Color(0xff5cff7a), .6);
      _shape(c, _oval(i.x, y + 3, 18, 20), const Color(0xffb6ffb0), const Color(0xff12803a));
      _shape(c, Path()..addRect(Rect.fromLTWH(i.x - 4, y - 14, 8, 8)), const Color(0xffc9a46a), const Color(0xff6a4a24), 1.5);
    }
  }

  void _strike(Canvas c, Strike s, double t) {
    if (!s.hit) {
      final p = (1 - s.delay / s.total).clamp(0.0, 1.0);
      if (s.type == 0) {
        final y = -60 + (ground + 60) * p;
        c.drawLine(Offset(s.x, y - 36), Offset(s.x, y), _line(const Color(0xffb88a52), 3));
        c.drawPath(_poly([s.x, y + 12, s.x - 5, y - 2, s.x + 5, y - 2]), _fill(const Color(0xffdfeaf0)));
        c.drawPath(_poly([s.x, y - 34, s.x - 6, y - 42, s.x, y - 38, s.x + 6, y - 42]), _fill(const Color(0xff49e0c0)));
      } else {
        c.save();
        c.translate(s.x, ground + 4);
        c.scale(1, .22);
        _glow(c, Offset.zero, 90, const Color(0xffa8e6ff), .25 + .6 * p);
        c.restore();
      }
      return;
    }
    final a = (1 - s.t / .35).clamp(0.0, 1.0);
    if (s.type == 1) {
      final bolt = Path()..moveTo(s.x, -40);
      for (var i = 1; i <= 8; i++) {
        bolt.lineTo(s.x + sin(i * 12.9898 + s.x) * 22, -40 + (ground + 40) * i / 8);
      }
      c.drawPath(bolt, _line(const Color(0xffa8e6ff).withValues(alpha: a * .8), 16)..blendMode = BlendMode.plus);
      c.drawPath(bolt, _line(Colors.white.withValues(alpha: a), 5));
      _glow(c, Offset(s.x, ground - 10), 90, const Color(0xffbfe9ff), a * .9);
    } else {
      _glow(c, Offset(s.x, ground - 8), 46, const Color(0xffb6ff7a), a * .8);
    }
  }

  void _shot(Canvas c, Shot s, double t) {
    final d = s.vx > 0 ? 1.0 : -1.0;
    if (s.type == 0) {
      c.drawLine(Offset(s.x - d * 26, s.y), Offset(s.x, s.y), _line(const Color(0xffb88a52), 3));
      c.drawPath(_poly([s.x + d * 10, s.y, s.x - d * 2, s.y - 5, s.x - d * 2, s.y + 5]), _fill(const Color(0xffdfeaf0)));
      c.drawPath(_poly([s.x - d * 20, s.y, s.x - d * 32, s.y - 6, s.x - d * 28, s.y, s.x - d * 32, s.y + 6]), _fill(const Color(0xff49e0c0)));
    } else if (s.type == 3) {
      _glow(c, Offset(s.x, s.y), 36, const Color(0xffa8e6ff), .9);
      c.drawCircle(Offset(s.x, s.y), 7 + sin(t * 30), _fill(Colors.white));
    } else if (s.type == 1) {
      final sc = s.color ?? const Color(0xffff6a1f);
      _glow(c, Offset(s.x, s.y), 46, sc, .85);
      c.drawCircle(Offset(s.x, s.y), 11 + sin(t * 30) * 2, _fill(Color.lerp(sc, Colors.white, .75)!));
    } else {
      _glow(c, Offset(s.x, ground), 55, const Color(0xffff5a2a), .6);
      _shape(c, _poly([s.x - 24, ground, s.x - 8, ground - 24, s.x, ground - 8, s.x + 10, ground - 32, s.x + 24, ground]), const Color(0xffffc070), const Color(0xff8a2a10));
    }
  }

  void _hero(Canvas c, Knight h) => drawHero(c, h, time: g.time, lost: g.lost, endT: g.endT);

  static final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.high
    ..isAntiAlias = true;

  void _foe(Canvas c, Foe f, double t) {
    final fade = f.dead ? (1 - (f.t - .7)).clamp(0.0, 1.0) : 1.0;
    if (fade <= 0) return;
    final m = mobOf(f.kind);
    final img = Mobs.of(f.boss ? 'boss_${f.kind.name}' : f.kind.name);
    _shadow(c, f.x, f.y, f.w * 1.5 * fade);
    c.save();
    c.translate(f.x, f.y);
    c.scale(f.dir.toDouble(), 1);
    if (fade < 1) c.saveLayer(Rect.fromLTRB(-420, -460, 420, 80), _fill(Color.fromRGBO(255, 255, 255, fade)));
    // حركة الجسم: تحضير الهجوم، الانقضاض، التأثر
    var lunge = 0.0, tilt = 0.0;
    if (f.st == St.windup) {
      lunge = -min(1.0, f.t * 4) * 12;
      tilt = -.12 * min(1.0, f.t * 4);
    } else if (f.st == St.attack) {
      lunge = sin(min(1.0, f.t / .4) * pi) * f.w * .25;
      tilt = .18 * sin(min(1.0, f.t / .4) * pi);
    } else if (f.st == St.hurt) {
      lunge = -8;
      tilt = -.16;
    }
    final death = f.dead ? Curves.easeIn.transform(min(1.0, f.t * 2)) : 0.0;
    final moving = f.st == St.walk && f.seen;
    final step = sin(f.anim * 10);
    final bob = moving ? -step.abs() * (f.kind == Kind.wolf ? 9 : 6) * (f.boss ? 1.6 : 1) : sin(t * 3 + f.x) * 1.5;
    final lift = f.st == St.attack && f.kind == Kind.wolf && !f.boss ? sin(min(1.0, f.t / .4) * pi) * 26 : 0.0;
    final sq = moving ? step * .025 : sin(t * 3 + f.x) * .012;
    if (f.boss) {
      _glow(c, Offset(0, -f.h * .5), f.h * .75, m.color, .2 + .06 * sin(t * 3));
    }
    c.rotate(death * -pi / 2.1);
    c.translate(lunge, bob - lift - death * 20);
    c.rotate(tilt + (moving ? step * .02 : 0));
    c.scale(1 - sq, 1 + sq);
    if (img != null) {
      final dh = f.h, dw = dh * img.width / img.height;
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      final dst = Rect.fromLTWH(-dw / 2, -dh, dw, dh);
      c.drawImageRect(img, src, dst, _spritePaint);
      if (f.flash > 0) {
        c.drawImageRect(
            img,
            src,
            dst,
            Paint()
              ..filterQuality = FilterQuality.high
              ..colorFilter = ColorFilter.mode(Colors.white.withValues(alpha: min(.85, f.flash * 6)), BlendMode.srcATop));
      }
    }
    if (fade < 1) c.restore();
    c.restore();
    if (!f.dead && f.stun > 0) {
      for (var i = 0; i < 3; i++) {
        _glow(c, Offset(f.x + cos(t * 7 + i * 2.1) * 22, f.y - f.h - 10 + sin(t * 7 + i * 2.1) * 5), 9, Colors.yellow, .9);
      }
    }
    if (!f.dead && f.st == St.windup) _glow(c, Offset(f.x, f.y - f.h - 16), 18, Colors.redAccent, .9);
    if (!f.dead && !f.boss && f.hp < f.maxHp) {
      final r = Rect.fromLTWH(f.x - 28, f.y - f.h - 14, 56, 6);
      c.drawRect(r.inflate(1.5), _fill(_ink));
      c.drawRect(Rect.fromLTWH(r.left, r.top, 56 * f.hp / f.maxHp, 6), _fill(const Color(0xffe23b3b)));
    }
  }
}
