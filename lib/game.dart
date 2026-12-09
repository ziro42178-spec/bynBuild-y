import 'dart:math';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio.dart';

const ground = 440.0;
const viewH = 540.0;

class Save {
  static late SharedPreferences _p;
  static int coins = 0, xp = 0, sword = 0, armor = 0, bow = 0, unlocked = 0, gems = 3;
  static final abilities = <String>{};
  static final owned = <String>{'knight'};
  static String selected = 'knight';
  static final stars = List<int>.filled(totalStages, 0);
  static int get level => 1 + sqrt(xp / 60).floor();

  static Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    coins = _p.getInt('coins') ?? 0;
    xp = _p.getInt('xp') ?? 0;
    sword = _p.getInt('sword') ?? 0;
    armor = _p.getInt('armor') ?? 0;
    bow = _p.getInt('bow') ?? 0;
    unlocked = _p.getInt('unlocked') ?? 0;
    gems = _p.getInt('gems') ?? 3;
    abilities.addAll(_p.getStringList('abilities') ?? []);
    owned.addAll(_p.getStringList('owned') ?? []);
    owned.add('knight');
    selected = _p.getString('selected') ?? 'knight';
    if (!owned.contains(selected)) selected = 'knight';
    final st = _p.getString('stars2') ?? '';
    for (var i = 0; i < st.length && i < stars.length; i++) {
      stars[i] = int.tryParse(st[i]) ?? 0;
    }
    unlocked = unlocked.clamp(0, totalStages - 1);
    Sfx.enabled = _p.getBool('sound') ?? true;
  }

  static Future<void> store() async {
    await _p.setInt('coins', coins);
    await _p.setInt('xp', xp);
    await _p.setInt('sword', sword);
    await _p.setInt('armor', armor);
    await _p.setInt('bow', bow);
    await _p.setInt('unlocked', unlocked);
    await _p.setInt('gems', gems);
    await _p.setStringList('abilities', abilities.toList());
    await _p.setStringList('owned', owned.toList());
    await _p.setString('selected', selected);
    await _p.setString('stars2', stars.join());
    await _p.setBool('sound', Sfx.enabled);
  }
}

/// شخصية قابلة للّعب: تُشترى بالعملات ولكل واحدة قدرة خاصة تستهلك الطاقة
class CharDef {
  final String id, name, title, special, specialInfo, passive;
  final int cost, specialCost;
  final double speed, hp, dmg, bow;
  final Color cloak, cloakDark, accent;
  final int head; // 0 خوذة، 1 قلنسوة، 2 قبعة ساحر، 3 قناع، 4 خوذة ثقيلة
  final int weapon; // 0 سيف، 1 عصا، 2 مطرقة، 3 خنجر
  const CharDef(this.id, this.name, this.title, this.cost, this.special, this.specialInfo, this.specialCost, this.passive,
      {required this.speed,
      required this.hp,
      required this.dmg,
      required this.bow,
      required this.cloak,
      required this.cloakDark,
      required this.accent,
      required this.head,
      required this.weapon});
}

const chars = [
  CharDef('knight', 'فارس الظلام', 'المحارب المتوازن', 0, 'إعصار الفولاذ', 'ضربة دائرية قوية تصيب كل من حولك', 50, 'قوة وسرعة متوازنتان',
      speed: 1.0, hp: 1.0, dmg: 1.0, bow: 1.0, cloak: Color(0xff1c8c80), cloakDark: Color(0xff082a33), accent: Color(0xff35f2c0), head: 0, weapon: 0),
  CharDef('archer', 'ليلى الصيّادة', 'سيدة القوس', 900, 'مطر السهام', 'وابل من السهام يسقط على الأعداء أمامك', 55, 'سهام أسرع وأقوى وحركة خفيفة',
      speed: 1.1, hp: .85, dmg: .9, bow: 1.5, cloak: Color(0xff3f9a4a), cloakDark: Color(0xff12361a), accent: Color(0xffa6ff6a), head: 1, weapon: 3),
  CharDef('mage', 'ميرو الساحر', 'سيد العناصر', 1800, 'عاصفة البرق', 'صواعق تضرب كل الأعداء في الشاشة', 60, 'كرات سحرية سريعة الإطلاق',
      speed: .95, hp: .8, dmg: 1.0, bow: 1.4, cloak: Color(0xff6a3fc0), cloakDark: Color(0xff1d0f45), accent: Color(0xffa8e6ff), head: 2, weapon: 1),
  CharDef('assassin', 'ظلّ الليل', 'القاتل الصامت', 3200, 'خطوة الظل', 'ينتقل خلف أقرب عدو بضربة قاتلة', 45, 'الأسرع حركة وضرر عالٍ بصحة أقل',
      speed: 1.28, hp: .75, dmg: 1.15, bow: 1.0, cloak: Color(0xff3a3550), cloakDark: Color(0xff0d0c18), accent: Color(0xffff4a6a), head: 3, weapon: 3),
  CharDef('guardian', 'الحارس العملاق', 'جدار لا يُكسر', 5000, 'الدرع المقدّس', 'حماية كاملة ٥ ثوانٍ مع شفاء وموجة صدمة', 70, 'صحة هائلة وضرر مرتفع لكن أبطأ',
      speed: .88, hp: 1.7, dmg: 1.2, bow: .8, cloak: Color(0xffc8962e), cloakDark: Color(0xff4a3008), accent: Color(0xffffd76a), head: 4, weapon: 2),
];

