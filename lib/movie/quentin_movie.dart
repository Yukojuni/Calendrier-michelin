/// « La reconstitution » : court-métrage en pixel art de l'accident de Quentin
/// (vendredi 27 novembre, 17 h, passage piéton à côté du Lidl), façon anime
/// japonais et effets Bollywood. Dessiné en direct, environ 70 secondes.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../games/pixel.dart';
import '../theme.dart';

const double _duration = 69;
const double _w = 192, _h = 108; // résolution logique du film (16:9)

class _Scene {
  const _Scene(this.start, this.end, [this.chapter]);

  final double start, end;
  final String? chapter;
}

const _scenes = [
  _Scene(0, 5),
  _Scene(5, 12, 'CHAPITRE 1 · LA SORTIE'),
  _Scene(12, 19, 'CHAPITRE 2 · LE PASSAGE PIÉTON'),
  _Scene(19, 25, 'CHAPITRE 3 · LE DOUTE'),
  _Scene(25, 34, "CHAPITRE 4 · L'IMPACT"),
  _Scene(34, 40, 'CHAPITRE 5 · LE BILAN'),
  _Scene(40, 50, 'CHAPITRE 6 · LE PAPI'),
  _Scene(50, 56, 'CHAPITRE 7 · LE DÉPART'),
  _Scene(56, 64, 'ÉPILOGUE · LUNDI'),
  _Scene(64, _duration),
];

class _Line {
  const _Line(this.start, this.end, this.text, [this.speaker]);

  final double start, end;
  final String text;

  /// Qui parle ; null pour le narrateur.
  final String? speaker;
}

const _lines = [
  _Line(0.4, 2.6, "D'après une histoire vraie."),
  _Line(2.6, 5, 'Vendredi 27 novembre, 17 h 02. Roanne.'),
  _Line(7, 11.6, "Enfin le week-end. 48 heures de sieste m'attendent.", 'Quentin'),
  _Line(13.5, 18.6, 'Passage piéton, à côté du Lidl. Un piéton a toujours la priorité. Il va s\'arrêter. Évidemment.', 'Quentin'),
  _Line(21.2, 24.8, 'Il... accélère ?!'),
  _Line(35, 39.6, 'Ma main saigne... et mon pied regarde vers l\'ouest.', 'Quentin'),
  _Line(41, 44.4, 'Oh là là, jeune homme ! On fait un petit constat à l\'amiable ?', 'Le papi'),
  _Line(44.5, 47.4, 'Un CONSTAT ?! Vous avez ACCÉLÉRÉ !', 'Quentin'),
  _Line(47.5, 49.9, "J'ai confondu avec le frein. Comme d'habitude.", 'Le papi'),
  _Line(51, 55.6, 'Pas de constat. Pas de témoin. Juste moi... et ma fierté.', 'Quentin'),
  _Line(57.5, 60.4, 'Lundi. Quentin est au bureau, tout en plâtre.'),
  _Line(60.5, 63.8, "Je ne peux plus aller en salle de sieste. Je ne peux plus plier les jambes.", 'Quentin'),
];

/// Ouvre le film en plein écran.
Future<void> openQuentinMovie(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const QuentinMovie()));

class QuentinMovie extends StatefulWidget {
  const QuentinMovie({super.key});

  @override
  State<QuentinMovie> createState() => _QuentinMovieState();
}

