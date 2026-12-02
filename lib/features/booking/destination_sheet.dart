import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/brand.dart';
import '../../data/models.dart';
import 'map_pick_screen.dart';

const _green     = KorechaColors.deepGreen;
const _darkGreen = Color(0xFF004D26);
const _gold      = KorechaColors.gold;

// ── Geocoding result ──────────────────────────────────────────────────────────
class _GeoResult {
  const _GeoResult({
    required this.shortName,
    required this.subtitle,
    required this.latlng,
  });
  final String shortName;
  final String subtitle;
  final LatLng latlng;
}

/// Full-featured place picker bottom sheet.
/// Typing → Nominatim geocoding → results list → tapping a result opens the
/// map with that pin pre-placed so the user can confirm or adjust.
class DestinationSheet extends StatefulWidget {
  const DestinationSheet({
    super.key,
    required this.places,
    this.isPickup = false,
  });

  final List<Place> places;
  final bool        isPickup;

  @override
  State<DestinationSheet> createState() => _DestinationSheetState();
}

class _DestinationSheetState extends State<DestinationSheet> {
  final _searchController = TextEditingController();
  final _searchFocus      = FocusNode();

  String            _query        = '';
  bool              _searching    = false;
  List<_GeoResult>  _geoResults   = [];
  Timer?            _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ── Saved-places filter (only used when no geocoding results) ─────────────
  List<Place> get _savedFiltered {
    if (_query.trim().isEmpty) return widget.places;
    final q = _query.toLowerCase();
    return widget.places
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.subtitle.toLowerCase().contains(q))
        .toList();
  }

  // ── Nominatim geocoding ───────────────────────────────────────────────────
  void _onSearchChanged(String query) {
    setState(() => _query = query);
    _debounce?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _geoResults = [];
        _searching  = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => _fetchGeo(query),
    );
  }

  Future<void> _fetchGeo(String query) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q':              query,
        'format':         'json',
        'addressdetails': '1',
        'limit':          '7',
        'countrycodes':   'et',
        'viewbox':        '38.0,8.5,39.6,13.6',
        'bounded':        '0',
      });

      final response = await http
          .get(uri, headers: {'User-Agent': 'KorechaRideApp/1.0'})
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List<dynamic>;
        final results = data.map((item) {
          final addr = item['address'] as Map<String, dynamic>? ?? {};
          final lat  = double.tryParse(item['lat'].toString()) ?? 0;
          final lng  = double.tryParse(item['lon'].toString()) ?? 0;
          final full = item['display_name']?.toString() ?? '';
          return _GeoResult(
            shortName: _short(addr, full),
            subtitle:  _sub(full),
            latlng:    LatLng(lat, lng),
          );
        }).toList();
        setState(() => _geoResults = results);
      }
    } catch (_) {
      // Network error — silent; saved list still shown
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  String _short(Map<String, dynamic> addr, String full) {
    final parts = <String>[];
    for (final key in [
      'amenity', 'road', 'neighbourhood', 'suburb', 'town', 'city'
    ]) {
      final v = addr[key]?.toString();
      if (v != null && v.isNotEmpty) parts.add(v);
      if (parts.length >= 2) break;
    }
    return parts.isNotEmpty ? parts.join(', ') : full.split(',').first.trim();
  }

  String _sub(String full) =>
      full.split(',').skip(1).take(2).join(',').trim();

  // ── Open map with the geocoded pin pre-placed ─────────────────────────────
  Future<void> _openMapWithResult(_GeoResult result) async {
    if (!mounted) return;
    final place = await Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) => MapPickScreen(
          title:           widget.isPickup ? 'Set Pickup' : 'Set Destination',
          isPickup:        widget.isPickup,
          initialLocation: result.latlng,
          initialLabel:    result.shortName,
        ),
      ),
    );
    if (place != null && mounted) {
      Navigator.of(context).pop(place);
    }
  }

  // ── Open map blank (Pick on Map button) ───────────────────────────────────
  Future<void> _pickOnMap() async {
    if (!mounted) return;
    final result = await Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) => MapPickScreen(
          title:    widget.isPickup ? 'Set Pickup' : 'Set Destination',
          isPickup: widget.isPickup,
        ),
      ),
    );
    if (result != null && mounted) Navigator.of(context).pop(result);
  }

  // ── GPS → open map centered on user ──────────────────────────────────────
  Future<void> _useGpsLocation() async {
    if (!mounted) return;
    final result = await Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) => MapPickScreen(
          title:        widget.isPickup ? 'Set Pickup' : 'Set Destination',
          isPickup:     widget.isPickup,
          useGpsOnOpen: true,
        ),
      ),
    );
    if (result != null && mounted) Navigator.of(context).pop(result);
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // Show geocoding results when available, otherwise fall back to saved list
    final bool hasGeoResults = _geoResults.isNotEmpty;
    final savedFiltered      = _savedFiltered;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize:     0.5,
      maxChildSize:     0.95,
      expand:           false,
      builder: (_, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDDDDD),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: widget.isPickup
                            ? _green.withValues(alpha: 0.1)
                            : _gold.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        widget.isPickup
                            ? Icons.my_location_rounded
                            : Icons.location_on_rounded,
                        color: widget.isPickup ? _green : _gold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.isPickup
                          ? 'Set Pickup Location'
                          : 'Set Destination',
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _darkGreen,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.close_rounded,
                            size: 16, color: Color(0xFF555555)),
                      ),
                    ),
                  ],
                ),
              ),

              // Search bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _query.isNotEmpty
                          ? _green.withValues(alpha: 0.4)
                          : const Color(0xFFE0E0E0),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      _searching
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _green,
                              ),
                            )
                          : Icon(
                              Icons.search_rounded,
                              color: _query.isNotEmpty
                                  ? _green
                                  : const Color(0xFFAAAAAA),
                              size: 20,
                            ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          focusNode:  _searchFocus,
                          autofocus:  true,
                          onChanged:  _onSearchChanged,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: const Color(0xFF1A1A1A),
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search any location…',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 14,
                              color: const Color(0xFFBBBBBB),
                            ),
                            border:   InputBorder.none,
                            isDense:  true,
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() {
                              _query      = '';
                              _geoResults = [];
                            });
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: Icon(Icons.cancel_rounded,
                                size: 18, color: Color(0xFFAAAAAA)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Quick actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        icon:    Icons.gps_fixed_rounded,
                        label:   'Use My Location',
                        color:   _green,
                        bgColor: _green.withValues(alpha: 0.08),
                        onTap:   _useGpsLocation,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickAction(
                        icon:    Icons.map_outlined,
                        label:   'Pick on Map',
                        color:   const Color(0xFF1565C0),
                        bgColor: const Color(0xFF1565C0)
                            .withValues(alpha: 0.07),
                        onTap:   _pickOnMap,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Results body ──────────────────────────────────
              Expanded(
                child: hasGeoResults
                    // ── Geocoded results (from map search) ────────
                    ? _GeoResultsList(
                        results:        _geoResults,
                        isPickup:       widget.isPickup,
                        onSelect:       _openMapWithResult,
                        scrollController: scrollController,
                      )
                    // ── Saved places (default / fallback) ─────────
                    : _SavedPlacesList(
                        places:          savedFiltered,
                        query:           _query,
                        scrollController: scrollController,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Geocoded results list ─────────────────────────────────────────────────────
class _GeoResultsList extends StatelessWidget {
  const _GeoResultsList({
    required this.results,
    required this.isPickup,
    required this.onSelect,
    required this.scrollController,
  });

  final List<_GeoResult>          results;
  final bool                      isPickup;
  final ValueChanged<_GeoResult>  onSelect;
  final ScrollController          scrollController;

  @override
  Widget build(BuildContext context) {
    final accentColor = isPickup ? _green : _gold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Row(
            children: [
              Icon(Icons.public_rounded, size: 13, color: accentColor),
              const SizedBox(width: 6),
              Text(
                'MAP RESULTS',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Divider(
                  color: accentColor.withValues(alpha: 0.2),
                  thickness: 1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${results.length}',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller:   scrollController,
            padding:      const EdgeInsets.fromLTRB(12, 0, 12, 24),
            itemCount:    results.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1, indent: 60, color: Color(0xFFF2F2F2),
            ),
            itemBuilder: (_, i) {
              final r = results[i];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelect(r),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.location_on_rounded,
                          color: accentColor, size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.shortName,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1A1A1A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (r.subtitle.isNotEmpty)
                              Text(
                                r.subtitle,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: const Color(0xFF888888),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      // "Open on map" indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.map_rounded,
                                size: 12, color: accentColor),
                            const SizedBox(width: 3),
                            Text(
                              'Map',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Saved places list ─────────────────────────────────────────────────────────
class _SavedPlacesList extends StatelessWidget {
  const _SavedPlacesList({
    required this.places,
    required this.query,
    required this.scrollController,
  });

  final List<Place>      places;
  final String           query;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Row(
            children: [
              Text(
                'SAVED PLACES',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF999999),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Divider(color: Color(0xFFE8E8E8), thickness: 1),
              ),
              if (places.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${places.length}',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _green,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: places.isEmpty
              ? _EmptySearch(query: query)
              : ListView.builder(
                  controller:  scrollController,
                  padding:     const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount:   places.length,
                  itemBuilder: (_, i) => _PlaceTile(place: places[i]),
                ),
        ),
      ],
    );
  }
}

// ── Quick action button ───────────────────────────────────────────────────────
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final IconData     icon;
  final String       label;
  final Color        color;
  final Color        bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1.2),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Saved place tile ──────────────────────────────────────────────────────────
class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.of(context).pop(place),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.location_on_rounded,
                  color: _gold, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
                  Text(
                    place.subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF888888),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFFCCCCCC), size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Empty search state ────────────────────────────────────────────────────────
class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded,
                size: 48, color: Color(0xFFCCCCCC)),
            const SizedBox(height: 10),
            Text(
              query.isEmpty
                  ? 'No saved places yet'
                  : 'No results for "$query"',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF555555),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Type more to search all locations,\nor use "Pick on Map"',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: const Color(0xFFAAAAAA)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
