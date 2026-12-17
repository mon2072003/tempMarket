import 'dart:math' as math;

import 'package:flutter/material.dart';

enum SeasonalFestival { christmas, easter, ramadan, eidAlAdha }

/// Returns the festival to display for [date], if it falls within a festive
/// period. Islamic dates use the tabular calendar and can differ from local
/// moon-sighting announcements by about one day.
SeasonalFestival? seasonalFestivalForDate(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);

  // Egypt's Coptic Christmas is January 7; show the badge across the holiday.
  if (day.month == 1 && day.day >= 6 && day.day <= 8) {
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

    final label = switch (festival) {
      SeasonalFestival.christmas =>
        isArabic ? 'عيد ميلاد مجيد' : 'Merry Christmas',
      SeasonalFestival.easter => isArabic ? 'عيد قيامة مجيد' : 'Happy Easter',
      SeasonalFestival.ramadan => isArabic ? 'رمضان كريم' : 'Ramadan Kareem',
      SeasonalFestival.eidAlAdha =>
        isArabic ? 'عيد أضحى مبارك' : 'Eid al-Adha Mubarak',
    };

    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: SizedBox(
          width: 42,
          height: kToolbarHeight,
          child: Center(
            child: ExcludeSemantics(
              child: _AnimatedFestivalIcon(festival: festival),
            ),
          ),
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

class _AnimatedFestivalIcon extends StatefulWidget {
  const _AnimatedFestivalIcon({required this.festival});

  final SeasonalFestival festival;

  @override
  State<_AnimatedFestivalIcon> createState() => _AnimatedFestivalIconState();
}

class _AnimatedFestivalIconState extends State<_AnimatedFestivalIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final phase = _controller.value;
        return Transform.translate(
          offset: Offset(0, math.sin(phase * math.pi * 2) * 0.8),
          child: Transform.scale(
            scale: 0.98 + math.sin(phase * math.pi) * 0.025,
            child: switch (widget.festival) {
              SeasonalFestival.christmas => CustomPaint(
                size: const Size(36, 36),
                painter: _SantaPainter(phase),
              ),
              SeasonalFestival.easter => CustomPaint(
                size: const Size(36, 36),
                painter: _EasterEggsPainter(phase),
              ),
              SeasonalFestival.ramadan => CustomPaint(
                size: const Size(36, 36),
                painter: _RamadanFanousPainter(phase),
              ),
              SeasonalFestival.eidAlAdha => CustomPaint(
                size: const Size(36, 36),
                painter: _SheepPainter(phase),
              ),
            },
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _RamadanFanousPainter extends CustomPainter {
  const _RamadanFanousPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate((size.width - 30) / 2, (size.height - 32) / 2);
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
    final flameHeight = 3 + math.sin(phase * math.pi).abs() * 1.4;
    final flame = Path()
      ..moveTo(15, 15.5 - flameHeight)
      ..quadraticBezierTo(18, 17.5, 15, 19)
      ..quadraticBezierTo(12.5, 17.5, 15, 15.5 - flameHeight)
      ..close();
    canvas.drawPath(
      flame,
      Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.85),
    );
    canvas.drawRect(
      const Rect.fromLTRB(7, 17.5, 23, 19),
      Paint()..color = gold,
    );
    canvas.restore();
    canvas.drawPath(body, outline);
    canvas.drawPath(base, Paint()..color = gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RamadanFanousPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _EasterEggsPainter extends CustomPainter {
  const _EasterEggsPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final tilt = math.sin(phase * math.pi * 2) * 0.045;
    _drawEgg(
      canvas,
      const Offset(8, 18),
      const Color(0xFFFF7B72),
      -0.28 - tilt,
    );
    _drawEgg(canvas, const Offset(18, 16), const Color(0xFF66C8A5), tilt);
    _drawEgg(
      canvas,
      const Offset(28, 18),
      const Color(0xFFFFC857),
      0.28 + tilt,
    );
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
  bool shouldRepaint(covariant _EasterEggsPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _SantaPainter extends CustomPainter {
  const _SantaPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    const skin = Color(0xFFFFD0A8);
    const beard = Color(0xFFFFFBF4);
    final whitePaint = Paint()..color = beard;
    final redPaint = Paint()..color = const Color(0xFFE34A4A);

    canvas.drawCircle(const Offset(18, 20), 11, whitePaint);
    final face = Path()
      ..moveTo(8, 17)
      ..quadraticBezierTo(9, 9, 18, 9)
      ..quadraticBezierTo(27, 9, 28, 18)
      ..lineTo(27, 24)
      ..quadraticBezierTo(18, 33, 9, 24)
      ..close();
    canvas.drawPath(face, Paint()..color = skin);

    final hat = Path()
      ..moveTo(7, 15)
      ..quadraticBezierTo(12, 8, 13, 3)
      ..quadraticBezierTo(19, 7, 26, 11)
      ..lineTo(27, 15)
      ..close();
    canvas.drawPath(hat, redPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(6, 13, 28, 17),
        const Radius.circular(2),
      ),
      whitePaint,
    );
    canvas.drawCircle(const Offset(12, 3.5), 3.5, whitePaint);

    final beardPath = Path()
      ..moveTo(9, 21)
      ..quadraticBezierTo(18, 25, 27, 21)
      ..quadraticBezierTo(27, 30, 18, 31)
      ..quadraticBezierTo(9, 30, 9, 21)
      ..close();
    canvas.drawPath(beardPath, whitePaint);
    final eyePaint = Paint()..color = const Color(0xFF46342F);
    canvas.drawCircle(const Offset(14, 19), 0.8, eyePaint);
    canvas.drawCircle(const Offset(22, 19), 0.8, eyePaint);
    canvas.drawCircle(
      Offset(12, 3.5),
      4 + math.sin(phase * math.pi).abs() * 0.5,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SantaPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _SheepPainter extends CustomPainter {
  const _SheepPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final legPaint = Paint()
      ..color = const Color(0xFF66554D)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(11, 24), const Offset(10, 31), legPaint);
    canvas.drawLine(const Offset(17, 25), const Offset(17, 31), legPaint);
    canvas.drawLine(const Offset(23, 24), const Offset(24, 31), legPaint);

    final fleecePaint = Paint()..color = const Color(0xFFFFFDF8);
    for (final tuft in const [
      Offset(10, 17),
      Offset(14, 12),
      Offset(20, 12),
      Offset(25, 16),
      Offset(23, 22),
      Offset(16, 23),
      Offset(10, 22),
    ]) {
      canvas.drawCircle(tuft, 5, fleecePaint);
    }

    canvas.save();
    canvas.translate(25, 18);
    canvas.rotate(math.sin(phase * math.pi * 2) * 0.07);
    canvas.drawOval(
      const Rect.fromLTRB(-3, -6, 8, 6),
      Paint()..color = const Color(0xFFC99473),
    );
    canvas.drawOval(
      const Rect.fromLTRB(3, -4, 10, -1),
      Paint()..color = const Color(0xFFC99473),
    );
    canvas.drawCircle(
      const Offset(4.5, -1.5),
      0.8,
      Paint()..color = const Color(0xFF302A27),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SheepPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
