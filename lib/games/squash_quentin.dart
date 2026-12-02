/// Mini-jeu « Écrase Quentin » (pixel art, Noël) : Quentin dort dans les paquets cadeaux
/// et en sort la tête comme un diable en boîte. Il faut l'écraser, sans toucher les lutins.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app_state.dart';
import '../planning.dart';
import '../theme.dart';
import 'game_ui.dart';
import 'lore.dart';
import 'pixel.dart';
import 'score_store.dart';

enum _Kind { quentin, golden, decoy }

class _Slot {
  _Slot(this.kind, this.person, this.born, this.life);

  final _Kind kind;
  final int person;
  final double born, life;
  double? hitAt;
}

class _Floater {
  _Floater(this.slot, this.text, this.color, this.born);

  final int slot;
  final String text;
  final Color color;
  final double born;
}

enum _Phase { story, intro, countdown, playing, over }

const _red = Color(0xFFFF4D4D);

class SquashQuentinGame extends StatefulWidget {
  const SquashQuentinGame({super.key, required this.state});

  final AppState state;

  @override
  State<SquashQuentinGame> createState() => _SquashQuentinGameState();
}

class _SquashQuentinGameState extends State<SquashQuentinGame> with SingleTickerProviderStateMixin {
  static const _countdown = 3.0, _duration = 30.0, _windows = 9;

  late final Ticker _ticker = createTicker(_tick);
  final _random = Random();
  late final int _quentin = kPeople.indexWhere((p) => p.name == 'Quentin');
  late final List<int> _others = [
    for (var i = 0; i < kPeople.length; i++)
      if (i != _quentin) i,
  ];
  late final Map<int, Sprite> _sprites = {for (var i = 0; i < kPeople.length; i++) i: personSprite(kPeople[i].name)};

  _Phase _phase = _Phase.story;
  ({String speaker, String text, double born})? _radio;
  int _radioIdx = 0;
  double _t = 0; // secondes depuis le début du décompte
  List<_Slot?> _slots = List.filled(_windows, null);
  final List<_Floater> _floaters = [];
  double _nextSpawn = 0, _shakeUntil = -1, _lastGolden = -10;
  int _score = 0, _combo = 0, _caught = 0, _wrong = 0, _escaped = 0;

  double get _g => _t - _countdown; // temps de jeu

  @override
  void initState() {
    super.initState();
    // L'histoire ne s'affiche d'elle-même que la première fois.
    storySeen(Games.squash).then((seen) {
      if (seen && mounted && _phase == _Phase.story) setState(() => _phase = _Phase.intro);
    });
  }

