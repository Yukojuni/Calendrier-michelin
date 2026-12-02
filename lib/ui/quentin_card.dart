/// Compte à rebours du départ de Quentin, avec confettis et memes.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_state.dart';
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
    showDialog<void>(context: context, builder: (_) => MemeDialog(state: widget.state, info: widget.info));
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('LETTRE AU PÈRE NOËL', style: label(12, color: Palette.redDeep)),
          const SizedBox(height: 10),
          Text(
            gone ? 'Le Père Noël a exaucé notre vœu : Quentin est parti.' : 'Cette année, on veut juste que Quentin parte le 29 janvier.',
            style: display(26, color: Palette.cocoa).copyWith(height: 1.15),
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 16, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.end, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(gone ? '${(-left.inSeconds) ~/ 86400}' : '${s ~/ 86400}', style: display(60, color: Palette.redDeep).copyWith(height: 1)),
              Text(gone ? 'jours de liberté' : 'jours avant le départ', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Palette.cocoa)),
            ]),
            if (!gone)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${two((s ~/ 3600) % 24)} h ${two((s ~/ 60) % 60)} min ${two(s % 60)} s',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Palette.pine, fontFeatures: [FontFeature.tabularFigures()])),
              ),
          ]),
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
        ]),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Stack(clipBehavior: Clip.none, children: [
        Transform.rotate(angle: -.02, child: letter),
        // Morceau de scotch.
        Positioned(
          top: -12,
          left: 0,
          right: 0,
          child: Center(child: Transform.rotate(angle: .05, child: Container(width: 84, height: 22, color: Palette.gold.withValues(alpha: .85)))),
        ),
      ]),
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

class _Meme {
  const _Meme.macro(this.top, this.bottom) : quote = null, source = null, image = null;
  const _Meme.quote(this.quote, this.source) : top = null, bottom = null, image = null;
  const _Meme.image(this.image) : top = null, bottom = null, quote = null, source = null;

  final String? top, bottom, quote, source;

  /// Image seule, sans texte.
  final String? image;
}

/// Surprises cachées : l'une d'elles sort environ 1 fois sur 8.
const _hidden = [_Meme.image('assets/memes/sam.jpg')];

List<_Meme> _memes(QuentinInfo q) {
  final n = q.daysLeft, w = q.workDaysLeft, pct = q.percent;
  return [
    _Meme.macro('Plus que $n jours', 'On ne compte pas. Enfin si.'),
    const _Meme.macro('One does not simply', 'partir avant le 29 janvier'),
    const _Meme.macro('Quand tu vois le compte à rebours', "et que c'est ton prénom dessus"),
    const _Meme.macro("J'ai pas dit qu'on était pressés", "j'ai juste mis un compteur à la seconde"),
    const _Meme.macro('Stage : 3 mois', "Patience de l'équipe : 2 semaines"),
    _Meme.macro('Il revient lundi ?', w > 0 ? 'Oui. Encore $w fois.' : 'Non. Plus jamais.'),
    const _Meme.quote("Courage, c'est bientôt fini.", "L'équipe, solidaire"),
    _Meme.quote('Plus que $w jour${w > 1 ? 's' : ''} au bureau avec lui. Respirez.', 'Conseil bien-être'),
    const _Meme.quote('Le pot de départ est déjà budgété.', 'Le service compta, très investi'),
    _Meme.quote('Stage de Quentin : chargement… $pct %', 'Merci de ne pas fermer la page'),
    const _Meme.quote("Rappel : on l'aime bien quand même. Un peu.", 'La direction'),
    const _Meme.quote('La salle est réservée pour le 29 au soir. Juste au cas où.', 'Logistique'),
    const _Meme.quote('Chaque seconde compte. Littéralement, regardez le compteur.', 'Le compteur'),
  ];
}

class MemeDialog extends StatefulWidget {
  const MemeDialog({super.key, required this.state, required this.info});

  final AppState state;
  final QuentinInfo info;

  @override
  State<MemeDialog> createState() => _MemeDialogState();
}

class _MemeDialogState extends State<MemeDialog> {
  static int _last = -1;
  final _random = Random();
  late _Meme _meme = _pick();

  _Meme _pick() {
    if (_random.nextInt(8) == 0 && _last > -2) {
      final k = _random.nextInt(_hidden.length);
      _last = -2 - k;
      return _hidden[k];
    }
    final list = _memes(widget.info);
    int k;
    do {
      k = _random.nextInt(list.length);
    } while (k == _last && list.length > 1);
    _last = k;
    return list[k];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final photo = kPeople[widget.info.index].photo;
    final m = _meme;
    return Dialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (m.image != null)
              ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(m.image!, fit: BoxFit.cover))
            else if (m.quote != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                decoration: BoxDecoration(color: Palette.accent, borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  Text(m.quote!, textAlign: TextAlign.center, style: display(26, weight: FontWeight.w800, color: Palette.accentInk)),
                  const SizedBox(height: 10),
                  Text(m.source!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Palette.accentInk.withValues(alpha: .7))),
                ]),
              )
            else
              AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(fit: StackFit.expand, children: [
                    if (photo != null) Image.asset(photo, fit: BoxFit.cover) else Container(color: Colors.black87),
                    Positioned(left: 8, right: 8, top: 10, child: _MemeText(m.top!)),
                    Positioned(left: 8, right: 8, bottom: 10, child: _MemeText(m.bottom!)),
                  ]),
                ),
              ),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
              const SizedBox(width: 8),
              FilledButton(
                autofocus: true,
                onPressed: () {
                  widget.state.confetti.value++;
                  setState(() => _meme = _pick());
                },
                child: const Text('Encore !'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Texte de meme : capitales blanches cerclées de noir.
class _MemeText extends StatelessWidget {
  const _MemeText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.anton(fontSize: 28, height: 1.05);
    final t = text.toUpperCase();
    return Stack(children: [
      Text(t,
          textAlign: TextAlign.center,
          style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 5
                ..strokeJoin = StrokeJoin.round
                ..color = Colors.black)),
      Text(t, textAlign: TextAlign.center, style: style.copyWith(color: Colors.white)),
    ]);
  }
}
