/// Geohash helpers for nearby-offer queries. No network calls.
class GeohashRange {
  const GeohashRange({required this.start, required this.end});

  final String start;
  final String end;

  bool contains(String hash) => hash.compareTo(start) >= 0 && hash.compareTo(end) <= 0;
}

const _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

const _neighbor = <String, List<String>>{
  'n': [
    'p0r21436x8zb9dcf5h7kjnmqesgutwvy',
    'bc01fg45238967deuvhjyznpkmstqrwx',
  ],
  's': [
    '14365h7k9dcfesgujnmqp0r2twvyx8zb',
    '238967debc01fg45kmstqrwxuvhjyznp',
  ],
  'e': [
    'bc01fg45238967deuvhjyznpkmstqrwx',
    'p0r21436x8zb9dcf5h7kjnmqesgutwvy',
  ],
  'w': [
    '238967debc01fg45kmstqrwxuvhjyznp',
    '14365h7k9dcfesgujnmqp0r2twvyx8zb',
  ],
};

const _border = <String, List<String>>{
  'n': ['prxz', 'bcfguvyz'],
  's': ['028b', '0145hjnp'],
  'e': ['bcfguvyz', 'prxz'],
  'w': ['0145hjnp', '028b'],
};

/// Precision 9 is about 5 meters, enough for every search radius we use.
String encodeGeohash(double latitude, double longitude, {int precision = 9}) {
  var minLat = -90.0;
  var maxLat = 90.0;
  var minLng = -180.0;
  var maxLng = 180.0;
  final buffer = StringBuffer();
  var even = true;
  var bit = 0;
  var value = 0;
  while (buffer.length < precision) {
    if (even) {
      final mid = (minLng + maxLng) / 2;
      if (longitude >= mid) {
        value = (value << 1) | 1;
        minLng = mid;
      } else {
        value = value << 1;
        maxLng = mid;
      }
    } else {
      final mid = (minLat + maxLat) / 2;
      if (latitude >= mid) {
        value = (value << 1) | 1;
        minLat = mid;
      } else {
        value = value << 1;
        maxLat = mid;
      }
    }
    even = !even;
    bit++;
    if (bit == 5) {
      buffer.write(_base32[value]);
      bit = 0;
      value = 0;
    }
  }
  return buffer.toString();
}

/// Cell size that still covers [radiusKm] after the neighbor ring is included.
int geohashPrecisionForRadius(double radiusKm) {
  if (radiusKm <= 5) return 5;
  if (radiusKm <= 20) return 4;
  return 3;
}

String _adjacent(String hash, String direction) {
  final last = hash[hash.length - 1];
  var parent = hash.substring(0, hash.length - 1);
  final type = hash.length.isOdd ? 1 : 0;
  if (_border[direction]![type].contains(last) && parent.isNotEmpty) {
    parent = _adjacent(parent, direction);
  }
  return parent + _base32[_neighbor[direction]![type].indexOf(last)];
}

Set<String> geohashNeighbors(String hash) {
  final north = _adjacent(hash, 'n');
  final south = _adjacent(hash, 's');
  final east = _adjacent(hash, 'e');
  final west = _adjacent(hash, 'w');
  return {
    north,
    south,
    east,
    west,
    _adjacent(north, 'e'),
    _adjacent(north, 'w'),
    _adjacent(south, 'e'),
    _adjacent(south, 'w'),
  };
}

/// Prefix ranges for the center cell and its eight neighbors.
List<GeohashRange> geohashQueryBounds({
  required double latitude,
  required double longitude,
  required double radiusKm,
}) {
  final precision = geohashPrecisionForRadius(radiusKm);
  final center = encodeGeohash(latitude, longitude, precision: precision);
  final cells = <String>{center, ...geohashNeighbors(center)};
  return [
    for (final cell in cells)
      GeohashRange(start: cell, end: '$cell~'),
  ];
}
