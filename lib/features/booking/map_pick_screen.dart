import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/brand.dart';
import '../../data/models.dart';

const _green     = KorechaColors.deepGreen;
const _darkGreen = Color(0xFF004D26);
const _gold      = KorechaColors.gold;

// ── Nominatim result ──────────────────────────────────────────────────────────
class _GeoResult {
  const _GeoResult({
    required this.displayName,
    required this.shortName,
    required this.latlng,
  });

  final String displayName;
  final String shortName;
  final LatLng latlng;
}

/// Full-screen map where the user can:
///  • Type an address → Nominatim geocoding → results list → drop pin
///  • Tap anywhere on the map to drop a pin
///  • Use the GPS button to jump to their real location
///  • Confirm the selected point
class MapPickScreen extends StatefulWidget {
  const MapPickScreen({
    super.key,
    required this.title,
    required this.isPickup,
    this.useGpsOnOpen    = false,
    this.initialLocation,
    this.initialLabel    = '',
  });

  final String  title;
  final bool    isPickup;
  final bool    useGpsOnOpen;
  final LatLng? initialLocation;  // pre-place a pin here on open
  final String  initialLabel;     // label for the pre-placed pin

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  static const _defaultCenter = LatLng(9.0192, 38.7525); // Addis Ababa

  final _mapController    = MapController();
  final _searchController = TextEditingController();
  final _searchFocus      = FocusNode();

  LatLng?           _picked;
  String            _pickedLabel    = '';
  bool              _locating       = false;
  bool              _searching      = false;
  List<_GeoResult>  _results        = [];
  bool              _showResults    = false;
  Timer?            _debounce;

