import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pregnancy/core/location/geohash.dart';
import 'package:pregnancy/core/location/offer_distance_filter.dart';
import 'package:pregnancy/core/location/offer_pricing.dart';

void main() {
  const originLat = 31.5204;
  const originLng = 74.3587;

  (double, double) pointEast(double meters) {
    var lng = originLng + meters / 111320;
    for (var i = 0; i < 8; i++) {
      final distance = Geolocator.distanceBetween(
        originLat,
        originLng,
        originLat,
        lng,
      );
      if (distance == 0) break;
      lng = originLng + (lng - originLng) * (meters / distance);
    }
    return (originLat, lng);
  }

  OfferDistanceCandidate offerAt(
    String id,
    double meters, {
    String status = 'active',
    int? expiresAtMs,
    List<String> categories = const ['forMe'],
    String title = 'Meal support',
    String store = 'Happy Kitchen',
    bool missingPlace = false,
  }) {
    if (missingPlace) {
      return OfferDistanceCandidate(
        id: id,
        title: title,
        subtitle: 'Home meals',
        storeName: store,
        categories: categories,
        status: status,
        expiresAtMs: expiresAtMs,
      );
    }
    final point = pointEast(meters);
    return OfferDistanceCandidate(
      id: id,
      title: title,
      subtitle: 'Home meals',
      storeName: store,
      categories: categories,
      latitude: point.$1,
      longitude: point.$2,
      status: status,
      expiresAtMs: expiresAtMs,
    );
  }

  test('geohash matches the known example and stays stable', () {
    expect(
      encodeGeohash(57.64911, 10.40744, precision: 11),
      'u4pruydqqvj',
    );
    final hash = encodeGeohash(originLat, originLng);
    expect(hash.length, 9);
    expect(encodeGeohash(originLat, originLng), hash);
    expect(geohashNeighbors(hash.substring(0, 5)), hasLength(8));
  });

  test('geohash bounds cover a store 2 km away and dedupe overlaps', () {
    final away = pointEast(2000);
    final hash = encodeGeohash(away.$1, away.$2);
    final bounds = geohashQueryBounds(
      latitude: originLat,
      longitude: originLng,
      radiusKm: 2,
    );
    expect(bounds.any((bound) => bound.contains(hash)), isTrue);
    final rows = [
      {'id': 'a'},
      {'id': 'a'},
      {'id': 'b'},
    ];
    expect(dedupeById(rows, (row) => row['id']!), hasLength(2));
  });

  test('each distance filter uses a 10 percent tolerance and sorts nearest first', () {
    final offers = [
      offerAt('far', 9000),
      offerAt('near', 800),
      offerAt('edge', 2200),
      offerAt('just-out', 2300),
    ];
    final twoKm = filterOffersByDistance(
      originLatitude: originLat,
      originLongitude: originLng,
      offers: offers,
      query: const OfferDistanceQuery(radiusKm: 2),
    );
    expect(twoKm.map((match) => match.id).toList(), ['near', 'edge']);
    expect(formatOfferDistance(twoKm.first.meters), contains('m away'));
    expect(formatOfferDistance(1800), '1.8 km away');
    expect(formatOfferDistance(2100), '2.1 km away');

    for (final radius in [5, 10, 20, 50]) {
      final inside = offerAt('inside', radius * 1000 * 1.10 - 30);
      final outside = offerAt('outside', radius * 1000 * 1.10 + 80);
      final matches = filterOffersByDistance(
        originLatitude: originLat,
        originLongitude: originLng,
        offers: [outside, inside],
        query: OfferDistanceQuery(radiusKm: radius.toDouble()),
      );
      expect(matches.map((match) => match.id), ['inside'], reason: '$radius km');
    }
  });

  test('category, search, and store filters combine with distance', () {
    final offers = [
      offerAt('meal', 500, categories: ['forMe', 'meals'], title: 'Lunch box'),
      offerAt('baby', 600, categories: ['forBaby'], title: 'Baby kit', store: 'Little Shop'),
      offerAt('other-meal', 700, categories: ['meals'], title: 'Dinner', store: 'Night Kitchen'),
    ];
    final meals = filterOffersByDistance(
      originLatitude: originLat,
      originLongitude: originLng,
      offers: offers,
      query: const OfferDistanceQuery(radiusKm: 5, category: 'meals', search: 'lunch'),
    );
    expect(meals.map((match) => match.id), ['meal']);

    final store = filterOffersByDistance(
      originLatitude: originLat,
      originLongitude: originLng,
      offers: offers,
      query: const OfferDistanceQuery(radiusKm: 5, store: 'Little Shop'),
    );
    expect(store.map((match) => match.id), ['baby']);
  });

  test('expired, hidden, and missing coordinates are skipped without throwing', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    final offers = [
      offerAt('hidden', 100, status: 'hidden'),
      offerAt('expired', 150, status: 'expired'),
      offerAt('past', 200, expiresAtMs: now - 1000),
      offerAt('blank', 0, missingPlace: true),
      offerAt('ok', 300),
    ];
    expect(
      () => filterOffersByDistance(
        originLatitude: originLat,
        originLongitude: originLng,
        offers: offers,
        query: OfferDistanceQuery(radiusKm: 2, nowMs: now),
      ),
      returnsNormally,
    );
    final matches = filterOffersByDistance(
      originLatitude: originLat,
      originLongitude: originLng,
      offers: offers,
      query: OfferDistanceQuery(radiusKm: 2, nowMs: now),
    );
    expect(matches.map((match) => match.id), ['ok']);
    expect(
      filterOffersByDistance(
        originLatitude: originLat,
        originLongitude: originLng,
        offers: [offerAt('blank', 0, missingPlace: true)],
        query: const OfferDistanceQuery(radiusKm: 20),
      ),
      isEmpty,
    );
  });

  test('moving the search point changes which offer is nearest', () {
    final east = pointEast(3000);
    final offers = [
      offerAt('west-side', 100),
      OfferDistanceCandidate(
        id: 'east-side',
        title: 'East store',
        subtitle: 'Support',
        storeName: 'East',
        categories: const ['forMe'],
        latitude: east.$1,
        longitude: east.$2,
      ),
    ];
    final fromOrigin = filterOffersByDistance(
      originLatitude: originLat,
      originLongitude: originLng,
      offers: offers,
      query: const OfferDistanceQuery(radiusKm: 10),
    );
    expect(fromOrigin.first.id, 'west-side');
    final fromEast = filterOffersByDistance(
      originLatitude: east.$1,
      originLongitude: east.$2,
      offers: offers,
      query: const OfferDistanceQuery(radiusKm: 10),
    );
    expect(fromEast.first.id, 'east-side');
    expect(fromEast.first.meters, lessThan(5));
    expect(math.sqrt(fromEast.first.meters), isNonNegative);
  });

  test('baby products within 5 km and at least 20 percent are kept together', () {
    final offers = [
      OfferDistanceCandidate(
        id: 'baby',
        title: 'Baby kit',
        subtitle: 'Care products',
        storeName: 'Little Shop',
        categories: const ['forBaby'],
        subcategory: 'Baby Products',
        discountPercent: 20,
        latitude: originLat,
        longitude: pointEast(4000).$2,
      ),
      OfferDistanceCandidate(
        id: 'far-baby',
        title: 'Far kit',
        subtitle: 'Care',
        storeName: 'Far Shop',
        categories: const ['forBaby'],
        subcategory: 'Baby Products',
        discountPercent: 30,
        latitude: originLat,
        longitude: pointEast(7000).$2,
      ),
      OfferDistanceCandidate(
        id: 'small-discount',
        title: 'Small sale',
        subtitle: 'Care',
        storeName: 'Little Shop',
        categories: const ['forBaby'],
        subcategory: 'Baby Products',
        discountPercent: 10,
        latitude: originLat,
        longitude: pointEast(1000).$2,
      ),
    ];
    final matches = filterOffersByDistance(
      originLatitude: originLat,
      originLongitude: originLng,
      offers: offers,
      query: const OfferDistanceQuery(
        radiusKm: 5,
        category: 'forBaby',
        subcategory: 'Baby Products',
        minDiscountPercent: 20,
      ),
    );
    expect(matches.map((match) => match.id), ['baby']);
  });

  test('discount prices reject invalid values and calculate the sale price', () {
    expect(
      validateOfferPrice(
        discountType: 'percent',
        discountValue: 101,
        originalPrice: 1000,
      ),
      isNotNull,
    );
    expect(
      validateOfferPrice(
        discountType: 'fixed',
        discountValue: -5,
        originalPrice: 1000,
      ),
      isNotNull,
    );
    expect(
      validateOfferPrice(
        discountType: 'fixed',
        discountValue: 1200,
        originalPrice: 1000,
      ),
      isNotNull,
    );
    final quote = quoteOfferPrice(
      discountType: 'percent',
      discountValue: 20,
      originalPrice: 1000,
    );
    expect(quote.discountedPrice, 800);
    expect(formatOfferMoney(quote.discountedPrice), '800');
  });
}
