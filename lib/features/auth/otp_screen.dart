import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../home/home_shell.dart';

// ── Brand shorthands ─────────────────────────────────────────────────────────
const _green     = KorechaColors.deepGreen;
const _darkGreen = Color(0xFF004D26);
const _gold      = KorechaColors.gold;
const _cream     = KorechaColors.light;

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.phone,
    required this.code,
  });

  final String phone;
  final String code;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  // ── 6 individual box controllers + focus nodes ───────────────────────────
  final List<TextEditingController> _boxes =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());

  late AnimationController _shakeController;
  late Animation<double> _shakeAnim;

  late final DateTime _expiresAt;
  Timer? _timer;
  int _secondsLeft = 600;
  bool _expired    = false;
  bool _loading    = false;
  bool _hasError   = false;
  bool _codeCopied = false;

  @override
  void initState() {
    super.initState();
    _expiresAt = DateTime.now().add(const Duration(minutes: 10));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _secondsLeft = _expiresAt.difference(DateTime.now()).inSeconds;
        if (_secondsLeft <= 0) _expired = true;
      });
    });

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    for (final c in _boxes) c.dispose();
    for (final n in _nodes) n.dispose();
    _shakeController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String get _enteredCode => _boxes.map((c) => c.text).join();

  String get _mmss {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _onBoxChanged(String value, int index) {
    if (_hasError) setState(() => _hasError = false);
    if (value.length == 1 && index < 5) {
      _nodes[index + 1].requestFocus();
    }
    // Auto-verify when last digit filled
    if (index == 5 && value.length == 1) {
      Future.microtask(_verify);
    }
    setState(() {});
  }

  void _onBoxKeyDown(RawKeyEvent event, int index) {
    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _boxes[index].text.isEmpty &&
        index > 0) {
      _nodes[index - 1].requestFocus();
      _boxes[index - 1].clear();
      setState(() {});
    }
  }

  Future<void> _verify() async {
    if (_expired) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context, 'auth.otpExpired'))),
      );
      return;
    }

    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    if (_enteredCode == widget.code) {
      context.read<AppSettings>().signedIn = true;
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const HomeShell(),
          transitionDuration: const Duration(milliseconds: 400),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
        (route) => false,
      );
    } else {
      setState(() {
        _loading  = false;
        _hasError = true;
      });
      _shakeController
        ..reset()
        ..forward();
    }
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _codeCopied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _codeCopied = false);
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_cream, Colors.white, Color(0xFFFFFDF2)],
          ),
        ),
        child: Stack(
          children: [
            // ── Brand corner decorations ─────────────────────────
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _BrandBorderPainter()),
              ),
            ),

            // ── Main layout ──────────────────────────────────────
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 10),

                            // ── Back button only ─────────────────
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _BackButton(),
                            ),

                            const SizedBox(height: 28),

                            // ── Korecha icon ──────────────────────
                            Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(26),
                                boxShadow: [
                                  BoxShadow(
                                    color: _green.withValues(alpha: 0.22),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                  BoxShadow(
                                    color: _gold.withValues(alpha: 0.18),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(26),
                                child: Image.asset(
                                  'assets/icon/korecha_icon_1024.png',
                                  width: 88,
                                  height: 88,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // ── Title ─────────────────────────────
                            Text(
                              'Confirm your number',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: _darkGreen,
                                height: 1.2,
                              ),
                            ),

                            const SizedBox(height: 10),

                            // ── Subtitle with phone ───────────────
                            RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: const Color(0xFF777777),
                                  fontWeight: FontWeight.w400,
                                ),
                                children: [
                                  const TextSpan(
                                      text:
                                          'We sent a 6-digit code to\n'),
                                  TextSpan(
                                    text: widget.phone,
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: _darkGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 28),

                            // ── Demo code banner ──────────────────
                            GestureDetector(
                              onTap: _copyCode,
                              child: AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 200),
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: _codeCopied
                                      ? _green.withValues(alpha: 0.08)
                                      : _gold.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _codeCopied
                                        ? _green.withValues(alpha: 0.4)
                                        : _gold.withValues(alpha: 0.45),
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: _codeCopied
                                            ? _green.withValues(alpha: 0.15)
                                            : _gold.withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        _codeCopied
                                            ? Icons.check_rounded
                                            : Icons.developer_mode_rounded,
                                        size: 18,
                                        color: _codeCopied
                                            ? _green
                                            : const Color(0xFF8B6914),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Demo mode',
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  const Color(0xFF8B6914),
                                            ),
                                          ),
                                          Text(
                                            _codeCopied
                                                ? 'Code copied!'
                                                : 'Your code is  ${widget.code}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: _codeCopied
                                                  ? _green
                                                  : const Color(
                                                      0xFF4A3800),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      _codeCopied
                                          ? Icons.check_circle
                                          : Icons.copy_rounded,
                                      size: 18,
                                      color: _codeCopied
                                          ? _green
                                          : const Color(0xFF8B6914),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 28),

                            // ── OTP boxes ─────────────────────────
                            AnimatedBuilder(
                              animation: _shakeAnim,
                              builder: (_, child) {
                                final offset = _shakeController
                                        .isAnimating
                                    ? (8 *
                                        (0.5 -
                                            (_shakeAnim.value - 0.5)
                                                .abs()))
                                    : 0.0;
                                return Transform.translate(
                                  offset: Offset(offset, 0),
                                  child: child,
                                );
                              },
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(6, _buildBox),
                              ),
                            ),

                            const SizedBox(height: 10),

                            // ── Inline error message ───────────────
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              child: _hasError
                                  ? Padding(
                                      padding:
                                          const EdgeInsets.only(top: 6),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.error_outline,
                                            size: 15,
                                            color: Colors.red.shade400,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Incorrect code — try again',
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: Colors.red.shade400,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),

                            const SizedBox(height: 8),

                            // ── Timer ─────────────────────────────
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 15,
                                  color: _expired
                                      ? Colors.red.shade400
                                      : const Color(0xFF888888),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _expired
                                      ? 'Code expired'
                                      : 'Expires in $_mmss',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: _expired
                                        ? Colors.red.shade400
                                        : const Color(0xFF888888),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── Separator ────────────────────────────────────
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 28),
                    child: Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: _green.withValues(alpha: 0.15),
                            thickness: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: _gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: _green.withValues(alpha: 0.15),
                            thickness: 1,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Verify button ─────────────────────────────────
                  Padding(
                    padding:
                        const EdgeInsets.fromLTRB(28, 14, 28, 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: _enteredCode.length < 6 || _expired
                              ? null
                              : const LinearGradient(
                                  colors: [_green, _darkGreen],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                          color: _enteredCode.length < 6 || _expired
                              ? const Color(0xFFE0E0E0)
                              : null,
                          borderRadius: BorderRadius.circular(14),
                          border: _enteredCode.length == 6 && !_expired
                              ? Border.all(color: _gold, width: 1.8)
                              : null,
                          boxShadow: _enteredCode.length == 6 && !_expired
                              ? [
                                  BoxShadow(
                                    color:
                                        _gold.withValues(alpha: 0.28),
                                    blurRadius: 16,
                                    spreadRadius: 1,
                                    offset: const Offset(0, 5),
                                  ),
                                  BoxShadow(
                                    color: _darkGreen
                                        .withValues(alpha: 0.18),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: ElevatedButton(
                          onPressed: _enteredCode.length == 6 &&
                                  !_loading &&
                                  !_expired
                              ? _verify
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.4,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Verify',
                                      style: GoogleFonts.poppins(
                                        color: _enteredCode.length == 6 &&
                                                !_expired
                                            ? Colors.white
                                            : const Color(0xFFAAAAAA),
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: _enteredCode.length == 6 &&
                                                !_expired
                                            ? Colors.white
                                                .withValues(alpha: 0.18)
                                            : Colors.transparent,
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.verified_user_rounded,
                                        color:
                                            _enteredCode.length == 6 &&
                                                    !_expired
                                                ? Colors.white
                                                : const Color(0xFFAAAAAA),
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),

                  // ── Resend row ────────────────────────────────────
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: 72),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Didn't receive a code? ",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF888888),
                          ),
                        ),
                        GestureDetector(
                          onTap: _expired ? () {} : null,
                          child: Text(
                            _expired
                                ? 'Resend now'
                                : 'Resend ($_mmss)',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _expired
                                  ? _green
                                  : const Color(0xFFAAAAAA),
                              decoration: _expired
                                  ? TextDecoration.underline
                                  : null,
                              decorationColor: _green,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Single OTP digit box ──────────────────────────────────────────────────
  Widget _buildBox(int i) {
    final filled  = _boxes[i].text.isNotEmpty;
    final focused = _nodes[i].hasFocus;

    // Border color logic
    Color borderColor;
    double borderWidth;
    if (_hasError) {
      borderColor = Colors.red.shade400;
      borderWidth = 1.8;
    } else if (focused) {
      borderColor = _green;
      borderWidth = 2.0;
    } else if (filled) {
      borderColor = _gold;
      borderWidth = 1.8;
    } else {
      borderColor = const Color(0xFFCCCCCC);
      borderWidth = 1.2;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 46,
      height: 56,
      decoration: BoxDecoration(
        color: _hasError && filled
            ? Colors.red.withValues(alpha: 0.04)
            : filled
                ? _green.withValues(alpha: 0.04)
                : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          if (focused)
            BoxShadow(
              color: _green.withValues(alpha: 0.18),
              blurRadius: 12,
              spreadRadius: 1,
              offset: const Offset(0, 3),
            ),
          if (!focused)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: RawKeyboardListener(
        focusNode: FocusNode(),
        onKey: (event) => _onBoxKeyDown(event, i),
        child: TextFormField(
          controller: _boxes[i],
          focusNode: _nodes[i],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: _hasError
                ? Colors.red.shade400
                : filled
                    ? _darkGreen
                    : const Color(0xFF1A1A1A),
          ),
          decoration: const InputDecoration(
            counterText: '',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: true,
            fillColor: Colors.transparent,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (v) => _onBoxChanged(v, i),
        ),
      ),
    );
  }
}

// ── Back button widget ────────────────────────────────────────────────────────
class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 16,
          color: Color(0xFF333333),
        ),
      ),
    );
  }
}

