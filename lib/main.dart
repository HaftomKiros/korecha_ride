import 'package:flutter/material.dart';

import 'app.dart';
import 'core/settings/app_settings.dart';
import 'data/ride_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  final rideService = RideService();

  runApp(
    KorechaApp(
      settings: settings,
      rideService: rideService,
    ),
  );
}
