import 'dart:math' as math;

/// Privacy-safe hyper-local geo utilities.
/// Exact GPS coordinates are never stored or broadcast—only geohash_7 (~150m),
/// geohash_6 (~1.2km), and 3-decimal rounded coordinates (~110m precision).
class GeohashService {
  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  /// Encodes [latitude] and [longitude] into a base32 geohash of [precision].
  /// Precision 7 ≈ 150m x 150m (Spot), Precision 6 ≈ 1.2km x 0.6km (Block).
  static String encode(double latitude, double longitude, {int precision = 7}) {
    var idx = 0;
    var bit = 0;
    var evenBit = true;
    final buffer = StringBuffer();

    var latMin = -90.0;
    var latMax = 90.0;
    var lonMin = -180.0;
    var lonMax = 180.0;

    while (buffer.length < precision) {
      if (evenBit) {
        final lonMid = (lonMin + lonMax) / 2;
        if (longitude >= lonMid) {
          idx = idx * 2 + 1;
          lonMin = lonMid;
        } else {
          idx = idx * 2;
          lonMax = lonMid;
        }
      } else {
        final latMid = (latMin + latMax) / 2;
        if (latitude >= latMid) {
          idx = idx * 2 + 1;
          latMin = latMid;
        } else {
          idx = idx * 2;
          latMax = latMid;
        }
      }
      evenBit = !evenBit;
      bit += 1;
      if (bit == 5) {
        buffer.write(_base32[idx]);
        bit = 0;
        idx = 0;
      }
    }
    return buffer.toString();
  }

  /// Rounds coordinates to 3 decimal places (~110m privacy bucket).
  static double roundApprox(double value) =>
      (value * 1000).roundToDouble() / 1000.0;

  /// Computes great-circle distance in kilometers (used for GPS teleport guard).
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    double toRad(double d) => d * math.pi / 180.0;
    const earthRadiusKm = 6371.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Returns true if travel speed between two captures indicates GPS spoofing
  /// (>30 km in <10 minutes).
  static bool isImpossibleTravel({
    required double prevLat,
    required double prevLng,
    required DateTime prevTime,
    required double nextLat,
    required double nextLng,
    required DateTime nextTime,
  }) {
    final minutes = nextTime.difference(prevTime).inSeconds / 60.0;
    if (minutes <= 0) return false;
    final distKm = haversineKm(prevLat, prevLng, nextLat, nextLng);
    return minutes < 10.0 && distKm > 30.0;
  }
}
