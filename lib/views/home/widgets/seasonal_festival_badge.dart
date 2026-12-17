import 'package:flutter/material.dart';

enum SeasonalFestival { christmas, easter, ramadan, eidAlAdha }

/// Returns the festival to display for [date], if it falls within a festive
/// period. Islamic dates use the tabular calendar and can differ from local
/// moon-sighting announcements by about one day.
SeasonalFestival? seasonalFestivalForDate(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);

  if (day.month == 12 && day.day >= 24 && day.day <= 26) {
    return SeasonalFestival.christmas;
  }

  final easter = _orthodoxEaster(day.year);
  if (!day.isBefore(easter.subtract(const Duration(days: 1))) &&
      !day.isAfter(easter.add(const Duration(days: 1)))) {
    return SeasonalFestival.easter;
  }

  final hijri = _islamicDate(day);
  if ((hijri.month == 9) ||
      (hijri.month == 8 && hijri.day == 29) ||
      (hijri.month == 10 && hijri.day == 1)) {
    return SeasonalFestival.ramadan;
  }

  if (hijri.month == 12 && hijri.day >= 9 && hijri.day <= 13) {
    return SeasonalFestival.eidAlAdha;
  }

  return null;
}

class SeasonalFestivalBadge extends StatelessWidget {
  const SeasonalFestivalBadge({super.key, required this.isArabic, this.date});

  final bool isArabic;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final festival = seasonalFestivalForDate(date ?? DateTime.now());
    if (festival == null) return const SizedBox.shrink();

    final (label, icon) = switch (festival) {
      SeasonalFestival.christmas => (
        isArabic ? 'عيد ميلاد مجيد' : 'Merry Christmas',
        const Text('🎅', style: TextStyle(fontSize: 24)),
      ),
      SeasonalFestival.easter => (
        isArabic ? 'عيد قيامة مجيد' : 'Happy Easter',
        const _EasterEggs(),
      ),
      SeasonalFestival.ramadan => (
        isArabic ? 'رمضان كريم' : 'Ramadan Kareem',
        const _RamadanFanous(),
      ),
      SeasonalFestival.eidAlAdha => (
        isArabic ? 'عيد أضحى مبارك' : 'Eid al-Adha Mubarak',
        const Text('🐑', style: TextStyle(fontSize: 24)),
      ),
    };

    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: SizedBox(
          width: 42,
          height: kToolbarHeight,
          child: Center(child: ExcludeSemantics(child: icon)),
        ),
      ),
    );
  }
}

DateTime _orthodoxEaster(int year) {
  final a = year % 4;
  final b = year % 7;
  final c = year % 19;
  final d = (19 * c + 15) % 30;
  final e = (2 * a + 4 * b - d + 34) % 7;
  final value = d + e + 114;
  final julianMonth = value ~/ 31;
  final julianDay = value % 31 + 1;
  final gregorianOffset = year >= 2100 ? 14 : 13;

  return DateTime.utc(year, julianMonth, julianDay + gregorianOffset);
}

_HijriDate _islamicDate(DateTime date) {
  final julianDay = _gregorianJulianDayNumber(date.year, date.month, date.day);
  final year = (30 * (julianDay - 1948440) + 10646) ~/ 10631;

  var month = 1;
  for (var candidate = 2; candidate <= 12; candidate++) {
    if (_islamicJulianDayNumber(year, candidate, 1) <= julianDay) {
      month = candidate;
    } else {
      break;
    }
  }

  final day = julianDay - _islamicJulianDayNumber(year, month, 1) + 1;
  return _HijriDate(month, day);
}

int _gregorianJulianDayNumber(int year, int month, int day) {
  final a = (14 - month) ~/ 12;
  final adjustedYear = year + 4800 - a;
  final adjustedMonth = month + 12 * a - 3;

  return day +
      (153 * adjustedMonth + 2) ~/ 5 +
      365 * adjustedYear +
      adjustedYear ~/ 4 -
      adjustedYear ~/ 100 +
      adjustedYear ~/ 400 -
      32045;
}

