import 'package:cloud_firestore/cloud_firestore.dart';

/// Local offer shown to new mothers. Stored in Firestore `localOffers`.
class NmLocalOffer {
  const NmLocalOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.detailSubtitle,
    required this.by,
    required this.providerLabel,
    required this.imageAsset,
    required this.categories,
    required this.durationLabel,
    required this.deliveryLabel,
    required this.included,
    required this.sponsored,
    required this.radiusKm,
    required this.favoriteCount,
    required this.partnerId,
    required this.catalog,
    required this.offerType,
    this.latitude,
    this.longitude,
    this.authorId = '',
    this.placeLabel = '',
    this.formattedAddress = '',
    this.geohash = '',
    this.category = '',
    this.status = 'active',
    this.expiresAtMs,
    this.startsAtMs,
    this.storeName = '',
    this.subcategory = '',
    this.discountType = 'none',
    this.discountValue = 0,
    this.originalPrice = 0,
    this.discountedPrice = 0,
    this.terms = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final String detailSubtitle;
  final String by;
  final String providerLabel;
  final String imageAsset;
  final List<String> categories;
  final String durationLabel;
  final String deliveryLabel;
  final List<String> included;
  final bool sponsored;
  final int radiusKm;
  final int favoriteCount;
  final String partnerId;
  final bool catalog;
  final String offerType;
  final double? latitude;
  final double? longitude;
  final String authorId;
  final String placeLabel;
  final String formattedAddress;
  final String geohash;
  final String category;
  final String status;
  final int? expiresAtMs;
  final int? startsAtMs;
  final String storeName;
  final String subcategory;
  final String discountType;
  final double discountValue;
  final double originalPrice;
  final double discountedPrice;
  final String terms;

  String get displayStore =>
      storeName.trim().isNotEmpty ? storeName.trim() : by;

  bool get hasDiscount =>
      discountType != 'none' && discountValue > 0 && originalPrice > 0;

  double get discountPercent {
    if (!hasDiscount) return 0;
    if (discountType == 'percent') return discountValue;
    return discountValue / originalPrice * 100;
  }

  String get discountBadge {
    if (!hasDiscount) return '';
    if (discountType == 'percent') {
      final whole = discountValue == discountValue.roundToDouble();
      final label = whole
          ? discountValue.toStringAsFixed(0)
          : discountValue.toStringAsFixed(1);
      return '$label% OFF';
    }
    final amount = discountValue == discountValue.roundToDouble()
        ? discountValue.toStringAsFixed(0)
        : discountValue.toStringAsFixed(2);
    return '$amount OFF';
  }