CharDef charById(String id) => chars.firstWhere((c) => c.id == id, orElse: () => chars.first);

/// الوحوش الخمسة: هيكل عظمي، ذئب الظلام، غول، وحش الكريستال، وحش الحمم
enum Kind { bone, wolf, orc, crystal, lava }

/// مواصفات الوحش الصغير ونسخة الزعيم منه (الصور في assets/mobs)
class Mob {
  final String name, bossName;
  final double hp, dmg, speed, reach, w, h;
  final double bossHp, bossDmg, bossSpeed, bossH;
  final int coins, xp;
  final bool ranged;
  final Color color;
  const Mob(this.name, this.bossName, this.color,
      {required this.hp,
      required this.dmg,
      required this.speed,
      required this.reach,
      required this.w,
      required this.h,
      required this.bossHp,
      required this.bossDmg,
      required this.bossSpeed,
      required this.bossH,
      required this.coins,
      required this.xp,
      this.ranged = false});
}

const mobList = [
  Mob('هيكل عظمي', 'زعيم العظام', Color(0xffff4a3d),
      hp: 70, dmg: 11, speed: 115, reach: 72, w: 70, h: 116, bossHp: 850, bossDmg: 30, bossSpeed: 80, bossH: 250, coins: 9, xp: 12),
  Mob('ذئب الظلام', 'زعيم الذئاب', Color(0xffb36bff),
      hp: 55, dmg: 10, speed: 200, reach: 66, w: 92, h: 92, bossHp: 760, bossDmg: 28, bossSpeed: 120, bossH: 255, coins: 8, xp: 11),
  Mob('غول الغابة', 'زعيم الغيلان', Color(0xff9aff4f),
      hp: 150, dmg: 20, speed: 85, reach: 96, w: 104, h: 124, bossHp: 1050, bossDmg: 34, bossSpeed: 70, bossH: 255, coins: 24, xp: 32),
  Mob('وحش الكريستال', 'زعيم الكريستالات', Color(0xff4fd8ff),
      hp: 110, dmg: 15, speed: 75, reach: 330, w: 84, h: 126, bossHp: 920, bossDmg: 30, bossSpeed: 72, bossH: 255, coins: 20, xp: 28, ranged: true),
  Mob('وحش الحمم', 'زعيم الحمم البركانية', Color(0xffff8a3d),
      hp: 170, dmg: 22, speed: 80, reach: 92, w: 104, h: 134, bossHp: 1250, bossDmg: 36, bossSpeed: 68, bossH: 285, coins: 28, xp: 36),
];

Mob mobOf(Kind k) => mobList[k.index];

/// سرعة اللعب العامة (تسريع كل شيء)
const gameSpeed = 1.22;

/// قوة الوحوش تزداد مع كل حلقة
double powerOf(int stage) => 1 + stage * .014;


enum St { walk, windup, attack, hurt, dead }

class Stage {
  final String name;
  final double length;
  final Color wall, deep, glow;
  final List<(Kind, double)> foes;
  final Kind kind; // نوع الوحوش في هذه الحلقة
  final bool boss; // الحلقة العاشرة من كل عشر حلقات فيها زعيم
  const Stage(this.name, this.length, this.wall, this.deep, this.glow, this.foes, this.kind, this.boss);
}

