import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'art.dart';
import 'audio.dart';
import 'game.dart';
import 'mobs.dart';

const teal = Color(0xff35f2c0);
const gold = Color(0xffffc83a);
const _navy = Color(0xcc0a1a22);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  try {
    await Save.load();
  } catch (_) {
    // إذا تعذّر تحميل الحفظ تبدأ اللعبة من جديد
  }
  await Mobs.load();
  runApp(const App());
  Sfx.init();
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AppLifecycleListener _life;
  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: Sfx.stopMusic, onShow: Sfx.startMusic);
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'زنزانة الظلام',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: teal, scaffoldBackgroundColor: const Color(0xff07141c)),
        builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Menu(),
      );
}

// ───────────────────────── عناصر واجهة مشتركة ─────────────────────────

BoxDecoration panel([Color border = teal]) => BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xee173540), Color(0xee07131a)]),
      border: Border.all(color: border.withValues(alpha: .7), width: 2),
      borderRadius: BorderRadius.circular(14),
      boxShadow: [BoxShadow(color: border.withValues(alpha: .25), blurRadius: 14)],
    );

/// زر على طراز الألعاب: الذهبي للإجراء الأساسي، والداكن للباقي
Widget btn(String text, VoidCallback? onTap, {double width = 220, bool primary = false, IconData? icon}) => Padding(
      padding: const EdgeInsets.all(5),
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: width,
            padding: EdgeInsets.symmetric(vertical: primary ? 13 : 10, horizontal: 8),
            decoration: primary
                ? BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xffffe27a), Color(0xffe8941a)]),
                    border: Border.all(color: const Color(0xff7a4a08), width: 2.5),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Color(0x66ffb52e), blurRadius: 16)],
                  )
                : panel(),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, size: primary ? 26 : 20, color: primary ? const Color(0xff2a1400) : Colors.white), const SizedBox(width: 6)],
              Flexible(
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: primary ? 22 : 16, fontWeight: FontWeight.w900, color: primary ? const Color(0xff2a1400) : Colors.white)),
              ),
            ]),
          ),
        ),
      ),
    );

Widget coinIcon([double s = 22]) => Icon(Icons.monetization_on, color: gold, size: s);
Widget gemIcon([double s = 22]) => Icon(Icons.diamond, color: const Color(0xffb36bff), size: s);

Widget pill(Widget icon, String text) => Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xff4b6470), width: 1.5)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        icon,
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      ]),
    );

Widget roundIcon(IconData icon, {double size = 44}) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xffcfd8dc), width: 2)),
      child: Icon(icon, size: size * .62),
    );

Widget topBar(BuildContext context, String title) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context), child: roundIcon(Icons.arrow_back)),
          const SizedBox(width: 12),
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const Spacer(),
          pill(coinIcon(), '${Save.coins}'),
          const SizedBox(width: 6),
          pill(gemIcon(), '${Save.gems}'),
        ]),
      ),
    );

IconData specialIcon(String id) => switch (id) {
      'archer' => Icons.keyboard_double_arrow_down,
      'mage' => Icons.bolt,
      'assassin' => Icons.dark_mode,
      'guardian' => Icons.security,
      _ => Icons.cyclone,
    };

// ───────────────────────── خلفية متحركة هادئة ─────────────────────────