  String get expiryLabel {
    final ms = expiresAtMs;
    if (ms == null || ms <= 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return 'Expires ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Category label used when editing an offer that was published earlier.
  String get editCategory {
    if (category.trim().isNotEmpty) return category.trim();
    if (offerType == 'Discount') return 'Discount';
    if (categories.contains('meals')) return 'Meals';
    if (categories.contains('forMe') && categories.contains('forBaby')) {
      return 'Essentials';
    }
    if (categories.contains('forBaby')) return 'For Baby';
    if (categories.contains('forMe')) return 'For Me';
    return 'Meals';
  }

  bool hasPlace() => latitude != null && longitude != null;

  static double? _placeNumber(Object? value) {
    if (value is num) return value.toDouble();
    if (value is GeoPoint) return value.latitude;
    if (value is Map) {
      final nested = value['latitude'] ?? value['lat'] ?? value['_latitude'];
      if (nested != null) return _placeNumber(nested);
    }
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return null;
    return double.tryParse(text.split(RegExp(r'[,\s]+')).first);
  }

  static ({double lat, double lng})? _coordinates(Map<String, dynamic> raw) {
    final location = raw['location'];
    if (location is GeoPoint) {
      return (lat: location.latitude, lng: location.longitude);
    }
    if (raw['latitude'] is GeoPoint) {
      final point = raw['latitude'] as GeoPoint;
      return (lat: point.latitude, lng: point.longitude);
    }
    final lat = _placeNumber(raw['latitude'] ?? raw['lat']);
    var lng = _placeNumber(raw['longitude'] ?? raw['lng'] ?? raw['lon']);
    if (raw['longitude'] is GeoPoint) {
      lng = (raw['longitude'] as GeoPoint).longitude;
    }
    if (location is Map) {
      final mapLat = _placeNumber(
        location['latitude'] ?? location['lat'] ?? location['_latitude'],
      );
      final mapLng = _placeNumber(
        location['longitude'] ?? location['lng'] ?? location['_longitude'],
      );
      if (lat != null && lng != null) return (lat: lat, lng: lng);
      if (mapLat != null && mapLng != null) return (lat: mapLat, lng: mapLng);
    }
    if (lat == null || lng == null) return null;
    if (lat.abs() > 90 || lng.abs() > 180) return null;
    return (lat: lat, lng: lng);
  }

  /// Shown when the offer is inside the distance the mother chose,
  /// measured from her current location. Closest offers rank first.
  bool isNear({
    required String category,
    required int selectedRadiusKm,
    required double distanceKm,
  }) {
    if (distanceKm > selectedRadiusKm) return false;
    if (category == 'all') return true;
    if (categories.contains(category)) return true;
    if (category == 'meals' && categories.contains('forMe') && this.category == 'Meals') {
      return true;
    }
    return false;
  }

  factory NmLocalOffer.fromMap(Map<String, dynamic> raw) {
    final includedRaw = raw['included'];
    final categoriesRaw = raw['categories'];
    final point = _coordinates(raw);
    return NmLocalOffer(
      id: raw['id']?.toString() ?? '',
      title: raw['title']?.toString() ?? 'Local support',
      subtitle: raw['subtitle']?.toString() ?? '',
      detailSubtitle: raw['detailSubtitle']?.toString() ??
          raw['subtitle']?.toString() ??
          '',
      by: raw['by']?.toString() ?? 'Local partner',
      providerLabel: raw['providerLabel']?.toString() ??
          raw['by']?.toString() ??
          'Local partner',
      imageAsset: raw['imageAsset']?.toString().isNotEmpty == true
          ? raw['imageAsset'].toString()
          : 'assets/images/nm_meal_lunch.png',
      categories: [
        if (categoriesRaw is List)
          for (final c in categoriesRaw) c.toString(),
      ],
      durationLabel: raw['durationLabel']?.toString() ?? 'Local support',
      deliveryLabel: raw['deliveryLabel']?.toString() ?? 'Nearby',
      included: [
        if (includedRaw is List)
          for (final item in includedRaw)
            if (item.toString().trim().isNotEmpty) item.toString(),
      ],
      sponsored: raw['sponsored'] == true,
      radiusKm: (raw['radiusKm'] as num?)?.toInt() ?? 5,
      favoriteCount: (raw['favoriteCount'] as num?)?.toInt() ?? 0,
      partnerId: raw['partnerId']?.toString() ?? '',
      catalog: raw['catalog'] == true,
      offerType: raw['offerType']?.toString() ?? 'Free Support',
      latitude: point?.lat,
      longitude: point?.lng,
      authorId: raw['authorId']?.toString() ?? '',
      placeLabel: raw['placeLabel']?.toString().trim().isNotEmpty == true
          ? raw['placeLabel'].toString()
          : raw['formattedAddress']?.toString() ?? '',
      formattedAddress: raw['formattedAddress']?.toString() ??
          raw['placeLabel']?.toString() ??
          '',
      geohash: raw['geohash']?.toString() ?? '',
      category: raw['category']?.toString() ?? '',
      status: raw['status']?.toString() ?? 'active',
      expiresAtMs: (raw['expiresAtMs'] as num?)?.toInt(),
      startsAtMs: (raw['startsAtMs'] as num?)?.toInt(),
      storeName: raw['storeName']?.toString() ?? '',
      subcategory: raw['subcategory']?.toString() ?? '',
      discountType: raw['discountType']?.toString() ?? 'none',
      discountValue: (raw['discountValue'] as num?)?.toDouble() ?? 0,
      originalPrice: (raw['originalPrice'] as num?)?.toDouble() ?? 0,
      discountedPrice: (raw['discountedPrice'] as num?)?.toDouble() ?? 0,
      terms: raw['terms']?.toString() ?? '',
    );
  }
}

/// A mother's request against a local offer. Stored in `localSupportRequests`.
class NmSupportRequest {
  const NmSupportRequest({
    required this.id,
    required this.offerId,
    required this.title,
    required this.summary,
    required this.imageAsset,
    required this.providerName,
    required this.partnerId,
    required this.authorId,
    required this.authorName,
    required this.note,
    required this.needDateMs,
    required this.days,
    required this.status,
    required this.createdAtMs,
    required this.deliveryLabel,
    required this.rating,
    required this.feedback,
  });

  final String id;
  final String offerId;
  final String title;
  final String summary;
  final String imageAsset;
  final String providerName;
  final String partnerId;
  final String authorId;
  final String authorName;
  final String note;
  final int needDateMs;
  final int days;
  final String status;
  final int createdAtMs;
  final String deliveryLabel;
  final int rating;
  final String feedback;

  bool get isOngoing =>
      status == 'submitted' || status == 'approved' || status == 'delivering';
  bool get isPast => status == 'completed' || status == 'declined';

  String get statusLabel {
    switch (status) {
      case 'approved':
        return 'Preparing';
      case 'delivering':
        return 'On the way';
      case 'completed':
        return 'Completed';
      case 'declined':
        return 'Declined';
      default:
        return 'Waiting';
    }
  }

  factory NmSupportRequest.fromMap(Map<String, dynamic> raw) {
    return NmSupportRequest(
      id: raw['id']?.toString() ?? '',
      offerId: raw['offerId']?.toString() ?? '',
      title: raw['title']?.toString() ?? 'Support request',
      summary: raw['summary']?.toString() ?? '',
      imageAsset: raw['imageAsset']?.toString().isNotEmpty == true
          ? raw['imageAsset'].toString()
          : 'assets/images/nm_meal_lunch.png',
      providerName: raw['providerName']?.toString() ?? 'Supporter',
      partnerId: raw['partnerId']?.toString() ?? '',
      authorId: raw['authorId']?.toString() ?? '',
      authorName: raw['authorName']?.toString() ?? 'Mother',
      note: raw['note']?.toString() ?? '',
      needDateMs: (raw['needDateMs'] as num?)?.toInt() ?? 0,
      days: (raw['days'] as num?)?.toInt() ?? 1,
      status: raw['status']?.toString() ?? 'submitted',
      createdAtMs: (raw['createdAtMs'] as num?)?.toInt() ?? 0,
      deliveryLabel: raw['deliveryLabel']?.toString() ?? 'Nearby',
      rating: (raw['rating'] as num?)?.toInt() ?? 0,
      feedback: raw['feedback']?.toString() ?? '',
    );
  }
}

String formatSupportStamp(int ms) {
  if (ms <= 0) return 'Just now';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '${d.day} ${months[d.month - 1]}, $hour:$minute $period';
}

String formatSupportDay(int ms) {
  if (ms <= 0) return 'Date not set';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]}';
}
