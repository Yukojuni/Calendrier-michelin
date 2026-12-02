/// Écran du calendrier de l'Avent et fiche d'une case ouverte.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_state.dart';
import '../planning.dart';
import '../theme.dart';
import '../ui/noel.dart';
import 'advent.dart';

const _weekdays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];

String adventLabel(int day) => '${_weekdays[DateTime(kAdventYear, 12, day).weekday - 1]} $day décembre';

class AdventPage extends StatefulWidget {
  const AdventPage({super.key, required this.state});

  final AppState state;

  @override
  State<AdventPage> createState() => _AdventPageState();
}

class _AdventPageState extends State<AdventPage> {
  static const _key = 'gdc-advent-open';
  Set<int> _opened = {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _opened = {...?p.getStringList(_key)?.map(int.parse)});
    });
  }

  int get _today => adventToday(DateTime.now());

  bool _isOpen(int day) => day < _today || _opened.contains(day);

  Future<void> _tap(int day) async {
    if (day > _today) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Patience : cette case s\'ouvre le $day décembre.')));
      return;
    }
    if (!_opened.contains(day)) {
      setState(() => _opened = {..._opened, day});
      widget.state.confetti.value++;
      try {
        final p = await SharedPreferences.getInstance();
        await p.setStringList(_key, _opened.map((d) => '$d').toList());
      } catch (_) {}
    }
    if (mounted) showAdventCase(context, widget.state, day);
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: SnowFall(count: 28)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
                  children: [
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: "Retour à l'accueil",
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Palette.nightDeep,
                            foregroundColor: Palette.cream,
                            minimumSize: const Size(44, 44),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 10),
                        Text('DÉCEMBRE 2026', style: label(13)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text("Le calendrier de l'", style: display(40, color: Palette.cream)),
                        const Sticker('Avent', size: 36, color: Palette.redDeep, ink: Palette.cream),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Une case par jour. Chacune lit le planning : qui est au bureau, à l\'école, en télétravail ou en congé. Et en tire une conclusion.',
                      style: TextStyle(fontSize: 15, height: 1.45, color: Color(0xFFE6DCC8)),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, c) {
                        final cols = c.maxWidth >= 600 ? 6 : 4;
                        return GridView.count(
                          crossAxisCount: cols,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: .86,
                          children: [for (var d = 1; d <= 24; d++) _Door(day: d, today: today, open: _isOpen(d), onTap: () => _tap(d))],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: const [
                        _Key(color: Palette.cream, border: Palette.gold, text: 'Déjà ouverte'),
                        _Key(color: Palette.redDeep, text: 'À ouvrir le jour venu'),
                        _Key(color: Palette.pine, text: 'Week-end'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (today >= 1 && today <= 24)
                      FilledButton(
                        onPressed: () => _tap(today),
                        style: FilledButton.styleFrom(
                          backgroundColor: Palette.gold,
                          foregroundColor: Palette.night,
                          minimumSize: const Size(0, 52),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        child: Text('Ouvrir la case du $today décembre'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.text, this.border});

  final Color color;
  final Color? border;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: border == null ? null : Border.all(color: border!, width: 2),
        ),
      ),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontSize: 12, color: Color(0xFFCFC4AE))),
    ],
  );
}

class _Door extends StatefulWidget {
  const _Door({required this.day, required this.today, required this.open, required this.onTap});

  final int day, today;
  final bool open;
  final VoidCallback onTap;

  @override
  State<_Door> createState() => _DoorState();
}

class _DoorState extends State<_Door> with SingleTickerProviderStateMixin {
  late final AnimationController _wiggle = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    if (widget.day == widget.today && !widget.open) _wiggle.repeat();
  }

  @override
  void didUpdateWidget(_Door old) {
    super.didUpdateWidget(old);
    if (widget.open) _wiggle.stop();
  }

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.day;
    final weekend = DateTime(kAdventYear, 12, d).weekday >= 6;
    final isToday = d == widget.today;
    final c = adventCase(d, const {});
    final Widget content;
    if (widget.open) {
      content = Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Palette.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Palette.gold, width: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$d', style: display(20, color: Palette.redDeep)),
            const Spacer(),
            Text(
              c.gift,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Palette.cocoa, height: 1.2),
            ),
          ],
        ),
      );
    } else {
      final bg = d == 24
          ? Palette.gold
          : weekend
          ? Palette.pine
          : (d % 3 == 0 ? const Color(0xFFB82A1A) : Palette.redDeep);
      final ink = d == 24 ? Palette.night : Palette.cream;
      content = Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            const BoxShadow(color: Color(0x47000000), offset: Offset(0, 5)),
            if (isToday) BoxShadow(color: Palette.gold.withValues(alpha: .8), blurRadius: 20),
          ],
          border: isToday ? Border.all(color: Palette.cream, width: 3) : null,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: CustomPaint(painter: _DashedBorder(ink.withValues(alpha: .5))),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$d', style: display(d == 24 ? 32 : 28, color: ink)),
                  Text(
                    (isToday
                            ? "aujourd'hui"
                            : d == 24
                            ? 'réveillon'
                            : weekend
                            ? 'week-end'
                            : 'déc.')
                        .toUpperCase(),
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: .5, color: ink.withValues(alpha: .85)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Semantics(
      button: true,
      label: widget.open ? 'Case du $d décembre, ouverte : ${c.gift}' : 'Case du $d décembre${d > widget.today ? ', pas encore ouvrable' : ''}',
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedBuilder(
          animation: _wiggle,
          builder: (context, child) {
            final t = _wiggle.value;
            final a = t > .8
                ? (t < .84
                      ? -.07
                      : t < .88
                      ? .07
                      : t < .92
                      ? -.035
                      : 0.0)
                : 0.0;
            return Transform.rotate(angle: a, child: child);
          },
          child: content,
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(11)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}

/// Fiche d'une case ouverte.
Future<void> showAdventCase(BuildContext context, AppState state, int day) {
  final c = adventCase(day, state.overrides);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        decoration: BoxDecoration(
          color: Palette.cream,
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [BoxShadow(color: Palette.nightDeep, offset: Offset(0, 6))],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Palette.redDeep, borderRadius: BorderRadius.circular(14)),
                    child: Text('$day', style: display(28, color: Palette.cream)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CADEAU DU JOUR', style: label(11.5, color: Palette.redDeep)),
                        Text(adventLabel(day), style: const TextStyle(fontSize: 13, color: Color(0xFF5A4A35))),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(c.gift, style: display(28, color: Palette.cocoa)),
              const SizedBox(height: 10),
              Text(c.text, style: const TextStyle(fontSize: 15.5, height: 1.45, color: Color(0xFF3A3226))),
              if (c.office.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(color: Palette.creamDim, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("À L'ATELIER CE JOUR-LÀ", style: label(11, color: Palette.pine)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final n in c.office)
                            if (kPeople.where((p) => p.name == n).firstOrNull case final p?) SantaAvatar(p, size: 40),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (c.challenge != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Palette.redDeep, width: 2),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Défi', style: display(20, color: Palette.redDeep)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(c.challenge!, style: const TextStyle(fontSize: 14.5, height: 1.4, color: Palette.cocoa)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  autofocus: true,
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.night,
                    foregroundColor: Palette.cream,
                    minimumSize: const Size(0, 50),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  child: const Text('Refermer la case'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
