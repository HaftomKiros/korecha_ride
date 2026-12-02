import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../data/models.dart';
import '../../../data/ride_service.dart';
import '../destination_sheet.dart';

const _green     = KorechaColors.deepGreen;
const _darkGreen = Color(0xFF004D26);
const _gold      = KorechaColors.gold;
const _surface   = Color(0xFFF8F8F8);

class BookingSheet extends StatefulWidget {
  const BookingSheet({super.key});
  @override
  State<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<BookingSheet> {
  Place?        _pickup;
  Place?        _destination;
  RideCategory? _category;
  PaymentMethod _payment = PaymentMethod.cash;
  String?       _promoText;
  double?       _discount;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = context.read<RideService>();
    _pickup   = s.places[1];
    _category = s.categories.first;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _confirm() {
    context.read<RideService>().createTrip(
      pickup:        _pickup!,
      destination:   _destination!,
      category:      _category!,
      paymentMethod: _payment,
      note:          _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
      discount:      _discount,
    );
  }

  Future<void> _pickPlace({required bool isPickup}) async {
    final places = context.read<RideService>().places;
    final picked = await showModalBottomSheet<Place>(
      context:              context,
      isScrollControlled:   true,
      backgroundColor:      Colors.transparent,
      builder: (_) => DestinationSheet(
        places:   places,
        isPickup: isPickup,
      ),
    );
    if (picked == null) return;
    setState(() => isPickup ? _pickup = picked : _destination = picked);
  }

  void _showPromoDialog() {
    final service = context.read<RideService>();
    final ctrl    = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => _PromoDialog(
        onApply: (code) {
          final fare     = service.estimate(_pickup!, _destination!, _category!).amount;
          final discount = service.validatePromo(code, fare);
          if (discount != null) {
            setState(() { _discount = discount; _promoText = code; });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(S.of(context, 'booking.promoInvalid')),
              backgroundColor: Colors.red.shade400,
              behavior: SnackBarBehavior.floating,
            ));
          }
        },
        controller: ctrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<RideService>();
    final quote   = (_pickup != null && _destination != null && _category != null)
        ? service.estimate(_pickup!, _destination!, _category!)
        : null;
    final net     = quote != null
        ? (quote.amount - (_discount ?? 0)).clamp(0.0, double.infinity)
        : 0.0;
    final hasRoute = _pickup != null && _destination != null;

    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.18),
            blurRadius: 40,
            offset:     const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
          child: Column(
            mainAxisSize:        MainAxisSize.min,
            crossAxisAlignment:  CrossAxisAlignment.stretch,
            children: [
              // ── Handle ────────────────────────────────────────────────
              Center(
                child: Container(
                  width:  44, height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 16),
                  decoration: BoxDecoration(
                    color:         const Color(0xFFDDDDDD),
                    borderRadius:  BorderRadius.circular(2),
                  ),
                ),
              ),

              // ── Header ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/icon/korecha_icon_1024.png',
                        width: 44, height: 44, fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Book a Ride',
                            style: GoogleFonts.poppins(
                              fontSize: 20, fontWeight: FontWeight.w800,
                              color: _darkGreen, height: 1.1,
                            )),
                          Text('Korecha · Your Ride · Anytime · Anywhere',
                            style: GoogleFonts.poppins(
                              fontSize: 11, color: const Color(0xFF999999),
                            )),
                        ],
                      ),
                    ),
                    // Schedule badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color:         _green.withValues(alpha: 0.07),
                        borderRadius:  BorderRadius.circular(10),
                        border: Border.all(
                          color: _green.withValues(alpha: 0.15), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time_rounded,
                              size: 13, color: _green),
                          const SizedBox(width: 4),
                          Text('Now',
                            style: GoogleFonts.poppins(
                              fontSize: 11, fontWeight: FontWeight.w700,
                              color: _green,
                            )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Route card ─────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _RouteCard(
                  pickup:      _pickup,
                  destination: _destination,
                  onPickup:    () => _pickPlace(isPickup: true),
                  onDest:      () => _pickPlace(isPickup: false),
                  onSwap:      () => setState(() {
                    final tmp    = _pickup;
                    _pickup      = _destination;
                    _destination = tmp;
                  }),
                ),
              ),

              const SizedBox(height: 16),

              // ── Ride type ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text('Ride Type',
                  style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: const Color(0xFF888888), letterSpacing: 0.4,
                  )),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _CategoryRow(
                  categories: service.categories,
                  selected:   _category,
                  onSelect:   (c) => setState(() => _category = c),
                ),
              ),

              if (!hasRoute) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _WhereToHint(),
                ),
                const SizedBox(height: 8),
              ],

              if (quote != null) ...[
                const SizedBox(height: 20),

                // ── Fare card ────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _FareCard(
                    quote:     quote,
                    net:       net,
                    promoText: _promoText,
                    payment:   _payment,
                  ),
                ),

                const SizedBox(height: 20),

                // ── Payment ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text('Payment Method',
                    style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: const Color(0xFF888888), letterSpacing: 0.4,
                    )),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _PaymentRow(
                    selected: _payment,
                    onSelect: (p) => setState(() => _payment = p),
                  ),
                ),

                const SizedBox(height: 14),

                // ── Promo ────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _PromoTile(
                    discount:  _discount,
                    promoText: _promoText,
                    onTap:     _showPromoDialog,
                    onRemove:  () => setState(() {
                      _discount  = null;
                      _promoText = null;
                    }),
                  ),
                ),

                const SizedBox(height: 14),

                // ── Driver note ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _NoteField(controller: _noteCtrl),
                ),

                const SizedBox(height: 20),

                // ── Confirm ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _ConfirmButton(
                    fare:      net,
                    onConfirm: _confirm,
                  ),
                ),

                const SizedBox(height: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Route card
// ─────────────────────────────────────────────────────────────────────────────
class _RouteCard extends StatefulWidget {
  const _RouteCard({
    required this.pickup,
    required this.destination,
    required this.onPickup,
    required this.onDest,
    required this.onSwap,
  });
  final Place?       pickup;
  final Place?       destination;
  final VoidCallback onPickup;
  final VoidCallback onDest;
  final VoidCallback onSwap;

  @override
  State<_RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<_RouteCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  late final Animation<double>    _spinAnim;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 420),
    );
    _spinAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _spinCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSwap() async {
    if (_spinning) return;
    setState(() => _spinning = true);
    _spinCtrl.forward(from: 0);
    widget.onSwap();
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (mounted) setState(() => _spinning = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAEAEA), width: 1.2),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset:     const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Pickup row
          _RouteRow(
            isFirst:  true,
            dotColor: _green,
            label:    'PICKUP',
            value:    widget.pickup?.name ?? 'Set pickup location',
            isHint:   widget.pickup == null,
            onTap:    widget.onPickup,
          ),

          // Dashed connector + animated swap button
          SizedBox(
            height: 32,
            child: Row(
              children: [
                // Left: dashed line aligned under the dot (dot is at x=16+7=23)
                const SizedBox(width: 22),
                SizedBox(
                  width: 2, height: 32,
                  child: CustomPaint(painter: _DashedLinePainter()),
                ),
                const Spacer(),
                // Animated swap button
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: GestureDetector(
                    onTap: _handleSwap,
                    child: AnimatedBuilder(
                      animation: _spinAnim,
                      builder: (_, child) => Transform.rotate(
                        angle: _spinAnim.value * 3.14159 * 2,
                        child: child,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 34, height: 34,
                        decoration: BoxDecoration(
                          color: _spinning
                              ? _green
                              : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _spinning
                                ? _gold
                                : const Color(0xFFDDDDDD),
                            width: _spinning ? 1.8 : 1.2,
                          ),
                          boxShadow: _spinning
                              ? [
                                  BoxShadow(
                                    color:      _green.withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    offset:     const Offset(0, 3),
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color:      Colors.black
                                        .withValues(alpha: 0.08),
                                    blurRadius: 6,
                                    offset:     const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Icon(
                          Icons.swap_vert_rounded,
                          size: 17,
                          color: _spinning
                              ? _gold
                              : const Color(0xFF666666),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Destination row
          _RouteRow(
            isFirst:  false,
            dotColor: _gold,
            label:    'DESTINATION',
            value:    widget.destination?.name ?? 'Where to?',
            isHint:   widget.destination == null,
            onTap:    widget.onDest,
          ),
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.isFirst,
    required this.dotColor,
    required this.label,
    required this.value,
    required this.isHint,
    required this.onTap,
  });
  final bool         isFirst;
  final Color        dotColor;
  final String       label;
  final String       value;
  final bool         isHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: isFirst
          ? const BorderRadius.vertical(top: Radius.circular(20))
          : const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(
          children: [
            // Dot
            Container(
              width: 14, height: 14,
              decoration: BoxDecoration(
                color:  dotColor,
                shape:  BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color:      dotColor.withValues(alpha: 0.45),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                    style: GoogleFonts.poppins(
                      fontSize: 9, fontWeight: FontWeight.w700,
                      color: const Color(0xFFAAAAAA), letterSpacing: 0.6,
                    )),
                  const SizedBox(height: 2),
                  Text(value,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: isHint ? FontWeight.w400 : FontWeight.w600,
                      color: isHint
                          ? const Color(0xFFBBBBBB)
                          : const Color(0xFF111111),
                    ),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isHint ? Icons.add_circle_outline_rounded
                     : Icons.edit_location_alt_outlined,
              size: 18,
              color: isHint ? _gold : const Color(0xFFBBBBBB),
            ),
          ],
        ),
      ),
    );
  }
}

// Dashed vertical line between pickup & destination dots
class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color       = const Color(0xFFCCCCCC)
      ..strokeWidth = 1.5
      ..style       = PaintingStyle.stroke;
    const dashH = 4.0, gapH = 3.0;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(0, y + dashH), paint);
      y += dashH + gapH;
    }
  }
  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Category row
