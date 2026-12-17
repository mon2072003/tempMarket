import 'package:flutter_test/flutter_test.dart';
import 'package:commerce_multistore_app/views/home/widgets/seasonal_festival_badge.dart';

void main() {
  group('seasonalFestivalForDate', () {
    test('shows Santa around Coptic Christmas in Egypt', () {
      expect(
        seasonalFestivalForDate(DateTime(2027, 1, 7)),
        SeasonalFestival.christmas,
      );
      expect(
        seasonalFestivalForDate(DateTime(2026, 12, 25)),
        isNot(SeasonalFestival.christmas),
      );
    });

    test('uses Orthodox Easter for the Easter eggs', () {
      expect(
        seasonalFestivalForDate(DateTime(2026, 4, 12)),
        SeasonalFestival.easter,
      );
      expect(
        seasonalFestivalForDate(DateTime(2026, 4, 5)),
        isNot(SeasonalFestival.easter),
      );
    });

    test('shows the lantern during Ramadan', () {
      expect(
        seasonalFestivalForDate(DateTime(2026, 2, 19)),
        SeasonalFestival.ramadan,
      );
    });

    test('shows the sheep during Eid al-Adha', () {
      expect(
        seasonalFestivalForDate(DateTime(2026, 5, 27)),
        SeasonalFestival.eidAlAdha,
      );
    });
  });
}
