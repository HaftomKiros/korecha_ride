import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/l10n/strings.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'data/models.dart';
import 'data/ride_service.dart';
import 'features/splash/splash_screen.dart';

class KorechaApp extends StatelessWidget {
  const KorechaApp({
    super.key,
    required this.settings,
    required this.rideService,
  });

  final AppSettings settings;
  final RideService rideService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        Provider<RideService>.value(value: rideService),
        ChangeNotifierProvider(
          create: (_) => ActiveTrip(rideService),
        ),
      ],
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          return MaterialApp(
            title: 'Korecha Ride',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.light(), // Always light — no dark mode
            themeMode: ThemeMode.light,  // Lock to light
            supportedLocales: supportedLocales,
            locale: settings.locale,
            localizationsDelegates: const [
              StringLocalizationsDelegate(),
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
            ],
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

/// Keeps the currently active trip in widget land. Listens to the service
/// stream and notifies dependents.
class ActiveTrip extends ChangeNotifier {
  ActiveTrip(this._service) {
    _sub = _service.activeTripStream.listen((trip) {
      _trip = trip;
      notifyListeners();
    });
  }

  final RideService _service;
  late final StreamSubscription _sub;

  Trip? _trip;
  Trip? get trip => _trip ?? _service.activeTrip;

  bool get hasActive =>
      _trip != null && (_trip!.status.isActive || _trip!.status == TripStatus.searching || _trip!.status == TripStatus.requested);

  void clear() {
    _trip = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

