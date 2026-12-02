/// Calendrier de l'Avent : une case par jour, du 1er au 24 décembre 2026.
/// Chaque case lit le planning du jour (qui est au bureau, à l'école,
/// en télétravail ou en congé) et en tire une blague, un cadeau et un défi.
library;

import '../data/planning_data.dart';
import '../models.dart';
import '../planning.dart';

const int kAdventYear = 2026;

class AdventCase {
  const AdventCase({
    required this.day,
    required this.date,
    required this.gift,
    required this.text,
    this.challenge,
    this.office = const [],
    this.school = const [],
    this.away = const [],
    this.weekend = false,
  });

  final int day;
  final String date;
  final String gift;
  final String text;
  final String? challenge;
  final List<String> office, school, away;
  final bool weekend;

  /// Première phrase, pour l'accueil.
  String get short {
    final i = text.indexOf('. ');
    return i < 0 ? text : text.substring(0, i + 1);
  }
}

class _V {
  const _V(this.gift, this.text, [this.challenge]);

  final String gift, text;
  final String? challenge;
}

String _list(List<String> names) {
  if (names.isEmpty) return 'personne';
  if (names.length == 1) return names.first;
  return '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';
}

/// Jour de décembre en cours : 0 avant décembre, 25 une fois le 24 passé.
int adventToday(DateTime now) {
  if (now.year < kAdventYear || (now.year == kAdventYear && now.month < 12)) return 0;
  if (now.year > kAdventYear) return 25;
  return now.day > 24 ? 25 : now.day;
}

String adventDate(int day) => '$kAdventYear-12-${pad2(day)}';