int _islamicJulianDayNumber(int year, int month, int day) {
  return day +
      (59 * (month - 1) + 1) ~/ 2 +
      (year - 1) * 354 +
      (3 + 11 * year) ~/ 30 +
      1948440;
}

class _HijriDate {
  const _HijriDate(this.month, this.day);

  final int month;
  final int day;
}

class _RamadanFanous extends StatelessWidget {
  const _RamadanFanous();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      size: Size(30, 32),
      painter: _RamadanFanousPainter(),
    );
  }
}

class _RamadanFanousPainter extends CustomPainter {
  const _RamadanFanousPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const gold = Color(0xFFE3A92F);
    final outline = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(const Offset(15, 1), const Offset(15, 5), outline);
    canvas.drawOval(const Rect.fromLTRB(12.5, 3.5, 17.5, 7), outline);

    final roof = Path()
      ..moveTo(10, 8)
      ..lineTo(20, 8)
      ..lineTo(24, 12)
      ..lineTo(6, 12)
      ..close();
    final body = Path()
      ..moveTo(7, 12)
      ..lineTo(23, 12)
      ..lineTo(20, 25)
      ..lineTo(10, 25)
      ..close();
    final base = Path()
      ..moveTo(10, 25)
      ..lineTo(20, 25)
      ..lineTo(15, 30)
      ..close();

    canvas.drawPath(roof, Paint()..color = gold);
    canvas.drawPath(body, Paint()..color = const Color(0xFFFFE6A7));
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      const Rect.fromLTRB(8, 13, 12.5, 24),
      Paint()..color = const Color(0xFF45B8AC),
    );
    canvas.drawRect(
      const Rect.fromLTRB(12.5, 13, 17.5, 24),
      Paint()..color = const Color(0xFFFF8A65),
    );
    canvas.drawRect(
      const Rect.fromLTRB(17.5, 13, 22, 24),
      Paint()..color = const Color(0xFF7E8CE0),
    );
    canvas.drawRect(
      const Rect.fromLTRB(7, 17.5, 23, 19),
      Paint()..color = gold,
    );
    canvas.restore();
    canvas.drawPath(body, outline);
    canvas.drawPath(base, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(covariant _RamadanFanousPainter oldDelegate) => false;
}

class _EasterEggs extends StatelessWidget {
  const _EasterEggs();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(size: Size(34, 30), painter: _EasterEggsPainter());
  }
}

class _EasterEggsPainter extends CustomPainter {
  const _EasterEggsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawEgg(canvas, const Offset(8, 16), const Color(0xFFFF7B72), -0.28);
    _drawEgg(canvas, const Offset(17, 13), const Color(0xFF66C8A5), 0.04);
    _drawEgg(canvas, const Offset(26, 16), const Color(0xFFFFC857), 0.28);
  }

  void _drawEgg(Canvas canvas, Offset center, Color color, double rotation) {
    final egg = Path()
      ..moveTo(0, -9)
      ..cubicTo(5.5, -4.5, 6, 4, 3.5, 8)
      ..cubicTo(1.5, 11, -1.5, 11, -3.5, 8)
      ..cubicTo(-6, 4, -5.5, -4.5, 0, -9)
      ..close();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.drawShadow(egg, Colors.black.withValues(alpha: 0.16), 1.5, true);
    canvas.drawPath(egg, Paint()..color = color);
    canvas.save();
    canvas.clipPath(egg);
    canvas.drawRect(
      const Rect.fromLTRB(-7, -2.5, 7, -0.3),
      Paint()..color = Colors.white.withValues(alpha: 0.82),
    );
    canvas.drawCircle(
      const Offset(0, 4),
      1,
      Paint()..color = Colors.white.withValues(alpha: 0.78),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EasterEggsPainter oldDelegate) => false;
}
