import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/config/google_maps_config.dart';
import '../../core/services/device_location.dart';
import '../../core/theme/app_colors.dart';

class OfferLocationPick {
  const OfferLocationPick({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.fromCurrentLocation,
  });

  final double latitude;
  final double longitude;
  final String label;
  final bool fromCurrentLocation;
}

class _PlaceHit {
  const _PlaceHit({
    required this.title,
    required this.subtitle,
    required this.placeId,
  });

  final String title;
  final String subtitle;
  final String placeId;

  String get label {
    if (subtitle.isEmpty) return title;
    return '$title, $subtitle';
  }
}

/// Google map picker: search with suggestions, drag the pin, or use GPS.
class NewMotherPickOfferLocationScreen extends StatefulWidget {
  const NewMotherPickOfferLocationScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialLabel,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialLabel;

  @override
  State<NewMotherPickOfferLocationScreen> createState() =>
      _NewMotherPickOfferLocationScreenState();
}

class _NewMotherPickOfferLocationScreenState
    extends State<NewMotherPickOfferLocationScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  GoogleMapController? _map;
  late LatLng _center;
  String _label = 'Move the map to choose a place';
  bool _locating = false;
  bool _searching = false;
  bool _searchMiss = false;
  bool _usingCurrent = false;
  bool _mapReady = false;
  bool _skipNextIdle = false;
  String? _searchError;
  int _searchGen = 0;
  List<_PlaceHit> _suggestions = const [];
  Timer? _searchDebounce;
  Timer? _labelDebounce;
  String _sessionToken = DateTime.now().microsecondsSinceEpoch.toString();

  @override
  void initState() {
    super.initState();
    final lat = widget.initialLatitude;
    final lng = widget.initialLongitude;
    if (lat != null && lng != null) {
      _center = LatLng(lat, lng);
      _label = widget.initialLabel?.trim().isNotEmpty == true
          ? widget.initialLabel!.trim()
          : _coordinateLabel(_center);
    } else {
      final cached = DeviceLocation.instance.cached;
      _center = cached == null
          ? const LatLng(31.5204, 74.3587)
          : LatLng(cached.latitude, cached.longitude);
      _label = cached == null
          ? 'Search, drag the map, or use your current location'
          : 'Your last location. Drag the map if this is not the place.';
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _labelDebounce?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String _coordinateLabel(LatLng point) {
    return '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
  }

  void _onQueryChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    final gen = ++_searchGen;
    if (query.length < 2) {
      setState(() {
        _suggestions = const [];
        _searching = false;
        _searchMiss = false;
        _searchError = null;
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchMiss = false;
      _searchError = null;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _loadSuggestions(query, gen);
    });
  }

  Future<void> _loadSuggestions(String query, int gen) async {
    final result = await _searchPlaces(query);
    if (!mounted || gen != _searchGen) return;
    setState(() {
      _searching = false;
      _suggestions = result.hits;
      _searchError = result.error;
      _searchMiss = result.hits.isEmpty && result.error == null;
    });
  }

  Future<void> _submitSearch() async {
    final query = _search.text.trim();
    if (query.isEmpty) return;
    _searchDebounce?.cancel();
    if (_suggestions.isNotEmpty) {
      await _selectHit(_suggestions.first);
      return;
    }
    final coords = _parseCoordinates(query);
    if (coords != null) {
      _searchFocus.unfocus();
      _moveTo(coords, label: _coordinateLabel(coords));
      return;
    }
    final gen = ++_searchGen;
    setState(() {
      _searching = true;
      _searchMiss = false;
      _searchError = null;
    });
    final result = await _searchPlaces(query);
    if (!mounted || gen != _searchGen) return;
    setState(() {
      _searching = false;
      _suggestions = result.hits;
      _searchError = result.error;
      _searchMiss = result.hits.isEmpty && result.error == null;
    });
    if (result.hits.isNotEmpty) await _selectHit(result.hits.first);
  }

  Future<void> _selectHit(_PlaceHit hit) async {
    _searchGen++;
    _search.text = hit.title;
    _search.selection = TextSelection.collapsed(offset: hit.title.length);
    _searchFocus.unfocus();
    setState(() {
      _suggestions = const [];
      _searching = false;
      _searchMiss = false;
      _searchError = null;
      _label = hit.label;
    });
    final point = await _placePoint(hit.placeId);
    _sessionToken = DateTime.now().microsecondsSinceEpoch.toString();
    if (!mounted) return;
    if (point == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that place on the map')),
      );
      return;
    }
    _moveTo(point, label: hit.label);
  }

  void _clearSearch() {
    _searchGen++;
    _searchDebounce?.cancel();
    _search.clear();
    setState(() {
      _suggestions = const [];
      _searching = false;
      _searchMiss = false;
      _searchError = null;
    });
    _searchFocus.requestFocus();
  }

  Future<({List<_PlaceHit> hits, String? error})> _searchPlaces(
    String query,
  ) async {
    final body = await _get(
      Uri.https('maps.googleapis.com', '/maps/api/place/autocomplete/json', {
        'input': query,
        'key': GoogleMapsConfig.apiKey,
        'language': 'en',
        'location': '${_center.latitude},${_center.longitude}',
        'radius': '50000',
        'sessiontoken': _sessionToken,
      }),
    );
    if (body == null) {
      return (
        hits: const <_PlaceHit>[],
        error: 'Place search did not respond',
      );
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) {
        return (
          hits: const <_PlaceHit>[],
          error: 'Place search did not respond',
        );
      }
      final status = decoded['status']?.toString() ?? '';
      if (status == 'ZERO_RESULTS') {
        return (hits: const <_PlaceHit>[], error: null);
      }
      if (status != 'OK') {
        final message = decoded['error_message']?.toString();
        return (
          hits: const <_PlaceHit>[],
          error: message == null || message.isEmpty
              ? 'Place search is unavailable'
              : message,
        );
      }
      final predictions = decoded['predictions'];
      if (predictions is! List) {
        return (hits: const <_PlaceHit>[], error: null);
      }
      final hits = <_PlaceHit>[];
      for (final item in predictions) {
        if (item is! Map) continue;
        final placeId = item['place_id']?.toString() ?? '';
        if (placeId.isEmpty) continue;
        final formatting = item['structured_formatting'];
        final title = formatting is Map
            ? formatting['main_text']?.toString() ?? ''
            : '';
        final subtitle = formatting is Map
            ? formatting['secondary_text']?.toString() ?? ''
            : '';
        final description = item['description']?.toString() ?? '';
        hits.add(
          _PlaceHit(
            title: title.isEmpty ? description : title,
            subtitle: subtitle,
            placeId: placeId,
          ),
        );
        if (hits.length == 6) break;
      }
      return (hits: hits, error: null);
    } catch (_) {
      return (hits: const <_PlaceHit>[], error: 'Place search did not respond');
    }
  }

  Future<LatLng?> _placePoint(String placeId) async {
    final body = await _get(
      Uri.https('maps.googleapis.com', '/maps/api/place/details/json', {
        'place_id': placeId,
        'fields': 'geometry,name,formatted_address',
        'key': GoogleMapsConfig.apiKey,
        'sessiontoken': _sessionToken,
      }),
    );
    if (body == null) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map || decoded['status']?.toString() != 'OK') {
        return null;
      }
      final result = decoded['result'];
      if (result is! Map) return null;
      final location = result['geometry'] is Map
          ? (result['geometry'] as Map)['location']
          : null;
      if (location is! Map) return null;
      final lat = _asDouble(location['lat']);
      final lng = _asDouble(location['lng']);
      if (lat == null || lng == null) return null;
      final address = result['formatted_address']?.toString().trim() ?? '';
      if (address.isNotEmpty && mounted) {
        setState(() => _label = address);
      }
      return LatLng(lat, lng);
    } catch (_) {
      return null;
    }
  }

  LatLng? _parseCoordinates(String query) {
    final match = RegExp(
      r'^\s*(-?\d+(?:\.\d+)?)\s*[, ]\s*(-?\d+(?:\.\d+)?)\s*$',
    ).firstMatch(query);
    if (match == null) return null;
    final lat = double.tryParse(match.group(1)!);
    final lng = double.tryParse(match.group(2)!);
    if (lat == null || lng == null) return null;
    if (lat.abs() > 90 || lng.abs() > 180) return null;
    return LatLng(lat, lng);
  }

  double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  void _scheduleLookup(LatLng point) {
    _labelDebounce?.cancel();
    _labelDebounce = Timer(const Duration(milliseconds: 400), () {
      _lookupName(point);
    });
  }

  Future<void> _lookupName(LatLng point) async {
    final name = await _reverseName(point.latitude, point.longitude);
    if (!mounted) return;
    if (_center.latitude != point.latitude ||
        _center.longitude != point.longitude) {
      return;
    }
    setState(() {
      _label = name ?? _coordinateLabel(point);
    });
  }

  Future<String?> _reverseName(double lat, double lng) async {
    final body = await _get(
      Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'latlng': '$lat,$lng',
        'key': GoogleMapsConfig.apiKey,
        'language': 'en',
      }),
    );
    if (body == null) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map || decoded['status']?.toString() != 'OK') {
        return null;
      }
      final results = decoded['results'];
      if (results is! List || results.isEmpty || results.first is! Map) {
        return null;
      }
      final address = (results.first as Map)['formatted_address']?.toString();
      if (address == null || address.trim().isEmpty) return null;
      return address.trim();
    } catch (_) {
      return null;
    }
  }

  Future<String?> _get(Uri uri) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 8),
      );
      if (response.statusCode != 200) return null;
      return await response.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _moveTo(
    LatLng point, {
    bool fromCurrent = false,
    String? label,
  }) async {
    _skipNextIdle = true;
    setState(() {
      _center = point;
      _usingCurrent = fromCurrent;
      _label = label ??
          (fromCurrent ? 'Your current location' : _coordinateLabel(point));
    });
    final map = _map;
    if (map != null) {
      await map.animateCamera(CameraUpdate.newLatLngZoom(point, 16));
    }
    _scheduleLookup(point);
  }

  Future<void> _zoomBy(double delta) async {
    final map = _map;
    if (map == null) return;
    await map.animateCamera(CameraUpdate.zoomBy(delta));
  }

  Future<void> _useCurrent() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final place = await DeviceLocation.instance.capture();
      if (!mounted) return;
      await _moveTo(
        LatLng(place.latitude, place.longitude),
        fromCurrent: true,
      );
    } catch (e) {
      if (!mounted) return;
      final blocked =
          DeviceLocation.instance.access != DeviceLocationAccess.granted;
      if (blocked) await DeviceLocation.instance.openSettings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StateError
                ? e.message
                : 'Could not read your current location.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _confirm() {
    Navigator.of(context).pop(
      OfferLocationPick(
        latitude: _center.latitude,
        longitude: _center.longitude,
        label: _label,
        fromCurrentLocation: _usingCurrent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSuggestions =
        _searching ||
        _suggestions.isNotEmpty ||
        _searchMiss ||
        _searchError != null;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                      color: AppColors.textDark,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Choose location',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _search,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                onChanged: _onQueryChanged,
                onSubmitted: (_) => _submitSearch(),
                decoration: InputDecoration(
                  hintText: 'Search an area, street, or city',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? IconButton(
                          onPressed: _submitSearch,
                          icon: const Icon(Icons.arrow_forward_rounded),
                        )
                      : IconButton(
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: const Color(0xFFFFF8FB),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.ringPink),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.ringPink),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.magenta,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _center,
                      zoom: 15,
                    ),
                    onMapCreated: (controller) {
                      _map = controller;
                      if (mounted) setState(() => _mapReady = true);
                    },
                    onCameraMove: (position) {
                      _center = position.target;
                    },
                    onCameraIdle: () {
                      if (_skipNextIdle) {
                        _skipNextIdle = false;
                        return;
                      }
                      if (!_mapReady) return;
                      setState(() {
                        _usingCurrent = false;
                        _label = 'Finding this place...';
                      });
                      _scheduleLookup(_center);
                    },
                    onTap: (point) {
                      _searchFocus.unfocus();
                      if (_suggestions.isNotEmpty ||
                          _searchMiss ||
                          _searchError != null) {
                        setState(() {
                          _suggestions = const [];
                          _searchMiss = false;
                          _searchError = null;
                        });
                      }
                    },
                    zoomControlsEnabled: false,
                    myLocationButtonEnabled: false,
                    mapToolbarEnabled: false,
                    compassEnabled: false,
                  ),
                  const IgnorePointer(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 28),
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 48,
                          color: AppColors.magenta,
                          shadows: [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      children: [
                        _MapButton(
                          icon: Icons.add_rounded,
                          onPressed: () => _zoomBy(1),
                        ),
                        const SizedBox(height: 8),
                        _MapButton(
                          icon: Icons.remove_rounded,
                          onPressed: () => _zoomBy(-1),
                        ),
                        const SizedBox(height: 8),
                        _MapButton(
                          icon: Icons.my_location_rounded,
                          onPressed: _locating ? null : _useCurrent,
                        ),
                      ],
                    ),
                  ),
                  if (showSuggestions)
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 0,
                      child: _SuggestionCard(
                        searching: _searching,
                        miss: _searchMiss,
                        error: _searchError,
                        hits: _suggestions,
                        onSelect: _selectHit,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.place_rounded,
                    color: AppColors.magenta,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _label,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _locating ? null : _useCurrent,
                      icon: _locating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded),
                      label: const Text(
                        'Use my current location',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                        side: const BorderSide(color: AppColors.magenta),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _confirm,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: const Text(
                        'Use this location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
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

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.searching,
    required this.miss,
    required this.error,
    required this.hits,
    required this.onSelect,
  });

  final bool searching;
  final bool miss;
  final String? error;
  final List<_PlaceHit> hits;
  final ValueChanged<_PlaceHit> onSelect;

  @override
  Widget build(BuildContext context) {
    final message = error;
    return Material(
      color: AppColors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 260),
        child: searching && hits.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Looking for places...',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              )
            : message != null
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Text(
                  message,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              )
            : miss
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Text(
                  'No places match. Try another name, or drag the map.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              )
            : ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: hits.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, indent: 46),
                itemBuilder: (context, index) {
                  final hit = hits[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.place_outlined,
                      color: AppColors.magenta,
                    ),
                    title: Text(
                      hit.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    subtitle: hit.subtitle.isEmpty
                        ? null
                        : Text(
                            hit.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    onTap: () => onSelect(hit),
                  );
                },
              ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: AppColors.textDark, size: 22),
        ),
      ),
    );
  }
}