const totalStages = 1000; // 10 أجزاء × 100 حلقة
const partNames = [
  'زنزانة الحجارة',
  'كهف الوحوش',
  'قلعة الظلام',
  'عرين العمالقة',
  'مقبرة الأرواح',
  'غابة الظلال',
  'مناجم النار',
  'معبد الجليد',
  'هاوية الدم',
  'عرش الظلام',
];
const _themes = [
  (Color(0xff294a55), Color(0xff07141c), Color(0xff35f2c0)),
  (Color(0xff1f4a45), Color(0xff04130f), Color(0xff55ffa0)),
  (Color(0xff2b3558), Color(0xff080a1a), Color(0xff4fb8ff)),
  (Color(0xff3a3140), Color(0xff12060c), Color(0xff3dffd0)),
  (Color(0xff39404a), Color(0xff0a0d12), Color(0xffb6ffd8)),
  (Color(0xff1f3d2c), Color(0xff050f09), Color(0xff9aff4f)),
  (Color(0xff523428), Color(0xff180906), Color(0xffff8a3d)),
  (Color(0xff2f5a6e), Color(0xff06141c), Color(0xff9fe8ff)),
  (Color(0xff4a2430), Color(0xff14050a), Color(0xffff4a6a)),
  (Color(0xff33284f), Color(0xff0a0614), Color(0xffc08aff)),
];

/// يولّد الحلقة رقم i (0..999) برمجياً: الجزء = i÷100 والحلقة = i%100
/// كل حلقة عادية فيها نوع واحد من الوحوش الخمسة (يتغير مع كل حلقة)،
/// والحلقة العاشرة من كل عشر حلقات فيها زعيم.
Stage stageAt(int i) {
  final p = i ~/ 100, l = i % 100;
  final rnd = Random(i * 7919 + 13);
  final boss = l % 10 == 9;
  final kind = boss ? Kind.values[(i ~/ 10) % 5] : Kind.values[(i + p) % 5];
  final len = boss ? 3600.0 + p * 100 : 4300.0 + (l % 10) * 130 + p * 160;
  final t = i / 1000.0;
  final foes = <(Kind, double)>[];
  final end = boss ? len - 1700 : len - 700;
  var x = 650.0;
  while (x < end) {
    foes.add((kind, x));
    if (rnd.nextDouble() < .2 + t * .3 && x + 100 < end) foes.add((kind, x + 100));
    x += max(260.0, 420 + rnd.nextDouble() * 180 - i * .12);
  }
  final th = _themes[p];
  final (wall, deep, glow) = th;
  final m = mobOf(kind);
  final label = boss ? m.bossName : m.name;
  return Stage('الجزء ${p + 1} • ${partNames[p]} • الحلقة ${l + 1} • $label • قوة ×${powerOf(i).toStringAsFixed(1)}', len, wall, deep, glow, foes, kind, boss);
}

class Foe {
  final Kind kind;
  final bool boss;
  double x, y = ground;
  late double hp, maxHp, w, h, speed, dmg, reach;
  late int coins, xp;
  St st = St.walk;
  double t = 0, anim = 0, cool = 1, flash = 0, stun = 0;
  int dir = -1, move = 0;
  bool struck = false, seen = false;

  Foe(this.kind, this.x, int stage, {this.boss = false}) {
    final m = mobOf(kind);
    final pw = powerOf(stage);
    maxHp = hp = (boss ? m.bossHp : m.hp) * pw;
    w = boss ? 170 : m.w;
    h = boss ? m.bossH : m.h;
    speed = (boss ? m.bossSpeed : m.speed) * 1.7 * (1 + min(stage, 999) * .0006);
    dmg = (boss ? m.bossDmg : m.dmg) * (1 + stage * .0045);
    reach = boss ? 140 : m.reach;
    coins = ((boss ? 300 : m.coins) * (1 + stage * .01)).round();
    xp = ((boss ? 300 : m.xp) * (1 + stage * .01)).round();
  }
  bool get dead => st == St.dead;
  void go(St s) {
    st = s;
    t = 0;
    struck = false;
  }
}

class Spark {
  double x, y, vx, vy, life, size;
  final double max;
  final Color color;
  final double gravity;
  Spark(this.x, this.y, this.vx, this.vy, this.life, this.size, this.color, [this.gravity = 600]) : max = life;
}

class Shot {
  double x, y, vx, life = 2.5;
  final int type; // 0 سهم، 1 نار، 2 موجة أرضية
  final bool mine;
  final double dmg;
  Color? color;
  Shot(this.x, this.y, this.vx, this.type, this.mine, this.dmg);
}

/// ضربة مؤجلة: سهم يسقط من الأعلى أو صاعقة
class Strike {
  double x, delay, t = 0;
  final double total, dmg;
  final int type; // 0 سهم، 1 صاعقة
  bool hit = false;
  Strike(this.x, this.delay, this.type, this.dmg) : total = delay;
}

class Pop {
  double x, y, life = .8;
  final String text;
  final Color color;
  Pop(this.x, this.y, this.text, this.color);
}

