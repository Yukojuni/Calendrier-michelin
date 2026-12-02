/// Décor de Noël : neige qui tombe, guirlande de boules, bonnets de Père Noël, stickers.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// Flocons qui tombent en boucle.
class SnowFall extends StatefulWidget {
  const SnowFall({super.key, this.count = 34});

  final int count;

  @override
  State<SnowFall> createState() => _SnowFallState();
}

class _SnowFallState extends State<SnowFall> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) _c.stop();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(painter: _SnowPainter(_c.value, widget.count), size: Size.infinite),
        ),
      ),
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.t, this.count);

  final double t;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (var i = 0; i < count; i++) {
      final r = 1.5 + ((i * 7) % 5) / 2;
      final speed = .6 + ((i * 11) % 7) / 10; // tours par cycle
      final phase = ((i * 17) % 13) / 13;
      final y = ((t * speed + phase) % 1) * (size.height + 20) - 10;
      final x = ((i * 53) % 100) / 100 * size.width + sin((t * 6 + i) * pi) * 10;
      p.color = Palette.cream.withValues(alpha: .35 + ((i * 13) % 6) / 10);
      canvas.drawCircle(Offset(x, y), r, p);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => old.t != t;
}

/// Guirlande de boules qui se balancent, en haut d'un bloc.
class Garland extends StatefulWidget {
  const Garland({super.key, this.height = 70});

  final double height;

  @override
  State<Garland> createState() => _GarlandState();
}

class _GarlandState extends State<Garland> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) _c.stop();
    return IgnorePointer(
      child: SizedBox(
        height: widget.height,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(painter: _GarlandPainter(_c.value), size: Size.infinite),
        ),
      ),
    );
  }
}

class _GarlandPainter extends CustomPainter {
  _GarlandPainter(this.t);

  final double t;
  static const _colors = [Palette.red, Palette.gold, Palette.cream, Palette.pine];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final wire = Path()
      ..moveTo(-10, 6)
      ..quadraticBezierTo(w * .25, 44, w * .5, 18)
      ..quadraticBezierTo(w * .75, -6, w + 10, 8);
    canvas.drawPath(
      wire,
      Paint()
        ..color = Palette.pine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final n = max(5, (w / 56).floor());
    for (var i = 0; i < n; i++) {
      final x = (i + .5) * w / n;
      final top = 10 + sin(i * 1.3) * 6 + 8;
      final string = 14.0 + (i * 9) % 22;
      final angle = (t * 2 - 1) * .16 * (i.isEven ? 1 : -1);
      canvas.save();
      canvas.translate(x, top);
      canvas.rotate(angle);
      canvas.drawLine(
        Offset.zero,
        Offset(0, string),
        Paint()
          ..color = Palette.gold
          ..strokeWidth = 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, string + 2), width: 6, height: 5), const Radius.circular(2)),
        Paint()..color = Palette.gold,
      );
      final c = Offset(0, string + 15);
      canvas.drawCircle(c, 11, Paint()..color = _colors[i % _colors.length]);
      canvas.drawCircle(c.translate(-3, -3), 4, Paint()..color = Colors.white.withValues(alpha: .25));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_GarlandPainter old) => old.t != t;
}

/// Bonnet de Père Noël, à poser au-dessus d'un avatar.
class SantaHat extends StatelessWidget {
  const SantaHat({super.key, this.width = 40, this.color = Palette.red});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(width, width * 34 / 40), painter: _HatPainter(color));
}

class _HatPainter extends CustomPainter {
  _HatPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 34);
    const ink = Color(0xFF1A120C);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final cone = Path()
      ..moveTo(6, 26)
      ..cubicTo(8, 10, 22, 4, 32, 8)
      ..cubicTo(36, 10, 38, 16, 38, 22)
      ..lineTo(34, 20)
      ..cubicTo(33, 15, 30, 12, 27, 12)
      ..cubicTo(29, 16, 30, 20, 30, 20)
      ..close();
    canvas.drawPath(cone, Paint()..color = color);
    canvas.drawPath(cone, stroke);
    final band = RRect.fromRectAndRadius(const Rect.fromLTWH(2, 22, 34, 8), const Radius.circular(4));
    canvas.drawRRect(band, Paint()..color = Palette.cream);
    canvas.drawRRect(band, stroke);
    canvas.drawCircle(const Offset(37, 22), 4, Paint()..color = Palette.cream);
    canvas.drawCircle(const Offset(37, 22), 4, stroke);
  }

  @override
  bool shouldRepaint(_HatPainter old) => old.color != color;
}

/// Photo ronde avec un bonnet de Père Noël, et le prénom dessous.
class SantaAvatar extends StatelessWidget {
  const SantaAvatar(
    this.person, {
    super.key,
    this.size = 50,
    this.ring = Palette.night,
    this.hat = Palette.red,
    this.showName = true,
    this.nameColor,
  });

  final Person person;
  final double size;
  final Color ring, hat;
  final bool showName;
  final Color? nameColor;

  @override
  Widget build(BuildContext context) {
    final photo = person.photo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size + 8,
          height: size + 10,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 4,
                top: 10,
                child: Container(
                  width: size,
                  height: size,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ring, width: 3),
                    color: Palette.creamDim,
                  ),
                  child: photo == null
                      ? Center(
                          child: Text(person.initial, style: display(size * .4, color: Palette.night)),
                        )
                      : Image.asset(photo, fit: BoxFit.cover),
                ),
              ),
              Positioned(
                left: -4,
                top: -6,
                child: Transform.rotate(
                  angle: -.3,
                  child: SantaHat(width: size * .8, color: hat),
                ),
              ),
            ],
          ),
        ),
        if (showName) ...[
          const SizedBox(height: 3),
          Text(
            person.name,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: nameColor ?? Palette.cocoa),
          ),
        ],
      ],
    );
  }
}

/// Étiquette dorée légèrement penchée.
class Sticker extends StatelessWidget {
  const Sticker(this.text, {super.key, this.size = 40, this.color = Palette.gold, this.ink = Palette.night, this.angle = -.06});

  final String text;
  final double size;
  final Color color, ink;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      padding: EdgeInsets.fromLTRB(size * .28, size * .02, size * .28, size * .14),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: display(size, color: ink)),
    ),
  );
}