class Backdrop extends StatefulWidget {
  const Backdrop({super.key});
  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> with SingleTickerProviderStateMixin {
  late final Ticker _t;
  double time = 0;
  @override
  void initState() {
    super.initState();
    _t = createTicker((e) => setState(() => time = e.inMicroseconds / 1e6))..start();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _BackPainter(time), size: Size.infinite);
}

class _BackPainter extends CustomPainter {
  final double t;
  _BackPainter(this.t);
  @override
  bool shouldRepaint(_BackPainter o) => o.t != t;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    c.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const [Color(0xff0f3d40), Color(0xff071a21), Color(0xff02080c)], const [0, .6, 1]));
    // أقواس حجرية كبيرة وقليلة
    for (var i = 0; i < 3; i++) {
      final x = w * (.04 + i * .34), aw = w * .26;
      final arch = Path()
        ..moveTo(x, h * .82)
        ..lineTo(x, h * .36)
        ..quadraticBezierTo(x + aw / 2, h * .02, x + aw, h * .36)
        ..lineTo(x + aw, h * .82)
        ..close();
      c.drawPath(arch, Paint()..shader = ui.Gradient.linear(Offset(x, h * .1), Offset(x, h * .82), const [Color(0xff020a0e), Color(0xff0b3a3a)]));
      c.drawPath(
          arch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..color = const Color(0xff1d4a50));
    }
    // أرضية
    c.drawRect(Rect.fromLTWH(0, h * .82, w, h * .18), Paint()..color = const Color(0xff0b2a30));
    final line = Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 3;
    c.drawLine(Offset(0, h * .82), Offset(w, h * .82), Paint()..color = const Color(0xff2f6a6a)..strokeWidth = 4);
    c.drawLine(Offset(0, h * .91), Offset(w, h * .91), line);
    for (var x = 0.0; x < w; x += 110) {
      c.drawLine(Offset(x, h * .82), Offset(x - 12, h * .91), line);
      c.drawLine(Offset(x + 55, h * .91), Offset(x + 43, h), line);
    }
    // وهج خلف الشخصية
    final o = Offset(w * .22, h * .6);
    c.drawCircle(o, h * .55, Paint()..shader = ui.Gradient.radial(o, h * .55, [teal.withValues(alpha: .22), teal.withValues(alpha: 0)]));
    // شرارات قليلة
    for (var i = 0; i < 18; i++) {
      final x = (i * 97.0 + sin(t * .6 + i) * 24) % w;
      final y = h * .85 - (i * 47.0 + t * (10 + i % 4 * 5)) % (h * .8);
      c.drawCircle(Offset(x, y), 1.5 + i % 3, Paint()..color = teal.withValues(alpha: .25 + .25 * sin(t * 2 + i).abs()));
    }
    final center = Offset(w / 2, h / 2);
    c.drawRect(Offset.zero & size,
        Paint()..shader = ui.Gradient.radial(center, w * .7, const [Color(0x00000000), Color(0xcc000000)], const [.55, 1]));
  }
}

// ───────────────────────── عرض الشخصية ─────────────────────────

class HeroView extends StatefulWidget {
  final CharDef def;
  final double scale;
  final bool locked, animate, bust;
  const HeroView(this.def, {super.key, this.scale = 2, this.locked = false, this.animate = true, this.bust = false});
  @override
  State<HeroView> createState() => _HeroViewState();
}

class _HeroViewState extends State<HeroView> with SingleTickerProviderStateMixin {
  Ticker? _t;
  double time = 0;
  late final Knight k = Knight(widget.def)
    ..x = 0
    ..y = 0;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _t = createTicker((e) => setState(() => time = e.inMicroseconds / 1e6))..start();
    }
  }

  @override
  void dispose() {
    _t?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _HeroPainter(k, time, widget.scale, widget.locked, widget.bust),
        size: Size.infinite,
      );
}

class _HeroPainter extends CustomPainter {
  final Knight k;
  final double time, scale;
  final bool locked, bust;
  _HeroPainter(this.k, this.time, this.scale, this.locked, this.bust);
  @override
  bool shouldRepaint(_HeroPainter o) => true;

  @override
  void paint(Canvas c, Size size) {
    k.anim = time * 2;
    c.save();
    c.clipRect(Offset.zero & size);
    if (locked) {
      c.saveLayer(Offset.zero & size, Paint()..colorFilter = const ColorFilter.mode(Color(0xff0a1218), BlendMode.srcATop));
    }
    if (bust) {
      c.translate(size.width / 2, size.height / 2 + 74 * scale);
    } else {
      c.translate(size.width / 2, size.height * .9);
    }
    c.scale(scale);
    drawHero(c, k, time: time);
    if (locked) c.restore();
    c.restore();
  }
}

// ───────────────────────── القائمة الرئيسية ─────────────────────────

