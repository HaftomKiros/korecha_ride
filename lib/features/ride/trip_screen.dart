import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../data/models.dart';
import '../../data/ride_service.dart';

/// Live trip view: map, status, driver card, PIN, share, cancel.
class TripScreen extends StatelessWidget {
  const TripScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<ActiveTrip>().trip!;

    return Scaffold(
      body: Stack(
        children: [
          _TripMap(trip: trip),
          SafeArea(
            child: Column(
              children: [
                _StatusHeader(trip: trip),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _TripSheet(trip: trip),
          ),
        ],
      ),
    );
  }
}

class _TripMap extends StatelessWidget {
  const _TripMap({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final center = trip.driverPosition ?? trip.pickup.position;
    final points = <LatLng>[
      trip.pickup.position,
      trip.destination.position,
    ];

    return FlutterMap(
      options: MapOptions(
        initialCenter: center,
        initialZoom: 14,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.korecha.korecha_ride',
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: points,
              strokeWidth: 4,
              color: KorechaColors.deepGreen,
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: trip.pickup.position,
              width: 36,
              height: 36,
              child: const Icon(
                Icons.radio_button_checked_rounded,
                color: KorechaColors.deepGreen,
                size: 32,
              ),
            ),
            Marker(
              point: trip.destination.position,
              width: 36,
              height: 36,
              child: const Icon(
                Icons.location_on_rounded,
                color: KorechaColors.gold,
                size: 34,
              ),
            ),
            if (trip.driverPosition != null)
              Marker(
                point: trip.driverPosition!,
                width: 44,
                height: 44,
                child: Container(
                  decoration: const BoxDecoration(
                    color: KorechaColors.gold,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(blurRadius: 8, color: Colors.black38),
                    ],
                  ),
                  child: const Icon(
                    Icons.directions_car_rounded,
                    color: Colors.black,
                    size: 26,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context, 'ride.status.${trip.status.key}');
    final eta = trip.status == TripStatus.driverArriving
        ? S.of(context, 'ride.arrivesIn').replaceAll('{min}', '4')
        : null;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(blurRadius: 20, color: Colors.black26)],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: KorechaColors.gold.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.directions_car_rounded,
              color: KorechaColors.deepGreen,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (eta != null)
                  Text(eta, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          if (trip.status == TripStatus.searching)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
        ],
      ),
    );
  }
}

class _TripSheet extends StatelessWidget {
  const _TripSheet({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: const [BoxShadow(blurRadius: 30, color: Colors.black26)],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trip.status == TripStatus.searching) ...[
              Text(S.of(context, 'ride.searchingBody')),
              const SizedBox(height: 16),
            ],
            if (trip.driver != null) ...[
              _DriverCard(trip: trip),
              const SizedBox(height: 12),
            ],
            if (trip.status == TripStatus.searching) ...[
              OutlinedButton(
                onPressed: () =>
                    context.read<RideService>().cancelActiveTrip(),
                child: Text(S.of(context, 'ride.cancelRide')),
              ),
            ],
            if (trip.status == TripStatus.accepted ||
                trip.status == TripStatus.driverArriving ||
                trip.status == TripStatus.driverArrived)
              ...[
              _PinCard(trip: trip),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _share(context, trip),
                      icon: const Icon(Icons.share_rounded),
                      label: Text(S.of(context, 'ride.shareTrip')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          context.read<RideService>().cancelActiveTrip(),
                      child: Text(S.of(context, 'ride.cancelRide')),
                    ),
                  ),
                ],
              ),
            ],
            if (trip.status == TripStatus.inProgress) ...[
              _PinCard(trip: trip),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _share(context, trip),
                icon: const Icon(Icons.share_rounded),
                label: Text(S.of(context, 'ride.shareTrip')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _share(BuildContext context, Trip trip) {
    final body = S.of(context, 'ride.shareBody')
        .replaceAll('{id}', trip.id)
        .replaceAll(
          '{status}',
          S.of(context, 'ride.status.${trip.status.key}'),
        )
        .replaceAll('{plate}', trip.driver?.plate ?? '');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(body)),
    );
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final driver = trip.driver!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: KorechaColors.deepGreen,
            child: Text(
              driver.photoInitials,
              style: const TextStyle(color: KorechaColors.gold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driver.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text('${driver.vehicle} · ${driver.plate}'),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: KorechaColors.gold,
                      size: 18,
                    ),
                    Text('${driver.rating} (${driver.trips})'),
                  ],
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton.filledTonal(
                onPressed: () {},
                icon: const Icon(Icons.phone_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PinCard extends StatelessWidget {
  const _PinCard({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KorechaColors.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: KorechaColors.gold.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Text(
            S.of(context, 'ride.tripPin'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            S.of(context, 'ride.tripPinBody'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            trip.pin,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: 12,
              color: KorechaColors.deepGreen,
            ),
          ),
        ],
      ),
    );
  }
}
