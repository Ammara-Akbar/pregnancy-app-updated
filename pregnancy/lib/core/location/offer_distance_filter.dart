import 'package:geolocator/geolocator.dart';

/// One offer considered for the mother's nearby list.
class OfferDistanceCandidate {
  const OfferDistanceCandidate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.storeName,
    required this.categories,
    this.latitude,
    this.longitude,
    this.status = 'active',
    this.expiresAtMs,
    this.startsAtMs,
    this.address = '',
    this.subcategory = '',
    this.discountPercent = 0,
  });

  final String id;
  final String title;
  final String subtitle;
  final String storeName;
  final List<String> categories;
  final double? latitude;
  final double? longitude;
  final String status;
  final int? expiresAtMs;
  final int? startsAtMs;
  final String address;
  final String subcategory;
  final double discountPercent;

  bool hasPlace() => latitude != null && longitude != null;
}

class OfferDistanceQuery {
  const OfferDistanceQuery({
    required this.radiusKm,
    this.tolerance = 0.10,
    this.category = 'all',
    this.search = '',
    this.store = '',
    this.subcategory = '',
    this.minDiscountPercent = 0,
    this.nowMs,
  });

  final double radiusKm;

  /// Extra fraction of the selected radius. 0.10 means 2 km includes 2.2 km.
  final double tolerance;
  final String category;
  final String search;
  final String store;
  final String subcategory;
  final double minDiscountPercent;
  final int? nowMs;

  double get maxMeters => radiusKm * 1000 * (1 + tolerance);
}

class OfferDistanceMatch {
  const OfferDistanceMatch({required this.id, required this.meters});

  final String id;
  final double meters;

  double get kilometers => meters / 1000;
}

/// Drops repeated ids from overlapping geohash queries. The first copy wins.
List<T> dedupeById<T>(Iterable<T> items, String Function(T item) idOf) {
  final seen = <String>{};
  final out = <T>[];
  for (final item in items) {
    final id = idOf(item);
    if (id.isEmpty || !seen.add(id)) continue;
    out.add(item);
  }
  return out;
}

bool offerIsVisible(OfferDistanceCandidate offer, int nowMs) {
  final status = offer.status.trim().toLowerCase();
  if (status == 'hidden' || status == 'expired' || status == 'inactive') {
    return false;
  }
  final starts = offer.startsAtMs;
  if (starts != null && starts > nowMs) return false;
  final expires = offer.expiresAtMs;
  if (expires != null && expires > 0 && expires <= nowMs) return false;
  return true;
}

bool offerMatchesCategory(OfferDistanceCandidate offer, String category) {
  if (category.isEmpty || category == 'all') return true;
  return offer.categories.contains(category);
}

bool offerMatchesText(OfferDistanceCandidate offer, String search, String store) {
  final query = search.trim().toLowerCase();
  if (query.isNotEmpty) {
    final haystack =
        '${offer.title} ${offer.subtitle} ${offer.storeName} ${offer.address} ${offer.subcategory}'
            .toLowerCase();
    if (!haystack.contains(query)) return false;
  }
  final storeQuery = store.trim().toLowerCase();
  if (storeQuery.isNotEmpty &&
      !offer.storeName.toLowerCase().contains(storeQuery)) {
    return false;
  }
  return true;
}

bool offerMatchesExtra(OfferDistanceCandidate offer, OfferDistanceQuery query) {
  final sub = query.subcategory.trim().toLowerCase();
  if (sub.isNotEmpty && !offer.subcategory.toLowerCase().contains(sub)) {
    return false;
  }
  if (query.minDiscountPercent > 0 &&
      offer.discountPercent + 0.001 < query.minDiscountPercent) {
    return false;
  }
  return true;
}

/// Precise distance filter. Offers without coordinates are skipped.
List<OfferDistanceMatch> filterOffersByDistance({
  required double originLatitude,
  required double originLongitude,
  required List<OfferDistanceCandidate> offers,
  required OfferDistanceQuery query,
}) {
  final nowMs = query.nowMs ?? DateTime.now().millisecondsSinceEpoch;
  final unique = dedupeById(offers, (offer) => offer.id);
  final matches = <OfferDistanceMatch>[];
  for (final offer in unique) {
    if (!offer.hasPlace()) continue;
    if (!offerIsVisible(offer, nowMs)) continue;
    if (!offerMatchesCategory(offer, query.category)) continue;
    if (!offerMatchesText(offer, query.search, query.store)) continue;
    if (!offerMatchesExtra(offer, query)) continue;
    final meters = Geolocator.distanceBetween(
      originLatitude,
      originLongitude,
      offer.latitude!,
      offer.longitude!,
    );
    if (meters > query.maxMeters) continue;
    matches.add(OfferDistanceMatch(id: offer.id, meters: meters));
  }
  matches.sort((a, b) => a.meters.compareTo(b.meters));
  return matches;
}

String formatOfferDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m away';
  return '${(meters / 1000).toStringAsFixed(1)} km away';
}