// ── Brand corner decoration painter (same as PhoneScreen) ────────────────────
class _BrandBorderPainter extends CustomPainter {
  const _BrandBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final greenPaint = Paint()..color = _green;
    final goldPaint  = Paint()..color = _gold;

    final topGreen = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * .40, 0)
      ..quadraticBezierTo(
          size.width * .18, size.height * .045, 0, size.height * .12)
      ..close();
    canvas.drawPath(topGreen, greenPaint);

    final topGold = Path()
      ..moveTo(size.width * .30, 0)
      ..lineTo(size.width * .43, 0)
      ..quadraticBezierTo(
          size.width * .18, size.height * .055, 0, size.height * .16)
      ..lineTo(0, size.height * .135)
      ..quadraticBezierTo(
          size.width * .19, size.height * .045, size.width * .30, 0)
      ..close();
    canvas.drawPath(topGold, goldPaint);

    final bottomGreen = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, size.height * .91)
      ..quadraticBezierTo(
          size.width * .80, size.height * .97,
          size.width * .57, size.height)
      ..close();
    canvas.drawPath(bottomGreen, greenPaint);

    final bottomGold = Path()
      ..moveTo(0, size.height * .93)
      ..quadraticBezierTo(size.width * .25, size.height * .99,
          size.width * .57, size.height * .965)
      ..quadraticBezierTo(size.width * .83, size.height * .955,
          size.width, size.height * .88)
      ..lineTo(size.width, size.height * .91)
      ..quadraticBezierTo(size.width * .82, size.height * .985,
          size.width * .56, size.height * .99)
      ..quadraticBezierTo(size.width * .25, size.height * 1.01,
          0, size.height * .955)
      ..close();
    canvas.drawPath(bottomGold, goldPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
