import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:korecha_ride/core/l10n/strings.dart';
import 'package:korecha_ride/core/theme/app_theme.dart';
import 'package:korecha_ride/data/ride_service.dart';

void main() {
  test('theme data builds for light and dark', () {
    expect(AppTheme.light(), isA<ThemeData>());
    expect(AppTheme.dark(), isA<ThemeData>());
  });

  test('fare estimate uses category rates, 22 km/h and minimum fare',
      () {
    final service = RideService();
    final pickup = service.places[1]; // Meskel Square
    final destination = service.places[2]; // Piassa
    final category = service.categories.first; // Standard

    final quote = service.estimate(pickup, destination, category);

    expect(quote.distanceKm, greaterThan(0));
    expect(quote.amount,
        greaterThanOrEqualTo(DrideServiceMinimum.minimumFare));
    final expectedMin = (quote.distanceKm / RideService.speedKmh * 60).round();
    expect(quote.durationMin, closeTo(expectedMin, 1));
  });

  test('promo codes apply and invalid ones are rejected', () {
    final service = RideService();
    final fare = 120.0;

    expect(service.validatePromo('korecha10', fare), closeTo(12, 0.01));
    expect(service.validatePromo('WELCOME', fare), closeTo(18, 0.01));
    expect(service.validatePromo('NOPE', fare), isNull);
  });

  test('OTP is six digits, PIN is four digits', () {
    final service = RideService();
    expect(service.requestOtp(), matches(RegExp(r'^\d{6}$')));
    expect(service.generatePin(), matches(RegExp(r'^\d{4}$')));
  });

  testWidgets('S.of returns Amharic for am locale', (tester) async {
    late String resolved;
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('am'),
        delegates: const [DefaultWidgetsLocalizations.delegate, StringLocalizationsDelegate()],
        child: Builder(
          builder: (context) {
            resolved = S.of(context, 'app.tagline');
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(resolved, 'በኮሬቻ ልብ ይጓዙ ከተማውን');
  });

  testWidgets('S.of falls back to English for unknown locale', (tester) async {
    late String resolved;
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('fr'),
        delegates: const [DefaultWidgetsLocalizations.delegate, StringLocalizationsDelegate()],
        child: Builder(
          builder: (context) {
            resolved = S.of(context, 'app.tagline');
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(resolved, 'Ride the city, the Korecha way');
  });
}

/// Helper to expose the minimum fare constant in a readable way.
class DrideServiceMinimum {
  static const minimumFare = RideService.minimumFare;
}