class Menu extends StatefulWidget {
  const Menu({super.key});
  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  Widget _levelChip() {
    final lv = Save.level, a = (lv - 1) * (lv - 1) * 60, b = lv * lv * 60;
    final p = ((Save.xp - a) / (b - a)).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
      decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xff4b6470), width: 1.5)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 17, backgroundColor: const Color(0xff1d5a63), child: Text('$lv', style: const TextStyle(fontWeight: FontWeight.w900))),
        const SizedBox(width: 8),
        Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('المستوى $lv', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          SizedBox(
            width: 90,
            height: 6,
            child: ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: p, backgroundColor: const Color(0xff1b2a31), color: teal)),
          ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = charById(Save.selected);
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: Backdrop()),
        SafeArea(
          child: LayoutBuilder(builder: (_, box) {
            final h = box.maxHeight, w = box.maxWidth;
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(children: [
                Positioned(
                  left: 16,
                  top: 54,
                  bottom: 16,
                  width: w * .42,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: gold, width: 3),
                          boxShadow: [BoxShadow(color: teal.withValues(alpha: .4), blurRadius: 24)],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(23),
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: RadialGradient(center: Alignment(0, .1), radius: .9, colors: [Color(0xff1a5a5e), Color(0xff06151b)]),
                            ),
                            child: HeroView(d, key: ValueKey(d.id), scale: h * .0045),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(left: 12, top: 8, child: _levelChip()),
                Positioned(
                  right: 12,
                  top: 8,
                  child: Row(children: [
                    pill(coinIcon(), '${Save.coins}'),
                    const SizedBox(width: 6),
                    pill(gemIcon(), '${Save.gems}'),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        setState(() => Sfx.enabled = !Sfx.enabled);
                        Sfx.enabled ? Sfx.startMusic() : Sfx.stopMusic();
                        Save.store();
                      },
                      child: roundIcon(Sfx.enabled ? Icons.volume_up : Icons.volume_off, size: 38),
                    ),
                  ]),
                ),
                Positioned(
                  right: 0,
                  top: 50,
                  bottom: 0,
                  width: w * .52,
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('DARK DUNGEON',
                              style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 5, color: teal, shadows: [Shadow(color: teal, blurRadius: 22)])),
                        ),
                        const Text('زنزانة الظلام', style: TextStyle(fontSize: 20, color: Colors.white70)),
                        const SizedBox(height: 14),
                        btn('العب', () => _open(const StageMap()), width: 250, primary: true, icon: Icons.play_arrow),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          btn('الشخصيات', () => _open(const Heroes()), width: 123, icon: Icons.groups),
                          btn('التطوير', () => _open(const Shop()), width: 123, icon: Icons.construction),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ]),
            );
          }),
        ),
      ]),
    );
  }
}

// ───────────────────────── الأجزاء والحلقات ─────────────────────────

class StageMap extends StatefulWidget {
  const StageMap({super.key});
  @override
  State<StageMap> createState() => _StageMapState();
}

class _StageMapState extends State<StageMap> {
  int part = min(9, Save.unlocked ~/ 100);

