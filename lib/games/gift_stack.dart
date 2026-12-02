/// Mini-jeu « La Pile de Cadeaux » (pixel art, Noël) : un paquet glisse d'un bord à l'autre,
/// on le lâche sur la pile. Ce qui dépasse tombe ; un paquet dans le vide et c'est fini.
/// Tout en bas, Quentin dort et sert de socle.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../theme.dart';
import 'game_ui.dart';
import 'lore.dart';
import 'pixel.dart';
import 'score_store.dart';

enum _Phase { story, intro, playing, falling, over }

/// Monde logique : 100 unités de large, paquets de 8 unités de haut.
const double _worldW = 100, _boxH = 8, _baseW = 52;

/// Papiers cadeaux : (papier, ruban).
const _wraps = [
  (Palette.red, Palette.gold),
  (Palette.gold, Palette.red),
  (Palette.cream, Palette.red),
  (Palette.mint, Palette.cream),
  (Color(0xFF7FD1A5), Palette.red),
  (Color(0xFFB9A6F2), Palette.gold),
];

class _Box {
  _Box(this.x, this.w, this.wrap);

  double x, w;
  final int wrap;
}

/// Morceau qui tombe (découpe ou paquet raté).
class _Debris {
  _Debris(this.x, this.y, this.w, this.wrap, this.dir);

  final double x, w;
  final int wrap, dir;
  double y, vy = 0, rot = 0;
}

class _Pop {
  _Pop(this.text, this.color, this.level, this.born);

  final String text;
  final Color color;
  final int level;
  final double born;
}

class GiftStackGame extends StatefulWidget {
  const GiftStackGame({super.key, required this.state});

  final AppState state;

  @override
  State<GiftStackGame> createState() => _GiftStackGameState();
}