// ─────────────────────────────────────────────────────────────────────────────
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });
  final List<RideCategory>         categories;
  final RideCategory?              selected;
  final ValueChanged<RideCategory> onSelect;

  static const _icons = {
    RideCategoryKey.standard: Icons.directions_car_rounded,
    RideCategoryKey.comfort:  Icons.airline_seat_recline_extra_rounded,
    RideCategoryKey.taxi:     Icons.local_taxi_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < categories.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(categories[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve:    Curves.easeOut,
                padding:  const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected?.key == categories[i].key
                      ? _green : _surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected?.key == categories[i].key
                        ? _gold.withValues(alpha: 0.6)
                        : const Color(0xFFE4E4E4),
                    width: selected?.key == categories[i].key ? 1.5 : 1,
                  ),
                  boxShadow: selected?.key == categories[i].key
                      ? [BoxShadow(
                          color:      _green.withValues(alpha: 0.25),
                          blurRadius: 14, spreadRadius: 1,
                          offset:     const Offset(0, 4),
                        )]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _icons[categories[i].key] ?? Icons.directions_car_rounded,
                      size: 24,
                      color: selected?.key == categories[i].key
                          ? _gold : const Color(0xFF777777),
                    ),
                    const SizedBox(height: 5),
                    Text(categories[i].label,
                      style: GoogleFonts.poppins(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: selected?.key == categories[i].key
                            ? Colors.white : const Color(0xFF333333),
                      )),
                    Text('${categories[i].seats} seats',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: selected?.key == categories[i].key
                            ? Colors.white.withValues(alpha: 0.65)
                            : const Color(0xFFAAAAAA),
                      )),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Fare card