class Item {
  double x, y;
  final bool chest;
  bool taken = false;
  Item(this.x, this.y, this.chest);
}

class Knight {
  final CharDef def;
  Knight(this.def);
  double energy = 60, maxEnergy = 100, specCool = 0, specFlash = 0, ward = 0;
  double x = 120, y = ground, vx = 0, vy = 0;
  int dir = 1, combo = 0, jumps = 0;
  double hp = 100, maxHp = 100;
  double atk = 0, atkLen = .3, roll = 0, rollCool = 0, shoot = 0, bowCool = 0;
  double spin = 0, spinCool = 0, inv = 0, blockT = 0, anim = 0, step = 0, comboT = 0, flash = 0;
  bool block = false, grounded = true;
  final hitSet = <Foe>{};
}

class Game extends ChangeNotifier {
  final int index;
  final Stage stage;
  late final Knight hero = Knight(charById(Save.selected));
  final strikes = <Strike>[];
  final foes = <Foe>[];
  final sparks = <Spark>[];
  final shots = <Shot>[];
  final pops = <Pop>[];
  final items = <Item>[];
  final ledges = <Rect>[];
  final _r = Random();
  double time = 0, cam = 0, viewW = 960, shake = 0, freeze = 0, endT = 0;
  int move = 0, earnedCoins = 0, earnedXp = 0, earnedGems = 0, starsEarned = 0;
  bool paused = false, won = false, lost = false, revived = false;

  Game(this.index) : stage = stageAt(index) {
    hero.maxHp = hero.hp = (100.0 + 25 * Save.armor) * hero.def.hp;
    for (final (k, x) in stage.foes) {
      foes.add(Foe(k, x, index));
    }
    if (stage.boss) foes.add(Foe(stage.kind, stage.length - 1000, index, boss: true));
    for (var x = 420.0; x < stage.length - 500; x += 920) {
      ledges.add(Rect.fromLTWH(x, 340, 150, 22));
      ledges.add(Rect.fromLTWH(x + 190, 255, 120, 22));
      items.add(Item(x + 250, 255, true));
    }
  }

  int get remaining => foes.where((f) => !f.dead).length;
  bool get over => won || lost;
  Foe? get bossFoe {
    for (final f in foes) {
      if (f.boss && f.seen && !f.dead) return f;
    }
    return null;
  }

  void jump() {
    final h = hero;
    if (paused || over || h.roll > 0) return;
    final maxJumps = Save.abilities.contains('jump') ? 2 : 1;
    if (h.grounded || (h.jumps < maxJumps && maxJumps > 1)) {
      h.jumps = h.grounded ? 1 : maxJumps;
      h.vy = -690;
      h.grounded = false;
      _burst(h.x, h.y, const Color(0xff8fa3a8), 6, 90);
      Sfx.play('jump', .5);
    }
  }

  void attack() {
    final h = hero;
    if (paused || over || h.roll > 0 || h.block || h.atk > .08 || h.spin > 0) return;
    h.combo = h.comboT > 0 ? (h.combo + 1) % 3 : 0;
    h.atkLen = h.combo == 2 ? .42 : .28;
    h.atk = h.atkLen;
    h.comboT = .65;
    h.shoot = 0;
    h.hitSet.clear();
    Sfx.play('swing', .6);
  }

  void dodge() {
    final h = hero;
    if (paused || over || h.rollCool > 0) return;
    if (move != 0) h.dir = move;
    h.roll = .38;
    h.rollCool = .7;
    h.inv = .42;
    h.atk = 0;
    Sfx.play('swing', .4);
  }

  void fire() {
    final h = hero;
    if (paused || over || h.bowCool > 0 || h.roll > 0 || h.block) return;
    h.bowCool = .75 / max(1.0, h.def.bow);
    h.shoot = .3;
    h.atk = 0;
    final d = (12.0 + 6 * Save.bow) * h.def.bow;
    final n = Save.abilities.contains('arrows') ? 3 : 1;
    final type = h.def.id == 'mage' ? 3 : 0;
    for (var i = 0; i < n; i++) {
      shots.add(Shot(h.x + h.dir * 30, h.y - 48 - i * 14, h.dir * (760.0 - i * 40), type, true, d));
    }
    Sfx.play(type == 3 ? 'fire' : 'arrow', type == 3 ? .5 : .8);
  }

  double get _base => (18.0 + 8 * Save.sword) * hero.def.dmg;