  void _storyDone() {
    markStorySeen(Games.squash);
    setState(() => _phase = _Phase.intro);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _phase = _Phase.countdown;
      _t = 0;
      _slots = List.filled(_windows, null);
      _floaters.clear();
      _nextSpawn = .3;
      _shakeUntil = -1;
      _lastGolden = -10;
      _score = _combo = _caught = _wrong = _escaped = 0;
      _radio = null;
      _radioIdx = 0;
    });
    _ticker
      ..stop()
      ..start();
  }

  void _tick(Duration elapsed) {
    _t = elapsed.inMicroseconds / 1e6;
    if (_phase == _Phase.countdown && _t >= _countdown) _phase = _Phase.playing;
    if (_phase == _Phase.playing) {
      final g = _g;
      if (g >= _duration) {
        _phase = _Phase.over;
        _ticker.stop();
      } else {
        _update(g);
      }
    }
    _floaters.removeWhere((f) => _g - f.born > .8);
    setState(() {});
  }

  void _update(double g) {
    if (_radioIdx < kSquashRadio.length && g >= kSquashRadio[_radioIdx].$1) {
      final (_, speaker, text) = kSquashRadio[_radioIdx++];
      _radio = (speaker: speaker, text: text, born: _t);
    }
    final d = g / _duration; // difficulté 0 → 1
    for (var k = 0; k < _windows; k++) {
      final s = _slots[k];
      if (s == null) continue;
      if (s.hitAt != null) {
        if (g - s.hitAt! > .55) _slots[k] = null;
      } else if (g > s.born + s.life) {
        if (s.kind != _Kind.decoy) {
          _combo = 0;
          _escaped++;
        }
        _slots[k] = null;
      }
    }
    if (g >= _nextSpawn) {
      _spawn(g, d);
      if (d > .45 && _random.nextDouble() < .35) _spawn(g, d);
      final interval = .85 - .45 * d;
      _nextSpawn = g + interval * (.7 + _random.nextDouble() * .6);
    }
  }

  void _spawn(double g, double d) {
    final free = [
      for (var k = 0; k < _windows; k++)
        if (_slots[k] == null) k,
    ];
    if (free.isEmpty) return;
    final k = free[_random.nextInt(free.length)];
    final roll = _random.nextDouble();
    final life = 1.25 - .6 * d;
    if (roll < .08 && g - _lastGolden > 6) {
      _lastGolden = g;
      _slots[k] = _Slot(_Kind.golden, _quentin, g, life * .75);
    } else if (roll < .35 + .1 * d && _others.isNotEmpty) {
      _slots[k] = _Slot(_Kind.decoy, _others[_random.nextInt(_others.length)], g, life);
    } else {
      _slots[k] = _Slot(_Kind.quentin, _quentin, g, life);
    }
  }

  int get _multiplier => min(5, 1 + _combo ~/ 3);

  void _tap(int k) {
    if (_phase != _Phase.playing) return;
    final s = _slots[k];
    if (s == null || s.hitAt != null) return;
    final g = _g;
    s.hitAt = g;
    switch (s.kind) {
      case _Kind.quentin:
      case _Kind.golden:
        _combo++;
        _caught++;
        final pts = (s.kind == _Kind.golden ? 50 : 10) * _multiplier;
        _score += pts;
        _floaters.add(_Floater(k, s.kind == _Kind.golden ? 'HO HO HO\n+$pts' : '+$pts', Palette.yellow, g));
      case _Kind.decoy:
        _combo = 0;
        _wrong++;
        _score = max(0, _score - 15);
        _shakeUntil = g + .3;
        _floaters.add(_Floater(k, 'PAS ${kPeople[s.person].name.toUpperCase()} !\n-15', _red, g));
    }
  }

  String get _rank {
    if (_score >= 450) return 'Lutin en chef';
    if (_score >= 250) return 'Casse-noisette professionnel';
    if (_score >= 100) return 'Lutin du papier cadeau';
    return "Lutin en période d'essai";
  }

  @override
  Widget build(BuildContext context) {
    final left = (_duration - max(0, _g)).clamp(0, _duration);
    final hud = Row(
      children: [
        Expanded(
          child: HudChip(label: 'Score', value: '$_score', color: Palette.yellow),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HudChip(label: 'Temps', value: '${left.ceil()}', color: Palette.cyan),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HudChip(label: 'Combo', value: 'x$_multiplier', color: Palette.pink),
        ),
      ],
    );

    // Secousse par pas de 4 px, pour rester dans le style.
    final shake = _g < _shakeUntil ? ((_t * 30).floor().isEven ? 4.0 : -4.0) : 0.0;

    return GameScaffold(
      title: 'ÉCRASE QUENTIN',
      hud: hud,
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Transform.translate(offset: Offset(shake, 0), child: _building()),
            ),
          ),
          if (_phase == _Phase.countdown || (_phase == _Phase.playing && _g < .6)) CountdownText(remaining: _countdown - _t),
          if (_phase == _Phase.playing && _radio != null && _t - _radio!.born < 2.8) LoreBanner(text: _radio!.text, speaker: _radio!.speaker),
          if (_phase == _Phase.story) StoryOverlay(title: 'ÉCRASE QUENTIN', lines: kStories[Games.squash]!, onDone: _storyDone),
          if (_phase == _Phase.intro) _intro(),
          if (_phase == _Phase.over)
            Positioned.fill(
              child: GameOverPanel(
                state: widget.state,
                game: Games.squash,
                score: _score,
                rank: _rank,
                detail:
                    '$_caught Quentin écrasé${_caught > 1 ? 's' : ''}, $_escaped rendormi${_escaped > 1 ? 's' : ''} dans son paquet, '
                    '$_wrong lutin${_wrong > 1 ? 's' : ''} aplati${_wrong > 1 ? 's' : ''} par erreur.',
                epilogue: squashEpilogue(_score),
                onReplay: _start,
              ),
            ),
        ],
      ),
    );
  }

  Widget _building() => CustomPaint(
    painter: _FacadePainter(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Palette.red,
              border: Border.all(color: Palette.cream, width: 3),
            ),
            child: Text(
              px("ATELIER DU PÈRE NOËL · ROANNE"),
              textAlign: TextAlign.center,
              style: pixelTitle(9, color: Palette.cream),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                const gap = 12.0;
                final w = (c.maxWidth - 2 * gap) / 3;
                final h = min((c.maxHeight - 2 * gap) / 3, w * 1.1);
                final top0 = (c.maxHeight - (3 * h + 2 * gap)) / 2;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var k = 0; k < _windows; k++)
                      Positioned(
                        left: (k % 3) * (w + gap),
                        top: top0 + (k ~/ 3) * (h + gap),
                        width: w,
                        height: h,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (_) => _tap(k),
                          child: CustomPaint(painter: _WindowPainter(_windowState(k))),
                        ),
                      ),
                    for (final f in _floaters)
                      Positioned(
                        left: (f.slot % 3) * (w + gap) - 30,
                        width: w + 60,
                        top: top0 + (f.slot ~/ 3) * (h + gap) + h * .25 - ((_g - f.born) * 10).floor() * 6,
                        child: IgnorePointer(
                          child: Text(
                            px(f.text),
                            textAlign: TextAlign.center,
                            style: pixelTitle(12, color: f.color),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border.all(color: Palette.gold, width: 3),
            ),
            child: Text(px('LIVRAISON LE 29 JANVIER'), style: pixelTitle(8, color: Palette.gold)),
          ),
        ],
      ),
    ),
  );

  _WindowState _windowState(int k) {
    final s = _slots[k];
    if (s == null) return _WindowState(wrap: k);
    final g = _g;
    final age = g - s.born;
    final leaving = s.hitAt != null ? (g - s.hitAt!) / .55 : (age - (s.life - .15)) / .15;
    final rise = (min(1.0, age / .15) * (1 - leaving.clamp(0.0, 1.0))).clamp(0.0, 1.0);
    return _WindowState(
      wrap: k,
      sprite: _sprites[s.person],
      rise: s.hitAt != null ? 1 : rise,
      golden: s.kind == _Kind.golden,
      decoy: s.kind == _Kind.decoy,
      hit: s.hitAt == null ? null : (s.kind == _Kind.decoy ? _red : Palette.yellow),
      squash: s.hitAt == null || s.kind == _Kind.decoy ? 0 : ((g - s.hitAt!) / .15).clamp(0.0, 1.0),
    );
  }

  Widget _intro() => Positioned.fill(
    child: Container(
      color: Colors.black.withValues(alpha: .75),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: PixelBox(
          border: Palette.cyan,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('MISSION', style: pixelTitle(12, color: Palette.cyan)),
              const SizedBox(height: 8),
              Text(px('ÉCRASE QUENTIN\nDANS SON PAQUET'), textAlign: TextAlign.center, style: pixelTitle(16)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF13452F),
                      border: Border.all(color: Palette.yellow, width: 3),
                    ),
                    child: const PixelAvatar('Quentin', size: 80),
                  ),
                  const SizedBox(width: 14),
                  Text('TA\nCIBLE', style: pixelTitle(14, color: Palette.yellow)),
                ],
              ),
              const SizedBox(height: 16),
              const _Rule(color: Palette.yellow, text: 'Écrase Quentin quand il sort la tête : +10 points.'),
              const _Rule(color: Palette.pink, text: 'Enchaîne sans le rater : combo jusqu\'à x5.'),
              const _Rule(color: Palette.cream, text: 'Quentin en bonnet de Père Noël : 50 points.'),
              const _Rule(color: _red, text: 'Pas les lutins au bonnet vert : -15 et combo perdu.'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: PixelButton(label: 'HISTOIRE', color: const Color(0xFF6E8F7C), onPressed: () => setState(() => _phase = _Phase.story)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: PixelButton(label: 'JOUER  30 S', autofocus: true, onPressed: _start),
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

class _WindowState {
  const _WindowState({this.wrap = 0, this.sprite, this.rise = 0, this.golden = false, this.decoy = false, this.hit, this.squash = 0});

  final int wrap;
  final Sprite? sprite;
  final double rise;
  final bool golden, decoy;
  final Color? hit;

  /// 0 → 1 : progression de l'écrasement après un coup.
  final double squash;
}

/// Un paquet cadeau : le couvercle se soulève et quelqu'un sort la tête.
class _WindowPainter extends CustomPainter {
  _WindowPainter(this.s);

  final _WindowState s;

  static const _wraps = [(Palette.red, Palette.gold), (Palette.gold, Palette.red), (Palette.cream, Palette.red), (Palette.mint, Palette.cream)];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = max(2.0, (size.width / 22).floorToDouble());
    final p = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color c) {
      p.color = c;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    final (wrap, ribbon) = _wraps[s.wrap % _wraps.length];
    final bw = (size.width * .78 / unit).floor() * unit;
    final bx = ((size.width - bw) / 2 / unit).round() * unit;
    final bh = (size.height * .42 / unit).floor() * unit;
    final by = size.height - bh - unit;
    // Ombre dans la neige.
    box(bx - unit, size.height - unit, bw + 2 * unit, unit, const Color(0x55000000));

    final sprite = s.sprite;
    final spriteW = sprite == null ? 0.0 : sprite.width * unit, spriteH = sprite == null ? 0.0 : sprite.height * unit;
    final x = ((size.width - spriteW) / 2 / unit).round() * unit;
    final lift = ((s.rise * spriteH * .8) / unit).round() * unit;
    final y = by - lift + unit;

    if (sprite != null && s.rise > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, -size.height, size.width, by + size.height));
      // Écrasé : le personnage est aplati contre le paquet.
      final sq = 1 - .65 * s.squash.clamp(0.0, 1.0);
      canvas.translate(0, by);
      canvas.scale(1, sq);
      canvas.translate(0, -by);
      sprite.paint(canvas, Offset(x, y), unit, override: s.golden ? const {'T': Palette.red, 't': Color(0xFF9E2418), 'C': Palette.cream} : null);
      if (s.golden) santaHatSprite.paint(canvas, Offset(x + 2 * unit, y - 4 * unit), unit);
      if (s.decoy) elfHatSprite.paint(canvas, Offset(x + 2 * unit, y - 4 * unit), unit);
      canvas.restore();
    }

    // Couvercle : posé sur le paquet, ou sur la tête de celui qui sort.
    final lidY = sprite != null && s.rise > 0 && s.squash == 0 ? min(by - 2 * unit, y - 6 * unit) : by - 2 * unit;
    final lidTilt = sprite != null && s.rise > 0 ? unit * 2 : 0.0;
    canvas.save();
    canvas.translate(bx + bw / 2, lidY);
    if (lidTilt > 0) canvas.rotate(-.18);
    box(-bw / 2 - unit, 0, bw + 2 * unit, 3 * unit, wrap);
    box(-bw / 2 - unit, 2 * unit, bw + 2 * unit, unit, const Color(0x33000000));
    box(-unit * 1.5, 0, unit * 3, 3 * unit, ribbon);
    // Nœud.
    box(-unit * 4, -2 * unit, unit * 3, 2 * unit, ribbon);
    box(unit, -2 * unit, unit * 3, 2 * unit, ribbon);
    box(-unit, -unit, unit * 2, unit, _dark(ribbon));
    canvas.restore();

    // Corps du paquet.
    box(bx, by, bw, bh, wrap);
    box(bx, by + bh - unit * 2, bw, unit * 2, const Color(0x33000000));
    box(bx + bw / 2 - unit * 1.5, by, unit * 3, bh, ribbon);
    box(bx, by + bh / 2 - unit, bw, unit * 2, ribbon);
    // Petits motifs.
    for (var k = 0; k < 4; k++) {
      final dx = bx + unit * 2 + (k.isEven ? 0 : bw - unit * 5);
      final dy = by + unit * 2 + (k < 2 ? 0 : bh / 2 + unit * 2);
      box(dx, dy, unit, unit, Colors.white.withValues(alpha: .7));
    }

    if (s.hit != null && sprite != null) {
      final cx = size.width / 2, cy = by - spriteH * .3;
      if (s.hit == _red) {
        // Grand X rouge : mauvais lutin.
        for (var i = -3; i <= 3; i++) {
          box(cx + i * unit, cy + i * unit, unit * 1.6, unit * 1.6, _red);
          box(cx + i * unit, cy - i * unit, unit * 1.6, unit * 1.6, _red);
        }
      } else {
        // Étoiles qui tournent autour de la tête écrasée.
        for (var k = 0; k < 5; k++) {
          final a = k / 5 * 2 * pi + s.squash * 4;
          final sx = cx + cos(a) * unit * 7, sy = by - unit * 2 + sin(a) * unit * 2;
          box(sx, sy - unit, unit, unit * 3, Palette.gold);
          box(sx - unit, sy, unit * 3, unit, Palette.gold);
        }
      }
      // Le maillet (en sucre d'orge) qui frappe.
      if (s.squash < .6) {
        final mx = cx - unit * 6, my = y - unit * 7 + s.squash * spriteH * .4;
        for (var k = 0; k < 12; k++) {
          box(mx + k * unit, my, unit, unit * 5, k % 4 < 2 ? Palette.red : Palette.cream);
        }
        for (var k = 0; k < 8; k++) {
          box(mx + unit * 5, my - unit * 8 + k * unit, unit * 2, unit, k.isEven ? Palette.red : Palette.cream);
        }
      }
    }
  }

  static Color _dark(Color c) => Color.lerp(c, Colors.black, .3)!;

  @override
  bool shouldRepaint(_WindowPainter old) => true;
}