  Future<void> _play(int i) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Play(i)));
    if (mounted) setState(() {});
  }

  int _done(int p) {
    var n = 0;
    for (var l = 0; l < 100; l++) {
      if (Save.stars[p * 100 + l] > 0) n++;
    }
    return n;
  }

  Widget _partTile(int p) {
    final open = p * 100 <= Save.unlocked, sel = p == part;
    return GestureDetector(
      onTap: () => setState(() => part = p),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        padding: const EdgeInsets.all(10),
        decoration: panel(sel ? gold : (open ? teal : const Color(0xff4a555b))),
        child: Row(children: [
          Icon(open ? Icons.flag : Icons.lock, color: open ? gold : Colors.white38),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الجزء ${p + 1}', style: TextStyle(fontWeight: FontWeight.w900, color: open ? Colors.white : Colors.white38)),
              Text(partNames[p], style: const TextStyle(fontSize: 12, color: Colors.white60)),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: _done(p) / 100, minHeight: 5, backgroundColor: const Color(0xff1b2a31), color: gold),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _cell(int l) {
    final i = part * 100 + l;
    final open = i <= Save.unlocked, boss = l % 10 == 9, cur = i == Save.unlocked, stars = Save.stars[i];
    final color = boss ? const Color(0xffff7a3a) : gold;
    return GestureDetector(
      onTap: open ? () => _play(i) : null,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: open
              ? const RadialGradient(colors: [Color(0xff2a8a86), Color(0xff0b2f36)])
              : const RadialGradient(colors: [Color(0xff2b3338), Color(0xff0f1519)]),
          border: Border.all(color: open ? (cur ? Colors.white : color) : const Color(0xff4a555b), width: cur ? 4 : 3),
          boxShadow: cur ? [BoxShadow(color: color.withValues(alpha: .7), blurRadius: 14)] : null,
        ),
        alignment: Alignment.center,
        child: open
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                boss ? const Icon(Icons.dangerous, size: 20, color: Color(0xffffd2b0)) : Text('${l + 1}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                if (stars > 0)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var s = 0; s < 3; s++) Icon(Icons.star, size: 9, color: s < stars ? gold : Colors.white24),
                  ]),
              ])
            : const Icon(Icons.lock, size: 18, color: Colors.white38),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final open = part * 100 <= Save.unlocked;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: Backdrop()),
        SafeArea(
          child: Column(children: [
            topBar(context, 'اختر الجزء والحلقة'),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(children: [
                  SizedBox(width: 220, child: ListView(padding: const EdgeInsets.symmetric(vertical: 6), children: [for (var p = 0; p < 10; p++) _partTile(p)])),
                  Expanded(
                    child: Column(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
                        child: Row(children: [
                          Expanded(
                            child: Text(open ? 'الجزء ${part + 1} • ${partNames[part]}' : '🔒 الجزء ${part + 1}: أكمل الـ100 حلقة من الجزء السابق',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                          ),
                          btn('متابعة', () => _play(Save.unlocked), width: 120, primary: true, icon: Icons.play_arrow),
                        ]),
                      ),
                      Expanded(
                        child: GridView.builder(
                          key: ValueKey(part),
                          padding: const EdgeInsets.fromLTRB(8, 4, 12, 12),
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 62, mainAxisSpacing: 8, crossAxisSpacing: 8),
                          itemCount: 100,
                          itemBuilder: (_, l) => _cell(l),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ───────────────────────── الشخصيات ─────────────────────────

class Heroes extends StatefulWidget {
  const Heroes({super.key});
  @override
  State<Heroes> createState() => _HeroesState();
}

class _HeroesState extends State<Heroes> {
  void _buy(CharDef d) {
    setState(() {
      Save.coins -= d.cost;
      Save.owned.add(d.id);
      Save.selected = d.id;
    });
    Save.store();
    Sfx.play('coin');
  }

  void _pick(CharDef d) {
    setState(() => Save.selected = d.id);
    Save.store();
  }

  Widget _bar(String label, double v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: Row(children: [
          SizedBox(width: 38, child: Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(value: (v / 2).clamp(0.0, 1.0), minHeight: 6, backgroundColor: const Color(0xff1b2a31), color: gold),
            ),
          ),
        ]),
      );

  Widget _card(CharDef d) {
    final owned = Save.owned.contains(d.id), picked = Save.selected == d.id;
    final afford = Save.coins >= d.cost;
    return Container(
      width: 224,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      padding: const EdgeInsets.all(10),
      decoration: panel(picked ? gold : d.accent),
      child: Column(children: [
        Expanded(child: HeroView(d, key: ValueKey(d.id), scale: 1.55, locked: !owned)),
        Text(d.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Text(d.title, style: TextStyle(fontSize: 12, color: d.accent)),
        const SizedBox(height: 4),
        _bar('السرعة', d.speed),
        _bar('الصحة', d.hp),
        _bar('الضرر', d.dmg),
        const SizedBox(height: 4),
        Row(children: [
          Icon(specialIcon(d.id), size: 18, color: d.accent),
          const SizedBox(width: 4),
          Expanded(child: Text(d.special, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900))),
        ]),
        Text(d.specialInfo, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white60)),
        const SizedBox(height: 2),
        if (owned)
          btn(picked ? 'مُختار' : 'اختيار', picked ? null : () => _pick(d), width: 170, primary: picked ? false : true, icon: picked ? Icons.check : null)
        else
          btn('${d.cost}', afford ? () => _buy(d) : null, width: 170, primary: afford, icon: Icons.monetization_on),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          const Positioned.fill(child: Backdrop()),
          SafeArea(
            child: Column(children: [
              topBar(context, 'الشخصيات'),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [for (final d in chars) _card(d)],
                  ),
                ),
              ),
            ]),
          ),
        ]),
      );
}

// ───────────────────────── التطوير ─────────────────────────

class Shop extends StatefulWidget {
  const Shop({super.key});
  @override
  State<Shop> createState() => _ShopState();
}

class _ShopState extends State<Shop> {
  void _buy(int cost, VoidCallback apply) {
    setState(() {
      Save.coins -= cost;
      apply();
    });
    Save.store();
    Sfx.play('coin');
  }

  Widget _row(String title, String info, String action, VoidCallback? onTap) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: panel(),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(info, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ),
          btn(action, onTap, width: 140, primary: onTap != null),
        ]),
      );

  Widget _upgrade(String name, String info, int lvl, VoidCallback apply) {
    final cost = 60 + lvl * 70, max = lvl >= 8;
    return _row('$name  ($lvl/8)', info, max ? 'الحد الأقصى' : '🪙 $cost', !max && Save.coins >= cost ? () => _buy(cost, apply) : null);
  }

  Widget _ability(String id, String name, String info, int cost, int level) {
    final owned = Save.abilities.contains(id);
    final locked = Save.level < level;
    return _row(name, info, owned ? '✅ مفتوحة' : (locked ? '🔒 مستوى $level' : '🪙 $cost'),
        !owned && !locked && Save.coins >= cost ? () => _buy(cost, () => Save.abilities.add(id)) : null);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          const Positioned.fill(child: Backdrop()),
          SafeArea(
            child: Column(children: [
              topBar(context, 'التطوير'),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: ListView(padding: const EdgeInsets.all(12), children: [
                      _upgrade('⚔ السيف', 'ضرر أعلى بالسيف', Save.sword, () => Save.sword++),
                      _upgrade('🛡 الدرع', 'صحة أكبر وضرر مستلم أقل', Save.armor, () => Save.armor++),
                      _upgrade('🏹 القوس', 'سهام وكرات سحرية أقوى', Save.bow, () => Save.bow++),
                      _ability('jump', 'القفزة المزدوجة', 'اقفز مرة ثانية في الهواء', 120, 2),
                      _ability('arrows', 'الرمية الثلاثية', 'ثلاثة سهام دفعة واحدة', 400, 4),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      );
}

// ───────────────────────── رسومات أزرار اللعب ─────────────────────────

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _RingPainter(this.progress, this.color);
  @override
  bool shouldRepaint(_RingPainter o) => o.progress != progress || o.color != color;

  @override
  void paint(Canvas c, Size size) {
    final o = size.center(Offset.zero), r = size.width / 2 - 3;
    final rect = Rect.fromCircle(center: o, radius: r);
    final ready = progress >= 1;
    if (ready) {
      c.drawCircle(
          o,
          r + 1,
          Paint()
            ..color = color.withValues(alpha: .55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 7));
    }
    c.drawCircle(o, r, Paint()..shader = const RadialGradient(colors: [Color(0xee1d4a60), Color(0xf006141d)]).createShader(rect));
    c.drawCircle(
        o,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: .28));
    c.drawArc(
        rect,
        -pi / 2,
        2 * pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = color);
  }
}

class _SwordPainter extends CustomPainter {
  final Color color;
  _SwordPainter(this.color);
  @override
  bool shouldRepaint(_SwordPainter o) => o.color != color;

  @override
  void paint(Canvas c, Size size) {
    final s = size.width, cx = s / 2;
    c.save();
    c.translate(cx, s / 2);
    c.rotate(pi / 4);
    c.translate(-cx, -s / 2);
    final fill = Paint()..color = color;
    final blade = Path()
      ..moveTo(cx, s * .04)
      ..lineTo(cx + s * .07, s * .16)
      ..lineTo(cx + s * .07, s * .62)
      ..lineTo(cx - s * .07, s * .62)
      ..lineTo(cx - s * .07, s * .16)
      ..close();
    c.drawPath(blade, fill);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - s * .2, s * .62, s * .4, s * .07), const Radius.circular(3)), fill);
    c.drawRect(Rect.fromLTWH(cx - s * .035, s * .69, s * .07, s * .17), fill);
    c.drawCircle(Offset(cx, s * .9), s * .055, fill);
    c.restore();
  }
}

class _BowPainter extends CustomPainter {
  final Color color;
  _BowPainter(this.color);
  @override
  bool shouldRepaint(_BowPainter o) => o.color != color;

  @override
  void paint(Canvas c, Size size) {
    final s = size.width;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .07
      ..strokeCap = StrokeCap.round
      ..color = color;
    c.drawArc(Rect.fromLTWH(s * .22, s * .1, s * .5, s * .8), -pi / 2, pi, false, p);
    c.drawLine(Offset(s * .47, s * .1), Offset(s * .47, s * .9), p..strokeWidth = s * .03);
    c.drawLine(Offset(s * .2, s * .5), Offset(s * .88, s * .5), p..strokeWidth = s * .05);
    c.drawPath(
        Path()
          ..moveTo(s * .92, s * .5)
          ..lineTo(s * .8, s * .42)
          ..lineTo(s * .8, s * .58)
          ..close(),
        Paint()..color = color);
  }
}

class _StickPainter extends CustomPainter {
  final Offset stick;
  _StickPainter(this.stick);
  @override
  bool shouldRepaint(_StickPainter o) => o.stick != stick;

  @override
  void paint(Canvas c, Size size) {
    final o = size.center(Offset.zero), r = size.width / 2 - 3;
    c.drawCircle(o, r, Paint()..color = const Color(0x6612242c));
    c.drawCircle(
        o,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xffa9b6bd));
    final tri = Paint()..color = const Color(0xccdfe8ec);
    for (var i = 0; i < 4; i++) {
      final a = i * pi / 2;
      final d = Offset(cos(a), sin(a)), n = Offset(-d.dy, d.dx), base = o + d * (r - 16);
      c.drawPath(
          Path()
            ..moveTo(base.dx + d.dx * 8, base.dy + d.dy * 8)
            ..lineTo(base.dx + n.dx * 8, base.dy + n.dy * 8)
            ..lineTo(base.dx - n.dx * 8, base.dy - n.dy * 8)
            ..close(),
          tri);
    }
    final k = o + stick;
    c.drawCircle(k, 31, Paint()..shader = ui.Gradient.radial(k, 31, const [Color(0xffc3ccd1), Color(0xff58666e)]));
    c.drawCircle(
        k,
        31,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xff0c1a20));
  }
}