// ─────────────────────────────────────────────────────────────────────────────
class _FareCard extends StatelessWidget {
  const _FareCard({
    required this.quote,
    required this.net,
    required this.payment,
    this.promoText,
  });
  final FareQuote     quote;
  final double        net;
  final PaymentMethod payment;
  final String?       promoText;

  static const _payLabel = {
    PaymentMethod.cash:   'trips.method.cash',
    PaymentMethod.mobile: 'trips.method.mobile',
    PaymentMethod.card:   'trips.method.card',
  };

  @override
  Widget build(BuildContext context) {
    final hasDiscount = promoText != null;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A5E38), Color(0xFF053220)],
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: _gold.withValues(alpha: 0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color:      _green.withValues(alpha: 0.30),
            blurRadius: 22, spreadRadius: 1,
            offset:     const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top section: amount + promo badge
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.receipt_long_rounded,
                            size: 13, color: _gold),
                        const SizedBox(width: 5),
                        Text('FARE ESTIMATE',
                          style: GoogleFonts.poppins(
                            fontSize: 10, fontWeight: FontWeight.w700,
                            color: _gold, letterSpacing: 0.8,
                          )),
                      ]),
                      const SizedBox(height: 6),
                      if (hasDiscount) ...[
                        Text('ETB ${quote.amount.toStringAsFixed(0)}',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.35),
                            decoration: TextDecoration.lineThrough,
                            decorationColor: Colors.white38,
                          )),
                        const SizedBox(height: 2),
                      ],
                      Text('ETB ${net.toStringAsFixed(0)}',
                        style: GoogleFonts.poppins(
                          fontSize: 36, fontWeight: FontWeight.w900,
                          color: Colors.white, height: 1.0,
                          letterSpacing: -0.5,
                        )),
                    ],
                  ),
                ),
                if (hasDiscount)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color:        _gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_offer_rounded,
                            size: 11, color: _darkGreen),
                        const SizedBox(width: 4),
                        Text(promoText!,
                          style: GoogleFonts.poppins(
                            fontSize: 11, fontWeight: FontWeight.w800,
                            color: _darkGreen,
                          )),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.15),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          // Stats row
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 18),
            child: Row(
              children: [
                _Stat(
                  icon:  Icons.straighten_rounded,
                  label: 'Distance',
                  value: '${quote.distanceKm.toStringAsFixed(1)} km',
                ),
                _StatDivider(),
                _Stat(
                  icon:  Icons.schedule_rounded,
                  label: 'Duration',
                  value: '${quote.durationMin} min',
                ),
                _StatDivider(),
                _Stat(
                  icon:  Icons.payments_outlined,
                  label: 'Payment',
                  value: S.of(context, _payLabel[payment]!),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String   label;
  final String   value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            color:        Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: _gold),
        ),
        const SizedBox(height: 5),
        Text(label,
          style: const TextStyle(
              color: Colors.white38, fontSize: 10)),
        const SizedBox(height: 2),
        Text(value,
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.w700,
            fontSize: 12,
          )),
      ]),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1, height: 40,
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Payment row
// ─────────────────────────────────────────────────────────────────────────────
class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.selected, required this.onSelect});
  final PaymentMethod              selected;
  final ValueChanged<PaymentMethod> onSelect;

  static const _opts = [
    (PaymentMethod.cash,   Icons.payments_outlined,      'Cash'),
    (PaymentMethod.mobile, Icons.phone_android_rounded,  'Mobile Money'),
    (PaymentMethod.card,   Icons.credit_card_rounded,    'Card'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8, runSpacing: 8,
      children: _opts.map((o) {
        final (method, icon, label) = o;
        final sel = selected == method;
        return GestureDetector(
          onTap: () => onSelect(method),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color:        sel ? _green : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: sel ? _gold.withValues(alpha: 0.7)
                           : const Color(0xFFDDDDDD),
                width: sel ? 1.5 : 1,
              ),
              boxShadow: sel ? [BoxShadow(
                color: _green.withValues(alpha: 0.2),
                blurRadius: 10, offset: const Offset(0, 3),
              )] : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15,
                    color: sel ? _gold : const Color(0xFF777777)),
                const SizedBox(width: 7),
                Text(label,
                  style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: sel ? Colors.white : const Color(0xFF333333),
                  )),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Promo tile
// ─────────────────────────────────────────────────────────────────────────────
class _PromoTile extends StatelessWidget {
  const _PromoTile({
    required this.onTap,
    required this.onRemove,
    this.discount,
    this.promoText,
  });
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final double?      discount;
  final String?      promoText;

  @override
  Widget build(BuildContext context) {
    if (discount != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color:        _green.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: _green.withValues(alpha: 0.2), width: 1),
        ),
        child: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color:        _green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.local_offer_rounded,
                size: 16, color: _green),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Promo applied',
                  style: GoogleFonts.poppins(
                    fontSize: 11, color: _green, fontWeight: FontWeight.w700,
                  )),
                Text('$promoText · ETB ${discount!.toStringAsFixed(0)} off',
                  style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: _darkGreen,
                  )),
              ],
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close_rounded,
                size: 18, color: Color(0xFF999999)),
          ),
        ]),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4E4E4), width: 1),
        ),
        child: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color:        _gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.local_offer_outlined,
                size: 16, color: _gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Add promo code',
              style: GoogleFonts.poppins(
                fontSize: 13, fontWeight: FontWeight.w500,
                color: const Color(0xFF444444),
              )),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: Color(0xFFCCCCCC)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Note field
