/// Lore des mini-jeux : histoires d'introduction, messages en cours de partie,
/// épilogues et fiches personnages de l'équipe.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../planning.dart';
import '../theme.dart';
import 'pixel.dart';
import 'score_store.dart';

// ---------------------------------------------------------------------------
// Fiches personnages
// ---------------------------------------------------------------------------

class Bio {
  const Bio(this.title, this.text, this.speed, this.stealth, this.motivation);

  final String title, text;
  final int speed, stealth, motivation; // de 1 à 5
}

const Map<String, Bio> kBios = {
  'Quentin': Bio('Le Stagiaire de la prép',
      "Stagiaire à la prép. Officiellement : des Excel. En vrai : abonné à la salle de sieste. Pouvoir spécial : disparaître dès qu'une tâche arrive. Libération prévue le 29 janvier.", 2, 5, 1),
  'Lucas': Bio('Le Data Scientist',
      'Digital, data science. Partage le bureau des goats avec Tom. Fait parler les données et défend LFI à chaque pause café. Adversaire favori : Samuel.', 4, 2, 5),
  'Tom': Bio('Le Sauveur des 4000', "Data & IA, même bureau que Lucas. Un jour, il a sauvé 4000 pneus. Personne ne l'a oublié. Surtout pas lui.", 4, 3, 4),
  'Opaline': Bio('La Voix de la com', "Communication. Maîtrise tous les messages du site, sauf un : arrêter de parler de son mec.", 3, 1, 4),
  'Jenny': Bio("L'Organisatrice", "Personne ne sait vraiment quel est son poste. Mais tout ce qui est organisé à Roanne, c'est elle.", 4, 5, 5),
  'Samuel': Bio('Le Prisonnier des moules',
      "Service des moules de pneus, coincé dans le plus petit bureau du site, sans mission connue. Très à droite, allergique à l'extrême gauche : chaque café avec Lucas finit en débat.", 1, 4, 3),
  'Romain': Bio("Le Boss de l'OV", "Manager à l'OV, Marseillais. Tout est « le meilleur du monde », et rien n'est jamais en retard : c'est « tranquille ».", 3, 2, 4),
};

/// Ouvre les fiches personnages de l'équipe.
Future<void> showCharacterSheets(BuildContext context) => showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .8),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
          child: PixelBox(
            border: Palette.yellow,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(px('SÉLECTION DES PERSONNAGES'), textAlign: TextAlign.center, style: pixelTitle(13, color: Palette.yellow)),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(spacing: 12, runSpacing: 12, children: [
                    for (final p in kPeople)
                      if (kBios[p.name] case final bio?) _CharacterCard(name: p.name, school: p.school, bio: bio),
                  ]),
                ),
              ),
              const SizedBox(height: 14),
              PixelButton(label: 'FERMER', autofocus: true, onPressed: () => Navigator.of(context).pop()),
            ]),
          ),
        ),
      ),
    );

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({required this.name, required this.school, required this.bio});

  final String name, school;
  final Bio bio;

  @override
  Widget build(BuildContext context) => Container(
        width: 320,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Palette.cyan, width: 3)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(4),
            color: const Color(0xFF13452F),
            child: PixelAvatar(name, size: 64),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(px(name.toUpperCase()), style: pixelTitle(11, color: Palette.yellow)),
              const SizedBox(height: 4),
              Text(px(bio.title.toUpperCase()), style: pixelTitle(7, color: Palette.pink)),
              Text(school, style: pixelBody(17, color: const Color(0xFFCFC4AE))),
              const SizedBox(height: 4),
              Text(bio.text, style: pixelBody(18)),
              const SizedBox(height: 6),
              _Stat('VITESSE', bio.speed, Palette.cyan),
              _Stat('DISCRETION', bio.stealth, Palette.violet),
              _Stat('MOTIVATION', bio.motivation, Palette.orange),
            ]),
          ),
        ]),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label $value sur 5',
        child: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(children: [
            SizedBox(width: 92, child: Text(label, style: pixelTitle(6, color: Colors.white).copyWith(shadows: const []))),
            for (var k = 0; k < 5; k++)
              Container(margin: const EdgeInsets.only(right: 2), width: 14, height: 8, color: k < value ? color : const Color(0xFF1C3A2C)),
          ]),
        ),
      );
}