// ───────────────────────── اللعب ─────────────────────────

class Play extends StatefulWidget {
  final int index;
  const Play(this.index, {super.key});
  @override
  State<Play> createState() => _PlayState();
}

class _PlayState extends State<Play> with SingleTickerProviderStateMixin {
  late final Game g = Game(widget.index);
  late final Scenery scene = Scenery(widget.index, g.ledges);
  late final Ticker ticker;
  late final AppLifecycleListener life;
  Duration last = Duration.zero;
  int? movePointer;
  Offset stick = Offset.zero;
  bool jumpLatched = false;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((now) {
      final dt = min((now - last).inMicroseconds / 1e6, 1 / 30);
      last = now;
      g.update(dt);
    })..start();
    life = AppLifecycleListener(onInactive: () => _pause(true));
  }

  @override
  void dispose() {
    ticker.dispose();
    life.dispose();
    scene.dispose();
    g.dispose();
    Save.store();
    super.dispose();
  }

  void _pause(bool v) {
    if (g.over) return;
    g.paused = v;
    g.move = 0;
    g.setBlock(false);
    movePointer = null;
    stick = Offset.zero;
    jumpLatched = false;
    setState(() {});
  }

  void _goto(int i) => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Play(i)));

  Widget _btn(double size, Widget icon, VoidCallback down, {VoidCallback? up, double progress = 1, Color color = const Color(0xff39b8ff)}) => Listener(
        onPointerDown: (_) => down(),
        onPointerUp: (_) => up?.call(),
        onPointerCancel: (_) => up?.call(),
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(progress, color),
            child: Center(child: Opacity(opacity: progress >= 1 ? 1 : .5, child: icon)),
          ),
        ),
      );

  Widget _stickPad() {
    const r = 78.0;
    void aim(PointerEvent e) {
      final o = e.localPosition - const Offset(r, r);
      final len = o.distance;
      final v = len > 46 ? o / len * 46 : o;
      stick = v;
      g.move = v.dx < -14 ? -1 : (v.dx > 14 ? 1 : 0);
      if (v.dy < -30) {
        if (!jumpLatched) {
          jumpLatched = true;
          g.jump();
        }
      } else if (v.dy > -18) {
        jumpLatched = false;
      }
    }

    void end(PointerEvent e) {
      if (e.pointer != movePointer) return;
      movePointer = null;
      stick = Offset.zero;
      jumpLatched = false;
      g.move = 0;
    }

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        movePointer = e.pointer;
        aim(e);
      },
      onPointerMove: (e) {
        if (e.pointer == movePointer) aim(e);
      },
      onPointerUp: end,
      onPointerCancel: end,
      child: SizedBox(width: r * 2, height: r * 2, child: CustomPaint(painter: _StickPainter(stick))),
    );
  }

  Widget _stat(IconData icon, double v, List<Color> grad, String text, double w) => SizedBox(
        width: w,
        height: 24,
        child: Stack(children: [
          Positioned(
            left: 12,
            right: 0,
            top: 3,
            bottom: 3,
            child: Container(
              decoration: BoxDecoration(color: const Color(0xff0a0f14), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xff4b5660), width: 1.5)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: v.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: grad))),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            left: 12,
            child: Center(child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 3)]))),
          ),
          Positioned(left: 0, top: 0, bottom: 0, child: Icon(icon, size: 24, color: grad.first)),
        ]),
      );

  Widget _status(Knight h, CharDef d) => Directionality(
        textDirection: TextDirection.ltr,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xff0b1a22), border: Border.all(color: const Color(0xffb0b8c0), width: 3)),
              child: ClipOval(child: HeroView(d, key: ValueKey(d.id), scale: 1.25, animate: false, bust: true)),
            ),
            Transform.translate(
              offset: const Offset(0, -8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xee0a1a22), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xff9aa6ad), width: 1.5)),
                child: Text('Lv.${Save.level}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
          const SizedBox(width: 6),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _stat(Icons.favorite, h.hp / h.maxHp, const [Color(0xffff5a4a), Color(0xffa5141a)], '${h.hp.ceil()} / ${h.maxHp.round()}', 190),
            const SizedBox(height: 3),
            _stat(Icons.bolt, h.energy / h.maxEnergy, const [Color(0xff4fc3ff), Color(0xff1060b8)], '${h.energy.floor()} / ${h.maxEnergy.round()}', 190),
            Padding(
              padding: const EdgeInsets.only(left: 14, top: 2),
              child: Text('👹 ${g.remaining}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 4)])),
            ),
          ]),
        ]),
      );

  Widget _bossBar(double v, double w) => Container(
        width: w,
        height: 14,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xff8a7644))),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: v.clamp(0.0, 1.0),
          child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xffff7a1f), borderRadius: BorderRadius.circular(6))),
        ),
      );

  Widget _controls(Knight h, CharDef d) {
    final spec = (h.energy / d.specialCost).clamp(0.0, 1.0);
    const white = Colors.white;
    return SizedBox(
      width: 330,
      height: 200,
      child: Stack(children: [
        Positioned(
          right: 6,
          bottom: 6,
          child: _btn(92, CustomPaint(size: const Size(46, 46), painter: _SwordPainter(white)), g.attack, color: const Color(0xff5ad0ff)),
        ),
        Positioned(
          right: 20,
          bottom: 112,
          child: _btn(54, const Icon(Icons.directions_run, color: white, size: 28), g.dodge, progress: 1 - h.rollCool / .7),
        ),
        Positioned(right: 92, bottom: 98, child: _btn(54, const Icon(Icons.keyboard_double_arrow_up, color: white, size: 30), g.jump)),
        Positioned(
          right: 116,
          bottom: 26,
          child: _btn(54, CustomPaint(size: const Size(28, 28), painter: _BowPainter(white)), g.fire, progress: 1 - h.bowCool / (.75 / max(1.0, d.bow))),
        ),
        Positioned(
          right: 182,
          bottom: 8,
          child: _btn(66, Icon(specialIcon(d.id), color: white, size: 34), g.special, progress: spec, color: d.accent),
        ),
        Positioned(
          right: 258,
          bottom: 12,
          child: _btn(56, const Icon(Icons.shield, color: white, size: 30), () => g.setBlock(true), up: () => g.setBlock(false)),
        ),
      ]),
    );
  }

  Widget _hud() {
    final h = g.hero, d = h.def;
    final boss = g.bossFoe;
    return Stack(children: [
      Positioned(top: 6, left: 10, child: _status(h, d)),
      Positioned(
        top: 8,
        right: 10,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            pill(coinIcon(), '${Save.coins}'),
            const SizedBox(width: 6),
            pill(gemIcon(), '${Save.gems}'),
            const SizedBox(width: 8),
            GestureDetector(onTap: () => _pause(true), child: roundIcon(Icons.pause, size: 44)),
          ]),
        ),
      ),
      Positioned(
        top: 54,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: Column(children: [
            Text(g.stage.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white70, shadows: [Shadow(blurRadius: 5)])),
            if (boss != null) ...[
              Text(mobOf(boss.kind).bossName, style: TextStyle(fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 6)])),
              _bossBar(boss.hp / boss.maxHp, 260),
            ],
            if (g.remaining == 0 && !g.over) const Text('البوابة مفتوحة! توجّه يميناً ▶', style: TextStyle(color: teal, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 6)])),
          ]),
        ),
      ),
      Positioned(
        bottom: 8,
        left: 12,
        right: 12,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _stickPad(),
            _controls(h, d),
          ]),
        ),
      ),
      if (g.paused || (g.over && g.endT > 1))
        Positioned.fill(
          child: Container(
            color: Colors.black.withValues(alpha: .65),
            alignment: Alignment.center,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(g.paused ? 'إيقاف مؤقت' : (g.won ? (g.index == totalStages - 1 ? '🏆 أنهيت الأجزاء العشرة!' : (g.index % 100 == 99 ? '🎉 اكتمل الجزء ${g.index ~/ 100 + 1}!' : '✨ اكتملت الحلقة')) : '💀 سقط المحارب'),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: teal)),
                if (g.won)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < 3; i++) Icon(i < g.starsEarned ? Icons.star : Icons.star_border, color: i < g.starsEarned ? gold : Colors.white38, size: 44),
                  ]),
                if (g.over)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      coinIcon(),
                      Text(' ${g.earnedCoins}    ', style: const TextStyle(fontWeight: FontWeight.bold)),
                      gemIcon(),
                      Text(' ${g.earnedGems}    ', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('XP ${g.earnedXp}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ]),
                  ),
                const SizedBox(height: 6),
                if (g.paused) btn('متابعة', () => _pause(false), primary: true),
                if (g.canRevive) btn('إحياء  5 💎', g.revive, primary: true),
                if (g.won && g.index < totalStages - 1) btn('المرحلة التالية', () => _goto(g.index + 1), primary: true),
                btn('إعادة المرحلة', () => _goto(g.index)),
                btn('القائمة الرئيسية', () => Navigator.popUntil(context, (r) => r.isFirst)),
              ]),
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: g.paused || g.over,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _pause(true);
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: GamePainter(g, scene)))),
            Positioned.fill(child: SafeArea(child: ListenableBuilder(listenable: g, builder: (_, __) => _hud()))),
          ]),
        ),
      );
}
