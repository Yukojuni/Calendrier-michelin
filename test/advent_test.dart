import 'package:calendrier_alternant/advent/advent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les 24 cases ont un cadeau et un texte', () {
    for (var d = 1; d <= 24; d++) {
      final c = adventCase(d, const {});
      expect(c.gift, isNotEmpty);
      expect(c.text, isNotEmpty);
    }
  });

  test('le 23 décembre, les 7 sont au bureau', () {
    expect(adventCase(23, const {}).text, contains('Toute l\'équipe'));
    expect(adventCase(23, const {}).office.length, 7);
  });

  test('chaque jour ouvré, une personne présente régale', () {
    final givers = <String>{};
    for (var d = 1; d <= 23; d++) {
      final c = adventCase(d, const {});
      if (c.weekend || c.office.isEmpty) continue;
      expect(c.office, contains(c.giver), reason: 'jour $d');
      givers.add(c.giver!);
    }
    // Le tour de rôle fait passer tout le monde à la caisse.
    expect(givers.length, greaterThanOrEqualTo(5));
    expect(adventCase(24, const {}).gift, contains('chacun'));
  });

  test('la tournée suivante est annoncée la veille', () {
    // Vendredi 11 : on annonce celle du lundi 14.
    final next = adventNextTreat(11, const {});
    expect(next?.day, 14);
    expect(next?.giver, adventCase(14, const {}).giver);
    expect(adventNextTreat(24, const {}), isNull);
  });

  test('jour de décembre', () {
    expect(adventToday(DateTime(2026, 11, 30)), 0);
    expect(adventToday(DateTime(2026, 12, 2)), 2);
    expect(adventToday(DateTime(2026, 12, 27)), 25);
  });
}