// ─────────────────────────────────────────────────────────────────────────────
class _NoteField extends StatelessWidget {
  const _NoteField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines:   1,
      decoration: InputDecoration(
        filled:      true,
        fillColor:   Colors.white,
        hintText:    S.of(context, 'booking.notesHint'),
        hintStyle:   GoogleFonts.poppins(
            fontSize: 13, color: const Color(0xFFBBBBBB)),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color:        _green.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Icon(Icons.sticky_note_2_outlined,
                size: 15, color: _green),
          ),
        ),
        prefixIconConstraints:
            const BoxConstraints(minWidth: 0, minHeight: 0),
        label: Text(S.of(context, 'booking.notes'),
            style: GoogleFonts.poppins(fontSize: 13, color: _green)),
        floatingLabelStyle: GoogleFonts.poppins(
            fontSize: 12, color: _green, fontWeight: FontWeight.w600),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4E4E4)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4E4E4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _green, width: 1.5),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Where-to hint (before destination selected)
// ─────────────────────────────────────────────────────────────────────────────
class _WhereToHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          _gold.withValues(alpha: 0.08),
          _gold.withValues(alpha: 0.04),
        ]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: _gold.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color:        _gold.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.location_searching_rounded,
              size: 18, color: _gold),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Where are you going?',
                style: GoogleFonts.poppins(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: const Color(0xFF885800),
                )),
              Text(S.of(context, 'booking.selectDestination'),
                style: GoogleFonts.poppins(
                  fontSize: 11, color: const Color(0xFFAA8800),
                )),
            ],
          ),
        ),
        const Icon(Icons.arrow_forward_ios_rounded,
            size: 13, color: _gold),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Confirm button