class _QuentinMovieState extends State<QuentinMovie> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 69000));
  final _cast = _Cast();

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() => setState(() => _c.isAnimating ? _c.stop() : (_c.isCompleted ? _c.forward(from: 0) : _c.forward()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(px('LA RECONSTITUTION'), style: pixelTitle(13, color: Palette.gold)),
                  ),
                  Text('Inspiré de faits réels', style: pixelBody(18, color: Colors.white70)),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: GestureDetector(
                    onTap: _toggle,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) {
                        final t = _c.value * _duration;
                        return LayoutBuilder(
                          builder: (context, box) {
                            final k = box.maxWidth / _w; // px écran par pixel du film
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRect(child: CustomPaint(painter: _MoviePainter(t, _cast))),
                                ..._overlays(t, k),
                                if (!_c.isAnimating)
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      color: Colors.black54,
                                      child: Icon(_c.isCompleted ? Icons.replay_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 44),
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value * _duration;
                String mmss(double s) => '${s ~/ 60}:${(s % 60).floor().toString().padLeft(2, '0')}';
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: _c.isAnimating ? 'Pause' : 'Lecture',
                        onPressed: _toggle,
                        icon: Icon(_c.isAnimating ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
                      ),
                      IconButton(
                        tooltip: 'Recommencer',
                        onPressed: () => setState(() => _c.forward(from: 0)),
                        icon: const Icon(Icons.replay_rounded, color: Colors.white),
                      ),
                      Expanded(
                        child: Slider(
                          value: _c.value,
                          activeColor: Palette.gold,
                          inactiveColor: Colors.white24,
                          onChanged: (v) {
                            final playing = _c.isAnimating;
                            _c.value = v;
                            if (playing) _c.forward();
                          },
                        ),
                      ),
                      Text('${mmss(t)} / ${mmss(_duration)}', style: pixelBody(18, color: Colors.white70)),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _overlays(double t, double k) {
    final out = <Widget>[];
    final scene = _scenes.lastWhere((s) => t >= s.start, orElse: () => _scenes.first);
    final lt = t - scene.start;
    // Carton de chapitre.
    if (scene.chapter != null && lt < 1.4) {
      out.add(
        Positioned(
          left: 0,
          right: 0,
          top: 8 * k,
          child: Opacity(
            opacity: lt < .2 ? lt / .2 : (lt > 1.1 ? (1.4 - lt) / .3 : 1),
            child: Container(
              color: Colors.black.withValues(alpha: .75),
              padding: EdgeInsets.symmetric(vertical: 4 * k),
              child: Text(
                px(scene.chapter!),
                textAlign: TextAlign.center,
                style: pixelTitle(5.5 * k, color: Palette.gold),
              ),
            ),
          ),
        ),
      );
    }
    // Dialogues et narration.
    for (final l in _lines) {
      if (t < l.start || t > l.end) continue;
      final shown = l.text.substring(0, ((t - l.start) * 32).floor().clamp(0, l.text.length));
      if (l.speaker == null) {
        final opening = t < 5;
        out.add(
          Positioned(
            left: 10 * k,
            right: 10 * k,
            top: opening ? 44 * k : 10 * k,
            child: Text(
              shown,
              textAlign: TextAlign.center,
              style: pixelBody((opening ? 9 : 7) * k, color: Colors.white).copyWith(
                shadows: const [Shadow(color: Colors.black, offset: Offset(2, 2))],
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        );
      } else {
        final angry = l.text.contains('CONSTAT ?!');
        out.add(
          Positioned(
            left: 8 * k,
            right: 8 * k,
            bottom: 9 * k,
            child: Container(
              padding: EdgeInsets.fromLTRB(5 * k, 3 * k, 5 * k, 3.5 * k),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .82),
                border: Border.all(color: angry ? Palette.red : Colors.white, width: max(2, .8 * k)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(px(l.speaker!.toUpperCase()), style: pixelTitle(3.6 * k, color: l.speaker == 'Quentin' ? Palette.gold : Palette.cyan)),
                  SizedBox(height: 1.5 * k),
                  Text(shown, style: pixelBody(7 * k, color: Colors.white)),
                ],
              ),
            ),
          ),
        );
      }
    }
    return out;
  }
}

// ---------------------------------------------------------------------------
// Acteurs
// ---------------------------------------------------------------------------

class _Cast {
  _Cast()
    : qFace = personSprite('Quentin'),
      papiFace = lookSprite(_papiLook),
      q0 = _body(kLooks['Quentin']!, 0),
      q1 = _body(kLooks['Quentin']!, 1),
      qHurt = _body(kLooks['Quentin']!, 0, hurt: true),
      qCast = _body(kLooks['Quentin']!, 0, cast: true),
      papi0 = _body(_papiLook, 0, pants: const Color(0xFF6B6B7A)),
      papi1 = _body(_papiLook, 1, pants: const Color(0xFF6B6B7A));

  final Sprite qFace, papiFace, q0, q1, qHurt, qCast, papi0, papi1;

  static const _papiLook = Look(
    hair: Hair.short,
    hairColor: Color(0xFFDADADA),
    skin: Color(0xFFEBC0A0),
    top: Top.jacket,
    topColor: Color(0xFFB59B6B),
    glasses: true,
  );
}

const _torso = [
  '...TTTTSSTTTT...',
  '..TTTTCttCTTTT..',
  '.STTTTTttTTTTTS.',
  '.STTTWTTTTTWTTS.',
  '.STTTTTTTTTTTTS.',
  '..TTTTTWTTTTTT..',
  '..JJJJJJJJJJJJ..',
];

const _legs = [
  ['...JJJJ..JJJJ...', '...JJJJ..JJJJ...', '...JJJ....JJJ...', '...JJJ....JJJ...', '...KKKK...KKKK..', '..KKKKK...KKKKK.'],
  ['..JJJJ....JJJJ..', '..JJJ......JJJ..', '.JJJ........JJJ.', '.JJJ........JJJ.', 'KKKK........KKKK', 'KKKK........KKKK'],
];

const _legsHurt = ['...JJJJ..JJJJ...', '...JJJJ..JJJJ...', '...JJJ....JJJ...', '...JJJ....JJJJ..', '...KKKK.....JKKK', '..KKKKK.....KKKK'];

/// Corps entier (16 × 25) : la tête du personnage et un corps en pixels.
Sprite _body(Look look, int frame, {bool hurt = false, bool cast = false, Color pants = const Color(0xFF34528A)}) {
  final head = lookSprite(look);
  var rows = [...head.rows.sublist(0, 12), ..._torso, ...(hurt || cast ? _legsHurt : _legs[frame])];
  if (hurt) {
    // Main droite (à gauche à l'écran) bandée et rouge.
    rows[16] = '.R${rows[16].substring(2)}';
    rows[15] = '.W${rows[15].substring(2)}';
  }
  if (cast) {
    // Tout le corps dans le plâtre, et un bandage sur le front.
    rows = [
      for (var y = 0; y < rows.length; y++)
        y < 12 ? (y == 3 ? rows[y].replaceAll(RegExp('[Hh]'), 'W') : rows[y]) : rows[y].replaceAll(RegExp('[TtJSKCW]'), y.isEven ? 'W' : 'w'),
    ];
  }
  return Sprite(rows, {
    ...head.palette,
    'J': pants,
    'K': const Color(0xFF2A1A12),
    'W': const Color(0xFFF4F4F4),
    'w': const Color(0xFFD8D8E0),
    'R': const Color(0xFFE02020),
  });
}

const _car = Sprite(
  [
    '..........oooooooooooooo................',
    '.........oBBBBGGGGGBBBBBo...............',
    '........oBBBBGGGGGGGBBBBBo..............',
    '.......oBBBBBGGPGGGGGBBBBBo.............',
    'oooooooBBBBBBBBBBBBBBBBBBBBoooooooooooo.',
    'oBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBYYo',
    'oBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBYYo',
    'obbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbo',
    'oRBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBo',
    'oBBBBBoooooBBBBBBBBBBBBBBBBBoooooBBBBBBo',
    '.ooooowwwwwoooooooooooooooooowwwwwooooo.',
    '.....wwgggww................wwgggww.....',
    '.....wwgggww................wwgggww.....',
    '......wwwww..................wwwww......',
  ],
  {
    'o': Color(0xFF1A120C),
    'B': Color(0xFFD8C9A3),
    'b': Color(0xFFB8A57A),
    'G': Color(0xFF7FB8D8),
    'P': Color(0xFFDADADA),
    'Y': Color(0xFFFFE27A),
    'R': Color(0xFFE02020),
    'w': Color(0xFF111111),
    'g': Color(0xFF8A8A8A),
  },
);

// ---------------------------------------------------------------------------
// Mise en scène
// ---------------------------------------------------------------------------

class _MoviePainter extends CustomPainter {
  _MoviePainter(this.t, this.cast);

  final double t;
  final _Cast cast;

  late Canvas c;
  late double u;
  late Offset o;

  void rect(num x, num y, num w, num h, Color col) => c.drawRect(
    Rect.fromLTWH(o.dx + x * u, o.dy + y * u, w * u + .5, h * u + .5),
    Paint()
      ..color = col
      ..isAntiAlias = false,
  );

  void sprite(Sprite s, num x, num y, {double scale = 1, bool flip = false, double rot = 0, double opacity = 1, Map<String, Color>? override}) {
    final w = s.width * scale, h = s.height * scale;
    c.save();
    c.translate(o.dx + (x + w / 2) * u, o.dy + (y + h / 2) * u);
    if (rot != 0) c.rotate(rot);
    if (flip) c.scale(-1, 1);
    s.paint(c, Offset(-w * u / 2, -h * u / 2), scale * u, opacity: opacity, override: override);
    c.restore();
  }

  void text(String s, num x, num y, double size, Color color, {bool center = true, Color shadow = Colors.black, double rot = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: px(s),
        style: pixelTitle(size * u, color: color).copyWith(
          shadows: [Shadow(color: shadow, offset: Offset(u * .8, u * .8))],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    c.save();
    c.translate(o.dx + x * u, o.dy + y * u);
    if (rot != 0) c.rotate(rot);
    tp.paint(c, center ? Offset(-tp.width / 2, -tp.height / 2) : Offset.zero);
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    u = size.width / _w;
    o = Offset.zero;
    rect(0, 0, _w, _h, Colors.black);
    final i = _scenes.lastIndexWhere((s) => t >= s.start);
    final s = _scenes[max(0, i)];
    final lt = t - s.start;
    // Secousses de caméra.
    final shake = _shake(t);
    o = Offset(shake.dx * u, shake.dy * u);
    switch (max(0, i)) {
      case 0:
        _opening(lt);
      case 1:
        _exit(lt);
      case 2:
        _crossing(lt);
      case 3:
        _doubt(lt);
      case 4:
        _impact(lt);
      case 5:
        _damage(lt);
      case 6:
        _papi(lt);
      case 7:
        _leaving(lt);
      case 8:
        _monday(lt);
      default:
        _end(lt);
    }
    o = Offset.zero;
    // Bandes noires de cinéma.
    rect(0, 0, _w, 6, Colors.black);
    rect(0, _h - 6, _w, 6, Colors.black);
  }

  Offset _shake(double t) {
    double amp = 0;
    if (t > 27.2 && t < 27.9) amp = 3;
    if (t > 33 && t < 33.6) amp = 2.5;
    if (t > 44.5 && t < 47.4) amp = .8;
    if (amp == 0) return Offset.zero;
    final f = (t * 40).floor();
    return Offset((f.isEven ? 1 : -1) * amp, (f % 3 == 0 ? 1 : -1) * amp * .5);
  }

  // --- Décors ---------------------------------------------------------------

  void _sky({double warm = 1}) {
    const bands = [Color(0xFF2B1B4A), Color(0xFF4A2B5E), Color(0xFF7A3A60), Color(0xFFB5524F), Color(0xFFE08A4A), Color(0xFFF2B544)];
    for (var k = 0; k < bands.length; k++) {
      rect(0, k * 11, _w, 11, Color.lerp(bands[k], const Color(0xFF1A1030), 1 - warm)!);
    }
    // Soleil couchant rayé.
    final sun = Paint()..color = const Color(0xFFFFD27A).withValues(alpha: warm);
    c.drawCircle(o + Offset(150 * u, 56 * u), 14 * u, sun);
    for (var y = 52; y < 72; y += 4) {
      rect(130, y, 40, 1, const Color(0xFFE08A4A));
    }
  }

  void _street({bool crosswalk = false}) {
    rect(0, 66, _w, 6, const Color(0xFF8A8A9A)); // trottoir
    rect(0, 72, _w, 30, const Color(0xFF3A3A48)); // route
    for (var x = 0; x < _w; x += 24) {
      rect(x + 4, 86, 12, 1.5, const Color(0xFFE8E8E8));
    }
    if (crosswalk) {
      rect(84, 72, 34, 30, const Color(0xFF3A3A48));
      for (var y = 73; y < 101; y += 5) {
        rect(86, y, 30, 3, const Color(0xFFF4F4F4));
      }
    }
  }

  void _lamp(num x) {
    rect(x, 30, 2, 36, const Color(0xFF1A1A24));
    rect(x - 4, 30, 8, 2, const Color(0xFF1A1A24));
    rect(x - 4, 32, 4, 2, const Color(0xFFFFE27A));
  }

  void _factory() {
    rect(4, 26, 92, 40, const Color(0xFF5A5F70));
    rect(4, 26, 92, 3, const Color(0xFF3A3F50));
    rect(70, 8, 8, 20, const Color(0xFF4A4F60)); // cheminée
    for (var x = 10; x < 90; x += 12) {
      for (var y = 34; y < 56; y += 10) {
        rect(x, y, 7, 5, const Color(0xFF8FC0E0));
      }
    }
    rect(40, 52, 14, 14, const Color(0xFF2A2F3A)); // porte
    rect(14, 14, 50, 9, const Color(0xFF13305E));
    text('MICHELIN ROANNE', 39, 18.5, 3.2, Colors.white);
  }

  void _shop() {
    rect(20, 30, 80, 36, const Color(0xFFE8E2D0));
    rect(20, 30, 80, 8, const Color(0xFF2E6B4F));
    text('SUPERMARCHÉ', 60, 34, 3.4, Colors.white);
    for (var x = 26; x < 96; x += 16) {
      rect(x, 44, 12, 18, const Color(0xFF8FC0E0));
    }
  }

  void _quentin(Sprite s, num x, num y, {bool flip = false, double rot = 0, double scale = 1}) => sprite(s, x, y, flip: flip, rot: rot, scale: scale);

  void _speedLines(num cx, num cy, Color color, {int count = 28, double seed = 0}) {
    final p = Paint()
      ..color = color
      ..strokeWidth = u;
    for (var k = 0; k < count; k++) {
      final a = k / count * 2 * pi + seed;
      final r0 = 26 + ((k * 7) % 11);
      final r1 = 140.0;
      c.drawLine(o + Offset((cx + cos(a) * r0) * u, (cy + sin(a) * r0) * u), o + Offset((cx + cos(a) * r1) * u, (cy + sin(a) * r1) * u), p);
    }
  }

  void _sparkles(double lt, {int count = 18, Color color = Palette.gold}) {
    for (var k = 0; k < count; k++) {
      final x = (k * 37 + lt * 20 * (k.isEven ? 1 : -1)) % _w;
      final y = (k * 23 + lt * 12) % (_h - 12) + 6;
      final on = ((lt * 6 + k) % 2) < 1;
      if (!on) continue;
      rect(x, y, 1, 3, color);
      rect(x - 1, y + 1, 3, 1, color);
    }
  }

  // --- Scènes ---------------------------------------------------------------

  void _opening(double lt) {
    rect(0, 0, _w, _h, Colors.black);
  }

  void _exit(double lt) {
    _sky();
    _factory();
    _lamp(120);
    _street();
    final x = 40 + lt * 12;
    _quentin((lt * 4).floor().isEven ? cast.q0 : cast.q1, x, 41 + ((lt * 4).floor().isEven ? 0 : -1));
  }

  void _crossing(double lt) {
    _sky();
    _shop();
    _lamp(150);
    _street(crosswalk: true);
    // Quentin arrive au bord du passage, puis s'engage.
    final x = min(92.0, 60 + lt * 9);
    final walking = x < 92 || lt > 5;
    final qx = lt > 5 ? 92 + (lt - 5) * 3 : x;
    _quentin(walking && (lt * 4).floor().isEven ? cast.q1 : cast.q0, qx, 47);
    // La voiture, au loin, qui approche doucement.
    sprite(_car, -40 + lt * 6, 60, scale: .8);
  }

  void _doubt(double lt) {
    if (lt < 2) {
      // Gros plan sur les yeux de Quentin (cadrage anime).
      rect(0, 0, _w, _h, const Color(0xFF1A1030));
      _speedLines(96, 54, const Color(0x33FFFFFF), seed: lt);
      c.save();
      c.clipRect(Rect.fromLTWH(o.dx, o.dy + 30 * u, _w * u, 40 * u));
      sprite(cast.qFace, 96 - 8 * 9, 54 - 6.5 * 9, scale: 9);
      c.restore();
      rect(0, 29, _w, 1, Colors.white);
      rect(0, 70, _w, 1, Colors.white);
      // Goutte de sueur.
      rect(150, 34 + lt * 6, 3, 5, const Color(0xFF8FD8FF));
      text('!?', 30, 84, 9, Palette.gold);
    } else if (lt < 4) {
      // Gros plan sur les pédales.
      final l = lt - 2;
      rect(0, 0, _w, _h, const Color(0xFF15121C));
      _speedLines(130, 60, const Color(0x22FFFFFF), seed: l * 3);
      rect(40, 50, 30, 10, const Color(0xFF555566));
      text('FREIN', 55, 66, 3.6, Colors.white70);
      rect(110, 40, 22, 26, const Color(0xFF777788));
      text('ACCÉLÉRATEUR', 121, 72, 3.6, Palette.red);
      // La chaussure du papi qui écrase la mauvaise pédale.
      final press = min(1.0, l * 3);
      rect(100, 14 + press * 22, 40, 14, const Color(0xFF3A2A1A));
      rect(98, 24 + press * 22, 44, 5, const Color(0xFF1A120C));
      if (l > .3) text('VROOOM', 60 + sin(l * 40) * 2, 26, 9, Palette.red, rot: -.15);
    } else {
      // Les phares foncent sur la caméra.
      final l = lt - 4;
      rect(0, 0, _w, _h, Colors.black);
      _speedLines(96, 54, Colors.white24, count: 40, seed: l * 5);
      final r = 6 + l * 18;
      final glow = Paint()..color = const Color(0xFFFFE27A);
      c.drawCircle(o + Offset((96 - r * 1.4) * u, 56 * u), r * u, glow);
      c.drawCircle(o + Offset((96 + r * 1.4) * u, 56 * u), r * u, glow);
    }
  }

  void _impact(double lt) {
    if (lt < 1) {
      // Arrêt sur image : Quentin saute, la voiture est là.
      _sky(warm: .7);
      _street(crosswalk: true);
      sprite(_car, 40, 70);
      _quentin(cast.q1, 96, 34 - lt * 6, rot: -.2);
      _speedLines(104, 46, const Color(0x55FFFFFF), seed: 1);
      text('SAUTE !', 150, 22, 7, Colors.white);
    } else if (lt < 2.2) {
      // Triple zoom façon Bollywood.
      final k = ((lt - 1) / .4).floor().clamp(0, 2);
      const bgs = [Color(0xFFFF4FA3), Color(0xFFF2B544), Color(0xFF4CAF7A)];
      rect(0, 0, _w, _h, bgs[k]);
      // Rayons de soleil qui tournent.
      final p = Paint()..color = Colors.white.withValues(alpha: .25);
      for (var r = 0; r < 12; r++) {
        final a = r / 12 * 2 * pi + lt * 2;
        final path = Path()
          ..moveTo(o.dx + 96 * u, o.dy + 54 * u)
          ..lineTo(o.dx + (96 + cos(a) * 200) * u, o.dy + (54 + sin(a) * 200) * u)
          ..lineTo(o.dx + (96 + cos(a + .2) * 200) * u, o.dy + (54 + sin(a + .2) * 200) * u)
          ..close();
        c.drawPath(path, p);
      }
      final sc = 2.5 + k * 1.2;
      sprite(cast.qFace, 96 - 8 * sc, 56 - 9 * sc, scale: sc);
      text('NAAAN!', 96, 18, 8 + k * 3.0, Colors.white, shadow: Colors.black);
    } else if (lt < 2.7) {
      // Image d'impact inversée (anime).
      rect(0, 0, _w, _h, Colors.white);
      sprite(
        _car,
        40,
        70,
        override: const {
          'o': Colors.black,
          'B': Colors.black,
          'b': Colors.black,
          'G': Colors.black,
          'P': Colors.black,
          'Y': Colors.black,
          'R': Colors.black,
          'w': Colors.black,
          'g': Colors.black,
        },
      );
      final black = {for (final k in cast.q1.palette.keys) k: Colors.black};
      _quentin(cast.q1, 92, 30, rot: -.6);
      sprite(cast.q1, 92, 30, rot: -.6, override: black);
      text('DON!!', 140, 30, 14, Palette.red, shadow: Colors.black);
    } else if (lt < 8) {
      // Vol plané au ralenti, avec paillettes.
      final l = lt - 2.7;
      _sky(warm: 1);
      _street();
      _sparkles(l, count: 26);
      _sparkles(l + 3, count: 14, color: const Color(0xFFFF8FC0));
      final p = l / 5.3;
      final x = 70 + p * 100;
      final y = 60 - sin(p * pi) * 46;
      _quentin(cast.q1, x - 8, y - 12, rot: l * 1.6);
      sprite(_car, -10 + l * 2, 62, scale: .7);
      text('RALENTI X10', 36, 14, 4.5, Colors.white);
    } else {
      // Atterrissage.
      final l = lt - 8;
      _sky(warm: .8);
      _street();
      _quentin(cast.q0, 150, 54 + min(1, l * 4) * 4, rot: pi / 2);
      for (var k = 0; k < 8; k++) {
        rect(140 + k * 4 + l * 10 * (k.isEven ? 1 : -1), 70 - l * 12 - (k % 3) * 2, 2, 2, const Color(0xFFBFB5A2));
      }
      text('BOUM', 150, 30, 9, Palette.gold);
    }
  }

  void _damage(double lt) {
    _sky(warm: .6);
    _street(crosswalk: true);
    final wobble = sin(lt * 5) * .08;
    // Plan rapproché : Quentin en double taille.
    _quentin(cast.qHurt, 80, 10, rot: wobble, scale: 2);
    // Main bandée qui saigne (gouttes qui tombent).
    rect(80, 39, 6, 6, Palette.red);
    rect(81, 40, 4, 1, const Color(0xFFF4F4F4));
    for (var k = 0; k < 3; k++) {
      rect(82 + k * 2, 46 + ((lt * 18 + k * 7) % 16), 1, 2, Palette.red);
    }
    // Pied complètement tordu, pointé vers l'extérieur.
    rect(112, 56, 10, 4, const Color(0xFF2A1A12));
    rect(120, 54, 3, 3, const Color(0xFF2A1A12));
    // Flèches et étiquettes.
    rect(56, 42, 22, 1, Palette.red);
    text('MAIN EN SANG', 36, 42, 3.4, Palette.red);
    rect(124, 58, 14, 1, Palette.gold);
    text("PIED À L'OUEST", 160, 58, 3.4, Palette.gold);
    // Petite boussole : le pied pointe vers l'ouest.
    final pc = o + Offset(160 * u, 40 * u);
    c.drawCircle(pc, 9 * u, Paint()..color = Colors.white);
    c.drawCircle(
      pc,
      9 * u,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = u,
    );
    text('O', 153, 40, 3, Colors.black, shadow: Colors.white);
    final needle = Paint()
      ..color = Palette.red
      ..strokeWidth = 1.5 * u;
    final a = pi + sin(lt * 3) * .2;
    c.drawLine(pc, pc + Offset(cos(a) * 7 * u, sin(a) * 7 * u), needle);
  }

  void _papi(double lt) {
    _sky(warm: .5);
    _shop();
    _street(crosswalk: true);
    sprite(_car, 4, 58);
    final angry = lt > 4.5 && lt < 7.4;
    if (angry) {
      // Flammes de colère derrière Quentin.
      for (var k = 0; k < 9; k++) {
        final h = 14 + ((k * 7 + (lt * 20).floor()) % 12);
        rect(128 + k * 4, 70 - h, 3, h, k.isEven ? Palette.red : Palette.orange);
      }
    }
    final px0 = min(96.0, 40 + lt * 14);
    _quentin((lt * 3).floor().isEven || px0 >= 96 ? cast.papi0 : cast.papi1, px0, 47);
    _quentin(cast.qHurt, 132, 47, flip: true);
    if (angry) {
      // Veine de colère façon anime.
      rect(150, 46, 2, 6, Palette.red);
      rect(148, 48, 6, 2, Palette.red);
      text('!!', 128, 38, 6, Palette.red);
    }
  }

  void _leaving(double lt) {
    _sky(warm: 1);
    _street();
    _sparkles(lt, count: 10, color: const Color(0xFFFF8FC0));
    // Vent : traits horizontaux.
    for (var k = 0; k < 7; k++) {
      final x = (k * 41 - lt * 60) % _w;
      rect(x < 0 ? x + _w : x, 20 + k * 9, 14, 1, const Color(0x55FFFFFF));
    }
    final limp = (lt * 2.5).floor().isEven;
    _quentin(cast.qHurt, 40 + lt * 18, 47 + (limp ? 0 : 2), rot: limp ? .06 : -.08);
    sprite(_car, -30, 74, scale: .7);
  }

  void _monday(double lt) {
    rect(0, 0, _w, _h, const Color(0xFFD8D2C0));
    rect(0, 70, _w, 32, const Color(0xFF8A7A62));
    rect(120, 14, 50, 30, const Color(0xFF8FC0E0));
    rect(144, 14, 2, 30, const Color(0xFFD8D2C0));
    text('MICHELIN · OPEN SPACE', 145, 52, 3.4, const Color(0xFF13305E), shadow: Colors.white);
    // Bureau et écran Excel.
    rect(30, 64, 110, 6, const Color(0xFF5A4030));
    rect(78, 34, 40, 28, const Color(0xFF1A1A24));
    rect(80, 36, 36, 22, Colors.white);
    for (var x = 80; x < 116; x += 6) {
      rect(x, 36, .5, 22, const Color(0xFF4CAF7A));
    }
    for (var y = 36; y < 58; y += 4) {
      rect(80, y, 36, .5, const Color(0xFF4CAF7A));
    }
    rect(80, 36, 36, 3, const Color(0xFF2E7D4F));
    text('FEUILLE2', 98, 55, 2.6, Colors.black, shadow: Colors.white);
    rect(96, 62, 4, 2, const Color(0xFF1A1A24));
    // Quentin tout en plâtre, qui tape d'un doigt.
    _quentin(cast.qCast, 44, 24, scale: 1.6);
    if ((lt * 3).floor().isEven) rect(68, 58, 3, 2, const Color(0xFFF4F4F4));
    text('TAP', 74, 50, 3, Colors.black, shadow: Colors.white);
  }

  void _end(double lt) {
    rect(0, 0, _w, _h, Colors.black);
    _sparkles(lt, count: 16);
    text('FIN', 96, 40, 16, Palette.gold);
    if (lt > .8) text("INSPIRÉ DE FAITS RÉELS. AUCUN PAPI N'A ÉTÉ BLESSÉ.", 96, 64, 2.8, Colors.white);
    if (lt > 1.6) text('LE PIED DE QUENTIN, SI.', 96, 72, 2.8, Palette.red);
  }

  @override
  bool shouldRepaint(_MoviePainter old) => old.t != t;
}
