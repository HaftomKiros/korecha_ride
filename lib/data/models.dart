import 'package:latlong2/latlong.dart';

enum TripStatus {
  requested,
  searching,
  accepted,
  driverArriving,
  driverArrived,
  inProgress,
  completed,
  cancelled,
}

extension TripStatusName on TripStatus {
  String get key => switch (this) {
        TripStatus.requested => 'requested',
        TripStatus.searching => 'searching',
        TripStatus.accepted => 'accepted',
        TripStatus.driverArriving => 'driver_arriving',
        TripStatus.driverArrived => 'driver_arrived',
        TripStatus.inProgress => 'in_progress',
        TripStatus.completed => 'completed',
        TripStatus.cancelled => 'cancelled',
      };

  bool get isActive => switch (this) {
        TripStatus.accepted ||
        TripStatus.driverArriving ||
        TripStatus.driverArrived ||
        TripStatus.inProgress =>
          true,
        _ => false,
      };
}

enum RideCategoryKey { standard, comfort, taxi }

enum PaymentMethod { cash, mobile, card }

class RideCategory {
  final RideCategoryKey key;
  final String label;
  final double baseFare;
  final double perKm;
  final int seats;

  const RideCategory({
    required this.key,
    required this.label,
    required this.baseFare,
    required this.perKm,
    required this.seats,
  });
}

class Place {
  final String id;
  final String name;
  final String subtitle;
  final LatLng position;

  const Place({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.position,
  });
}

class DriverInfo {
  final String name;
  final String plate;
  final String vehicle;
  final double rating;
  final int trips;
  final String phone;
  final String photoInitials;

  const DriverInfo({
    required this.name,
    required this.plate,
    required this.vehicle,
    required this.rating,
    required this.trips,
    required this.phone,
    required this.photoInitials,
  });
}

class FareQuote {
  final double distanceKm;
  final int durationMin;
  final double amount;

  const FareQuote({
    required this.distanceKm,
    required this.durationMin,
    required this.amount,
  });
}

class Trip {
  final String id;
  final Place pickup;
  final Place destination;
  final RideCategory category;
  final FareQuote quote;
  final String pin;
  final PaymentMethod paymentMethod;
  final String? note;
  final double? discount;
  final DateTime createdAt;
  final TripStatus status;
  final DriverInfo? driver;
  final LatLng? driverPosition;
  final DateTime? completedAt;

  const Trip({
    required this.id,
    required this.pickup,
    required this.destination,
    required this.category,
    required this.quote,
    required this.pin,
    required this.paymentMethod,
    this.note,
    this.discount,
    required this.createdAt,
    this.status = TripStatus.requested,
    this.driver,
    this.driverPosition,
    this.completedAt,
  });

  Trip copyWith({
    TripStatus? status,
    DriverInfo? driver,
    LatLng? driverPosition,
    DateTime? completedAt,
  }) =>
      Trip(
        id: id,
        pickup: pickup,
        destination: destination,
        category: category,
        quote: quote,
        pin: pin,
        paymentMethod: paymentMethod,
        note: note,
        discount: discount,
        createdAt: createdAt,
        status: status ?? this.status,
        driver: driver ?? this.driver,
        driverPosition: driverPosition ?? this.driverPosition,
        completedAt: completedAt ?? this.completedAt,
      );
}

class SupportCase {
  final String id;
  final String subject;
  final String message;
  final bool urgent;
  final String status; // open | resolved
  final DateTime createdAt;

  const SupportCase({
    required this.id,
    required this.subject,
    required this.message,
    required this.urgent,
    required this.status,
    required this.createdAt,
  });
}