class _GiftStackGameState extends State<GiftStackGame> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _focus = FocusNode();
  final _random = Random();

  _Phase _phase = _Phase.story;
  final List<_Box> _stack = [];
  final List<_Debris> _debris = [];
  final List<_Pop> _pops = [];
  _Box? _moving;
  int _dir = 1, _score = 0, _perfects = 0, _bestStreak = 0, _streak = 0, _signIdx = 0;
  double _t = 0, _cam = 0, _overAt = 0, _flash = -1;
  Duration _last = Duration.zero;
  ({String text, double born})? _sign;

  @override
  void initState() {
    super.initState();
    storySeen(Games.stack).then((seen) {
      if (seen && mounted && _phase == _Phase.story) setState(() => _phase = _Phase.intro);
    });
  }

  void _storyDone() {
    markStorySeen(Games.stack);
    setState(() => _phase = _Phase.intro);
    _focus.requestFocus();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focus.dispose();
    super.dispose();
  }

  int get _level => _stack.length - 1;

  double get _speed => min(118, 38 + _level * 2.6);

  void _start() {
    setState(() {
      _phase = _Phase.playing;
      _stack
        ..clear()
        ..add(_Box((_worldW - _baseW) / 2 - 6, _baseW, 0));
      _debris.clear();
      _pops.clear();
      _score = _perfects = _bestStreak = _streak = _signIdx = 0;
      _t = _cam = 0;
      _flash = -1;
      _sign = null;
      _last = Duration.zero;
      _spawn();
    });
    _ticker
      ..stop()
      ..start();
    _focus.requestFocus();
  }

  void _spawn() {
    final top = _stack.last;
    _dir = _stack.length.isEven ? -1 : 1;
    _moving = _Box(_dir == 1 ? -top.w * .6 : _worldW - top.w * .4, top.w, 1 + _random.nextInt(_wraps.length - 1));
  }

  void _drop() {
    if (_phase == _Phase.intro || _phase == _Phase.over) {
      if (_phase == _Phase.over && _t - _overAt < .6) return;
      _start();
      return;
    }
    if (_phase != _Phase.playing) return;
    final m = _moving!;
    final top = _stack.last;
    final y = (_stack.length) * _boxH;
    final left = max(m.x, top.x), right = min(m.x + m.w, top.x + top.w);
    if (right - left <= 0) {
      // Dans le vide : le paquet tombe, la partie s'arrête.
      _debris.add(_Debris(m.x, y, m.w, m.wrap, _dir));
      _moving = null;
      _phase = _Phase.falling;
      _overAt = _t;
      return;
    }
    if ((m.x - top.x).abs() < 1.6) {
      // Parfait : le paquet garde sa largeur, et grandit un peu après trois de suite.
      m.x = top.x;
      _perfects++;
      _streak++;
      _bestStreak = max(_bestStreak, _streak);
      if (_streak >= 3) {
        final grow = min(3.0, _baseW - m.w);
        m
          ..x = max(0, m.x - grow / 2)
          ..w = m.w + grow;
      }
      _score += 2;
      _flash = _t;
      _pops.add(_Pop(_streak >= 3 ? 'PARFAIT x$_streak' : 'PARFAIT', Palette.gold, _stack.length, _t));
    } else {
      _streak = 0;
      // Découpe : ce qui dépasse tombe.
      if (m.x < left) _debris.add(_Debris(m.x, y, left - m.x, m.wrap, -1));
      if (m.x + m.w > right) _debris.add(_Debris(right, y, m.x + m.w - right, m.wrap, 1));
      m
        ..x = left
        ..w = right - left;
      _score += 1;
    }
    _stack.add(m);
    final h = _level;
    if (_signIdx < kStackSigns.length && h >= kStackSigns[_signIdx].$1) {
      _sign = (text: kStackSigns[_signIdx++].$2, born: _t);
    }
    _spawn();
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, .05);
    _last = elapsed;
    _t += dt;
    final m = _moving;
    if (_phase == _Phase.playing && m != null) {
      m.x += _dir * _speed * dt;
      final minX = -m.w * .6, maxX = _worldW - m.w * .4;
      if (m.x > maxX) {
        m.x = maxX;
        _dir = -1;
      } else if (m.x < minX) {
        m.x = minX;
        _dir = 1;
      }
    }
    for (final d in _debris) {
      d.vy += 160 * dt;
      d.y -= d.vy * dt;
      d.rot += d.dir * 3 * dt;
    }
    _debris.removeWhere((d) => d.y < _cam - 80);
    _pops.removeWhere((p) => _t - p.born > 1);
    // La caméra monte avec la pile.
    final target = max(0.0, (_stack.length - 7) * _boxH);
    _cam += (target - _cam) * min(1, dt * 4);
    if (_phase == _Phase.falling && _t - _overAt > 1.1) {
      _phase = _Phase.over;
      _ticker.stop();
    }
    setState(() {});
  }

  String get _rank {
    if (_score >= 90) return 'Architecte du Père Noël';
    if (_score >= 50) return 'Chef lutin logistique';
    if (_score >= 20) return 'Lutin manutentionnaire';
    return 'Stagiaire du papier cadeau';
  }

  @override
  Widget build(BuildContext context) {
    final hud = Row(
      children: [
        Expanded(
          child: HudChip(label: 'Score', value: '$_score', color: Palette.yellow),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HudChip(label: 'Hauteur', value: '${max(0, _level)}', color: Palette.cyan),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HudChip(label: 'Parfaits', value: '$_perfects', color: Palette.pink),
        ),
      ],
    );
    return GameScaffold(
      title: 'LA PILE DE CADEAUX',
      hud: hud,
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: (node, e) {
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          final k = e.logicalKey;
          if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.arrowDown) {
            if (_phase == _Phase.story) return KeyEventResult.ignored;
            setState(_drop);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => setState(_drop),
                  child: ClipRect(
                    child: CustomPaint(
                      painter: _StackPainter(
                        stack: _stack,
                        moving: _phase == _Phase.playing ? _moving : null,
                        debris: _debris,
                        pops: _pops,
                        cam: _cam,
                        t: _t,
                        flash: _flash,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_phase == _Phase.playing && _level == 0)
              IgnorePointer(
                child: Align(
                  alignment: const Alignment(0, -.35),
                  child: Text(px('TOUCHE POUR LÂCHER'), style: pixelTitle(11, color: Palette.cream)),
                ),
              ),
            if (_sign != null && _t - _sign!.born < 2.6 && _phase == _Phase.playing) LoreBanner(text: _sign!.text, sign: true),
            if (_phase == _Phase.story) StoryOverlay(title: 'LA PILE DE CADEAUX', lines: kStories[Games.stack]!, onDone: _storyDone),
            if (_phase == _Phase.intro) _intro(),
            if (_phase == _Phase.over)
              Positioned.fill(
                child: GameOverPanel(
                  state: widget.state,
                  game: Games.stack,
                  score: _score,
                  rank: _rank,
                  detail:
                      '${max(0, _level)} paquet${_level > 1 ? 's' : ''} empilé${_level > 1 ? 's' : ''} sur Quentin, '
                      '$_perfects parfait${_perfects > 1 ? 's' : ''}, meilleure série : $_bestStreak.',
                  epilogue: stackEpilogue(_level),
                  onReplay: _start,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _intro() => Positioned.fill(
    child: Container(
      color: Colors.black.withValues(alpha: .75),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: PixelBox(
          border: Palette.gold,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('MISSION', style: pixelTitle(12, color: Palette.gold)),
              const SizedBox(height: 8),
              Text('EMPILE LES CADEAUX\nSUR QUENTIN', textAlign: TextAlign.center, style: pixelTitle(15)),
              const SizedBox(height: 16),
              SizedBox(height: 90, width: 200, child: CustomPaint(painter: _IntroArt())),
              const SizedBox(height: 16),
              const _Rule(color: Palette.yellow, text: 'Touche l\'écran (ou Espace) pour lâcher le paquet.'),
              const _Rule(color: Palette.pink, text: 'Ce qui dépasse tombe : la pile rétrécit.'),
              const _Rule(color: Palette.cream, text: 'Pile au bon endroit : PARFAIT, +2. Trois de suite : le paquet grandit.'),
              const _Rule(color: Palette.red, text: 'Un paquet dans le vide : tout est fini.'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: PixelButton(label: 'HISTOIRE', color: const Color(0xFF6E8F7C), onPressed: () => setState(() => _phase = _Phase.story)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: PixelButton(label: 'JOUER', autofocus: true, onPressed: _start),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Rule extends StatelessWidget {
  const _Rule({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(width: 8, height: 8, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: pixelBody(21))),
      ],
    ),
  );
}

/// Dessine un paquet cadeau en pixels (rectangle, ruban, nœud facultatif).
void _paintGift(Canvas canvas, Rect r, int wrap, double unit, {bool bow = false}) {
  final p = Paint()..isAntiAlias = false;
  final (paper, ribbon) = _wraps[wrap % _wraps.length];
  p.color = paper;
  canvas.drawRect(r, p);
  p.color = const Color(0x33000000);
  canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - unit, r.width, unit), p);
  p.color = Colors.white.withValues(alpha: .25);
  canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, unit * .8), p);
  p.color = ribbon;
  if (r.width > unit * 4) canvas.drawRect(Rect.fromLTWH(r.center.dx - unit, r.top, unit * 2, r.height), p);
  canvas.drawRect(Rect.fromLTWH(r.left, r.center.dy - unit * .6, r.width, unit * 1.2), p);
  if (bow && r.width > unit * 8) {
    canvas.drawRect(Rect.fromLTWH(r.center.dx - unit * 3.5, r.top - unit * 2, unit * 3, unit * 2), p);
    canvas.drawRect(Rect.fromLTWH(r.center.dx + unit * .5, r.top - unit * 2, unit * 3, unit * 2), p);
  }
}

/// Quentin endormi, allongé : le socle de la pile.
void _paintSleeper(Canvas canvas, Rect r, double unit, double t) {
  final p = Paint()..isAntiAlias = false;
  // La tête dépasse à droite du sac de couchage.
  final hr = r.right + unit * 10;
  // Sac de couchage.
  p.color = const Color(0xFF1F2A4D);
  canvas.drawRect(r, p);
  p.color = const Color(0xFF2C3A66);
  for (var x = r.left + unit * 2; x < r.right - unit * 2; x += unit * 4) {
    canvas.drawRect(Rect.fromLTWH(x, r.top + unit, unit * 2, r.height - unit * 2), p);
  }
  // Oreiller et tête, de profil, en pixels.
  p.color = Palette.cream;
  canvas.drawRect(Rect.fromLTWH(hr - unit * 12, r.top - unit, unit * 12, r.height + unit), p);
  p.color = const Color(0xFFF2C6A2);
  canvas.drawRect(Rect.fromLTWH(hr - unit * 11, r.top - unit * 4, unit * 8, unit * 6), p);
  p.color = const Color(0xFF6E4A2C);
  canvas.drawRect(Rect.fromLTWH(hr - unit * 12, r.top - unit * 6, unit * 10, unit * 3), p);
  canvas.drawRect(Rect.fromLTWH(hr - unit * 4, r.top - unit * 5, unit * 2, unit * 4), p);
  p.color = const Color(0xFF8A8AA0);
  canvas.drawRect(Rect.fromLTWH(hr - unit * 10, r.top - unit * 2, unit * 4, unit), p);
  // Bonnet de Père Noël.
  santaHatSprite.paint(canvas, Offset(hr - unit * 13, r.top - unit * 11), unit * .9);
  // Zzz.
  final z = (t * 1.5) % 3;
  final tp = TextPainter(
    text: TextSpan(
      text: 'Z' * (1 + z.floor()),
      style: pixelTitle(unit * 3.2, color: Palette.cream),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(hr - unit * 2, r.top - unit * 12 - z * unit * 2));
}

class _StackPainter extends CustomPainter {
  _StackPainter({
    required this.stack,
    required this.moving,
    required this.debris,
    required this.pops,
    required this.cam,
    required this.t,
    required this.flash,
  });

  final List<_Box> stack;
  final _Box? moving;
  final List<_Debris> debris;
  final List<_Pop> pops;
  final double cam, t, flash;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / _worldW;
    final viewH = size.height / u;
    final ground = viewH - 18; // ligne du socle, en unités, quand la caméra est en bas
    double sy(double worldY) => (ground - worldY + cam) * u; // haut d'un objet posé à worldY
    final p = Paint()..isAntiAlias = false;

    // Ciel : de plus en plus nuit en montant.
    final night = (cam / 400).clamp(0.0, 1.0);
    const bands = [Color(0xFF0E3B2C), Color(0xFF13452F), Color(0xFF17543A), Color(0xFF1C5E42)];
    for (var k = 0; k < 4; k++) {
      p.color = Color.lerp(bands[k], const Color(0xFF070F1F), night)!;
      canvas.drawRect(Rect.fromLTWH(0, size.height * k / 4, size.width, size.height / 4 + 1), p);
    }
    // Étoiles et flocons, avec parallaxe.
    for (var k = 0; k < 40; k++) {
      final x = (k * 37 % 100) * u;
      final y = ((k * 53 % 140) - viewH * .1 + cam * .3 + t * (k.isEven ? 4 : 7)) % (viewH + 10) * u;
      p.color = Palette.cream.withValues(alpha: k % 3 == 0 ? .7 : .35);
      canvas.drawRect(Rect.fromLTWH(x, y, u * .8, u * .8), p);
    }
    // Lune et traîneau, très haut.
    if (cam > 150) {
      final my = sy(560);
      p.color = const Color(0xFFFFF1C4);
      canvas.drawCircle(Offset(78 * u, my), 9 * u, p);
    }
    final sledY = sy(330);
    if (sledY > -20 * u && sledY < size.height) {
      final sx = ((t * 14) % 160 - 30) * u;
      p.color = const Color(0xFF8A5A2B);
      for (var k = 0; k < 3; k++) {
        canvas.drawRect(Rect.fromLTWH(sx + k * 6 * u, sledY, 4 * u, 2 * u), p);
      }
      p.color = Palette.red;
      canvas.drawRect(Rect.fromLTWH(sx + 19 * u, sledY - u, 9 * u, 4 * u), p);
      p.color = Palette.gold;
      canvas.drawRect(Rect.fromLTWH(sx + 18 * u, sledY + 3 * u, 11 * u, u), p);
    }

    // Usine enneigée en arrière-plan.
    final fy = sy(0) + _boxH * u;
    p.color = const Color(0xFF0A2A1E);
    canvas.drawRect(Rect.fromLTWH(0, fy - 34 * u, 44 * u, 34 * u), p);
    canvas.drawRect(Rect.fromLTWH(30 * u, fy - 48 * u, 6 * u, 14 * u), p);
    canvas.drawRect(Rect.fromLTWH(70 * u, fy - 24 * u, 30 * u, 24 * u), p);
    p.color = Palette.cream;
    canvas.drawRect(Rect.fromLTWH(0, fy - 35 * u, 44 * u, 2 * u), p);
    canvas.drawRect(Rect.fromLTWH(70 * u, fy - 25 * u, 30 * u, 2 * u), p);
    p.color = const Color(0xFFFFD27A);
    for (var x = 4; x < 40; x += 8) {
      canvas.drawRect(Rect.fromLTWH(x * u, fy - 26 * u, 4 * u, 3 * u), p);
      canvas.drawRect(Rect.fromLTWH(x * u, fy - 16 * u, 4 * u, 3 * u), p);
    }
    // Sapin à droite.
    p.color = const Color(0xFF2E6B4F);
    for (var k = 0; k < 5; k++) {
      canvas.drawRect(Rect.fromLTWH((86 - k * 2) * u, fy - (30 - k * 5) * u, (8 + k * 4) * u, 5 * u), p);
    }
    p.color = Palette.gold;
    canvas.drawRect(Rect.fromLTWH(89 * u, fy - 33 * u, 2 * u, 2 * u), p);
    // Sol de neige.
    p.color = Palette.cream;
    canvas.drawRect(Rect.fromLTWH(0, fy, size.width, size.height), p);
    p.color = const Color(0xFFD9CFBC);
    canvas.drawRect(Rect.fromLTWH(0, fy, size.width, u * 1.5), p);

    // La pile.
    for (var i = 0; i < stack.length; i++) {
      final b = stack[i];
      final r = Rect.fromLTWH(b.x * u, sy(i * _boxH), b.w * u, _boxH * u);
      if (r.top > size.height || r.bottom < 0) continue;
      if (i == 0) {
        _paintSleeper(canvas, r.inflate(0), u, t);
      } else {
        _paintGift(canvas, r, b.wrap, u);
      }
    }
    // Éclair blanc sur le dernier paquet après un « parfait ».
    if (t - flash < .25 && stack.length > 1) {
      final b = stack.last;
      p.color = Colors.white.withValues(alpha: (1 - (t - flash) / .25) * .8);
      canvas.drawRect(Rect.fromLTWH(b.x * u - u, sy((stack.length - 1) * _boxH) - u, b.w * u + 2 * u, _boxH * u + 2 * u), p);
    }
    // Le paquet en mouvement, avec son nœud.
    final m = moving;
    if (m != null) {
      final r = Rect.fromLTWH(m.x * u, sy(stack.length * _boxH), m.w * u, _boxH * u);
      // Guide vertical discret.
      p.color = Palette.cream.withValues(alpha: .12);
      canvas.drawRect(Rect.fromLTWH(r.left, r.bottom, u * .5, size.height), p);
      canvas.drawRect(Rect.fromLTWH(r.right - u * .5, r.bottom, u * .5, size.height), p);
      _paintGift(canvas, r, m.wrap, u, bow: true);
    }
    // Morceaux qui tombent.
    for (final d in debris) {
      final r = Rect.fromLTWH(d.x * u, sy(d.y), d.w * u, _boxH * u);
      canvas.save();
      canvas.translate(r.center.dx, r.center.dy);
      canvas.rotate(d.rot * .3);
      _paintGift(canvas, Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height), d.wrap, u);
      canvas.restore();
    }
    // Textes « PARFAIT ».
    for (final pop in pops) {
      final age = t - pop.born;
      final tp = TextPainter(
        text: TextSpan(
          text: px(pop.text),
          style: pixelTitle(u * 4.2, color: pop.color.withValues(alpha: (1 - age).clamp(0, 1))),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((size.width - tp.width) / 2, sy(pop.level * _boxH) - u * 10 - age * u * 10));
    }
  }

  @override
  bool shouldRepaint(_StackPainter old) => true;
}

/// Petite illustration de l'écran de mission : trois paquets sur Quentin endormi.
class _IntroArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 60;
    final base = Rect.fromLTWH(4 * u, size.height - 6 * u, 40 * u, 6 * u);
    _paintSleeper(canvas, base, u, 0);
    _paintGift(canvas, Rect.fromLTWH(10 * u, base.top - 6 * u, 26 * u, 6 * u), 0, u);
    _paintGift(canvas, Rect.fromLTWH(13 * u, base.top - 12 * u, 22 * u, 6 * u), 3, u);
    _paintGift(canvas, Rect.fromLTWH(14 * u, base.top - 18 * u, 18 * u, 6 * u), 1, u, bow: true);
  }

  @override
  bool shouldRepaint(_IntroArt old) => false;
}
