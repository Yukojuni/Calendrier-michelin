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

  test('jour de décembre', () {
    expect(adventToday(DateTime(2026, 11, 30)), 0);
    expect(adventToday(DateTime(2026, 12, 2)), 2);
    expect(adventToday(DateTime(2026, 12, 27)), 25);
  });
}