  /// القدرة الخاصة: تختلف لكل شخصية وتستهلك الطاقة
  void special() {
    final h = hero, d = h.def;
    if (paused || over || h.specCool > 0 || h.energy < d.specialCost) return;
    h.energy -= d.specialCost;
    h.specCool = .8;
    h.specFlash = .7;
    h.atk = 0;
    if (d.id == 'archer') {
      final dmg = (12.0 + 6 * Save.bow) * d.bow * 1.6;
      for (var i = 0; i < 14; i++) {
        final x = h.x + h.dir * (70 + i * 36.0) + (_r.nextDouble() - .5) * 40;
        strikes.add(Strike(x, .2 + i * .06, 0, dmg));
      }
      Sfx.play('arrow');
    } else if (d.id == 'mage') {
      final targets = foes.where((f) => !f.dead && f.x > cam - 120 && f.x < cam + viewW + 120).toList();
      if (targets.isEmpty) {
        for (var i = 1; i <= 3; i++) {
          strikes.add(Strike(h.x + h.dir * 170.0 * i, .1 + i * .1, 1, _base * 3));
        }
      } else {
        for (var i = 0; i < targets.length; i++) {
          strikes.add(Strike(targets[i].x, .12 + i * .12, 1, _base * 3.4));
        }
      }
      h.inv = max(h.inv, .4);
      Sfx.play('fire');
    } else if (d.id == 'assassin') {
      Foe? best;
      var bd = 560.0;
      for (final f in foes) {
        final dist = (f.x - h.x).abs();
        if (!f.dead && dist < bd) {
          bd = dist;
          best = f;
        }
      }
      _burst(h.x, h.y - 40, const Color(0xff7a5aff), 26, 260);
      if (best != null) {
        final side = best.x >= h.x ? 1 : -1;
        h.x = (best.x + side * (best.w * .5 + 34)).clamp(30.0, stage.length - 30);
        h.dir = -side;
        h.y = ground;
        h.vy = 0;
        h.grounded = true;
        best.seen = true;
        for (final f in foes) {
          if (!f.dead && (f.x - h.x).abs() < 110 + f.w / 2) {
            _damageFoe(f, _base * 4, h.dir, true, false);
          }
        }
      } else {
        h.x = (h.x + h.dir * 280.0).clamp(30.0, stage.length - 30);
      }
      h.inv = max(h.inv, .7);
      _burst(h.x, h.y - 40, const Color(0xffff4a6a), 26, 280);
      Sfx.play('swing', .9);
    } else if (d.id == 'guardian') {
      h.ward = 5;
      h.hp = min(h.maxHp, h.hp + h.maxHp * .3);
      h.inv = max(h.inv, .3);
      for (final f in foes) {
        if (!f.dead && (f.x - h.x).abs() < 190 + f.w / 2 && (f.y - h.y).abs() < 140) {
          _damageFoe(f, _base * 2, f.x >= h.x ? 1 : -1, true, false);
        }
      }
      shake = .3;
      _burst(h.x, h.y - 45, const Color(0xffffd76a), 40, 380);
      pops.add(Pop(h.x, h.y - 110, '+❤', const Color(0xff7dff8a)));
      Sfx.play('clang');
    } else {
      h.spin = .55;
      h.inv = .55;
      h.hitSet.clear();
      Sfx.play('fire');
    }
  }

  /// إحياء مرة واحدة مقابل جواهر
  bool get canRevive => lost && !revived && Save.gems >= 5;
  void revive() {
    if (!canRevive) return;
    Save.gems -= 5;
    revived = true;
    lost = false;
    endT = 0;
    hero.hp = hero.maxHp * .6;
    hero.inv = 2;
    hero.energy = hero.maxEnergy;
    Save.store();
    notifyListeners();
  }

  void setBlock(bool v) {
    if (v && !hero.block) hero.blockT = 0;
    hero.block = v;
  }

  void _burst(double x, double y, Color c, int n, double power, [double g = 600]) {
    for (var i = 0; i < n; i++) {
      final a = _r.nextDouble() * pi * 2, s = power * (.3 + _r.nextDouble());
      sparks.add(Spark(x, y, cos(a) * s, sin(a) * s - power * .4, .25 + _r.nextDouble() * .4, 1.5 + _r.nextDouble() * 3, c, g));
    }
  }

