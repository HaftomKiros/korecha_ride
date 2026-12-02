import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:provider/provider.dart';

import '../../data/ride_service.dart';
import 'country_picker_sheet.dart';
import 'otp_screen.dart';

const _green     = Color(0xFF00652E);
const _darkGreen = Color(0xFF004D26);
const _gold      = Color(0xFFFFC400);
const _cream     = Color(0xFFFFFDF6);

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _formKey         = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  bool _loading          = false;
  KCountry _country      = kCountries.first;
  String? _phoneError; // drives inline error display

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    FocusScope.of(context).unfocus();
    // Trigger form validation and surface the error inline
    final valid = _formKey.currentState!.validate();
    setState(() {
      final raw = _phoneController.text.trim();
      if (raw.isEmpty) {
        _phoneError = 'Please enter your phone number';
      } else {
        try {
          final isoCode = IsoCode.values.firstWhere(
            (e) => e.name == _country.isoCode,
            orElse: () => IsoCode.ET,
          );
          final pn = PhoneNumber.parse(raw, callerCountry: isoCode);
          _phoneError = pn.isValid() ? null : 'Invalid phone number';
        } catch (_) {
          _phoneError = 'Invalid phone number';
        }
      }
    });
    if (!valid) return;

    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _loading = false);

    final phone   = '${_country.dialCode}${_phoneController.text.trim()}';
    final service = context.read<RideService>();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            OtpScreen(phone: phone, code: service.requestOtp()),
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<KCountry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CountryPickerSheet(selected: _country),
    );
    if (picked != null) {
      setState(() {
        _country = picked;
        _phoneController.clear();
      });
    }
  }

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
            // ── Brand corner decorations ──────────────────────────
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _BrandBorderPainter()),
              ),
            ),

            // ── Main layout ───────────────────────────────────────
            SafeArea(
              child: Column(
                children: [
                  // Scrollable top content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 16),
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 12),

                            // ── Logo — reduced size ───────────
                            Image.asset(
                              'assets/branding/korecha_logo.png',
                              height: 150,
                              fit: BoxFit.contain,
                            ),

                            const SizedBox(height: 28),

                            // ── Headline (2 lines, same size as subtitle) ──
                            Text(
                              'Enter your phone number',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 17,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: _darkGreen,
                              ),
                            ),
                            Text(
                              'to continue',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 17,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: _darkGreen,
                              ),
                            ),

                            const SizedBox(height: 8),

                            // ── Subtitle (same size, bold) ────────
                            Text(
                              'We\'ll send you a confirmation code',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF777777),
                              ),
                            ),

                            const SizedBox(height: 36),

                            // ── Phone input card ─────────────────
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Label
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, bottom: 8),
                                    child: Text(
                                      'Phone Number',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: _darkGreen,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),

                                  // Input row inside a unified card
                                  AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                          BorderRadius.circular(16),
                                      border: Border.all(
                                        color: _phoneError != null
                                            ? Colors.red.shade400
                                            : const Color(0xFFDDDDDD),
                                        width: 1.2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _phoneError != null
                                              ? Colors.red
                                                  .withValues(alpha: 0.08)
                                              : Colors.black
                                                  .withValues(alpha: 0.05),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // Country picker
                                        GestureDetector(
                                          onTap: _pickCountry,
                                          child: Container(
                                            height: 60,
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 14),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF6F6F6),
                                              borderRadius:
                                                  const BorderRadius.only(
                                                topLeft:
                                                    Radius.circular(16),
                                                bottomLeft:
                                                    Radius.circular(16),
                                              ),
                                              border: Border(
                                                right: BorderSide(
                                                  color: const Color(
                                                      0xFFDDDDDD),
                                                  width: 1.0,
                                                ),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize:
                                                  MainAxisSize.min,
                                              children: [
                                                _country.flag == '🇪🇹'
                                                    ? ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(3),
                                                        child: Image.asset(
                                                          'assets/branding/ethiopia_flag.png',
                                                          width: 30,
                                                          height: 20,
                                                          fit: BoxFit.cover,
                                                        ),
                                                      )
                                                    : Text(
                                                        _country.flag,
                                                        style:
                                                            const TextStyle(
                                                                fontSize:
                                                                    22),
                                                      ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  _country.dialCode,
                                                  style:
                                                      GoogleFonts.poppins(
                                                    fontSize: 15,
                                                    fontWeight:
                                                        FontWeight.w600,
                                                    color: const Color(
                                                        0xFF1A1A1A),
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(
                                                  Icons
                                                      .keyboard_arrow_down_rounded,
                                                  size: 18,
                                                  color:
                                                      Color(0xFF888888),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                        // Phone number field
                                        Expanded(
                                          child: TextFormField(
                                            controller: _phoneController,
                                            keyboardType:
                                                TextInputType.phone,
                                            textInputAction:
                                                TextInputAction.done,
                                            autofocus: true,
                                            onChanged: (_) {
                                              if (_phoneError != null) {
                                                setState(() =>
                                                    _phoneError = null);
                                              }
                                            },
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                              LengthLimitingTextInputFormatter(
                                                  _country.maxDigits),
                                            ],
                                            style: GoogleFonts.poppins(
                                              fontSize: 16,
                                              color:
                                                  const Color(0xFF1A1A1A),
                                              fontWeight: FontWeight.w500,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'Enter phone number',
                                              hintStyle:
                                                  GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: const Color(
                                                    0xFFBBBBBB),
                                                fontWeight:
                                                    FontWeight.w400,
                                              ),
                                              filled: true,
                                              fillColor: Colors.white,
                                              border: InputBorder.none,
                                              enabledBorder:
                                                  InputBorder.none,
                                              focusedBorder:
                                                  InputBorder.none,
                                              contentPadding:
                                                  const EdgeInsets
                                                      .symmetric(
                                                horizontal: 14,
                                                vertical: 18,
                                              ),
                                              // suppress default error — we show our own
                                              errorStyle: const TextStyle(
                                                  height: 0,
                                                  fontSize: 0),
                                            ),
                                            validator: (v) {
                                              final d =
                                                  (v ?? '').trim();
                                              if (d.isEmpty) {
                                                return 'Enter your phone number';
                                              }
                                              try {
                                                final isoCode = IsoCode
                                                    .values
                                                    .firstWhere(
                                                  (e) =>
                                                      e.name ==
                                                      _country.isoCode,
                                                  orElse: () =>
                                                      IsoCode.ET,
                                                );
                                                final phone =
                                                    PhoneNumber.parse(
                                                  d,
                                                  callerCountry: isoCode,
                                                );
                                                if (!phone.isValid()) {
                                                  return 'Invalid number';
                                                }
                                              } catch (_) {
                                                return 'Invalid number';
                                              }
                                              return null;
                                            },
                                            onFieldSubmitted: (_) =>
                                                _onContinue(),
                                          ),
                                        ),

                                        // Check / error icon on right
                                        if (_phoneController
                                                .text.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets
                                                .only(right: 12),
                                            child: Icon(
                                              _phoneError != null
                                                  ? Icons.error_outline
                                                  : Icons
                                                      .check_circle_outline,
                                              size: 20,
                                              color: _phoneError != null
                                                  ? Colors.red.shade400
                                                  : _green,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),

                                  // ── Inline error message ──────────
                                  AnimatedSize(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    child: _phoneError != null
                                        ? Padding(
                                            padding:
                                                const EdgeInsets.only(
                                                    top: 8, left: 6),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.info_outline,
                                                  size: 14,
                                                  color:
                                                      Colors.red.shade400,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  _phoneError!,
                                                  style:
                                                      GoogleFonts.poppins(
                                                    fontSize: 12,
                                                    color: Colors
                                                        .red.shade400,
                                                    fontWeight:
                                                        FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            // ── Privacy note ─────────────────────
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  size: 13,
                                  color:
                                      const Color(0xFF999999),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Your number is kept private & secure',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF999999),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── Separator between content and footer ──────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: _green.withValues(alpha: 0.15),
                            thickness: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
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

                  // ── Continue button pinned above decoration ────
                  Padding(
                    // Extra bottom padding keeps the button well above
                    // the brand wave painted at the very bottom edge.
                    padding: const EdgeInsets.fromLTRB(28, 14, 28, 72),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_green, _darkGreen],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _gold, width: 2.0),
                          boxShadow: [
                            BoxShadow(
                              color: _gold.withValues(alpha: 0.28),
                              blurRadius: 16,
                              spreadRadius: 1,
                              offset: const Offset(0, 5),
                            ),
                            BoxShadow(
                              color: _darkGreen.withValues(alpha: 0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _loading ? null : _onContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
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
                                      'Continue',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.18),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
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
}

// ── Brand corner decoration painter ──────────────────────────────────────────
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
