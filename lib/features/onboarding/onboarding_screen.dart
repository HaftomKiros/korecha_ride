import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../../widgets/korecha_logo.dart';
import '../auth/phone_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _pageController = PageController();
  int _page = 0;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  static const _pages = [
    _PageData(
      icon: Icons.location_on_rounded,
      titleKey: 'onboarding.title1',
      bodyKey: 'onboarding.body1',
      useEmblem: true,
    ),
    _PageData(
      icon: Icons.payments_rounded,
      titleKey: 'onboarding.title2',
      bodyKey: 'onboarding.body2',
      useEmblem: false,
    ),
    _PageData(
      icon: Icons.shield_rounded,
      titleKey: 'onboarding.title3',
      bodyKey: 'onboarding.body3',
      useEmblem: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int i) {
    _animCtrl.reset();
    _animCtrl.forward();
    setState(() => _page = i);
  }

  void _finish() {
    context.read<AppSettings>().onboarded = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const PhoneScreen(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F5F0),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
              child: Row(
                children: [
                  // Small emblem (transparent, no box)
                  KorechaLogo(size: 36),
                  const SizedBox(width: 10),
                  // Wordmark text
                  RichText(
                    text: const TextSpan(
                      children: [
                        TextSpan(
                          text: 'Kore',
                          style: TextStyle(
                            color: KorechaColors.deepGreen,
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                        TextSpan(
                          text: 'cha',
                          style: TextStyle(
                            color: KorechaColors.gold,
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    style: TextButton.styleFrom(
                      foregroundColor: KorechaColors.deepGreen,
                    ),
                    child: Text(
                      S.of(context, 'onboarding.skip'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),

            // ── Page content ─────────────────────────────────────────
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, i) =>
                    _OnboardingPage(data: _pages[i], fadeAnim: _fadeAnim),
              ),
            ),

            // ── Dots ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 32 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? KorechaColors.deepGreen
                          : KorechaColors.deepGreen.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
            ),

            // ── Button ───────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                24, 12, 24, size.height * 0.03 + 8,
              ),
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: KorechaColors.deepGreen,
                  foregroundColor: KorechaColors.gold,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                child: Text(
                  _page == _pages.length - 1
                      ? S.of(context, 'onboarding.getStarted')
                      : S.of(context, 'onboarding.next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageData {
  final IconData icon;
  final String titleKey;
  final String bodyKey;
  final bool useEmblem;

  const _PageData({
    required this.icon,
    required this.titleKey,
    required this.bodyKey,
    required this.useEmblem,
  });
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.data,
    required this.fadeAnim,
  });

  final _PageData data;
  final Animation<double> fadeAnim;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final illustrationSize = size.width * 0.65;

    return FadeTransition(
      opacity: fadeAnim,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration
            if (data.useEmblem)
              // Page 1: transparent emblem on a subtle card
              _EmblemCard(size: illustrationSize)
            else
              // Pages 2 & 3: icon on green gradient tile
              _IconCard(icon: data.icon, size: illustrationSize),

            const SizedBox(height: 40),

            // Title
            Text(
              S.of(context, data.titleKey),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: KorechaColors.deepGreen,
                    height: 1.15,
                  ),
            ),
            const SizedBox(height: 14),

            // Body
            Text(
              S.of(context, data.bodyKey),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.black54,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card showing the Korecha emblem directly — no white box, blends with background.
class _EmblemCard extends StatelessWidget {
  const _EmblemCard({required this.size});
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

/// Green gradient tile with a gold icon.
class _IconCard extends StatelessWidget {
  const _IconCard({required this.icon, required this.size});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [KorechaColors.deepGreen, Color(0xFF0A6640)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: KorechaColors.deepGreen.withValues(alpha: 0.35),
            blurRadius: 36,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(
        icon,
        size: size * 0.45,
        color: KorechaColors.gold,
      ),
    );
  }
}