  void _damageFoe(Foe f, double d, int from, bool heavy, [bool gain = true]) {
    if (f.dead) return;
    if (gain) hero.energy = min(hero.maxEnergy, hero.energy + (heavy ? 6 : 3));
    f.hp -= d;
    f.flash = .15;
    f.seen = true;
    pops.add(Pop(f.x, f.y - f.h - 6, '${d.round()}', heavy ? const Color(0xffffd24a) : const Color(0xffffffff)));
    _burst(f.x - from * f.w * .25, f.y - f.h * .55,
        switch (f.kind) {
          Kind.bone => const Color(0xffe8e0c8),
          Kind.wolf => const Color(0xffb36bff),
          Kind.crystal => const Color(0xff6fe0ff),
          Kind.lava => const Color(0xffff8a3d),
          Kind.orc => const Color(0xff8fe04a),
        },
        heavy ? 22 : 10, 240);
    _burst(f.x - from * f.w * .35, f.y - f.h * .55, const Color(0xffffe28a), 5, 300);
    if (heavy) {
      shake = .22;
      freeze = .06;
    }
    Sfx.play('hit');
    if (f.hp <= 0) {
      f.go(St.dead);
      earnedCoins += f.coins;
      earnedXp += f.xp;
      Save.coins += f.coins;
      Save.xp += f.xp;
      final gm = f.boss ? 10 : ((f.kind == Kind.orc || f.kind == Kind.lava) ? 1 : 0);
      if (gm > 0) {
        Save.gems += gm;
        earnedGems += gm;
      }
      pops.add(Pop(f.x, f.y - f.h - 30, '+${f.coins} 🪙  +${f.xp} XP${gm > 0 ? '  +$gm 💎' : ''}', const Color(0xff7dffce)));
      _burst(f.x, f.y - f.h * .4, const Color(0xffffc83a), 18, 260);
      if (_r.nextDouble() < .35) items.add(Item(f.x, ground, false));
      Sfx.play('die');
      Sfx.play('coin', .5);
      Save.store();
    } else if (!f.boss && (heavy || f.kind == Kind.bone || f.kind == Kind.wolf)) {
      f.go(St.hurt);
      f.x += from * 14;
    }
  }

  /// dir اتجاه حركة الضربة نحو اللاعب
  void _damageHero(double d, int dir, Foe? src) {
    final h = hero;
    if (h.inv > 0 || over) return;
    if (h.ward > 0) {
      _burst(h.x, h.y - 45, const Color(0xffffe9a0), 14, 300);
      Sfx.play('clang', .5);
      h.inv = .15;
      return;
    }
    if (h.block && h.dir == -dir) {
      final parry = h.blockT < .22;
      _burst(h.x + h.dir * 28, h.y - 45, const Color(0xffffe9a0), parry ? 30 : 16, 330);
      Sfx.play('clang');
      shake = .14;
      h.x += dir * 14;
      h.inv = .25;
      if (parry) {
        pops.add(Pop(h.x, h.y - 100, 'صدّ مثالي!', const Color(0xffffe28a)));
        if (src != null && !src.boss) {
          src.stun = 1.3;
          src.go(St.hurt);
        }
        return;
      }
      d *= .2;
    } else {
      h.inv = .8;
      h.x += dir * 30;
      h.vy = -220;
      h.grounded = false;
      h.atk = 0;
      shake = d > 18 ? .3 : .15;
      _burst(h.x, h.y - 45, const Color(0xffff3b3b), 14, 220);
      Sfx.play('hurt');
    }
    d *= 1 - min(.5, Save.armor * .06);
    h.hp -= d;
    h.flash = .2;
    pops.add(Pop(h.x, h.y - 80, '-${d.round()}', const Color(0xffff6b6b)));
    if (h.hp <= 0) {
      h.hp = 0;
      lost = true;
      Save.store();
    }
  }

  void update(double dt) {
    if (paused) return;
    dt *= gameSpeed;
    time += dt;
    if (freeze > 0) {
      freeze -= dt;
      notifyListeners();
      return;
    }
    shake = max(0, shake - dt);
    if (!over) _hero(dt);
    for (final f in foes) {
      _foe(f, dt);
    }
    _shots(dt);
    _strikes(dt);
    for (final s in sparks) {
      s.life -= dt;
      s.vy += s.gravity * dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
    }
    sparks.removeWhere((s) => s.life <= 0);
    for (final p in pops) {
      p.life -= dt;
      p.y -= 40 * dt;
    }
    pops.removeWhere((p) => p.life <= 0);
    if (over) endT += dt;
    final target = (hero.x - viewW * .45 + hero.dir * 50).clamp(0.0, max(0.0, stage.length - viewW));
    cam += (target - cam) * min(1.0, dt * 6);
    notifyListeners();
  }

