import 'dart:async';
import 'dart:math';

import 'package:latlong2/latlong.dart';

import 'models.dart';

/// Mock implementation of the ride service. It simulates the API from the
/// RIDE v1.0 requirements: OTP echo, fare estimate, request -> searching ->
/// accepted -> arriving -> arrived -> in progress -> completed, plus driver
/// movement. Swap this for the real HTTP client when api.md is available.
class RideService {
  RideService() {
    _history = _seededHistory();
  }

  static const searchAreaCenter = LatLng(9.0192, 38.7525); // Addis Ababa
  static const speedKmh = 22.0;
  static const minimumFare = 70.0;

  final List<Place> places = [
    Place(
      id: 'p1',
      name: 'Bole Airport',
      subtitle: 'Terminal 1, Bole',
      position: LatLng(8.9773, 38.7891),
    ),
    Place(
      id: 'p2',
      name: 'Meskel Square',
      subtitle: 'Kirkos',
      position: LatLng(9.0105, 38.7613),
    ),
    Place(
      id: 'p3',
      name: 'Piassa',
      subtitle: 'Arada',
      position: LatLng(9.0321, 38.7497),
    ),
    Place(
      id: 'p4',
      name: 'Megenagna',
      subtitle: 'Yeka',
      position: LatLng(9.0215, 38.7993),
    ),
    Place(
      id: 'p5',
      name: 'Sarbet',
      subtitle: 'Nifas Silk-Lafto',
      position: LatLng(8.9973, 38.7369),
    ),
    Place(
      id: 'p6',
      name: 'Kality',
      subtitle: 'Akaki Kality',
      position: LatLng(8.9522, 38.8061),
    ),
  ];

  final List<RideCategory> categories = const [
    RideCategory(
      key: RideCategoryKey.standard,
      label: 'Standard',
      baseFare: 60,
      perKm: 12,
      seats: 4,
    ),
    RideCategory(
      key: RideCategoryKey.comfort,
      label: 'Comfort',
      baseFare: 85,
      perKm: 17,
      seats: 4,
    ),
    RideCategory(
      key: RideCategoryKey.taxi,
      label: 'Taxi',
      baseFare: 50,
      perKm: 10,
      seats: 3,
    ),
  ];

  static const _drivers = [
    DriverInfo(
      name: 'Abebe T.',
      plate: '3 A 45219',
      vehicle: 'Toyota Corolla · Silver',
      rating: 4.8,
      trips: 1240,
      phone: '+251911223344',
      photoInitials: 'AT',
    ),
    DriverInfo(
      name: 'Yonas G.',
      plate: '2 B 77801',
      vehicle: 'Suzuki Dzire · White',
      rating: 4.6,
      trips: 870,
      phone: '+251911445566',
      photoInitials: 'YG',
    ),
    DriverInfo(
      name: 'Marta K.',
      plate: '6 C 10933',
      vehicle: 'Hyundai Accent · Blue',
      rating: 4.9,
      trips: 2103,
      phone: '+251911667788',
      photoInitials: 'MK',
    ),
  ];

  final _random = Random();

  final Map<String, double> promos = {
    'KORECHA10': 0.10,
    'WELCOME': 0.15,
  };

  List<Trip> _history = [];
  List<Trip> get history => List.unmodifiable(_history);
  final List<SupportCase> _cases = [];
  List<SupportCase> get cases => List.unmodifiable(_cases);

  Stream<Trip> get activeTripStream => _tripController.stream;
  final _tripController = StreamController<Trip>.broadcast();

  Trip? _activeTrip;
  Timer? _lifecycleTimer;

  String requestOtp() {
    return (100000 + _random.nextInt(900000)).toString();
  }

  String generatePin() {
    return (1000 + _random.nextInt(9000)).toString();
  }

  FareQuote estimate(
    Place pickup,
    Place destination,
    RideCategory category,
  ) {
    const distance = Distance();
    final km = distance(pickup.position, destination.position) / 1000;
    final raw = category.baseFare + km * category.perKm;
    final amount = max(raw, minimumFare);
    final durationMin = (km / speedKmh * 60).round();
    return FareQuote(
      distanceKm: km,
      durationMin: durationMin,
      amount: (amount).roundToDouble(),
    );
  }

  double? validatePromo(String code, double fare) {
    final factor = promos[code.toUpperCase()];
    if (factor == null) return null;
    final discount = fare * factor;
    return discount > fare ? fare : discount;
  }

  Trip createTrip({
    required Place pickup,
    required Place destination,
    required RideCategory category,
    required PaymentMethod paymentMethod,
    String? note,
    double? discount,
  }) {
    final quote = estimate(pickup, destination, category);
    final trip = Trip(
      id: 'KRC-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}',
      pickup: pickup,
      destination: destination,
      category: category,
      quote: quote,
      pin: generatePin(),
      paymentMethod: paymentMethod,
      note: note,
      discount: discount,
      createdAt: DateTime.now(),
      status: TripStatus.requested,
    );
    _activeTrip = trip;
    _emit(trip);

    // Requested -> Searching, as in the requirements.
    Future.delayed(const Duration(milliseconds: 600), () {
      _update(trip.copyWith(status: TripStatus.searching));
      _searchForDriver();
    });
    return trip;
  }

