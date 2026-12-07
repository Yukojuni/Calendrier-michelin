/// Haut de l'accueil en mode Noël : guirlande, neige, titre, qui est où aujourd'hui,
/// et accès à la case du jour du calendrier de l'Avent.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../advent/advent.dart';
import '../advent/advent_page.dart' show adventLabel;
import '../app_state.dart';
import '../planning.dart';
import '../theme.dart';
import 'noel.dart';
import 'overview.dart' show capitalize;

class NoelHero extends StatelessWidget {
  const NoelHero({super.key, required this.state, required this.onAdvent});

  final AppState state;
  final VoidCallback onAdvent;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final xmas = DateTime(kAdventYear, 12, 25);
    final daysToXmas = DateTime(now.year, now.month, now.day).difference(xmas).inDays * -1;
    final chip = daysToXmas > 0 ? 'J-$daysToXmas. Tiens bon.' : daysToXmas == 0 ? 'Joyeux Noël !' : 'Bonne année !';

    final title = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('NOËL 2026 · ROANNE', style: label(13))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Palette.redDeep, borderRadius: BorderRadius.circular(99)),
          child: Text(chip, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Palette.cream)),
        ),
      ]),
      const SizedBox(height: 20),
      Text('Le Guide', style: display(46, color: Palette.cream)),
      const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Sticker('des congés', size: 40)),
      Text('de Noël', style: display(46, color: Palette.cream)),
      const SizedBox(height: 12),
      const Text(
        "Qui est à l'atelier, qui est au Pôle Nord, et qui a déjà rangé son cerveau pour les vacances.",
        style: TextStyle(fontSize: 16, height: 1.45, color: Color(0xFFE6DCC8)),
      ),
    ]);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 860;
      final today = _TodayCard(state: state);
      final cta = _AdventButton(onTap: onAdvent);
      return Stack(children: [
        const Positioned.fill(child: SnowFall()),
        const Positioned(left: -16, right: -16, top: -24, child: Garland()),
        Padding(
          padding: const EdgeInsets.only(top: 66),
          child: wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [title, const SizedBox(height: 22), cta])),
                  const SizedBox(width: 24),
                  Expanded(child: today),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [title, const SizedBox(height: 22), today, const SizedBox(height: 18), cta]),
        ),
      ]);
    });
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final day = referenceDay(state.today);
    final isToday = day == state.today;
    final office = <int>[], school = <int>[], away = <int>[];
    var ferie = false;
    for (var i = 0; i < kPeople.length; i++) {
      final c = effectiveCode(day, i, state.overrides);
      if (c == '-') continue;
      if (c == 'F') ferie = true;
      if (kAtWork.contains(c)) {
        office.add(i);
      } else if (kAtSchool.contains(c)) {
        school.add(i);
      } else if (kAway.contains(c)) {
        away.add(i);
      }
    }
    final d = parseIso(day);
    final advent = d.year == kAdventYear && d.month == 12 && d.day <= 24 ? adventCase(d.day, state.overrides) : null;
    final bubble = ferie ? 'Jour férié : tout le monde se repose.' : advent?.short ?? '${office.length} à l\'atelier aujourd\'hui. Le reste au chaud.';

    Widget group(String title, Color color, List<int> people, Color ring, Color hat) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title.toUpperCase(), style: label(11.5, color: color))),
            Text('${people.length}', style: display(22, color: color)),
          ]),
          const SizedBox(height: 6),
          if (people.isEmpty)
            const Text('Personne.', style: TextStyle(fontSize: 13, color: Color(0xFF7A6A55)))
          else
            Wrap(spacing: 8, runSpacing: 6, children: [for (final i in people) SantaAvatar(kPeople[i], size: 46, ring: ring, hat: hat)]),
        ]);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Palette.cream,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Palette.nightDeep, offset: Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Text(isToday ? "Aujourd'hui" : 'Prochain jour ouvré', style: display(26, color: Palette.cocoa))),
          Text(DateFormat('EEEE d MMM').format(d), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF8E2014))),
        ]),
        const SizedBox(height: 14),
        if (ferie)
          const Text('Jour férié : le Père Noël a fermé l\'atelier.', style: TextStyle(color: Palette.cocoa))
        else ...[
          group("À l'atelier · au bureau", Palette.pine, office, Palette.night, Palette.red),
          const SizedBox(height: 12),
          group("Formation au Pôle Nord · à l'école", const Color(0xFF8A5A0B), school, Palette.gold, Palette.pine),
          if (away.isNotEmpty) ...[
            const SizedBox(height: 12),
            group('Déjà sous le sapin · congé, télétravail', Palette.redDeep, away, Palette.red, Palette.red),
          ],
        ],
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(
              color: Palette.night,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Text(capitalize(bubble), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Palette.cream, height: 1.3)),
          ),
        ),
        if (!ferie && advent != null && advent.giver != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
            decoration: BoxDecoration(
              color: Palette.gold,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.coffee_rounded, color: Palette.night, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(isToday ? "QUI RÉGALE AUJOURD'HUI" : 'QUI RÉGALE', style: label(10.5, color: Palette.night)),
                  Text('${advent.gift}.', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Palette.night, height: 1.3)),
                  if (adventNextTreat(advent.day, state.overrides) case final next?) ...[
                    const SizedBox(height: 6),
                    Text('À PRÉVOIR POUR ${adventLabel(next.day).toUpperCase()}', style: label(10.5, color: Palette.night)),
                    Text('${next.gift}.', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Palette.night, height: 1.3)),
                  ],
                ]),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _AdventButton extends StatelessWidget {
  const _AdventButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final day = adventToday(DateTime.now());
    final (title, sub) = switch (day) {
      0 => ("Le calendrier de l'Avent", 'Il ouvre le 1er décembre.'),
      25 => ('Revois les 24 cases', 'Le calendrier de cette année, en entier.'),
      _ => ('Ouvre la case du jour', 'Elle change selon qui est là.'),
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Palette.redDeep,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0xFF7A1A0E), offset: Offset(0, 6))],
          ),
          child: Row(children: [
            SizedBox(width: 74, height: 74, child: CustomPaint(painter: _GiftPainter('${day >= 1 && day <= 24 ? day : 24}'))),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text("CALENDRIER DE L'AVENT", style: label(12, color: const Color(0xFFFFD9A0))),
                Text(title, style: display(26, color: Palette.cream)),
                const SizedBox(height: 4),
                Text(sub, style: const TextStyle(fontSize: 13, color: Color(0xFFFFE7D6))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Petit paquet cadeau avec le numéro du jour.
class _GiftPainter extends CustomPainter {
  _GiftPainter(this.number);

  final String number;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(4, h - 50, w - 8, 50), const Radius.circular(8));
    canvas.drawRRect(box, Paint()..color = Palette.cream);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, h - 60, w, 16), const Radius.circular(6)), Paint()..color = Palette.gold);
    canvas.drawRect(Rect.fromLTWH(w / 2 - 7, h - 60, 14, 60), Paint()..color = Palette.red);
    final bow = Paint()..color = Palette.gold;
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2 - 12, h - 66), width: 22, height: 14), bow);
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2 + 12, h - 66), width: 22, height: 14), bow);
    final tp = TextPainter(text: TextSpan(text: number, style: display(22, color: Palette.night)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(w / 2 - tp.width / 2, h - 38));
  }

  @override
  bool shouldRepaint(_GiftPainter old) => old.number != number;
}