  void _hero(double dt) {
    final h = hero;
    double dec(double v) => max(0, v - dt);
    h.rollCool = dec(h.rollCool);
    h.bowCool = dec(h.bowCool);
    h.spinCool = dec(h.spinCool);
    h.inv = dec(h.inv);
    h.specCool = dec(h.specCool);
    h.specFlash = dec(h.specFlash);
    h.ward = dec(h.ward);
    h.energy = min(h.maxEnergy, h.energy + dt * 8);
    h.shoot = dec(h.shoot);
    h.comboT = dec(h.comboT);
    h.flash = dec(h.flash);
    if (h.block) h.blockT += dt;

    if (h.roll > 0) {
      h.roll = dec(h.roll);
      h.vx = h.dir * 820;
    } else {
      if (move != 0 && h.atk == 0) h.dir = move;
      final speed = h.block ? 110.0 : (h.atk > 0 ? 150.0 : 450.0 * h.def.speed);
      h.vx = move * speed;
    }
    h.x = (h.x + h.vx * dt).clamp(30.0, stage.length - 30);

    final prevY = h.y;
    h.vy += 1600 * dt;
    h.y += h.vy * dt;
    final was = h.grounded;
    h.grounded = false;
    if (h.y >= ground) {
      h.y = ground;
      h.grounded = true;
    } else if (h.vy >= 0) {
      for (final l in ledges) {
        if (h.x > l.left - 10 && h.x < l.right + 10 && prevY <= l.top + 1 && h.y >= l.top) {
          h.y = l.top;
          h.grounded = true;
        }
      }
    }
    if (h.grounded) {
      if (!was && h.vy > 300) _burst(h.x, h.y, const Color(0xff8fa3a8), 8, 100);
      h.vy = 0;
      h.jumps = 0;
    }

    if (h.grounded && h.vx.abs() > 40 && h.roll == 0) {
      h.anim += dt * 11;
      h.step -= dt;
      if (h.step <= 0) {
        h.step = .29;
        Sfx.play('step', .45);
      }
    } else {
      h.anim += dt * 2;
    }

    final base = _base;
    if (h.atk > 0) {
      h.atk = dec(h.atk);
      final p = 1 - h.atk / h.atkLen;
      if (p > .3 && p < .75) {
        final heavy = h.combo == 2;
        for (final f in foes) {
          final dx = (f.x - h.x) * h.dir;
          if (!f.dead && dx > -20 && dx < 70 + f.w / 2 && h.y > f.y - f.h - 10 && h.y - 90 < f.y && h.hitSet.add(f)) {
            _damageFoe(f, base * (heavy ? 1.8 : 1), h.dir, heavy);
          }
        }
      }
    }
    if (h.spin > 0) {
      h.spin = dec(h.spin);
      for (final f in foes) {
        if (!f.dead && (f.x - h.x).abs() < 120 + f.w / 2 && (f.y - h.y).abs() < 130 && h.hitSet.add(f)) {
          _damageFoe(f, base * 2.5, f.x >= h.x ? 1 : -1, true, false);
        }
      }
    }

    for (final i in items) {
      if (!i.taken && (i.x - h.x).abs() < 34 && (i.y - h.y).abs() < 30) {
        i.taken = true;
        if (i.chest) {
          final c = 40 + index * 2;
          Save.coins += c;
          earnedCoins += c;
          Save.gems += 1;
          earnedGems += 1;
          pops.add(Pop(i.x, i.y - 60, '+$c 🪙  +1 💎', const Color(0xffffd24a)));
          Save.store();
        } else {
          h.hp = min(h.maxHp, h.hp + h.maxHp * .25);
          pops.add(Pop(i.x, i.y - 60, '+❤', const Color(0xff7dff8a)));
        }
        _burst(i.x, i.y - 20, const Color(0xffffe28a), 18, 220);
        Sfx.play('coin');
      }
    }

    if (remaining == 0 && h.x > stage.length - 130) {
      won = true;
      final ratio = h.hp / h.maxHp;
      starsEarned = ratio >= .6 ? 3 : (ratio >= .3 ? 2 : 1);
      Save.stars[index] = max(Save.stars[index], starsEarned);
      Save.unlocked = max(Save.unlocked, min(totalStages - 1, index + 1));
      Save.store();
      Sfx.play('win');
    }
  }

