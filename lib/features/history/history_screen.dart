import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../data/models.dart';
import '../../data/ride_service.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<RideService>().history;

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'trips.title'))),
      body: trips.isEmpty
          ? Center(child: Text(S.of(context, 'trips.empty')))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: trips.length,
              itemBuilder: (context, i) {
                final trip = trips[i];
                return _TripTile(trip: trip);
              },
            ),
    );
  }
}

class _TripTile extends StatelessWidget {
  const _TripTile({required this.trip});

  final Trip trip;

  static const _paymentLabel = {
    PaymentMethod.cash: 'trips.method.cash',
    PaymentMethod.mobile: 'trips.method.mobile',
    PaymentMethod.card: 'trips.method.card',
  };

  Color get _statusColor => switch (trip.status) {
        TripStatus.completed => KorechaColors.deepGreen,
        TripStatus.cancelled => Colors.red.shade700,
        _ => KorechaColors.gold,
      };

  @override
  Widget build(BuildContext context) {
    final date = trip.createdAt;
    final currency = S.of(context, 'common.etb');
    final net = trip.quote.amount - (trip.discount ?? 0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            trip.status == TripStatus.completed
                ? Icons.check_circle_rounded
                : Icons.cancel_rounded,
            color: _statusColor,
          ),
        ),
        title: Text(
          '${trip.pickup.name} → ${trip.destination.name}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${date.day}/${date.month}/${date.year} · '
            '${S.of(context, _paymentLabel[trip.paymentMethod]!)} · '
            '${trip.quote.distanceKm.toStringAsFixed(1)} ${S.of(context, 'common.km')}',
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$currency ${net.toStringAsFixed(0)}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            Text(
              S.of(context, 'ride.status.${trip.status.key}'),
              style: TextStyle(
                color: _statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        onTap: () => _showReceipt(context),
      ),
    );
  }

  void _showReceipt(BuildContext context) {
    final currency = S.of(context, 'common.etb');
    final net = trip.quote.amount - (trip.discount ?? 0);
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                S.of(context, 'trips.receipt'),
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 16),
            _row(
              context,
              'Trip',
              '${trip.pickup.name} → ${trip.destination.name}',
            ),
            _row(
              context,
              'Category',
              trip.category.label,
            ),
            _row(
              context,
              S.of(context, 'booking.distance'),
              '${trip.quote.distanceKm.toStringAsFixed(1)} km',
            ),
            _row(
              context,
              S.of(context, 'trips.fare'),
              '$currency ${trip.quote.amount.toStringAsFixed(0)}',
            ),
            if (trip.discount != null)
              _row(
                context,
                S.of(context, 'booking.promoCode'),
                '-$currency ${trip.discount!.toStringAsFixed(0)}',
              ),
            _row(
              context,
              S.of(context, 'trips.fare'),
              '$currency ${net.toStringAsFixed(0)}',
              bold: true,
            ),
            _row(
              context,
              S.of(context, 'trips.payment'),
              S.of(
                context,
                _paymentLabel[trip.paymentMethod]!,
              ),
            ),
            _row(
              context,
              'Status',
              S.of(context, 'ride.status.${trip.status.key}'),
            ),
            if (trip.driver != null)
              _row(context, 'Driver', '${trip.driver!.name} · ${trip.driver!.plate}'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(S.of(context, 'common.close')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: bold
                ? const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)
                : const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
