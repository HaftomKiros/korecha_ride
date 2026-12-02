import 'package:flutter/material.dart';

/// Korecha emblem — transparent background, gold/leather artwork.
/// Use this anywhere you need just the icon without a white box.
class KorechaLogo extends StatelessWidget {
  const KorechaLogo({super.key, this.size = 80});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/korecha_emblem.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

/// Full Korecha wordmark (Korecha + tagline), transparent background.
class KorechaWordmark extends StatelessWidget {
  const KorechaWordmark({super.key, this.width});

  final double? width;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/korecha_wordmark.png',
      width: width ?? double.infinity,
      fit: BoxFit.contain,
    );
  }
}