AdventCase adventCase(int day, Map<String, Absence> overrides) {
  final date = adventDate(day);
  if (!kDays.containsKey(date)) {
    // Week-end : pas de planning.
    const weekend = [
      _V('Une grasse matinée', "Week-end : le bureau est fermé. Quentin dort quand même, par principe.", 'Ne pas ouvrir ses mails avant lundi.'),
      _V(
        'Un agenda tout neuf',
        "Week-end : Jenny organise déjà le planning de lundi. Personne ne sait pour quoi, mais ce sera carré.",
        'Deviner ce que Jenny a prévu lundi.',
      ),
      _V(
        'Un podcast pour la route',
        "Week-end : Opaline raconte son samedi avec son mec. À personne. Il n'y a personne.",
        "Tenir jusqu'à lundi sans nouvelles du mec d'Opaline.",
      ),
    ];
    final v = weekend[day % weekend.length];
    return AdventCase(day: day, date: date, gift: v.gift, text: v.text, challenge: v.challenge, weekend: true);
  }

  final office = <String>[], school = <String>[], away = <String>[], remote = <String>[];
  var total = 0;
  for (var i = 0; i < kPeople.length; i++) {
    final c = effectiveCode(date, i, overrides);
    if (c == '-') continue;
    total++;
    final n = kPeople[i].name;
    if (kAtWork.contains(c)) {
      office.add(n);
    } else if (kAtSchool.contains(c)) {
      school.add(n);
    } else if (c == 'K') {
      away.add(n);
    } else if (c == 't' || c == 'T') {
      remote.add(n);
    }
  }
  bool at(String n) => office.contains(n);
  final set = office.toSet();

  // Variante suivante à chaque fois que la même équipe se retrouve au bureau.
  int seen() {
    var n = 0;
    for (final d in kDates) {
      if (d.compareTo(adventDate(1)) < 0) continue;
      if (d.compareTo(date) >= 0) break;
      final other = {
        for (var i = 0; i < kPeople.length; i++)
          if (kAtWork.contains(effectiveCode(d, i, overrides))) kPeople[i].name,
      };
      if (other.length == set.length && other.containsAll(set)) n++;
    }
    return n;
  }

  _V pick(List<_V> variants) => variants[seen() % variants.length];

  // Opaline était-elle absente du bureau le jour ouvré précédent ?
  bool opalineReturns() {
    final prev = kDates.lastWhere((d) => d.compareTo(date) < 0, orElse: () => '');
    if (prev.isEmpty) return false;
    final o = kPeople.indexWhere((p) => p.name == 'Opaline');
    return !kAtWork.contains(effectiveCode(prev, o, overrides));
  }

  _V v;
  if (day == 24) {
    v = _V(
      'Un pull moche collectif',
      'Veille de Noël. Au bureau : ${_list(office)}.${away.isNotEmpty ? ' ${_list(away)} ${away.length > 1 ? 'sont' : 'est'} déjà sous le sapin.' : ''}'
          '${at('Samuel') && at('Lucas') ? ' Débat du jour : bûche de droite ou bûche de gauche ?' : ''}',
      'Finir la journée sans parler boulot.',
    );
  } else if (office.length == total && total > 0) {
    v = const _V(
      'Un pull moche pour chacun',
      'Toute l\'équipe est au bureau ! Photo de groupe obligatoire, pull moche fortement conseillé.',
      'Prendre la photo de groupe avant 16 h.',
    );
  } else if (office.isEmpty) {
    v = const _V(
      'Un open space silencieux',
      "Personne au bureau aujourd'hui. Le Père Noël a laissé les cadeaux à l'accueil. Ils y sont encore.",
      'Retrouver les cadeaux demain matin.',
    );
  } else if (set.length == 2 && set.containsAll(['Romain', 'Quentin'])) {
    v = const _V(
      'Un oreiller de bureau pour Quentin',
      'Romain et Quentin seuls au bureau. Romain a calé un point OV de 3 h. « Tranquille. »',
      'Tenir le point OV sans que Quentin s\'endorme.',
    );
  } else if (set.length == 3 && set.containsAll(['Lucas', 'Tom', 'Quentin'])) {
    v = pick(const [
      _V(
        'Un réveil pour Quentin',
        "Au bureau : Lucas, Tom et Quentin. Les data scientists ont croisé les badges : 2 h 40 en salle de sieste hier.",
        "Faire dire « Excel » à Quentin avant midi.",
      ),
      _V(
        "Un modèle d'IA anti-sieste",
        'Lucas et Tom ont entraîné un modèle pour prédire les siestes de Quentin. Précision : 100 %.',
        'Battre le modèle : surprendre Quentin éveillé.',
      ),
      _V(
        'Un pneu en chocolat',
        'Bureau des goats + Quentin. Tom raconte pour la 12e fois comment il a sauvé 4000 pneus.',
        'Ne pas répondre « on sait, Tom ».',
      ),
      _V(
        'Une couverture pour la salle de sieste',
        "Les quatre autres sont au Pôle Nord. Lucas, Tom et Quentin gardent l'atelier. Enfin, surtout Lucas et Tom.",
        'Compter les allers-retours de Quentin à la salle de sieste.',
      ),
      _V(
        'Un tableau de bord des siestes',
        "Lucas a fait un dashboard « Quentin en temps réel ». La courbe est plate. Comme Quentin sur le canapé.",
        'Trouver un pic d\'activité dans la courbe.',
      ),
    ]);
  } else if (remote.contains('Jenny')) {
    v = pick(const [
      _V(
        'Une fiche de poste (enfin)',
        'Jenny est en télétravail. Personne ne sait ce qu\'elle fait. Comme d\'habitude, mais à distance.',
        'Deviner ce que fait Jenny en trois questions.',
      ),
      _V(
        'Un organigramme lisible',
        "Jenny en télétravail : elle a quand même organisé la journée de tout le monde. Depuis son canapé.",
        'Trouver une réunion que Jenny n\'a pas organisée.',
      ),
    ]);
  } else if (at('Romain') && at('Quentin') && office.length <= 3) {
    v = pick(const [
      _V(
        'Un santon marseillais',
        "Romain manage l'OV et Quentin ce matin. Tout est « le meilleur du monde ». Même les Excel vides de Quentin.",
        'Trouver une chose que Romain ne trouve pas « incroyable ».',
      ),
      _V(
        'Une tasse « Tranquille »',
        'Romain a demandé un point à Quentin. Quentin a demandé une sieste. Les négociations continuent.',
        'Arbitrer le conflit avant le déjeuner.',
      ),
      _V(
        'Un dictionnaire marseillais',
        "Romain a dit « peuchère » 14 fois avant 10 h. Quentin n'a rien dit. Il dormait.",
        'Placer « peuchère » dans un mail officiel.',
      ),
      _V(
        'Un réveil en forme de pneu',
        'Romain parle de l\'OV, Opaline de son mec, Quentin de rien. Ambiance.',
        'Suivre les trois conversations en même temps.',
      ),
    ]);
  } else if (at('Opaline') && opalineReturns()) {
    v = const _V(
      'Un compteur de « mon mec »',
      'Opaline revient au bureau. Prévoir 47 mentions de son mec avant le déjeuner.',
      "Tenir jusqu'à 10 h sans entendre parler de lui.",
    );
  } else if (away.isNotEmpty) {
    v = _V(
      'Une carte postale de ${away.first}',
      '${_list(away)} ${away.length > 1 ? 'sont' : 'est'} déjà sous le sapin. Les autres gardent l\'atelier.',
      'Ne pas envoyer de mail à ${away.first}.',
    );
  } else if (at('Samuel') && at('Lucas')) {
    v = _V(
      'Une trêve de Noël',
      'Samuel et Lucas au bureau en même temps. Débat du jour à la machine à café : la droite contre LFI. Arbitre : ${at('Tom') ? 'Tom' : 'personne'}.',
      'Un café entier sans parler politique.',
    );
  } else if (at('Opaline')) {
    v = pick(const [
      _V(
        'Un bingo « mon mec »',
        "Encore une journée d'Opaline au bureau : 63 mentions de son mec. Record battu.",
        'Remplir une ligne du bingo avant midi.',
      ),
      _V(
        "Un communiqué de presse",
        "Opaline prépare la com de fin d'année. Le sujet principal : devine.",
        'Lire le communiqué sans y trouver son mec.',
      ),
      _V(
        'Des boules quiès',
        "Lucas parle data, Opaline parle de son mec, Quentin ronfle. Tom, lui, raconte les 4000 pneus.",
        'Trouver un sujet qui intéresse tout le monde.',
      ),
    ]);
  } else if (at('Samuel')) {
    v = const _V(
      'Du papier cadeau',
      'Samuel est au bureau, dans le plus petit bureau du site. Bonne nouvelle : il a enfin une mission. Emballer les cadeaux.',
      'Trouver le bureau de Samuel sans GPS.',
    );
  } else if (at('Tom')) {
    v = const _V(
      'Une médaille du sauveur',
      "Tom est au bureau. Il a déjà sauvé 4000 pneus, aujourd'hui il sauve le moral de l'équipe.",
      'Demander à Tom l\'histoire des 4000 pneus. Une dernière fois.',
    );
  } else if (at('Romain')) {
    v = const _V('Un santon marseillais', "Romain manage l'OV aujourd'hui. Tout est « le meilleur du monde ». Même le café de la machine.", null);
  } else if (at('Quentin')) {
    v = const _V('Un réveil', 'Quentin est au bureau. Son coussin aussi.', 'Le surprendre les yeux ouverts.');
  } else {
    v = _V('Un chocolat chaud', '${office.length} au bureau, ${school.length} au Pôle Nord. Journée calme à l\'atelier.', null);
  }
  return AdventCase(
    day: day,
    date: date,
    gift: v.gift,
    text: v.text,
    challenge: v.challenge,
    office: office,
    school: school,
    away: [...away, ...remote],
  );
}