// ─────────────────────────────────────────────────────────────────────────────
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({required this.fare, required this.onConfirm});
  final double       fare;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity, height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A6040), _darkGreen],
            begin:  Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _gold, width: 1.8),
          boxShadow: [
            BoxShadow(
              color:        _gold.withValues(alpha: 0.22),
              blurRadius:   18, spreadRadius: 1,
              offset:       const Offset(0, 6),
            ),
            BoxShadow(
              color:        _darkGreen.withValues(alpha: 0.25),
              blurRadius:   10,
              offset:       const Offset(0, 3),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onConfirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor:     Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(S.of(context, 'booking.confirmRide'),
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 16,
                  fontWeight: FontWeight.w800, letterSpacing: 0.2,
                )),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color:        Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2), width: 1),
                ),
                child: Text('ETB ${fare.toStringAsFixed(0)}',
                  style: GoogleFonts.poppins(
                    color: _gold, fontSize: 13,
                    fontWeight: FontWeight.w800,
                  )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Promo dialog
// ─────────────────────────────────────────────────────────────────────────────
class _PromoDialog extends StatelessWidget {
  const _PromoDialog({
    required this.onApply,
    required this.controller,
  });
  final ValueChanged<String>  onApply;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:           RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22)),
      backgroundColor: Colors.white,
      title: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color:        _gold.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.local_offer_rounded,
              color: _gold, size: 20),
        ),
        const SizedBox(width: 10),
        Text(S.of(context, 'booking.promoCode'),
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.w700, fontSize: 16, color: _darkGreen)),
      ]),
      content: TextField(
        controller:            controller,
        autofocus:             true,
        textCapitalization:    TextCapitalization.characters,
        style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 2),
        decoration: InputDecoration(
          hintText:   'e.g. KORECHA10',
          hintStyle:  GoogleFonts.poppins(
              fontSize: 13, color: const Color(0xFFBBBBBB),
              letterSpacing: 0.5, fontWeight: FontWeight.w400),
          filled:     true,
          fillColor:  const Color(0xFFF5F5F5),
          prefixIcon: const Icon(Icons.confirmation_number_outlined,
              color: _green, size: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:   BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:   const BorderSide(color: _green, width: 1.5),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.of(context, 'common.cancel'),
              style: const TextStyle(color: Colors.grey)),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            if (controller.text.isNotEmpty) {
              onApply(controller.text.toUpperCase());
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: _green,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(S.of(context, 'common.ok'),
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
