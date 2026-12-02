import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../core/brand.dart';
import '../../data/models.dart';
import '../../data/ride_service.dart';
import '../ride/trip_screen.dart';
import 'widgets/booking_sheet.dart';

// ── Brand shorthands ─────────────────────────────────────────────────────────
const _green     = KorechaColors.deepGreen;
const _gold      = KorechaColors.gold;

class BookingScreen extends StatelessWidget {
  const BookingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final active = context.watch<ActiveTrip>();
    if (active.trip != null &&
        active.trip!.status != TripStatus.completed &&
        active.trip!.status != TripStatus.cancelled) {
      return const TripScreen();
    }
    return const _BookingView();
  }
}

class _BookingView extends StatelessWidget {
  const _BookingView();

  @override
  Widget build(BuildContext context) {
    final service = context.read<RideService>();
    final center  = RideService.searchAreaCenter;

    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen map ───────────────────────────────────
          FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.korecha.korecha_ride',
              ),
              MarkerLayer(
                markers: [
                  for (final place in service.places)
                    Marker(
                      point: place.position,
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _green,
                          shape: BoxShape.circle,
                          border: Border.all(color: _gold, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 6,
                              color: Colors.black38,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: _gold,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // ── Top header bar ────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  // Brand badge
                  _KorechaBadge(),
                  const Spacer(),
                  // Notification bell
                  _MapIconButton(
                    icon: Icons.notifications_none_rounded,
                    onTap: () {},
                    badge: true,
                  ),
                  const SizedBox(width: 8),
                  // Profile avatar
                  _MapIconButton(
                    icon: Icons.person_outline_rounded,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),

          // ── Re-center FAB ─────────────────────────────────────
          Positioned(
            right: 16,
            bottom: 320,
            child: _MapIconButton(
              icon: Icons.my_location_rounded,
              onTap: () {},
              size: 48,
            ),
          ),

          // ── Booking sheet ─────────────────────────────────────
          const Align(
            alignment: Alignment.bottomCenter,
            child: BookingSheet(),
          ),
        ],
      ),
    );
  }
}

// ── Korecha brand badge ───────────────────────────────────────────────────────
class _KorechaBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/icon/korecha_icon_1024.png',
              width: 32,
              height: 32,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Korecha',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _green,
                  height: 1.1,
                ),
              ),
              Text(
                'Ride',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: _gold,
                  height: 1.1,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Map icon button ───────────────────────────────────────────────────────────
class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.icon,
    required this.onTap,
    this.size   = 44,
    this.badge  = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: _green, size: 22),
          ),
          if (badge)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: _gold,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