  @override
  void initState() {
    super.initState();
    // Pre-place a pin if the caller passed an initial location (from geocoding)
    if (widget.initialLocation != null) {
      _picked      = widget.initialLocation;
      _pickedLabel = widget.initialLabel;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(widget.initialLocation!, 16);
      });
    } else if (widget.useGpsOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToMyLocation());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ── Geocoding (Nominatim) ─────────────────────────────────────────────────
  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _results     = [];
        _showResults = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () => _search(query));
  }

  Future<void> _search(String query) async {
    setState(() => _searching = true);
    try {
      // Nominatim – biased toward Ethiopia, free, no key required.
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q':              query,
        'format':         'json',
        'addressdetails': '1',
        'limit':          '8',
        'countrycodes':   'et',         // bias to Ethiopia
        'viewbox':        '38.0,8.5,39.6,13.6', // bounding box Ethiopia
        'bounded':        '0',
      });

      final response = await http.get(
        uri,
        headers: {'User-Agent': 'KorechaRideApp/1.0'},
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List<dynamic>;
        final results = data.map((item) {
          final addr    = item['address'] as Map<String, dynamic>? ?? {};
          final lat     = double.tryParse(item['lat'].toString()) ?? 0;
          final lng     = double.tryParse(item['lon'].toString()) ?? 0;
          final display = item['display_name']?.toString() ?? '';

          // Build a short readable name from address components
          final short = _buildShortName(addr, display);

          return _GeoResult(
            displayName: display,
            shortName:   short,
            latlng:      LatLng(lat, lng),
          );
        }).toList();

        if (mounted) {
          setState(() {
            _results     = results;
            _showResults = results.isNotEmpty;
          });
        }
      }
    } catch (_) {
      // Network error — silently fail, user can tap map instead
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  String _buildShortName(Map<String, dynamic> addr, String fallback) {
    final parts = <String>[];
    for (final key in [
      'amenity', 'road', 'neighbourhood', 'suburb',
      'town', 'city', 'county'
    ]) {
      final v = addr[key]?.toString();
      if (v != null && v.isNotEmpty) parts.add(v);
      if (parts.length >= 2) break;
    }
    if (parts.isEmpty) {
      // Take only the first segment of the full display_name
      return fallback.split(',').first.trim();
    }
    return parts.join(', ');
  }

  void _selectResult(_GeoResult result) {
    _searchController.text = result.shortName;
    _searchFocus.unfocus();
    _mapController.move(result.latlng, 16);
    setState(() {
      _picked      = result.latlng;
      _pickedLabel = result.shortName;
      _showResults = false;
      _results     = [];
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _results     = [];
      _showResults = false;
    });
  }

  // ── GPS ───────────────────────────────────────────────────────────────────
  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        if (mounted) _showPermissionDeniedDialog();
        return;
      }
      if (perm == LocationPermission.denied) {
        if (mounted) {
          _showSnack('Location permission denied', isError: true);
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final latlng = LatLng(pos.latitude, pos.longitude);
      _mapController.move(latlng, 16);
      setState(() {
        _picked      = latlng;
        _pickedLabel = 'My Location';
      });
    } catch (e) {
      if (mounted) _showSnack('Could not get location', isError: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.location_off_rounded,
                color: Colors.red.shade400, size: 20),
          ),
          const SizedBox(width: 10),
          Text('Location Denied',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700, fontSize: 16)),
        ]),
        content: Text(
          'Location access was permanently denied.\n'
          'Please enable it in Settings → Apps → Korecha.',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            style: FilledButton.styleFrom(backgroundColor: _green),
            child: Text('Open Settings',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins()),
      backgroundColor: isError ? Colors.red.shade400 : _green,
    ));
  }

  // ── Confirm ───────────────────────────────────────────────────────────────
  void _confirm() {
    if (_picked == null) return;
    final label = _pickedLabel.isNotEmpty ? _pickedLabel : 'Selected Location';
    final place = Place(
      id:       'custom_${_picked!.latitude}_${_picked!.longitude}',
      name:     label,
      subtitle: '${_picked!.latitude.toStringAsFixed(5)}, '
                '${_picked!.longitude.toStringAsFixed(5)}',
      position: _picked!,
    );
    Navigator.of(context).pop(place);
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final markerColor = widget.isPickup ? _green : _gold;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: 13,
              onTap: (_, latlng) {
                _searchFocus.unfocus();
                setState(() {
                  _picked      = latlng;
                  _pickedLabel = '';
                  _showResults = false;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.korecha.korecha_ride',
              ),
              if (_picked != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point:     _picked!,
                      width:     48,
                      height:    60,
                      alignment: Alignment.topCenter,
                      child: _Pin(color: markerColor),
                    ),
                  ],
                ),
            ],
          ),

          // ── Top search bar + back ─────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      // Back button
                      _TopButton(
                        onTap: () => Navigator.of(context).pop(),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: Color(0xFF333333)),
                      ),
                      const SizedBox(width: 10),

                      // Search field
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 12),
                              Icon(
                                widget.isPickup
                                    ? Icons.my_location_rounded
                                    : Icons.search_rounded,
                                color: _searching
                                    ? _gold
                                    : (_searchController.text.isNotEmpty
                                        ? _green
                                        : const Color(0xFFAAAAAA)),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  focusNode:  _searchFocus,
                                  onChanged:  _onSearchChanged,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF1A1A1A),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: widget.isPickup
                                        ? 'Search pickup location…'
                                        : 'Search destination…',
                                    hintStyle: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFFBBBBBB),
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                ),
                              ),
                              if (_searching)
                                const Padding(
                                  padding: EdgeInsets.only(right: 12),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _green,
                                    ),
                                  ),
                                )
                              else if (_searchController.text.isNotEmpty)
                                GestureDetector(
                                  onTap: _clearSearch,
                                  child: const Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(Icons.cancel_rounded,
                                        size: 18,
                                        color: Color(0xFFAAAAAA)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // ── Search results dropdown ─────────────────────────────
                  if (_showResults && _results.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 6, left: 54),
                      constraints: const BoxConstraints(maxHeight: 260),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFF0F0F0),
                        ),
                        itemBuilder: (_, i) {
                          final r = _results[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _selectResult(r),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: markerColor
                                          .withValues(alpha: 0.1),
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.location_on_rounded,
                                      color: markerColor,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.shortName,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                const Color(0xFF1A1A1A),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          r.displayName
                                              .split(',')
                                              .skip(1)
                                              .take(2)
                                              .join(',')
                                              .trim(),
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color:
                                                const Color(0xFF888888),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.north_west_rounded,
                                    size: 14,
                                    color: Color(0xFFCCCCCC),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Instruction banner (only when no pin and no results) ───────────
          if (_picked == null && !_showResults)
            Positioned(
              top: 120,
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.touch_app_rounded,
                        color: markerColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Search above or tap the map to drop a pin',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: const Color(0xFF444444),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── GPS FAB ───────────────────────────────────────────────────────
          Positioned(
            right: 16,
            bottom: _picked != null ? 190 : 100,
            child: _locating
                ? _TopButton(
                    size: 48,
                    onTap: () {},
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _green,
                      ),
                    ),
                  )
                : _TopButton(
                    size: 48,
                    onTap: _goToMyLocation,
                    child: const Icon(Icons.gps_fixed_rounded,
                        color: _green, size: 22),
                  ),
          ),

          // ── Bottom confirm panel ──────────────────────────────────────────
          if (_picked != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ConfirmPanel(
                latlng:   _picked!,
                label:    _pickedLabel,
                isPickup: widget.isPickup,
                onClear:  () => setState(() {
                  _picked      = null;
                  _pickedLabel = '';
                }),
                onConfirm: _confirm,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Pin widget ────────────────────────────────────────────────────────────────
class _Pin extends StatelessWidget {
  const _Pin({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.5),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.circle, color: Colors.white, size: 10),
        ),
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

// ── Bottom confirm panel ──────────────────────────────────────────────────────
class _ConfirmPanel extends StatelessWidget {
  const _ConfirmPanel({
    required this.latlng,
    required this.label,
    required this.isPickup,
    required this.onClear,
    required this.onConfirm,
  });

  final LatLng       latlng;
  final String       label;
  final bool         isPickup;
  final VoidCallback onClear;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final markerColor = isPickup ? _green : _gold;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: markerColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isPickup
                        ? Icons.my_location_rounded
                        : Icons.location_on_rounded,
                    color: markerColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.isNotEmpty ? label : 'Selected Location',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A1A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${latlng.latitude.toStringAsFixed(5)}, '
                        '${latlng.longitude.toStringAsFixed(5)}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF888888),
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onClear,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.close_rounded,
                        size: 16, color: Color(0xFF666666)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_green, _darkGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: _gold.withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isPickup ? 'Set as Pickup' : 'Set as Destination',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isPickup
                              ? Icons.my_location_rounded
                              : Icons.location_on_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

// ── Shared icon button ────────────────────────────────────────────────────────
class _TopButton extends StatelessWidget {
  const _TopButton({
    required this.onTap,
    required this.child,
    this.size = 44,
  });

  final VoidCallback onTap;
  final Widget       child;
  final double       size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
