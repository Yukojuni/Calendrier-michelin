/// Compte à rebours du départ de Quentin, avec confettis et memes.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../movie/quentin_movie.dart';
import '../planning.dart';
import '../theme.dart';

class QuentinInfo {
  QuentinInfo._(this.index, this.days, this.start, this.end);

  static QuentinInfo? compute() {
    final i = kPeople.indexWhere((p) => p.name == 'Quentin');
    if (i < 0) return null;
    final days = kDates.where((d) => baseCode(d, i) != '-').toList();
    if (days.isEmpty) return null;
    final s = parseIso(days.first), e = parseIso(days.last);
    return QuentinInfo._(i, days, DateTime(s.year, s.month, s.day, 9), DateTime(e.year, e.month, e.day, 18));
  }

  final int index;
  final List<String> days;
  final DateTime start, end;

  Duration get left => end.difference(DateTime.now());
  int get daysLeft => max(0, left.inDays);
  int get workDaysLeft => days.where((d) => d.compareTo(isoDate(DateTime.now())) >= 0 && baseCode(d, index) == 'E').length;
  int get percent {
    final total = end.difference(start).inSeconds;
    final done = DateTime.now().difference(start).inSeconds;
    return (done / total * 100).clamp(0, 100).round();
  }
}

class QuentinCard extends StatefulWidget {
  const QuentinCard({super.key, required this.state, required this.info});

  final AppState state;
  final QuentinInfo info;

  @override
  State<QuentinCard> createState() => _QuentinCardState();
}

class _QuentinCardState extends State<QuentinCard> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _motivate() {
    widget.state.confetti.value++;
    openQuentinMovie(context);
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final left = info.left;
    final gone = left.isNegative;
    final s = max(0, left.inSeconds);
    String two(int v) => v.toString().padLeft(2, '0');

    final letter = Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
      decoration: BoxDecoration(
        color: Palette.cream,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [BoxShadow(color: Palette.nightDeep, offset: Offset(0, 6))],
      ),
      child: CustomPaint(
        painter: _LinesPainter(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('LETTRE AU PÈRE NOËL', style: label(12, color: Palette.redDeep)),
            const SizedBox(height: 10),
            Text(
              gone ? 'Le Père Noël a exaucé notre vœu : Quentin est parti.' : 'Cette année, on veut juste que Quentin parte le 29 janvier.',
              style: display(26, color: Palette.cocoa).copyWith(height: 1.15),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(gone ? '${(-left.inSeconds) ~/ 86400}' : '${s ~/ 86400}', style: display(60, color: Palette.redDeep).copyWith(height: 1)),
                    Text(
                      gone ? 'jours de liberté' : 'jours avant le départ',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Palette.cocoa),
                    ),
                  ],
                ),
                if (!gone)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${two((s ~/ 3600) % 24)} h ${two((s ~/ 60) % 60)} min ${two(s % 60)} s',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Palette.pine,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            const Text("Signé : toute l'équipe.\nSauf Quentin. Il dormait.", style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF5A4A35))),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _motivate,
              style: FilledButton.styleFrom(
                backgroundColor: Palette.night,
                foregroundColor: Palette.cream,
                minimumSize: const Size(0, 50),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              child: Text(gone ? 'Relancer la fête' : 'Besoin de motivation ?'),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.rotate(angle: -.02, child: letter),
          // Morceau de scotch.
          Positioned(
            top: -12,
            left: 0,
            right: 0,
            child: Center(
              child: Transform.rotate(angle: .05, child: Container(width: 84, height: 22, color: Palette.gold.withValues(alpha: .85))),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lignes de cahier sur la lettre.
class _LinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE8D9BC)
      ..strokeWidth = 1;
    for (double y = 28; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => false;
}