// ---------------------------------------------------------------------------
// Histoires
// ---------------------------------------------------------------------------

/// Une réplique : [speaker] est un prénom de l'équipe, ou null pour le narrateur.
class StoryLine {
  const StoryLine(this.text, [this.speaker]);

  final String text;
  final String? speaker;
}

const Map<String, List<StoryLine>> kStories = {
  Games.squash: [
    StoryLine("Michelin Roanne, 23 décembre, 14 h 02. L'équipe emballe les cadeaux de fin d'année. Il en manque un : Quentin."),
    StoryLine("J'ai compté les paquets. Il y en a neuf. J'en avais commandé huit.", 'Jenny'),
    StoryLine("On a passé les paquets à l'IA. Verdict à 98 % : l'un d'eux ronfle.", 'Tom'),
    StoryLine("Il dort dans les cadeaux, peuchère ! C'est le meilleur diable en boîte du monde.", 'Romain'),
    StoryLine("C'est chaud, c'est calme, il y a du papier bulle. C'est ma nouvelle salle de sieste.", 'Quentin'),
    StoryLine("Ta mission : l'écraser dès qu'il sort la tête d'un paquet. Mais pas les lutins qui emballent. Tu as 30 secondes."),
  ],
  Games.stack: [
    StoryLine("24 décembre, 23 h 40. La hotte du Père Noël a craqué au-dessus de l'usine de Roanne. Des cadeaux partout."),
    StoryLine("Pas de panique. J'ai un plan : on empile tout, le plus haut possible, et le traîneau ramasse au passage.", 'Jenny'),
    StoryLine('Tout en bas, il faut une base solide, stable, qui ne bouge jamais.'),
    StoryLine('Zzz... cinq minutes... Zzz...', 'Quentin'),
    StoryLine("Parfait. Il ne bougera pas avant le 29 janvier. C'est le meilleur socle du monde.", 'Romain'),
    StoryLine('Lâche chaque paquet pile sur le précédent. Ce qui dépasse tombe. Un paquet dans le vide, et tout est fini.'),
  ],
};

/// Messages radio pendant « Écrase Quentin », à ces secondes de jeu.
const List<(double, String, String)> kSquashRadio = [
  (8, 'Samuel', "Depuis mon petit bureau, j'entends du papier cadeau qui ronfle."),
  (16, 'Opaline', 'Quentin en bonnet de Père Noël ! Mon mec a le même. Je dis ça, je dis rien.'),
  (24, 'Lucas', 'Le stagiaire refuse le travail ET la sortie du carton. Écrase, camarade !'),
];

/// Panneaux de « La Pile de Cadeaux », à partir de ces hauteurs.
const List<(int, String)> kStackSigns = [
  (8, 'HAUTEUR DU BUREAU DE SAMUEL'),
  (16, "SAPIN DE L'ACCUEIL DÉPASSÉ"),
  (25, "TOIT DE L'USINE DE ROANNE"),
  (35, 'LE TRAÎNEAU VOUS VOIT'),
  (50, 'ESPACE AÉRIEN DU PÈRE NOËL'),
  (70, 'LA LUNE EST JALOUSE'),
];

String squashEpilogue(int score) {
  if (score >= 450) return 'Quentin est aplati, emballé et posé sous le sapin. Ouverture prévue le 29 janvier.';
  if (score >= 250) return 'Quentin est retourné dans son carton. Il a percé un trou : pour respirer, et pour dormir.';
  if (score >= 100) return "Quentin s'est échappé avec un rouleau de papier bulle. Il ronfle quelque part dans l'entrepôt.";
  return 'Quentin dort dans le plus gros paquet. Le Père Noël l\'a livré par erreur à Clermont.';
}

String stackEpilogue(int score) {
  if (score >= 50) return 'Le traîneau a tout ramassé sans freiner. Le Père Noël veut te recruter. Quentin dort toujours.';
  if (score >= 25) return "La pile dépasse le toit de l'usine. Jenny l'a ajoutée au planning. Quentin n'a rien senti.";
  if (score >= 10) return 'Belle pile. Le Père Noël a dû se garer, mais il est passé. Quentin a ronflé plus fort.';
  return 'Tout s\'est écroulé sur Quentin. Il a dit « cinq minutes » et s\'est rendormi.';
}