  void _searchForDriver() {
    final trip = _activeTrip;
    if (trip == null) return;
    _lifecycleTimer = Timer(const Duration(seconds: 4), () {
      final driver = _drivers[_random.nextInt(_drivers.length)];
      final driverPos = _offset(trip.pickup.position, 900); // within ~900 m
      _update(
        trip.copyWith(
          status: TripStatus.accepted,
          driver: driver,
          driverPosition: driverPos,
        ),
      );
      _advanceAfterAcceptance();
    });
  }

  void _advanceAfterAcceptance() {
    _lifecycleTimer = Timer(const Duration(seconds: 8), () {
      final trip = _activeTrip;
      if (trip == null) return;
      _update(trip.copyWith(status: TripStatus.driverArriving));
      _moveDriverToPickup();
    });
  }

  void _moveDriverToPickup() {
    var arrived = false;
    _lifecycleTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final trip = _activeTrip;
      if (trip == null || arrived) return;
      if (trip.status != TripStatus.driverArriving) return;

      final target = trip.pickup.position;
      final current = trip.driverPosition ?? target;
      final latStep = (target.latitude - current.latitude) / 6;
      final lngStep = (target.longitude - current.longitude) / 6;
      final next = LatLng(
        current.latitude + latStep + (latStep == 0 ? 0 : 0),
        current.longitude + lngStep,
      );

      if ((target.latitude - next.latitude).abs() < 0.00025 &&
          (target.longitude - next.longitude).abs() < 0.00025) {
        arrived = true;
        _update(trip.copyWith(
          status: TripStatus.driverArrived,
          driverPosition: target,
        ));
        _startAfterPin();
        return;
      }
      _update(trip.copyWith(driverPosition: next));
    });
  }

  void _startAfterPin() {
    _lifecycleTimer = Timer(const Duration(seconds: 10), () {
      final trip = _activeTrip;
      if (trip == null) return;
      _update(trip.copyWith(status: TripStatus.inProgress));
      _complete();
    });
  }

  void _complete() {
    _lifecycleTimer = Timer(const Duration(seconds: 12), () {
      final trip = _activeTrip;
      if (trip == null) return;
      final done = trip.copyWith(
        status: TripStatus.completed,
        completedAt: DateTime.now(),
      );
      _activeTrip = done;
      _emit(done);
      _history = [done, ..._history];
      _activeTrip = null;
    });
  }

  void cancelActiveTrip() {
    _lifecycleTimer?.cancel();
    final trip = _activeTrip;
    if (trip == null) return;
    final cancelled = trip.copyWith(
      status: TripStatus.cancelled,
      completedAt: DateTime.now(),
    );
    _activeTrip = null;
    _emit(cancelled);
    _history = [cancelled, ..._history];
  }

  Trip? get activeTrip => _activeTrip;

  void addSupportCase({
    required String subject,
    required String message,
    required bool urgent,
  }) {
    _cases.insert(
      0,
      SupportCase(
        id: 'SC-${1000 + _cases.length + 1}',
        subject: subject,
        message: message,
        urgent: urgent,
        status: 'open',
        createdAt: DateTime.now(),
      ),
    );
  }

  void addDriverRating(String tripId, int stars, String comment) {
    // In the full product this posts to the ratings endpoint.
  }

  void _update(Trip trip) {
    _activeTrip = trip;
    _emit(trip);
  }

  void _emit(Trip trip) {
    if (!_tripController.isClosed) _tripController.add(trip);
  }

  LatLng _offset(LatLng base, double meters) {
    final angle = _random.nextDouble() * 2 * pi;
    final dx = meters * cos(angle);
    final dy = meters * sin(angle);
    return LatLng(
      base.latitude + dy / 111320,
      base.longitude + dx / (111320 * cos(base.latitude * pi / 180)),
    );
  }

  List<Trip> _seededHistory() {
    final now = DateTime.now();
    final std = categories.first;
    final pickup = places[1];
    final quote = FareQuote(
      distanceKm: 5.4,
      durationMin: 15,
      amount: 125,
    );
    return [
      Trip(
        id: 'KRC-84120',
        pickup: pickup,
        destination: places[0],
        category: std,
        quote: quote,
        pin: '4821',
        paymentMethod: PaymentMethod.cash,
        createdAt: now.subtract(const Duration(days: 2)),
        status: TripStatus.completed,
        driver: _drivers[2],
        completedAt: now.subtract(const Duration(days: 2, hours: -1)),
      ),
      Trip(
        id: 'KRC-83955',
        pickup: places[2],
        destination: places[4],
        category: categories[2],
        quote: const FareQuote(distanceKm: 3.8, durationMin: 11, amount: 88),
        pin: '1370',
        paymentMethod: PaymentMethod.mobile,
        createdAt: now.subtract(const Duration(days: 6)),
        status: TripStatus.completed,
        driver: _drivers[0],
        completedAt: now.subtract(const Duration(days: 6, hours: -1)),
      ),
      Trip(
        id: 'KRC-83010',
        pickup: places[3],
        destination: places[1],
        category: std,
        quote: const FareQuote(distanceKm: 4.7, durationMin: 13, amount: 117),
        pin: '5519',
        paymentMethod: PaymentMethod.cash,
        createdAt: now.subtract(const Duration(days: 12)),
        status: TripStatus.cancelled,
        completedAt: now.subtract(const Duration(days: 12)),
      ),
    ];
  }

  void dispose() {
    _lifecycleTimer?.cancel();
    _tripController.close();
  }
}