/// Fond : nuit d'hiver, neige au sol, flocons et guirlande.
class _FacadePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    p.color = Palette.nightDeep;
    canvas.drawRect(Offset.zero & size, p);
    // Flocons fixes, en pixels.
    p.color = Palette.cream.withValues(alpha: .35);
    for (var k = 0; k < 60; k++) {
      final x = (k * 97 % 1000) / 1000 * size.width, y = (k * 61 % 1000) / 1000 * size.height;
      canvas.drawRect(Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), 3, 3), p);
    }
    // Sol enneigé.
    p.color = Palette.cream;
    canvas.drawRect(Rect.fromLTWH(0, size.height - 18, size.width, 18), p);
    p.color = const Color(0xFFD9CFBC);
    for (var x = 0.0; x < size.width; x += 16) {
      canvas.drawRect(Rect.fromLTWH(x, size.height - 22 + (x % 32 == 0 ? 0 : 2), 12, 4), p);
    }
    // Guirlande d'ampoules en haut.
    const bulbs = [Palette.red, Palette.gold, Palette.mint, Palette.cream];
    for (var k = 0; k * 22.0 < size.width; k++) {
      p.color = Palette.pine;
      canvas.drawRect(Rect.fromLTWH(k * 22.0, 4, 22, 2), p);
      p.color = bulbs[k % 4];
      canvas.drawRect(Rect.fromLTWH(k * 22.0 + 8, 7, 6, 8), p);
    }
    p
      ..color = Palette.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRect((Offset.zero & size).deflate(2), p);
  }

  @override
  bool shouldRepaint(_FacadePainter old) => false;
}