/// Vrai si l'histoire de ce jeu a déjà été vue sur cet appareil.
Future<bool> storySeen(String game) async {
  try {
    return (await SharedPreferences.getInstance()).getBool('gdc-lore-v2-$game') ?? false;
  } catch (_) {
    return false;
  }
}

Future<void> markStorySeen(String game) async {
  try {
    await (await SharedPreferences.getInstance()).setBool('gdc-lore-v2-$game', true);
  } catch (_) {}
}

/// Boîte de dialogue façon RPG : texte qui s'écrit lettre par lettre, portrait du personnage qui parle.
class StoryOverlay extends StatefulWidget {
  const StoryOverlay({super.key, required this.title, required this.lines, required this.onDone});

  final String title;
  final List<StoryLine> lines;
  final VoidCallback onDone;

  @override
  State<StoryOverlay> createState() => _StoryOverlayState();
}

class _StoryOverlayState extends State<StoryOverlay> {
  int _line = 0, _chars = 0;
  Timer? _timer;

  StoryLine get _current => widget.lines[_line];
  bool get _typed => _chars >= _current.text.length;

  @override
  void initState() {
    super.initState();
    _type();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _type() {
    _timer?.cancel();
    _chars = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 22), (t) {
      if (!mounted) return t.cancel();
      setState(() => _chars++);
      if (_typed) t.cancel();
    });
  }

  void _next() {
    if (!_typed) {
      _timer?.cancel();
      setState(() => _chars = _current.text.length);
      return;
    }
    if (_line + 1 >= widget.lines.length) {
      widget.onDone();
      return;
    }
    setState(() => _line++);
    _type();
  }

  @override
  Widget build(BuildContext context) {
    final speaker = _current.speaker;
    final bio = speaker == null ? null : kBios[speaker];
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: Container(
          color: Colors.black.withValues(alpha: .82),
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            const SizedBox(height: 8),
            Text(px(widget.title), textAlign: TextAlign.center, style: pixelTitle(14, color: Palette.yellow)),
            const SizedBox(height: 6),
            Text('CHAPITRE ${_line + 1} / ${widget.lines.length}', style: pixelTitle(8, color: const Color(0xFF6E8F7C))),
            const Spacer(),
            if (speaker != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: const Color(0xFF13452F), border: Border.all(color: Palette.cyan, width: 3)),
                  child: PixelAvatar(speaker, size: 72),
                ),
              ),
            const SizedBox(height: 10),
            PixelBox(
              border: speaker == null ? Colors.white : Palette.cyan,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                  speaker == null ? 'NARRATEUR' : px('${speaker.toUpperCase()}${bio == null ? '' : ' · ${bio.title.toUpperCase()}'}'),
                  style: pixelTitle(8, color: speaker == null ? const Color(0xFFCFC4AE) : Palette.cyan),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 96,
                  child: Text(_current.text.substring(0, _chars.clamp(0, _current.text.length)), style: pixelBody(24)),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(_typed ? (_line + 1 >= widget.lines.length ? 'À TOI ! >' : 'SUITE >') : '...',
                      style: pixelTitle(9, color: Palette.pink)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: PixelButton(label: 'PASSER', color: const Color(0xFF6E8F7C), onPressed: widget.onDone)),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: PixelButton(label: 'SUITE', autofocus: true, onPressed: _next)),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Bandeau de message en haut du jeu (radio, panneau de route).
class LoreBanner extends StatelessWidget {
  const LoreBanner({super.key, required this.text, this.speaker, this.sign = false});

  final String text;
  final String? speaker;

  /// Panneau de route vert plutôt que message radio.
  final bool sign;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: sign ? const Color(0xFF1E7A46) : Colors.black,
                border: Border.all(color: sign ? Colors.white : Palette.cyan, width: 3),
                boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (speaker != null) ...[PixelAvatar(speaker!, size: 32), const SizedBox(width: 8)],
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    if (!sign) Text(px('RADIO ${speaker?.toUpperCase() ?? ''}'), style: pixelTitle(7, color: Palette.cyan)),
                    Text(sign ? px(text) : text, style: sign ? pixelTitle(11) : pixelBody(21)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}