  void _foe(Foe f, double dt) {
    f.t += dt;
    f.flash = max(0, f.flash - dt);
    if (f.dead) return;
    final h = hero;
    final dx = h.x - f.x, dist = dx.abs();
    if (!f.seen) {
      f.anim += dt;
      if (dist < 560) {
        f.seen = true;
        if (f.w > 90) Sfx.play('roar');
      }
      return;
    }
    f.cool = max(0, f.cool - dt);
    final rage = f.boss && f.hp < f.maxHp / 2 ? 1.4 : 1.0;
    switch (f.st) {
      case St.walk:
        f.dir = dx >= 0 ? 1 : -1;
        final range = f.boss && f.move != 0 ? 420.0 : f.reach;
        if (dist > range * .85) {
          f.x += f.dir * f.speed * rage * dt;
          f.anim += dt * rage;
        } else if (f.cool == 0 && !over) {
          f.go(St.windup);
          if (f.w > 90) Sfx.play('roar', .5);
        }
      case St.windup:
        final len = f.boss ? .7 : switch (f.kind) { Kind.bone => .42, Kind.wolf => .3, Kind.orc => .58, Kind.crystal => .55, Kind.lava => .6 };
        if (f.t >= len * .8 / rage) f.go(St.attack);
      case St.attack:
        final ranged = f.boss ? f.move == 2 : mobOf(f.kind).ranged;
        final slam = f.boss && f.move == 1;
        if (f.kind == Kind.wolf && !ranged && !slam) f.x += f.dir * (f.boss ? 380 : 440) * dt;
        if (!f.struck && f.t > .1) {
          f.struck = true;
          if (ranged) {
            final n = f.boss ? 3 : 1;
            for (var i = 0; i < n; i++) {
              shots.add(Shot(f.x + f.dir * f.w * .5, ground - (f.boss ? 70 : 60) - i * 4, f.dir * (380.0 + i * 90), 1, false, f.dmg)..color = mobOf(f.kind).color);
            }
            Sfx.play('fire');
          } else if (slam) {
            shots.add(Shot(f.x + 80, ground, 360, 2, false, f.dmg));
            shots.add(Shot(f.x - 80, ground, -360, 2, false, f.dmg));
            shake = .4;
            _burst(f.x + f.dir * 90, ground, const Color(0xff9aa5a8), 30, 300);
            Sfx.play('hit', 1);
          } else {
            Sfx.play('swing', .5);
            if (dx * f.dir > -30 && dx * f.dir < f.reach + 20 && h.y > ground - f.h * .75) {
              _damageHero(f.dmg, f.dir, f);
            }
            if (f.w > 90) {
              shake = .2;
              _burst(f.x + f.dir * f.reach * .8, ground, const Color(0xff9aa5a8), 14, 200);
            }
          }
        }
        if (f.st == St.attack && f.t > .4) {
          f.go(St.walk);
          f.cool = (mobOf(f.kind).ranged && !f.boss ? 1.3 : .7) / rage;
          if (f.boss) f.move = _r.nextInt(3);
        }
      case St.hurt:
        f.stun = max(0, f.stun - dt);
        if (f.t > .22 && f.stun == 0) f.go(St.walk);
      case St.dead:
        break;
    }
    f.x = f.x.clamp(40.0, stage.length - 40);
  }

  void _strikes(double dt) {
    for (final s in strikes) {
      if (s.hit) {
        s.t += dt;
        continue;
      }
      s.delay -= dt;
      if (s.delay > 0) continue;
      s.hit = true;
      final r = s.type == 1 ? 80.0 : 55.0;
      for (final f in foes) {
        if (!f.dead && (f.x - s.x).abs() < r + f.w / 2) {
          _damageFoe(f, s.dmg, f.x >= s.x ? 1 : -1, s.type == 1, false);
        }
      }
      _burst(s.x, ground, s.type == 1 ? const Color(0xffbfe9ff) : const Color(0xffb6ff7a), 14, 260);
      if (s.type == 1) shake = max(shake, .18);
    }
    strikes.removeWhere((s) => s.hit && s.t > .35);
  }

  void _shots(double dt) {
    for (final s in shots) {
      s.life -= dt;
      s.x += s.vx * dt;
      if (s.type != 0) _burst(s.x, s.type == 2 ? ground - 6 : s.y, stage.glow, 1, 60, -80);
      if (s.mine) {
        for (final f in foes) {
          if (!f.dead && (f.x - s.x).abs() < f.w * .45 && s.y > f.y - f.h && s.y < f.y) {
            _damageFoe(f, s.dmg, s.vx > 0 ? 1 : -1, false);
            s.life = 0;
            break;
          }
        }
      } else {
        final h = hero;
        final touch = (h.x - s.x).abs() < 24 && (s.type == 2 ? h.y > ground - 35 : (s.y > h.y - 85 && s.y < h.y));
        if (touch && h.inv == 0) {
          _damageHero(s.dmg, s.vx > 0 ? 1 : -1, null);
          s.life = 0;
        }
      }
    }
    shots.removeWhere((s) => s.life <= 0 || s.x < -50 || s.x > stage.length + 50);
  }
}
